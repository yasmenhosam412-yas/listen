import 'jsr:@supabase/functions-js/edge-runtime.d.ts'
import { create, getNumericDate } from 'https://deno.land/x/djwt@v3.0.2/mod.ts'
import { crypto as stdCrypto } from 'https://deno.land/std@0.224.0/crypto/mod.ts'
import { encodeHex } from 'https://deno.land/std@0.224.0/encoding/hex.ts'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type, x-cron-secret',
}

const MAX_FEEDS = 40
const MAX_ITEMS_PER_FEED = 8
const MAX_NOTIFIES_PER_FEED = 5

type ServiceAccount = {
  project_id: string
  client_email: string
  private_key: string
  token_uri?: string
}

type RssItem = {
  uuid: string
  title: string
  mediaUrl: string
  publishedAtMs: number | null
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

function firestoreString(value: unknown): string {
  if (value == null) return ''
  if (typeof value === 'string') return value
  if (typeof value === 'object' && value !== null && 'stringValue' in value) {
    return String((value as { stringValue?: string }).stringValue ?? '')
  }
  if (typeof value === 'object' && value !== null && 'integerValue' in value) {
    return String((value as { integerValue?: string }).integerValue ?? '')
  }
  return String(value)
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

async function listRssFeeds(projectId: string, accessToken: string) {
  const url =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/rss_feeds?pageSize=${MAX_FEEDS}`
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  })
  const data = await res.json()
  if (!res.ok) throw new Error(`list rss_feeds failed: ${JSON.stringify(data)}`)
  return (data.documents ?? []) as Array<{
    name: string
    fields?: Record<string, unknown>
  }>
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
    else if (typeof v === 'number') bodyFields[k] = { integerValue: String(Math.trunc(v)) }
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

async function createBroadcastIfAbsent(
  projectId: string,
  accessToken: string,
  docId: string,
  fields: Record<string, unknown>,
): Promise<'created' | 'exists'> {
  const url =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/notification_broadcasts?documentId=${encodeURIComponent(docId)}`
  const bodyFields: Record<string, unknown> = {}
  for (const [k, v] of Object.entries(fields)) {
    if (typeof v === 'string') bodyFields[k] = { stringValue: v }
    else if (typeof v === 'number') bodyFields[k] = { integerValue: String(Math.trunc(v)) }
    else if (v && typeof v === 'object') bodyFields[k] = v
    else bodyFields[k] = { stringValue: String(v) }
  }
  const res = await fetch(url, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ fields: bodyFields }),
  })
  if (res.status === 409) return 'exists'
  const data = await res.json()
  if (!res.ok) throw new Error(`create broadcast failed: ${JSON.stringify(data)}`)
  return 'created'
}

async function sendFcmTopic(
  projectId: string,
  accessToken: string,
  topic: string,
  title: string,
  body: string,
  data: Record<string, string>,
) {
  const res = await fetch(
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
          data,
          android: { priority: 'HIGH' },
          apns: {
            headers: { 'apns-priority': '10' },
            payload: { aps: { sound: 'default' } },
          },
        },
      }),
    },
  )
  const dataJson = await res.json()
  if (!res.ok) throw new Error(`FCM send failed: ${JSON.stringify(dataJson)}`)
  return dataJson
}

function decodeXmlEntities(s: string) {
  return s
    .replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, '$1')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .trim()
}

function tagText(block: string, tag: string) {
  const m = new RegExp(
    `<${tag}\\b[^>]*>([\\s\\S]*?)</${tag}>`,
    'i',
  ).exec(block)
  return m ? decodeXmlEntities(m[1]) : ''
}

function enclosureUrl(block: string) {
  const m = /<enclosure\b([^>]*)\/?>/i.exec(block)
  if (!m) return ''
  const url = /url\s*=\s*["']([^"']+)["']/i.exec(m[1] ?? '')
  return url?.[1]?.trim() ?? ''
}

function parsePubDateMs(raw: string): number | null {
  if (!raw.trim()) return null
  const t = Date.parse(raw)
  return Number.isFinite(t) ? t : null
}

async function md5Hex(text: string) {
  const buf = await stdCrypto.subtle.digest(
    'MD5',
    new TextEncoder().encode(text),
  )
  return encodeHex(new Uint8Array(buf))
}

async function parseRss(feedUrl: string): Promise<RssItem[]> {
  const res = await fetch(feedUrl, {
    headers: { 'User-Agent': 'RawiRssPoller/1.0' },
  })
  if (!res.ok) throw new Error(`feed HTTP ${res.status}`)
  const xml = await res.text()
  const items: RssItem[] = []
  const re = /<item\b[^>]*>([\s\S]*?)<\/item>/gi
  let match: RegExpExecArray | null
  while ((match = re.exec(xml)) && items.length < MAX_ITEMS_PER_FEED) {
    const block = match[1] ?? ''
    const mediaUrl = enclosureUrl(block) || tagText(block, 'link')
    if (!mediaUrl) continue
    const title = tagText(block, 'title') || 'Untitled'
    const publishedAtMs = parsePubDateMs(tagText(block, 'pubDate'))
    const uuid = await md5Hex(mediaUrl.trim())
    items.push({ uuid, title, mediaUrl: mediaUrl.trim(), publishedAtMs })
  }
  return items
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const cronSecret = Deno.env.get('RSS_POLL_CRON_SECRET') ?? ''
    const provided =
      req.headers.get('x-cron-secret') ||
      req.headers.get('Authorization')?.replace(/^Bearer\s+/i, '') ||
      ''
    if (!cronSecret || provided !== cronSecret) {
      return jsonResponse({ error: 'Unauthorized' }, 401)
    }

    const saRaw = Deno.env.get('FIREBASE_SERVICE_ACCOUNT_JSON')
    if (!saRaw) {
      return jsonResponse({ error: 'Missing FIREBASE_SERVICE_ACCOUNT_JSON' }, 500)
    }
    const sa = JSON.parse(saRaw) as ServiceAccount
    const projectId = sa.project_id || Deno.env.get('FIREBASE_PROJECT_ID') || ''
    if (!projectId) return jsonResponse({ error: 'Missing project id' }, 500)

    const accessToken = await getGoogleAccessToken(sa)
    const docs = await listRssFeeds(projectId, accessToken)

    let notified = 0
    let bootstrapped = 0
    let scanned = 0

    for (const doc of docs) {
      const fields = doc.fields ?? {}
      const publisherUserId = firestoreString(fields.publisherUserId)
      const feedUrl = firestoreString(fields.feedUrl)
      if (!publisherUserId || !feedUrl) continue
      scanned++

      let items: RssItem[] = []
      try {
        items = await parseRss(feedUrl)
      } catch (e) {
        console.error(`RSS fetch failed for ${publisherUserId}:`, e)
        continue
      }
      if (items.length === 0) continue

      const lastUuid = firestoreString(fields.latestUuid)
      const watermarkMs = Number(firestoreString(fields.watermarkMs) || '0') || 0

      if (!lastUuid && watermarkMs <= 0) {
        const newest = items[0]
        await patchFirestoreFields(projectId, accessToken, 'rss_feeds', publisherUserId, {
          latestUuid: newest.uuid,
          watermarkMs: newest.publishedAtMs ?? Date.now(),
          feedUrl,
          publisherUserId,
          updatedAt: { timestampValue: new Date().toISOString() },
        })
        await patchFirestoreFields(projectId, accessToken, 'podcasts', publisherUserId, {
          rssFeedUrl: feedUrl,
          rssNotifyLatestUuid: newest.uuid,
          rssNotifyWatermarkMs: newest.publishedAtMs ?? Date.now(),
        })
        bootstrapped++
        continue
      }

      const toNotify: RssItem[] = []
      for (const item of items) {
        if (lastUuid && item.uuid === lastUuid) break
        if (
          watermarkMs > 0 &&
          item.publishedAtMs != null &&
          item.publishedAtMs <= watermarkMs
        ) {
          break
        }
        toNotify.push(item)
        if (toNotify.length >= MAX_NOTIFIES_PER_FEED) break
      }

      const podcastDocUrl =
        `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/podcasts/${encodeURIComponent(publisherUserId)}`
      const podcastRes = await fetch(podcastDocUrl, {
        headers: { Authorization: `Bearer ${accessToken}` },
      })
      const podcastJson = await podcastRes.json()
      const podcastName = firestoreString(podcastJson?.fields?.podcastName) || 'بودكاست'

      for (const item of toNotify) {
        const title = `New episode from ${podcastName} · حلقة جديدة من ${podcastName}`
        const body = item.title
        const broadcastId = `${publisherUserId}_${item.uuid}_publish`
        const dataMap = {
          podcastId: publisherUserId,
          episodeId: item.uuid,
          channelId: publisherUserId,
          type: 'new_episode',
          kind: 'new_episode',
          title,
          body,
        }
        const created = await createBroadcastIfAbsent(
          projectId,
          accessToken,
          broadcastId,
          {
            topic: `talker_${publisherUserId}`,
            title,
            body,
            kind: 'new_episode',
            publisherUserId,
            episodeUuid: item.uuid,
            status: 'pending',
            createdAt: { timestampValue: new Date().toISOString() },
            data: {
              mapValue: {
                fields: Object.fromEntries(
                  Object.entries(dataMap).map(([k, v]) => [
                    k,
                    { stringValue: v },
                  ]),
                ),
              },
            },
          },
        )
        if (created === 'created') {
          try {
            await sendFcmTopic(
              projectId,
              accessToken,
              `talker_${publisherUserId}`,
              title,
              body,
              dataMap,
            )
            await patchFirestoreFields(
              projectId,
              accessToken,
              'notification_broadcasts',
              broadcastId,
              {
                status: 'sent',
                sentAt: { timestampValue: new Date().toISOString() },
              },
            )
            notified++
          } catch (e) {
            console.error(`FCM failed for ${broadcastId}:`, e)
            await patchFirestoreFields(
              projectId,
              accessToken,
              'notification_broadcasts',
              broadcastId,
              {
                status: 'failed',
                error: String(e),
                failedAt: { timestampValue: new Date().toISOString() },
              },
            )
          }
        }
      }

      const newest = items[0]
      const newestMs = newest.publishedAtMs ?? (watermarkMs || Date.now())
      await patchFirestoreFields(projectId, accessToken, 'rss_feeds', publisherUserId, {
        latestUuid: newest.uuid,
        watermarkMs: newestMs,
        feedUrl,
        publisherUserId,
        updatedAt: { timestampValue: new Date().toISOString() },
      })
      await patchFirestoreFields(projectId, accessToken, 'podcasts', publisherUserId, {
        rssFeedUrl: feedUrl,
        rssNotifyLatestUuid: newest.uuid,
        rssNotifyWatermarkMs: newestMs,
      })
    }

    return jsonResponse({
      ok: true,
      scanned,
      bootstrapped,
      notified,
    })
  } catch (e) {
    console.error(e)
    return jsonResponse({ error: String(e) }, 500)
  }
})
