import 'jsr:@supabase/functions-js/edge-runtime.d.ts'
import { create, getNumericDate } from 'https://deno.land/x/djwt@v3.0.2/mod.ts'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type, x-firebase-authorization',
}

const MONTHLY_ID = 'rawi_premium_monthly'
const YEARLY_ID = 'rawi_premium_yearly'
const MONTHLY_CENTS = 4900
const YEARLY_CENTS = 29900
const DEFAULT_CARD_INTEGRATION_ID = 5894529

type ServiceAccount = {
  project_id: string
  client_email: string
  private_key: string
  token_uri?: string
}

type Payload = {
  action?: string
  productId?: string
  phone?: string
  firstName?: string
  lastName?: string
  email?: string
  specialReference?: string
  intentionId?: string
  clientSecret?: string
  transactionId?: string
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

function fail(error: string) {
  return jsonResponse({ success: false, error }, 200)
}

function env(name: string) {
  return (Deno.env.get(name) ?? '').trim()
}

function parseJsonObject(raw: string, label: string): Record<string, unknown> {
  const candidates: string[] = []
  const push = (value: string) => {
    const cleaned = value.replace(/^\uFEFF/, '').trim()
    if (cleaned && !candidates.includes(cleaned)) candidates.push(cleaned)
  }

  push(raw)
  push(raw.replace(/^['"]+|['"]+$/g, ''))
  const unescaped = raw.replace(/\\"/g, '"').replace(/\\\\/g, '\\')
  push(unescaped)

  const sliceObject = (value: string) => {
    const start = value.indexOf('{')
    const end = value.lastIndexOf('}')
    if (start >= 0 && end > start) push(value.slice(start, end + 1))
  }
  sliceObject(raw)
  sliceObject(unescaped)

  for (const candidate of [...candidates]) {
    if (candidate.includes('BEGIN PRIVATE KEY') && /BEGIN PRIVATE KEY-----\s*\r?\n/.test(candidate)) {
      push(
        candidate.replace(
          /("private_key"\s*:\s*")([\s\S]*?)("\s*,)/,
          (_match, prefix: string, pem: string, suffix: string) =>
            prefix + pem.replace(/\r?\n/g, '\\n') + suffix,
        ),
      )
    }
  }

  let lastErr = 'parse failed'
  for (const candidate of candidates) {
    try {
      let value: unknown = JSON.parse(candidate)
      if (typeof value === 'string') value = JSON.parse(value)
      if (!value || typeof value !== 'object' || Array.isArray(value)) {
        lastErr = `${label} is not an object`
        continue
      }
      const obj = value as Record<string, unknown>
      if (typeof obj.private_key === 'string') {
        obj.private_key = obj.private_key.replace(/\\n/g, '\n')
      }
      if (!obj.client_email || !obj.private_key) {
        lastErr = `${label} is missing client_email or private_key`
        continue
      }
      return obj
    } catch (error) {
      lastErr = error instanceof Error ? error.message : 'parse failed'
    }
  }

  const sample = raw.trim()
  const head = sample.slice(0, 12)
  const codes = Array.from(sample.slice(0, 6), (ch) => ch.charCodeAt(0)).join(',')
  throw new Error(
    `${label} is invalid JSON (len=${sample.length} start=${JSON.stringify(head)} codes=${codes} parse=${lastErr})`,
  )
}

function paymobBase() {
  return env('PAYMOB_API_BASE') || 'https://accept.paymob.com'
}

function paymobSecret() {
  return env('PAYMOB_SECRET_KEY')
}

function paymobApiKey() {
  return env('PAYMOB_API_KEY')
}

let cachedAcceptToken = ''
let cachedAcceptTokenAt = 0

async function acceptAuthToken(): Promise<string> {
  if (cachedAcceptToken && Date.now() - cachedAcceptTokenAt < 50 * 60 * 1000) {
    return cachedAcceptToken
  }
  const apiKey = paymobApiKey()
  if (!apiKey) return ''
  const res = await fetch(`${paymobBase()}/api/auth/tokens`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ api_key: apiKey }),
  })
  const json = await res.json().catch(() => ({})) as Record<string, unknown>
  const token = String(json.token ?? '').trim()
  if (!res.ok || !token) {
    console.error('[paymob-premium] accept auth failed', res.status, JSON.stringify(json).slice(0, 400))
    return ''
  }
  cachedAcceptToken = token
  cachedAcceptTokenAt = Date.now()
  return token
}

async function acceptFetch(
  path: string,
  init: RequestInit = {},
): Promise<{ ok: boolean; http: number; json: Record<string, unknown> }> {
  const token = await acceptAuthToken()
  if (!token) return { ok: false, http: 0, json: { detail: 'PAYMOB_API_KEY missing or auth failed' } }
  const extra = (init.headers as Record<string, string> | undefined) ?? {}
  const call = async (authorization: string) => {
    const headers: Record<string, string> = {
      Accept: 'application/json',
      Authorization: authorization,
      ...extra,
    }
    if (init.body) headers['Content-Type'] = 'application/json'
    const res = await fetch(`${paymobBase()}${path}`, { ...init, headers })
    const json = await res.json().catch(() => ({})) as Record<string, unknown>
    return { ok: res.ok, http: res.status, json }
  }
  let result = await call(`Token ${token}`)
  if (result.http === 401) {
    console.error('[paymob-premium] accept Token auth 401, retrying Bearer')
    result = await call(`Bearer ${token}`)
  }
  return result
}

function paymobPublicKey() {
  return env('PAYMOB_PUBLIC_KEY')
}

function numericIntegrationIds() {
  return env('PAYMOB_INTEGRATION_IDS')
    .split(',')
    .map((v) => Number(v.trim()))
    .filter((v) => Number.isFinite(v) && v > 0)
}

function paymentMethods(): Array<number | string> {
  const cardId = Number(env('PAYMOB_CARD_INTEGRATION_ID') || DEFAULT_CARD_INTEGRATION_ID)
  if (Number.isFinite(cardId) && cardId > 0) return [cardId]
  const named = env('PAYMOB_PAYMENT_METHODS')
  if (named) {
    return named
      .split(',')
      .map((value) => value.trim())
      .filter(Boolean)
      .map((value) => {
        const asNumber = Number(value)
        return Number.isFinite(asNumber) && asNumber > 0 ? asNumber : value
      })
  }
  const ids = numericIntegrationIds()
  if (ids.length > 0) return [ids[0]]
  return [DEFAULT_CARD_INTEGRATION_ID]
}

function paymentMethodCandidates(): Array<Array<number | string>> {
  const seen = new Set<string>()
  const out: Array<Array<number | string>> = []
  const add = (methods: Array<number | string>) => {
    const key = methods.join(',')
    if (!key || seen.has(key)) return
    seen.add(key)
    out.push(methods)
  }
  add(paymentMethods())
  add(['card'])
  for (const id of numericIntegrationIds()) add([id])
  return out
}

function firebaseIdToken(req: Request) {
  const custom = req.headers.get('x-firebase-authorization') || ''
  const auth = req.headers.get('Authorization') || ''
  const raw = custom.trim() || auth.trim()
  return raw.replace(/^Bearer\s+/i, '').trim()
}

async function verifyFirebaseIdToken(
  idToken: string,
  webApiKey: string,
): Promise<{ uid: string; email: string; name: string }> {
  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${webApiKey}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken }),
    },
  )
  const data = await res.json()
  const user = data?.users?.[0]
  const localId = user?.localId
  if (!res.ok || !localId) throw new Error('Invalid Firebase ID token')
  return {
    uid: String(localId),
    email: String(user?.email ?? '').toLowerCase(),
    name: String(user?.displayName ?? ''),
  }
}

async function importPrivateKey(pem: string): Promise<CryptoKey> {
  const cleaned = pem
    .replace(/\\n/g, '\n')
    .replace('-----BEGIN PRIVATE KEY-----', '')
    .replace('-----END PRIVATE KEY-----', '')
    .replace(/\s+/g, '')
  const binary = Uint8Array.from(atob(cleaned), (c) => c.charCodeAt(0))
  return await crypto.subtle.importKey(
    'pkcs8',
    binary.buffer,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  )
}

async function getGoogleAccessToken(sa: ServiceAccount): Promise<string> {
  const key = await importPrivateKey(sa.private_key)
  const jwt = await create(
    { alg: 'RS256', typ: 'JWT' },
    {
      iss: sa.client_email,
      sub: sa.client_email,
      aud: sa.token_uri ?? 'https://oauth2.googleapis.com/token',
      iat: getNumericDate(0),
      exp: getNumericDate(3600),
      scope: 'https://www.googleapis.com/auth/datastore',
    },
    key,
  )
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  })
  const data = await res.json()
  if (!res.ok || !data.access_token) {
    throw new Error(`Google token error: ${JSON.stringify(data)}`)
  }
  return data.access_token as string
}

function firestoreString(value: unknown): string {
  if (value == null) return ''
  if (typeof value === 'string') return value
  if (typeof value === 'object' && value !== null && 'stringValue' in value) {
    return String((value as { stringValue?: string }).stringValue ?? '')
  }
  if (typeof value === 'object' && value !== null && 'booleanValue' in value) {
    return (value as { booleanValue?: boolean }).booleanValue ? 'true' : 'false'
  }
  if (typeof value === 'object' && value !== null && 'integerValue' in value) {
    return String((value as { integerValue?: string }).integerValue ?? '')
  }
  if (typeof value === 'object' && value !== null && 'timestampValue' in value) {
    return String((value as { timestampValue?: string }).timestampValue ?? '')
  }
  return String(value)
}

function firestoreBool(value: unknown): boolean {
  if (typeof value === 'boolean') return value
  if (typeof value === 'object' && value !== null && 'booleanValue' in value) {
    return Boolean((value as { booleanValue?: boolean }).booleanValue)
  }
  const raw = firestoreString(value).toLowerCase()
  return raw === 'true' || raw === '1'
}

async function getFirestoreDoc(
  projectId: string,
  accessToken: string,
  collection: string,
  docId: string,
) {
  const url =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${collection}/${encodeURIComponent(docId)}`
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  })
  if (res.status === 404) return null
  const data = await res.json()
  if (!res.ok) throw new Error(`Firestore get failed: ${JSON.stringify(data)}`)
  return data as { fields?: Record<string, unknown> }
}

async function patchFirestoreFields(
  projectId: string,
  accessToken: string,
  collection: string,
  docId: string,
  fields: Record<string, unknown>,
) {
  const mask = Object.keys(fields)
    .map((k) => `updateMask.fieldPaths=${encodeURIComponent(k)}`)
    .join('&')
  const url =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${collection}/${encodeURIComponent(docId)}?${mask}`
  const bodyFields: Record<string, unknown> = {}
  for (const [k, v] of Object.entries(fields)) {
    if (typeof v === 'boolean') bodyFields[k] = { booleanValue: v }
    else if (typeof v === 'number') bodyFields[k] = { integerValue: String(Math.trunc(v)) }
    else if (v && typeof v === 'object' && 'timestampValue' in (v as object)) {
      bodyFields[k] = v
    } else {
      bodyFields[k] = { stringValue: String(v ?? '') }
    }
  }
  const res = await fetch(url, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields: bodyFields }),
  })
  const data = await res.json()
  if (!res.ok) throw new Error(`Firestore patch failed: ${JSON.stringify(data)}`)
  return data
}

function normalizePhone(raw: string) {
  let digits = raw.replace(/[^\d+]/g, '')
  if (digits.startsWith('00')) digits = `+${digits.slice(2)}`
  if (digits.startsWith('0') && !digits.startsWith('00')) {
    digits = `+20${digits.slice(1)}`
  } else if (digits.startsWith('1') && digits.length === 10) {
    digits = `+20${digits}`
  } else if (!digits.startsWith('+') && digits.startsWith('20')) {
    digits = `+${digits}`
  }
  return digits
}

function isValidEgPhone(phone: string) {
  return /^\+20(10|11|12|15)\d{8}$/.test(phone)
}

function splitName(name: string) {
  const parts = name.trim().split(/\s+/).filter(Boolean)
  return {
    first: parts[0] || 'Rawi',
    last: parts.slice(1).join(' ') || 'User',
  }
}

function productMeta(productId: string) {
  const yearly = productId === YEARLY_ID || productId.includes('yearly')
  return {
    productId: yearly ? YEARLY_ID : MONTHLY_ID,
    amountCents: yearly ? YEARLY_CENTS : MONTHLY_CENTS,
    days: yearly ? 366 : 31,
    title: yearly ? 'Rawi Premium Yearly' : 'Rawi Premium Monthly',
  }
}

function expiryIso(days: number, from = new Date()) {
  return new Date(from.getTime() + days * 86400000).toISOString()
}

function isActivePremium(fields?: Record<string, unknown>) {
  if (!fields || !firestoreBool(fields.isPremium)) return false
  const expires = firestoreString(fields.premiumExpiresAt)
  if (!expires) return true
  const when = Date.parse(expires)
  if (Number.isNaN(when)) return true
  return when > Date.now()
}

function premiumPayload(fields?: Record<string, unknown>) {
  const active = isActivePremium(fields)
  return {
    success: true,
    isPremium: active,
    productId: active ? firestoreString(fields?.premiumProductId) : '',
    expiresAt: active ? firestoreString(fields?.premiumExpiresAt) : '',
    source: firestoreString(fields?.premiumSource),
    cancelAtPeriodEnd: active && firestoreBool(fields?.premiumCancelAtPeriodEnd),
  }
}

async function paymobFetch(path: string, init?: RequestInit) {
  const secret = paymobSecret()
  const res = await fetch(`${paymobBase()}${path}`, {
    ...init,
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Token ${secret}`,
      ...(init?.headers ?? {}),
    },
  })
  const text = await res.text()
  let json: Record<string, unknown> = {}
  try {
    json = text ? JSON.parse(text) as Record<string, unknown> : {}
  } catch {
    json = { raw: text }
  }
  return { ok: res.ok, status: res.status, json }
}

function paidStatus(value: unknown) {
  const status = String(value ?? '').toLowerCase()
  return ['paid', 'successful', 'success', 'captured', 'processed', 'completed', 'closed', 'approved'].includes(status)
}

function transactionSuccess(obj: Record<string, unknown> | null | undefined) {
  if (!obj) return false
  const success = obj.success === true || String(obj.success).toLowerCase() === 'true'
  const pending = obj.pending === true || String(obj.pending).toLowerCase() === 'true'
  if (success && !pending) return true
  return paidStatus(obj.status ?? obj.payment_status ?? obj.txn_response_code)
}

function intentionIsPaid(json: Record<string, unknown> | null | undefined) {
  if (!json) return false
  if (json.success === true || json.paid === true) return true
  if (paidStatus(json.status ?? json.payment_status ?? json.intention_status)) return true
  if (json.confirmed === true || String(json.confirmed).toLowerCase() === 'true') return true
  if (transactionSuccess(json)) return true
  const extras = json.extras
  if (extras && typeof extras === 'object' && intentionIsPaid(extras as Record<string, unknown>)) {
    return true
  }
  const nested = [json.intention_detail, json.order, json.payment, json.data, json.obj]
  for (const item of nested) {
    if (item && typeof item === 'object' && intentionIsPaid(item as Record<string, unknown>)) {
      return true
    }
  }
  for (const key of ['payments', 'transactions', 'transaction']) {
    const payments = json[key]
    if (Array.isArray(payments) && payments.some((item) => {
      if (!item || typeof item !== 'object') return false
      return intentionIsPaid(item as Record<string, unknown>) || transactionSuccess(item as Record<string, unknown>)
    })) {
      return true
    }
  }
  return false
}

function summarizePaymob(label: string, result: { ok: boolean; status: number; json: Record<string, unknown> }) {
  const json = result.json
  const snippet = {
    ok: result.ok,
    http: result.status,
    status: json.status ?? json.payment_status ?? json.intention_status,
    confirmed: json.confirmed,
    success: json.success,
    pending: json.pending,
    detail: json.detail ?? json.message ?? json.error,
    id: json.id ?? json.intention_order_id,
  }
  console.error('Paymob lookup', label, snippet)
  return `${label}: ${JSON.stringify(snippet)}`
}

function parseSpecialReference(ref: string) {
  const match = /^r_([A-Za-z0-9]+)_([my])_(\d+)$/.exec(ref)
  if (!match) return { uid: '', yearly: false }
  return { uid: match[1], yearly: match[2] === 'y' }
}

function paymobErrorMessage(json: Record<string, unknown>) {
  const detail = json.detail ?? json.message ?? json.error
  if (typeof detail === 'string' && detail.trim()) return detail.slice(0, 180)
  try {
    const text = JSON.stringify(json)
    return text.length > 180 ? `${text.slice(0, 180)}…` : text
  } catch {
    return 'paymob_intention_failed'
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const saRaw = Deno.env.get('FIREBASE_SERVICE_ACCOUNT_JSON') ?? ''
    const webApiKey = env('FIREBASE_WEB_API_KEY')
    if (!saRaw.trim() || !webApiKey) {
      return fail('Missing FIREBASE_SERVICE_ACCOUNT_JSON or FIREBASE_WEB_API_KEY')
    }
    if (!paymobSecret() || !paymobPublicKey() || paymentMethodCandidates().length === 0) {
      return fail('paymob_not_configured')
    }

    const sa = parseJsonObject(saRaw, 'FIREBASE_SERVICE_ACCOUNT_JSON') as ServiceAccount
    const projectId = sa.project_id || env('FIREBASE_PROJECT_ID')
    if (!projectId) return fail('Missing Firebase project id')

    const idToken = firebaseIdToken(req)
    if (!idToken) return fail('Missing Authorization')
    const user = await verifyFirebaseIdToken(idToken, webApiKey)
    const payload = (await req.json().catch(() => ({}))) as Payload
    const action = (payload.action ?? 'create').trim().toLowerCase()
    console.log('paymob-premium', action)
    const accessToken = await getGoogleAccessToken(sa)

    if (action === 'restore') {
      const userDoc = await getFirestoreDoc(projectId, accessToken, 'users', user.uid)
      return jsonResponse(premiumPayload(userDoc?.fields))
    }

    if (action === 'cancel') {
      const userDoc = await getFirestoreDoc(projectId, accessToken, 'users', user.uid)
      const fields = userDoc?.fields
      if (!isActivePremium(fields)) {
        return jsonResponse({
          success: true,
          isPremium: false,
          cancelled: true,
          cancelAtPeriodEnd: false,
        })
      }
      const source = firestoreString(fields?.premiumSource).toLowerCase()
      if (source && source !== 'paymob') {
        return fail('cancel_use_store')
      }
      const now = new Date().toISOString()
      const expiresAt = firestoreString(fields?.premiumExpiresAt)
      await patchFirestoreFields(projectId, accessToken, 'users', user.uid, {
        isPremium: true,
        premiumCancelAtPeriodEnd: true,
        premiumCancelledAt: { timestampValue: now },
      })
      const orderId = firestoreString(fields?.premiumOrderId)
      if (orderId) {
        try {
          await patchFirestoreFields(projectId, accessToken, 'premium_orders', orderId, {
            status: 'paid',
            cancelAtPeriodEnd: true,
            cancelledAt: { timestampValue: now },
          })
        } catch (error) {
          console.error('premium_orders cancel patch failed', error)
        }
      }
      return jsonResponse({
        success: true,
        isPremium: true,
        cancelled: true,
        cancelAtPeriodEnd: true,
        expiresAt,
        source: 'paymob',
      })
    }

    if (action === 'confirm') {
      const specialReference = (payload.specialReference ?? '').trim()
      const intentionId = (payload.intentionId ?? '').trim()
      const clientSecret = (payload.clientSecret ?? '').trim()
      const transactionId = (payload.transactionId ?? '').trim()
      const parsed = parseSpecialReference(specialReference)

      const grant = async (productId: string, transactionRef = '') => {
        const meta = productMeta(productId)
        const expiresAt = expiryIso(meta.days)
        const ref = specialReference || transactionRef || intentionId
        await patchFirestoreFields(projectId, accessToken, 'users', user.uid, {
          isPremium: true,
          premiumProductId: meta.productId,
          premiumExpiresAt: { timestampValue: expiresAt },
          premiumSource: 'paymob',
          premiumOrderId: ref,
          premiumTransactionId: transactionRef,
          premiumCancelAtPeriodEnd: false,
        })
        if (ref) {
          try {
            await patchFirestoreFields(projectId, accessToken, 'premium_orders', ref, {
              uid: user.uid,
              productId: meta.productId,
              status: 'paid',
              transactionId: transactionRef,
              paidAt: { timestampValue: new Date().toISOString() },
            })
          } catch (error) {
            console.error('premium_orders patch failed', error)
          }
        }
        return jsonResponse({
          success: true,
          isPremium: true,
          productId: meta.productId,
          expiresAt,
          source: 'paymob',
        })
      }

      const lookups: string[] = []
      console.log('confirm', {
        uid: user.uid,
        specialReference,
        intentionId,
        hasClientSecret: Boolean(clientSecret),
        transactionId,
      })

      if (specialReference) {
        const order = await getFirestoreDoc(
          projectId,
          accessToken,
          'premium_orders',
          specialReference,
        )
        const fields = order?.fields
        if (fields && firestoreString(fields.uid) === user.uid) {
          if (firestoreString(fields.status) === 'paid') {
            const userDoc = await getFirestoreDoc(
              projectId,
              accessToken,
              'users',
              user.uid,
            )
            const already = premiumPayload(userDoc?.fields)
            if (already.isPremium) return jsonResponse(already)
            return await grant(
              firestoreString(fields.productId) || payload.productId || MONTHLY_ID,
              firestoreString(fields.transactionId),
            )
          }
        }
      }

      let intentionStatus = ''
      if (clientSecret) {
        const retrieved = await paymobFetch(
          `/v1/intention/element/${encodeURIComponent(paymobPublicKey())}/${encodeURIComponent(clientSecret)}/`,
        )
        lookups.push(summarizePaymob('intention_element', retrieved))
        intentionStatus = String(retrieved.json.status ?? retrieved.json.intention_status ?? '')
        const extras = (retrieved.json.extras ?? {}) as Record<string, unknown>
        for (const candidate of [
          retrieved.json.transaction_id,
          retrieved.json.intention_order_id,
          extras.transaction_id,
          extras.paymob_transaction_id,
        ]) {
          const id = String(candidate ?? '').trim()
          if (id && !transactionId) transactionId = id
        }
        if (retrieved.ok && intentionIsPaid(retrieved.json)) {
          return await grant(
            payload.productId ||
              (parsed.yearly ? YEARLY_ID : MONTHLY_ID),
            String(retrieved.json.intention_order_id ?? retrieved.json.id ?? transactionId),
          )
        }
      }

      let tx: Record<string, unknown> | null = null
      if (transactionId) {
        const inquired = await acceptFetch(
          `/api/acceptance/transactions/${encodeURIComponent(transactionId)}`,
        )
        lookups.push(`transaction: ${JSON.stringify({ ok: inquired.ok, http: inquired.http, success: inquired.json.success, id: inquired.json.id }).slice(0, 240)}`)
        if (inquired.ok) tx = inquired.json
      }
      if (!tx && specialReference) {
        const token = await acceptAuthToken()
        const inquired = await acceptFetch('/api/ecommerce/orders/transaction_inquiry', {
          method: 'POST',
          body: JSON.stringify({
            merchant_order_id: specialReference,
            ...(token ? { auth_token: token } : {}),
          }),
        })
        lookups.push(`merchant_order: ${JSON.stringify({ ok: inquired.ok, http: inquired.http, detail: inquired.json.detail, success: inquired.json.success }).slice(0, 240)}`)
        if (inquired.ok) tx = inquired.json
      }

      if (transactionSuccess(tx)) {
        const order = tx?.order as Record<string, unknown> | undefined
        const extras = (order?.extras ?? tx?.extras ?? {}) as Record<string, unknown>
        const productId = String(
          extras.product_id ?? extras.productId ?? payload.productId ??
            (parsed.yearly ? YEARLY_ID : MONTHLY_ID),
        )
        return await grant(productId, String(tx?.id ?? transactionId))
      }

      const userDoc = await getFirestoreDoc(projectId, accessToken, 'users', user.uid)
      const result = premiumPayload(userDoc?.fields)
      if (!result.isPremium) {
        console.error('confirm unpaid', lookups.join(' | '))
        return jsonResponse({
          ...result,
          success: true,
          pending: true,
          reason: intentionStatus
            ? `waiting_for_payment:${intentionStatus}`
            : 'waiting_for_payment',
        })
      }
      return jsonResponse(result)
    }

    const productId = (payload.productId ?? MONTHLY_ID).trim()
    const meta = productMeta(productId)
    const phone = isValidEgPhone(normalizePhone(payload.phone ?? ''))
      ? normalizePhone(payload.phone ?? '')
      : '+201000000000'

    const names = splitName(payload.firstName || user.name || 'Rawi User')
    const lastName = (payload.lastName || names.last).trim()
    const email = (payload.email || user.email || 'premium@rawi.app').trim()
    const specialReference = `r_${user.uid}_${meta.productId === YEARLY_ID ? 'y' : 'm'}_${Date.now()}`
    const supabaseUrl = env('SUPABASE_URL') || env('SUPABASE_PROJECT_URL')
    const notificationUrl = `${supabaseUrl}/functions/v1/paymob-webhook`
    const redirectionUrl = `${supabaseUrl}/functions/v1/paymob-return`

    const intentionBody = (methods: Array<number | string>) => ({
      amount: meta.amountCents,
      currency: env('PAYMOB_CURRENCY') || 'EGP',
      payment_methods: methods,
      items: [
        {
          name: meta.title,
          amount: meta.amountCents,
          description: meta.title,
          quantity: 1,
        },
      ],
      billing_data: {
        apartment: 'NA',
        floor: 'NA',
        street: 'NA',
        building: 'NA',
        shipping_method: 'NA',
        postal_code: 'NA',
        city: 'Cairo',
        country: 'EGY',
        state: 'Cairo',
        first_name: names.first.slice(0, 50),
        last_name: lastName.slice(0, 50),
        email,
        phone_number: phone,
      },
      customer: {
        first_name: names.first.slice(0, 50),
        last_name: lastName.slice(0, 50),
        email,
      },
      extras: {
        uid: user.uid,
        product_id: meta.productId,
      },
      special_reference: specialReference,
      expiration: 3600,
      notification_url: notificationUrl,
      redirection_url: redirectionUrl,
    })

    let intention = { ok: false, status: 0, json: {} as Record<string, unknown> }
    for (const methods of paymentMethodCandidates()) {
      intention = await paymobFetch('/v1/intention/', {
        method: 'POST',
        body: JSON.stringify(intentionBody(methods)),
      })
      if (intention.ok && String(intention.json.client_secret ?? '')) break
      console.error('Paymob intention failed', methods, intention.status, intention.json)
    }

    if (!intention.ok) {
      const message = paymobErrorMessage(intention.json) || 'paymob_intention_failed'
      console.error('Paymob intention failed', intention.status, intention.json)
      return fail(message)
    }

    const clientSecret = String(intention.json.client_secret ?? '')
    const intentionId = String(intention.json.id ?? intention.json.intention_order_id ?? '')
    if (!clientSecret) return fail('paymob_intention_failed')

    try {
      await patchFirestoreFields(projectId, accessToken, 'premium_orders', specialReference, {
        uid: user.uid,
        productId: meta.productId,
        amountCents: meta.amountCents,
        status: 'pending',
        intentionId,
        createdAt: { timestampValue: new Date().toISOString() },
      })
    } catch (error) {
      console.error('premium_orders create failed', error)
    }

    return jsonResponse({
      success: true,
      clientSecret,
      publicKey: paymobPublicKey(),
      specialReference,
      intentionId,
      amountCents: meta.amountCents,
      productId: meta.productId,
    })
  } catch (error) {
    console.error(error)
    const message = error instanceof Error ? error.message : 'paymob_failed'
    return fail(message)
  }
})
