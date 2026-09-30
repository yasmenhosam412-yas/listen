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

type InteractionPayload = {
  kind?: string
  recipientId?: string
  publisherId?: string
  episodeId?: string
  articleId?: string
  commentId?: string
  challengeId?: string
  cheerId?: string
  cheerKind?: string
  title?: string
  body?: string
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
  if (typeof value === 'object' && value !== null && 'booleanValue' in value) {
    return (value as { booleanValue?: boolean }).booleanValue ? 'true' : 'false'
  }
  return String(value)
}

function firestoreArrayContains(
  fields: Record<string, unknown> | undefined,
  fieldName: string,
  uid: string,
): boolean {
  const field = fields?.[fieldName] as
    | { arrayValue?: { values?: Array<unknown> } }
    | undefined
  const values = field?.arrayValue?.values ?? []
  return values.some((value) => firestoreString(value) === uid)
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

async function getFirestorePath(
  projectId: string,
  accessToken: string,
  documentPath: string,
) {
  const url =
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/${documentPath}`
  const res = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  })
  if (res.status === 404) return null
  const data = await res.json()
  if (!res.ok) throw new Error(`Firestore get failed: ${JSON.stringify(data)}`)
  return data as { fields?: Record<string, unknown> }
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
    const payload = (await req.json()) as InteractionPayload
    const kind = (payload.kind ?? '').trim().toLowerCase()
    const recipientId = (payload.recipientId ?? '').trim()
    const publisherId = (payload.publisherId ?? '').trim()
    const episodeId = (payload.episodeId ?? '').trim()
    const articleId = (payload.articleId ?? '').trim()
    const commentId = (payload.commentId ?? '').trim()
    const challengeId = (payload.challengeId ?? '').trim()
    const cheerId = (payload.cheerId ?? payload.challengeId ?? '').trim()
    const cheerKind = (payload.cheerKind ?? '').trim()
    const title = (payload.title ?? '').trim() || 'Notification'
    const body = (payload.body ?? '').trim()
    const isArticle = articleId.length > 0
    const challengeKinds = new Set([
      'challenge_invite',
      'challenge_accepted',
      'challenge_declined',
      'challenge_cancelled',
      'challenge_completed',
    ])
    const isChallenge = challengeKinds.has(kind)
    const isCheer = kind === 'listener_cheer' || kind.startsWith('listener_cheer_')

    if (isChallenge) {
      if (!recipientId || !challengeId) {
        return jsonResponse({ error: 'recipientId and challengeId required' }, 400)
      }
      if (user.uid === recipientId) {
        return jsonResponse({ ok: true, skipped: true, reason: 'self' })
      }

      const accessToken = await getGoogleAccessToken(sa)
      const challengeDoc = await getFirestorePath(
        projectId,
        accessToken,
        `listening_challenges/${encodeURIComponent(challengeId)}`,
      )
      const fields = challengeDoc?.fields
      if (!challengeDoc || !fields) {
        return jsonResponse({ error: 'challenge not found' }, 403)
      }
      const hostId = firestoreString(fields.hostId)
      const opponentId = firestoreString(fields.opponentId)
      const status = firestoreString(fields.status)
      const actorIsHost = user.uid === hostId
      const actorIsOpponent = user.uid === opponentId
      if (!actorIsHost && !actorIsOpponent) {
        return jsonResponse({ error: 'not a participant' }, 403)
      }
      const otherId = actorIsHost ? opponentId : hostId
      if (recipientId !== otherId) {
        return jsonResponse({ error: 'recipient must be the other duelist' }, 403)
      }
      if (kind === 'challenge_invite' && (!actorIsHost || status !== 'pending')) {
        return jsonResponse({ error: 'invite not valid' }, 403)
      }
      if (kind === 'challenge_accepted' && (!actorIsOpponent || status !== 'active')) {
        return jsonResponse({ error: 'accept not valid' }, 403)
      }
      if (kind === 'challenge_declined' && (!actorIsOpponent || status !== 'declined')) {
        return jsonResponse({ error: 'decline not valid' }, 403)
      }
      if (kind === 'challenge_cancelled' && (!actorIsHost || status !== 'cancelled')) {
        return jsonResponse({ error: 'cancel not valid' }, 403)
      }
      if (kind === 'challenge_completed' && status !== 'completed') {
        return jsonResponse({ error: 'challenge not completed' }, 403)
      }

      const topic = `user_${recipientId}`
      const fcmData: Record<string, string> = {
        type: kind,
        kind,
        challengeId,
        contentType: 'challenge',
        title,
        body,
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
              data: fcmData,
            },
          }),
        },
      )
      const fcmJson = await fcmRes.json()
      if (!fcmRes.ok) {
        return jsonResponse({ error: 'fcm_failed', details: fcmJson }, 502)
      }
      return jsonResponse({ ok: true, topic, fcm: fcmJson })
    }

    if (isCheer) {
      if (!recipientId || !cheerId) {
        return jsonResponse({ error: 'recipientId and cheerId required' }, 400)
      }
      if (user.uid === recipientId) {
        return jsonResponse({ ok: true, skipped: true, reason: 'self' })
      }

      const accessToken = await getGoogleAccessToken(sa)
      const cheerDoc = await getFirestorePath(
        projectId,
        accessToken,
        `listener_cheers/${encodeURIComponent(cheerId)}`,
      )
      const fields = cheerDoc?.fields
      if (!cheerDoc || !fields) {
        return jsonResponse({ error: 'cheer not found' }, 403)
      }
      const fromId = firestoreString(fields.fromId)
      const toId = firestoreString(fields.toId)
      if (fromId !== user.uid) {
        return jsonResponse({ error: 'not the sender' }, 403)
      }
      if (toId !== recipientId) {
        return jsonResponse({ error: 'recipient mismatch' }, 403)
      }

      const storedKind = firestoreString(fields.kind)
      const fcmKind = storedKind
        ? `listener_cheer_${storedKind}`
        : (cheerKind ? `listener_cheer_${cheerKind}` : 'listener_cheer')
      const topic = `user_${recipientId}`
      const fcmData: Record<string, string> = {
        type: fcmKind,
        kind: fcmKind,
        cheerId,
        contentType: 'listener_cheer',
        title,
        body,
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
              data: fcmData,
            },
          }),
        },
      )
      const fcmJson = await fcmRes.json()
      if (!fcmRes.ok) {
        return jsonResponse({ error: 'fcm_failed', details: fcmJson }, 502)
      }
      return jsonResponse({ ok: true, topic, fcm: fcmJson })
    }

    if (!['like', 'comment', 'reply'].includes(kind)) {
      return jsonResponse({ error: 'invalid kind' }, 400)
    }
    if (!recipientId || !publisherId) {
      return jsonResponse({ error: 'recipientId and publisherId required' }, 400)
    }
    if (isArticle) {
      if (kind === 'reply' && !commentId) {
        return jsonResponse({ error: 'commentId required for article reply' }, 400)
      }
    } else if (!episodeId) {
      return jsonResponse({
        error: 'recipientId, publisherId, episodeId required',
      }, 400)
    }
    if (user.uid === recipientId) {
      return jsonResponse({ ok: true, skipped: true, reason: 'self' })
    }

    const accessToken = await getGoogleAccessToken(sa)

    if (isArticle) {
      if (kind === 'reply') {
        const commentDoc = await getFirestorePath(
          projectId,
          accessToken,
          `articles/${encodeURIComponent(articleId)}/comments/${encodeURIComponent(commentId)}`,
        )
        const commentUser = firestoreString(commentDoc?.fields?.userId)
        const replyTo = firestoreString(commentDoc?.fields?.replyToUserId)
        const parentId = firestoreString(commentDoc?.fields?.parentId)
        if (!commentDoc || commentUser !== user.uid || !parentId) {
          return jsonResponse({ error: 'reply not found' }, 403)
        }
        if (replyTo !== recipientId) {
          return jsonResponse({ error: 'recipient must be the person you replied to' }, 403)
        }
      } else {
        if (recipientId !== publisherId) {
          return jsonResponse({ error: 'recipient must be article author' }, 403)
        }
        const articleDoc = await getFirestorePath(
          projectId,
          accessToken,
          `articles/${encodeURIComponent(articleId)}`,
        )
        const authorId = firestoreString(articleDoc?.fields?.authorId)
        if (!articleDoc || authorId !== recipientId) {
          return jsonResponse({ error: 'article not found' }, 403)
        }
        const flag = kind === 'like' ? 'likedBy' : 'commentedBy'
        if (!firestoreArrayContains(articleDoc.fields, flag, user.uid)) {
          return jsonResponse({ error: 'interaction not found' }, 403)
        }
      }
    } else {
      const episodePath =
        `podcasts/${encodeURIComponent(publisherId)}/episodes_published/${encodeURIComponent(episodeId)}`

      if (kind === 'like' || kind === 'comment') {
        if (recipientId !== publisherId) {
          return jsonResponse({ error: 'recipient must be episode owner' }, 403)
        }
        const flag = kind === 'like' ? 'liked' : 'reviewed'
        const intDoc = await getFirestorePath(
          projectId,
          accessToken,
          `${episodePath}/interactions/${encodeURIComponent(user.uid)}`,
        )
        if (firestoreString(intDoc?.fields?.[flag]) !== 'true') {
          return jsonResponse({ error: 'interaction not found' }, 403)
        }
      } else {
        if (user.uid !== publisherId) {
          return jsonResponse({ error: 'only the host can send replies' }, 403)
        }
        const reviewDoc = await getFirestorePath(
          projectId,
          accessToken,
          `${episodePath}/reviews/${encodeURIComponent(recipientId)}`,
        )
        if (!firestoreString(reviewDoc?.fields?.talkerReply).trim()) {
          return jsonResponse({ error: 'reply not found' }, 403)
        }
      }
    }

    const topic = `user_${recipientId}`
    const fcmData: Record<string, string> = {
      type: kind,
      kind,
      channelId: publisherId,
      podcastId: publisherId,
      title,
      body,
    }
    if (isArticle) {
      fcmData.articleId = articleId
      fcmData.contentType = 'article'
      if (commentId) fcmData.commentId = commentId
    } else {
      fcmData.episodeId = episodeId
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
            data: fcmData,
          },
        }),
      },
    )
    const fcmJson = await fcmRes.json()
    if (!fcmRes.ok) {
      return jsonResponse({ error: 'fcm_failed', details: fcmJson }, 502)
    }

    return jsonResponse({ ok: true, topic, fcm: fcmJson })
  } catch (error) {
    return jsonResponse(
      { error: error instanceof Error ? error.message : String(error) },
      500,
    )
  }
})
