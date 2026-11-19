import 'jsr:@supabase/functions-js/edge-runtime.d.ts'
import { create, getNumericDate } from 'https://deno.land/x/djwt@v3.0.2/mod.ts'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
}

const MAX_WEEKLY_EPISODE_BROADCASTS = 3
const MAX_DAILY_LISTENER_SUGGESTS = 1

type ServiceAccount = {
  project_id: string
  client_email: string
  private_key: string
  token_uri?: string
}

type BroadcastPayload = {
  broadcastId: string
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

function utcWeekKey(date = new Date()) {
  const day = new Date(
    Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()),
  )
  const dow = day.getUTCDay()
  const offset = dow === 0 ? 6 : dow - 1
  day.setUTCDate(day.getUTCDate() - offset)
  const jan1 = new Date(Date.UTC(day.getUTCFullYear(), 0, 1))
  const week =
    Math.floor((day.getTime() - jan1.getTime()) / (7 * 24 * 60 * 60 * 1000)) + 1
  return `${day.getUTCFullYear()}-W${String(week).padStart(2, '0')}`
}

function utcDayKey(date = new Date()) {
  const y = date.getUTCFullYear()
  const m = String(date.getUTCMonth() + 1).padStart(2, '0')
  const d = String(date.getUTCDate()).padStart(2, '0')
  return `${y}-${m}-${d}`
}

function firestoreString(value: unknown): string {
  if (value == null) return ''
  if (typeof value === 'string') return value
  if (typeof value === 'object' && value !== null && 'stringValue' in value) {
    return String((value as { stringValue?: string }).stringValue ?? '')
  }
  return String(value)
}

function firestoreMap(fields?: Record<string, unknown>) {
  const out: Record<string, string> = {}
  if (!fields) return out
  for (const [k, v] of Object.entries(fields)) {
    if (v && typeof v === 'object' && 'stringValue' in (v as object)) {
      out[k] = String((v as { stringValue: string }).stringValue)
    } else if (v && typeof v === 'object' && 'integerValue' in (v as object)) {
      out[k] = String((v as { integerValue: string }).integerValue)
    } else {
      out[k] = firestoreString(v)
    }
  }
  return out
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
  // djwt getNumericDate(n) = now + n seconds (relative), not absolute unix time
  const jwt = await create(
    { alg: 'RS256', typ: 'JWT' },
    {
      iss: sa.client_email,
      sub: sa.client_email,
      aud: sa.token_uri ?? 'https://oauth2.googleapis.com/token',
      iat: getNumericDate(0),
      exp: getNumericDate(3600),
      scope: [
        'https://www.googleapis.com/auth/firebase.messaging',
        'https://www.googleapis.com/auth/datastore',
      ].join(' '),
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

async function verifyFirebaseIdToken(
  idToken: string,
  webApiKey: string,
): Promise<{ uid: string }> {
  const res = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${webApiKey}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken }),
    },
  )
  const data = await res.json()
  const localId = data?.users?.[0]?.localId
  if (!res.ok || !localId) {
    throw new Error('Invalid Firebase ID token')
  }
  return { uid: String(localId) }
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
  return data as { name: string; fields?: Record<string, unknown> }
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
    if (typeof v === 'string') bodyFields[k] = { stringValue: v }
    else if (typeof v === 'number') bodyFields[k] = { integerValue: String(v) }
    else if (v && typeof v === 'object' && 'timestampValue' in (v as object)) {
      bodyFields[k] = v
    } else bodyFields[k] = { stringValue: String(v) }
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

function stringifyData(data: Record<string, string>) {
  const out: Record<string, string> = {}
  for (const [k, v] of Object.entries(data)) {
    out[k] = v == null ? '' : String(v)
  }
  return out
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const saRaw = Deno.env.get('FIREBASE_SERVICE_ACCOUNT_JSON')
    const webApiKey = Deno.env.get('FIREBASE_WEB_API_KEY')
    if (!saRaw || !webApiKey) {
      return jsonResponse(
        { error: 'Missing FIREBASE_SERVICE_ACCOUNT_JSON or FIREBASE_WEB_API_KEY' },
        500,
      )
    }

    const sa = JSON.parse(saRaw) as ServiceAccount
    const projectId = sa.project_id || Deno.env.get('FIREBASE_PROJECT_ID') || ''
    if (!projectId) {
      return jsonResponse({ error: 'Missing Firebase project id' }, 500)
    }

    const authHeader = req.headers.get('Authorization') || ''
    const idToken = authHeader.replace(/^Bearer\s+/i, '').trim()
    if (!idToken) return jsonResponse({ error: 'Missing Authorization' }, 401)

    const user = await verifyFirebaseIdToken(idToken, webApiKey)
    const payload = (await req.json()) as BroadcastPayload
    const broadcastId = payload.broadcastId?.trim()
    if (!broadcastId) {
      return jsonResponse({ error: 'broadcastId required' }, 400)
    }

    const accessToken = await getGoogleAccessToken(sa)
    const doc = await getFirestoreDoc(
      projectId,
      accessToken,
      'notification_broadcasts',
      broadcastId,
    )
    if (!doc?.fields) {
      return jsonResponse({ error: 'Broadcast not found' }, 404)
    }

    const fields = doc.fields
    const status = firestoreString(fields.status)
    const kind = firestoreString(fields.kind)
    const publisherUserId = firestoreString(fields.publisherUserId)
    const topic = firestoreString(fields.topic)
    const title = firestoreString(fields.title) || 'Notification'
    const body = firestoreString(fields.body)
    const isListenerSuggest = kind === 'listener_suggestion'
    const skipEpisodeQuota =
      kind === 'listener_suggestion' ||
      kind === 'listener_cheer' ||
      kind === 'listening_club' ||
      kind === 'club_invite' ||
      kind === 'club_discussion' ||
      kind === 'channel_follow' ||
      kind === 'new_channel' ||
      kind === 'new_episode'

    if (publisherUserId !== user.uid) {
      return jsonResponse({ error: 'Forbidden' }, 403)
    }
    if (status !== 'pending') {
      return jsonResponse({ ok: true, status, skipped: true })
    }
    if (!topic) {
      await patchFirestoreFields(projectId, accessToken, 'notification_broadcasts', broadcastId, {
        status: 'failed',
        error: 'missing topic',
        failedAt: { timestampValue: new Date().toISOString() },
      })
      return jsonResponse({ error: 'missing topic' }, 400)
    }

    if (isListenerSuggest) {
      const userDoc = await getFirestoreDoc(
        projectId,
        accessToken,
        'users',
        publisherUserId,
      )
      const quotaFields = (userDoc?.fields?.listenerSuggestQuota as {
        mapValue?: { fields?: Record<string, unknown> }
      })?.mapValue?.fields
      if (quotaFields) {
        const dayKey = firestoreString(quotaFields.dayKey)
        const countRaw = quotaFields.count as { integerValue?: string } | undefined
        const count = Number(
          countRaw?.integerValue ?? firestoreString(quotaFields.count) ?? 0,
        ) || 0
        if (dayKey === utcDayKey() && count > MAX_DAILY_LISTENER_SUGGESTS) {
          await patchFirestoreFields(projectId, accessToken, 'notification_broadcasts', broadcastId, {
            status: 'rejected_quota',
            error: `daily listener suggest limit ${MAX_DAILY_LISTENER_SUGGESTS}`,
            failedAt: { timestampValue: new Date().toISOString() },
          })
          return jsonResponse({ error: 'daily_quota_exceeded' }, 429)
        }
      }
    } else if (!skipEpisodeQuota) {
    // Soft weekly quota check from podcasts/{uid}.episodeBroadcastQuota
    const podcastDoc = await getFirestoreDoc(
      projectId,
      accessToken,
      'podcasts',
      publisherUserId,
    )
    const quotaFields = (podcastDoc?.fields?.episodeBroadcastQuota as {
      mapValue?: { fields?: Record<string, unknown> }
    })?.mapValue?.fields
    if (quotaFields) {
      const weekKey = firestoreString(quotaFields.weekKey)
      const countRaw = quotaFields.count as { integerValue?: string } | undefined
      const count = Number(
        countRaw?.integerValue ?? firestoreString(quotaFields.count) ?? 0,
      ) || 0
      if (weekKey === utcWeekKey() && count > MAX_WEEKLY_EPISODE_BROADCASTS) {
        await patchFirestoreFields(projectId, accessToken, 'notification_broadcasts', broadcastId, {
          status: 'rejected_quota',
          error: `weekly limit ${MAX_WEEKLY_EPISODE_BROADCASTS}`,
          failedAt: { timestampValue: new Date().toISOString() },
        })
        return jsonResponse({ error: 'weekly_quota_exceeded' }, 429)
      }
    }
    }

    const dataField = fields.data as {
      mapValue?: { fields?: Record<string, unknown> }
    } | undefined
    const dataMap = firestoreMap(dataField?.mapValue?.fields)
    dataMap.title = title
    dataMap.body = body
    if (isListenerSuggest) {
      dataMap.type = dataMap.type || 'listener_suggestion'
      dataMap.kind = 'listener_suggestion'
    }

    const fcmRes = await fetch(
      `https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`,
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            topic,
            notification: { title, body },
            data: stringifyData(dataMap),
            android: {
              priority: 'HIGH',
              notification: {
                channelId: 'high_importance_channel',
                defaultSound: true,
              },
            },
            apns: {
              headers: { 'apns-priority': '10' },
              payload: {
                aps: {
                  sound: 'default',
                  'content-available': 1,
                },
              },
            },
          },
        }),
      },
    )
    const fcmJson = await fcmRes.json()
    if (!fcmRes.ok) {
      await patchFirestoreFields(projectId, accessToken, 'notification_broadcasts', broadcastId, {
        status: 'failed',
        error: JSON.stringify(fcmJson),
        failedAt: { timestampValue: new Date().toISOString() },
      })
      return jsonResponse({ error: 'fcm_failed', details: fcmJson }, 502)
    }

    await patchFirestoreFields(projectId, accessToken, 'notification_broadcasts', broadcastId, {
      status: 'sent',
      sentAt: { timestampValue: new Date().toISOString() },
    })

    return jsonResponse({ ok: true, status: 'sent', fcm: fcmJson })
  } catch (error) {
    return jsonResponse(
      { error: error instanceof Error ? error.message : String(error) },
      500,
    )
  }
})
