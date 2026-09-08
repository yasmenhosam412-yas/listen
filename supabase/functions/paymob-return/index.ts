import 'jsr:@supabase/functions-js/edge-runtime.d.ts'
import { create, getNumericDate } from 'https://deno.land/x/djwt@v3.0.2/mod.ts'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
}

type ServiceAccount = {
  project_id: string
  client_email: string
  private_key: string
  token_uri?: string
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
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

  let lastErr = 'parse failed'
  for (const candidate of candidates) {
    try {
      let value: unknown = JSON.parse(candidate)
      if (typeof value === 'string') value = JSON.parse(value)
      if (!value || typeof value !== 'object' || Array.isArray(value)) continue
      const obj = value as Record<string, unknown>
      if (typeof obj.private_key === 'string') {
        obj.private_key = obj.private_key.replace(/\\n/g, '\n')
      }
      if (!obj.client_email || !obj.private_key) continue
      return obj
    } catch (error) {
      lastErr = error instanceof Error ? error.message : 'parse failed'
    }
  }
  throw new Error(`${label} is invalid JSON (${lastErr})`)
}

function escapeHtml(value: string) {
  return value.replace(/[&<>"']/g, (ch) =>
    ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[ch] ?? ch,
  )
}

function htmlReturn(kind: 'success' | 'failure' | 'back', params?: URLSearchParams) {
  const title =
    kind === 'success'
      ? 'تم الدفع'
      : kind === 'failure'
        ? 'لم يكتمل الدفع'
        : 'ارجع إلى راوي'
  const body =
    kind === 'success'
      ? 'تم الدفع بنجاح. يمكنك إغلاق الصفحة والعودة إلى راوي.'
      : kind === 'failure'
        ? 'لم يكتمل الدفع. أغلق الصفحة وحاول مرة أخرى.'
        : 'يمكنك إغلاق هذه الصفحة والعودة إلى تطبيق راوي.'
  const keys = [
    'success',
    'pending',
    'error_occured',
    'txn_response_code',
    'acq_response_code',
    'data.message',
    'message',
    'id',
    'merchant_order_id',
  ]
  const debug = (params
    ? keys.map((key) => `${key}=${params.get(key) ?? params.get(key.replace('.', '_')) ?? ''}`)
    : []
  ).join('\n')
  console.log('paymob-return', kind, debug.replaceAll('\n', ' '))
  return new Response(
    `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>PAYMOB:${kind}</title></head><body style="font-family:sans-serif;padding:24px;text-align:center"><h1>${title}</h1><p>${body}</p><pre style="text-align:left;white-space:pre-wrap;font-size:12px">${escapeHtml(debug)}</pre><script>if(window.flutter_inappwebview){window.flutter_inappwebview.callHandler('PaymobBridge',{href:location.href,title:document.title,body:document.body.innerText,iframes:[]});}</script></body></html>`,
    { headers: { 'Content-Type': 'text/html; charset=utf-8' } },
  )
}

function isTruthy(value: string | null) {
  const v = (value ?? '').trim().toLowerCase()
  return v === 'true' || v === '1' || v === 'yes' || v === 't'
}

function isFalsy(value: string | null) {
  const v = (value ?? '').trim().toLowerCase()
  return v === 'false' || v === '0' || v === 'no' || v === 'f'
}

function isFormPost(req: Request) {
  if (req.method !== 'POST') return false
  const ct = (req.headers.get('content-type') ?? '').toLowerCase()
  return (
    ct.includes('application/x-www-form-urlencoded') ||
    ct.includes('multipart/form-data')
  )
}

async function hmacSha512Hex(secret: string, message: string) {
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-512' },
    false,
    ['sign'],
  )
  const sig = await crypto.subtle.sign(
    'HMAC',
    key,
    new TextEncoder().encode(message),
  )
  return [...new Uint8Array(sig)]
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('')
}

function hmacMessage(obj: Record<string, unknown>) {
  const order = (obj.order ?? {}) as Record<string, unknown>
  const source = (obj.source_data ?? {}) as Record<string, unknown>
  return [
    obj.amount_cents,
    obj.created_at,
    obj.currency,
    obj.error_occured,
    obj.has_parent_transaction,
    obj.id,
    obj.integration_id,
    obj.is_3d_secure,
    obj.is_auth,
    obj.is_capture,
    obj.is_refunded,
    obj.is_standalone_payment,
    obj.is_voided,
    order.id,
    obj.owner,
    obj.pending,
    source.pan,
    source.sub_type,
    source.type,
    obj.success,
  ].map((v) => String(v ?? '')).join('')
}

function timingSafeEqual(a: string, b: string) {
  if (a.length !== b.length) return false
  let mismatch = 0
  for (let i = 0; i < a.length; i++) {
    mismatch |= a.charCodeAt(i) ^ b.charCodeAt(i)
  }
  return mismatch === 0
}

type ServiceFields = Record<string, unknown>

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
  return String(value)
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
  return data as { fields?: ServiceFields }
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

function productMeta(productId: string) {
  const yearly = productId.includes('yearly')
  return {
    productId: yearly ? 'rawi_premium_yearly' : 'rawi_premium_monthly',
    days: yearly ? 366 : 31,
  }
}

function parseSpecialReference(ref: string) {
  const match = /^r_([A-Za-z0-9]+)_([my])_(\d+)$/.exec(ref)
  if (!match) return { uid: '', yearly: false }
  return { uid: match[1], yearly: match[2] === 'y' }
}

function hmacMessageFromQuery(params: URLSearchParams) {
  return [
    params.get('amount_cents'),
    params.get('created_at'),
    params.get('currency'),
    params.get('error_occured'),
    params.get('has_parent_transaction'),
    params.get('id'),
    params.get('integration_id'),
    params.get('is_3d_secure'),
    params.get('is_auth'),
    params.get('is_capture'),
    params.get('is_refunded'),
    params.get('is_standalone_payment'),
    params.get('is_voided'),
    params.get('order') ?? params.get('order_id'),
    params.get('owner'),
    params.get('pending'),
    params.get('source_data.pan') ?? params.get('source_data_pan'),
    params.get('source_data.sub_type') ?? params.get('source_data_sub_type'),
    params.get('source_data.type') ?? params.get('source_data_type'),
    params.get('success'),
  ].map((v) => String(v ?? '')).join('')
}

async function grantPremium(args: {
  saRaw: string
  uid: string
  productId: string
  specialReference: string
  transactionId: string
}) {
  const sa = parseJsonObject(args.saRaw, 'FIREBASE_SERVICE_ACCOUNT_JSON') as ServiceAccount
  const projectId = sa.project_id || env('FIREBASE_PROJECT_ID')
  const accessToken = await getGoogleAccessToken(sa)
  const meta = productMeta(args.productId || 'rawi_premium_monthly')
  const expiresAt = new Date(Date.now() + meta.days * 86400000).toISOString()
  await patchFirestoreFields(projectId, accessToken, 'users', args.uid, {
    isPremium: true,
    premiumProductId: meta.productId,
    premiumExpiresAt: { timestampValue: expiresAt },
    premiumSource: 'paymob',
    premiumOrderId: args.specialReference,
    premiumTransactionId: args.transactionId,
    premiumCancelAtPeriodEnd: false,
  })
  if (args.specialReference) {
    await patchFirestoreFields(
      projectId,
      accessToken,
      'premium_orders',
      args.specialReference,
      {
        uid: args.uid,
        productId: meta.productId,
        status: 'paid',
        transactionId: args.transactionId,
        paidAt: { timestampValue: new Date().toISOString() },
      },
    )
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  const url = new URL(req.url)
  const hmacSecret = env('PAYMOB_HMAC_SECRET')
  const saRaw = env('FIREBASE_SERVICE_ACCOUNT_JSON')

  if (req.method === 'GET' || isFormPost(req)) {
    const params = new URLSearchParams(url.searchParams)
    try {
      if (isFormPost(req)) {
        const ct = (req.headers.get('content-type') ?? '').toLowerCase()
        if (ct.includes('multipart/form-data')) {
          const form = await req.formData()
          for (const [key, value] of form.entries()) {
            params.set(key, String(value))
          }
        } else {
          const text = await req.text()
          const form = new URLSearchParams(text)
          for (const [key, value] of form) params.set(key, value)
        }
      }
      const successRaw =
        params.get('success') ??
        params.get('data.success') ??
        params.get('obj.success')
      const paid = isTruthy(successRaw)
      if (hmacSecret && saRaw && paid) {
        const provided = String(params.get('hmac') ?? '').toLowerCase()
        const expected = (
          await hmacSha512Hex(hmacSecret, hmacMessageFromQuery(params))
        ).toLowerCase()
        const specialReference = String(
          params.get('merchant_order_id') ??
            params.get('merchantOrderId') ??
            '',
        )
        const parsed = parseSpecialReference(specialReference)
        if (provided && timingSafeEqual(provided, expected) && parsed.uid) {
          await grantPremium({
            saRaw,
            uid: parsed.uid,
            productId: parsed.yearly
              ? 'rawi_premium_yearly'
              : 'rawi_premium_monthly',
            specialReference,
            transactionId: String(params.get('id') ?? ''),
          })
        }
      }
      if (paid) return htmlReturn('success', params)
      if (isFalsy(successRaw)) return htmlReturn('failure', params)
      return htmlReturn('back', params)
    } catch (error) {
      console.error('Paymob return failed', error)
      return htmlReturn('back', params)
    }
  }

  try {
    if (!hmacSecret || !saRaw) {
      return jsonResponse({ error: 'webhook_not_configured' }, 500)
    }

    const body = await req.json().catch(() => ({})) as Record<string, unknown>
    const obj = (body.obj ?? body) as Record<string, unknown>
    const provided = String(
      url.searchParams.get('hmac') ?? body.hmac ?? '',
    ).toLowerCase()
    const expected = (await hmacSha512Hex(hmacSecret, hmacMessage(obj))).toLowerCase()
    if (!provided || !timingSafeEqual(provided, expected)) {
      console.error('invalid_hmac', {
        hasProvided: Boolean(provided),
        providedLen: provided.length,
        expectedLen: expected.length,
        success: obj.success,
        pending: obj.pending,
        id: obj.id,
        merchant: (obj.order as Record<string, unknown> | undefined)?.merchant_order_id,
      })
      return jsonResponse({ error: 'invalid_hmac' }, 401)
    }

    const success = obj.success === true || String(obj.success).toLowerCase() === 'true'
    const pending = obj.pending === true || String(obj.pending).toLowerCase() === 'true'
    if (!success || pending) {
      return jsonResponse({ ok: true, ignored: true })
    }

    const order = (obj.order ?? {}) as Record<string, unknown>
    const extras = (order.extras ?? obj.extras ?? {}) as Record<string, unknown>
    const specialReference = String(
      order.merchant_order_id ?? extras.special_reference ?? '',
    )
    const parsed = parseSpecialReference(specialReference)
    const sa = parseJsonObject(saRaw, 'FIREBASE_SERVICE_ACCOUNT_JSON') as ServiceAccount
    const projectId = sa.project_id || env('FIREBASE_PROJECT_ID')
    const accessToken = await getGoogleAccessToken(sa)

    let uid = String(extras.uid ?? extras.user_id ?? parsed.uid)
    let productId = String(
      extras.product_id ?? extras.productId ??
        (parsed.yearly ? 'rawi_premium_yearly' : 'rawi_premium_monthly'),
    )
    if (specialReference) {
      const stored = await getFirestoreDoc(
        projectId,
        accessToken,
        'premium_orders',
        specialReference,
      )
      uid = uid || firestoreString(stored?.fields?.uid)
      productId = firestoreString(stored?.fields?.productId) || productId
    }
    if (!uid) {
      console.error('Paymob webhook missing uid', specialReference)
      return jsonResponse({ error: 'unknown_order' }, 400)
    }

    await grantPremium({
      saRaw,
      uid,
      productId,
      specialReference,
      transactionId: String(obj.id ?? ''),
    })
    return jsonResponse({ ok: true })
  } catch (error) {
    console.error(error)
    return jsonResponse(
      { error: error instanceof Error ? error.message : 'webhook_failed' },
      500,
    )
  }
})
