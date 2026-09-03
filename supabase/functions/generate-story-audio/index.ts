import 'jsr:@supabase/functions-js/edge-runtime.d.ts'
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1'

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type, x-firebase-authorization',
}

const BUCKET = 'story-audio'
const MODEL_ID = 'eleven_multilingual_v2'
const OUTPUT_FORMAT = 'mp3_44100_128'
const MAX_CHUNK_CHARS = 4500
const BITRATE = 128_000
const MAX_CHUNKS_PER_INVOKE = 2
const MAX_UPLOAD_BYTES = 3_500_000

type Payload = {
  storyId?: string
  text?: string
  voiceId?: string
  title?: string
  skipGeneration?: boolean
  extractOnly?: boolean
  fileBase64?: string
  fileName?: string
  startChunk?: number
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  })
}

function fail(error: string, _status = 400) {
  // Always 200 so Flutter `functions.invoke` returns the JSON body.
  return jsonResponse({ success: false, error }, 200)
}

function readElevenLabsKey() {
  return (Deno.env.get('ELEVENLABS_API_KEY') ?? '')
    .trim()
    .replace(/--project-ref\s*.*$/i, '')
    .trim()
}

function firebaseIdToken(req: Request) {
  const custom = req.headers.get('x-firebase-authorization') || ''
  const auth = req.headers.get('Authorization') || ''
  const raw = custom.trim() || auth.trim()
  return raw.replace(/^Bearer\s+/i, '').trim()
}

function sanitizeStoryId(raw: string) {
  return raw.replace(/[^a-zA-Z0-9._-]/g, '_').slice(0, 120)
}

async function verifyFirebaseIdToken(
  idToken: string,
  webApiKey: string,
): Promise<{ uid: string; email: string }> {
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
  if (!res.ok || !localId) {
    throw new Error('Invalid Firebase ID token')
  }
  return {
    uid: String(localId),
    email: String(user?.email ?? '').toLowerCase(),
  }
}

function isAdminEmail(email: string) {
  const allow = (Deno.env.get('STORY_ADMIN_EMAILS') ?? '')
    .split(',')
    .map((e) => e.trim().toLowerCase())
    .filter(Boolean)
  if (allow.length === 0) return true
  return allow.includes(email)
}

function fileExtension(name: string) {
  const parts = name.toLowerCase().split('.')
  return parts.length > 1 ? parts[parts.length - 1] : ''
}

function decodeUtf8(bytes: Uint8Array) {
  return new TextDecoder('utf-8', { fatal: false }).decode(bytes).trim()
}

function stripHtml(raw: string) {
  return raw
    .replace(/<script[\s\S]*?<\/script>/gi, ' ')
    .replace(/<style[\s\S]*?<\/style>/gi, ' ')
    .replace(/<[^>]+>/g, ' ')
    .replace(/&nbsp;/gi, ' ')
    .replace(/\s+/g, ' ')
    .trim()
}

async function extractPdfText(bytes: Uint8Array) {
  const mod = await import('https://esm.sh/unpdf@1.1.0')
  const extractText = mod.extractText as (
    data: unknown,
    options?: { mergePages?: boolean },
  ) => Promise<{ text?: unknown }>
  const getDocumentProxy = mod.getDocumentProxy as
    | ((data: Uint8Array) => Promise<unknown>)
    | undefined

  const source = getDocumentProxy ? await getDocumentProxy(bytes) : bytes
  const result = await extractText(source, { mergePages: true })
  const text = result?.text
  if (Array.isArray(text)) return text.join('\n\n').trim()
  return String(text ?? '').trim()
}

async function extractUploadedBook(payload: Payload) {
  const fileName = String(payload.fileName ?? '').trim()
  const fileBase64 = String(payload.fileBase64 ?? '').trim()
  if (!fileBase64) throw new Error('No file uploaded')

  let bytes: Uint8Array
  try {
    const binary = atob(fileBase64)
    bytes = new Uint8Array(binary.length)
    for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i)
  } catch (_) {
    throw new Error('Could not read the uploaded file')
  }
  if (bytes.length === 0) throw new Error('The uploaded file is empty')
  if (bytes.length > MAX_UPLOAD_BYTES) {
    throw new Error('File is too large. Export the book as a .txt file and upload that.')
  }

  const ext = fileExtension(fileName)
  const pdf = ext === 'pdf' ||
    (bytes.length >= 5 &&
      bytes[0] === 0x25 &&
      bytes[1] === 0x50 &&
      bytes[2] === 0x44 &&
      bytes[3] === 0x46)
  if (pdf) {
    const text = await extractPdfText(bytes)
    if (!text) throw new Error('No readable text found in this PDF')
    return text
  }
  if (ext === 'html' || ext === 'htm') {
    const text = stripHtml(decodeUtf8(bytes))
    if (!text) throw new Error('No readable text found in this file')
    return text
  }
  if (ext === 'txt' || ext === 'md' || ext === '') {
    const text = decodeUtf8(bytes)
    if (!text) throw new Error('The text file is empty')
    return text
  }
  throw new Error('Use a .txt, .md, .html, or .pdf file')
}

function splitStoryText(text: string): string[] {
  const normalized = text.replace(/\r\n/g, '\n').trim()
  if (!normalized) return []
  if (normalized.length <= MAX_CHUNK_CHARS) return [normalized]

  const chunks: string[] = []
  const parts = normalized.split(/(?<=[.\u061F!?\u061B\n])\s+/)
  let current = ''

  const flush = () => {
    const piece = current.trim()
    if (piece) chunks.push(piece)
    current = ''
  }

  for (const part of parts) {
    const next = current ? `${current} ${part}` : part
    if (next.length <= MAX_CHUNK_CHARS) {
      current = next
      continue
    }
    flush()
    if (part.length <= MAX_CHUNK_CHARS) {
      current = part
      continue
    }
    for (let i = 0; i < part.length; i += MAX_CHUNK_CHARS) {
      chunks.push(part.slice(i, i + MAX_CHUNK_CHARS).trim())
    }
  }
  flush()
  return chunks.filter(Boolean)
}

function stripId3(bytes: Uint8Array): Uint8Array {
  let start = 0
  let end = bytes.length
  if (
    bytes.length >= 10 &&
    bytes[0] === 0x49 &&
    bytes[1] === 0x44 &&
    bytes[2] === 0x33
  ) {
    const size =
      ((bytes[6] & 0x7f) << 21) |
      ((bytes[7] & 0x7f) << 14) |
      ((bytes[8] & 0x7f) << 7) |
      (bytes[9] & 0x7f)
    start = Math.min(bytes.length, 10 + size)
  }
  if (
    end - start >= 128 &&
    bytes[end - 128] === 0x54 &&
    bytes[end - 127] === 0x41 &&
    bytes[end - 126] === 0x47
  ) {
    end -= 128
  }
  return bytes.subarray(start, end)
}

function concatMp3(parts: Uint8Array[]): Uint8Array {
  if (parts.length === 1) return parts[0]
  const cleaned = parts.map((part, index) =>
    index === 0 ? part : stripId3(part),
  )
  const total = cleaned.reduce((sum, part) => sum + part.length, 0)
  const out = new Uint8Array(total)
  let offset = 0
  for (const part of cleaned) {
    out.set(part, offset)
    offset += part.length
  }
  return out
}

function durationSecondsFromMp3(bytes: Uint8Array) {
  if (bytes.length === 0) return 0
  return Math.max(1, Math.round((bytes.length * 8) / BITRATE))
}

function safeElevenLabsMessage(status: number, raw: string) {
  if (status === 401 || status === 403) {
    return 'ElevenLabs API key is invalid. Reset ELEVENLABS_API_KEY in Supabase secrets.'
  }
  if (status === 404) {
    return 'ElevenLabs voice was not found. Check the Voice ID.'
  }
  if (status === 402) {
    return 'ElevenLabs quota exceeded.'
  }
  if (status === 429) {
    return 'ElevenLabs rate limit reached. Try again in a moment.'
  }
  try {
    const parsed = JSON.parse(raw) as {
      detail?: { message?: string; status?: string } | string
      message?: string
    }
    if (typeof parsed.detail === 'string') return parsed.detail
    if (parsed.detail && typeof parsed.detail === 'object') {
      const statusCode = String(parsed.detail.status ?? '').toLowerCase()
      if (statusCode.includes('api_key') || statusCode.includes('unauthorized')) {
        return 'ElevenLabs API key is invalid. Reset ELEVENLABS_API_KEY in Supabase secrets.'
      }
      if (parsed.detail.message) return parsed.detail.message
    }
    if (parsed.message) return parsed.message
  } catch (_) {
    // ignore parse errors
  }
  return `ElevenLabs request failed (${status})`
}

async function synthesizeChunk(params: {
  apiKey: string
  voiceId: string
  text: string
  previousText?: string
  nextText?: string
  previousRequestIds: string[]
}): Promise<{ audio: Uint8Array; requestId: string }> {
  const url =
    `https://api.elevenlabs.io/v1/text-to-speech/${encodeURIComponent(params.voiceId)}` +
    `?output_format=${OUTPUT_FORMAT}`

  const body: Record<string, unknown> = {
    text: params.text,
    model_id: MODEL_ID,
    voice_settings: {
      stability: 0.5,
      similarity_boost: 0.75,
    },
  }
  if (params.previousText) body.previous_text = params.previousText
  if (params.nextText) body.next_text = params.nextText
  if (params.previousRequestIds.length > 0) {
    body.previous_request_ids = params.previousRequestIds.slice(-3)
  }

  const res = await fetch(url, {
    method: 'POST',
    headers: {
      'xi-api-key': params.apiKey,
      Accept: 'audio/mpeg',
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(body),
  })

  if (!res.ok) {
    const raw = await res.text()
    throw new Error(safeElevenLabsMessage(res.status, raw))
  }

  const audio = new Uint8Array(await res.arrayBuffer())
  const requestId = res.headers.get('request-id') ?? ''
  return { audio, requestId }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders })
  }

  try {
    const webApiKey = Deno.env.get('FIREBASE_WEB_API_KEY')
    const elevenKey = readElevenLabsKey()
    const supabaseUrl = Deno.env.get('SUPABASE_URL')
    const serviceRole = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
    const defaultVoice = Deno.env.get('ELEVENLABS_DEFAULT_VOICE_ID') ?? ''

    if (!webApiKey) return fail('Server auth is not configured', 500)
    if (!supabaseUrl || !serviceRole) {
      return fail('Storage is not configured', 500)
    }

    const idToken = firebaseIdToken(req)
    if (!idToken) return fail('Missing Authorization', 401)

    const user = await verifyFirebaseIdToken(idToken, webApiKey)
    if (!isAdminEmail(user.email)) {
      return fail('Not allowed to generate story audio', 403)
    }

    const payload = (await req.json()) as Payload
    const extractOnly = payload.extractOnly === true

    if (extractOnly) {
      try {
        const extracted = await extractUploadedBook(payload)
        return jsonResponse({
          success: true,
          text: extracted,
          message: 'Text extracted',
        })
      } catch (error) {
        const message =
          error instanceof Error ? error.message : 'Could not read this file'
        return fail(message)
      }
    }

    const storyId = sanitizeStoryId(String(payload.storyId ?? '').trim())
    let text = String(payload.text ?? '').trim()
    const title = String(payload.title ?? '').trim()
    const voiceId = String(payload.voiceId ?? defaultVoice).trim()
    const skipGeneration = payload.skipGeneration === true
    const startChunk = Math.max(0, Math.floor(Number(payload.startChunk) || 0))

    if (payload.fileBase64 && !text) {
      try {
        text = await extractUploadedBook(payload)
      } catch (error) {
        const message =
          error instanceof Error ? error.message : 'Could not read this file'
        return fail(message)
      }
    }

    if (!storyId) return fail('storyId is required')
    if (!text) return fail('text is required')
    if (!skipGeneration && !voiceId) return fail('voiceId is required')

    const supabase = createClient(supabaseUrl, serviceRole, {
      auth: { persistSession: false, autoRefreshToken: false },
    })

    const now = new Date().toISOString()
    const baseRow = {
      id: storyId,
      text,
      updated_at: now,
      ...(title ? { title } : {}),
      ...(voiceId ? { voice_id: voiceId } : {}),
    }

    const { error: upsertError } = await supabase.from('stories').upsert(baseRow)
    if (upsertError) {
      return fail(upsertError.message || 'Failed to save story', 500)
    }

    if (skipGeneration) {
      return jsonResponse({
        success: true,
        storyId,
        audioUrl: null,
        message: 'Story saved',
      })
    }

    if (!elevenKey) return fail('Text-to-speech is not configured', 500)

    const chunks = splitStoryText(text)
    if (chunks.length === 0) return fail('text is required')
    if (startChunk >= chunks.length) {
      return fail('Audio generation is already complete. Use regenerate to start over.')
    }

    const endChunk = Math.min(startChunk + MAX_CHUNKS_PER_INVOKE, chunks.length)
    const audioParts: Uint8Array[] = []
    const previousRequestIds: string[] = []
    const path = `stories/${storyId}.mp3`

    let existing: Uint8Array | null = null
    if (startChunk > 0) {
      const downloaded = await supabase.storage.from(BUCKET).download(path)
      if (downloaded.error || !downloaded.data) {
        return fail('Previous audio part is missing. Generate again from the start.')
      }
      existing = new Uint8Array(await downloaded.data.arrayBuffer())
    }

    for (let i = startChunk; i < endChunk; i++) {
      const { audio, requestId } = await synthesizeChunk({
        apiKey: elevenKey,
        voiceId,
        text: chunks[i],
        previousText: i > 0 ? chunks[i - 1] : undefined,
        nextText: i < chunks.length - 1 ? chunks[i + 1] : undefined,
        previousRequestIds,
      })
      audioParts.push(audio)
      if (requestId) previousRequestIds.push(requestId)
    }

    const mp3 = concatMp3(existing ? [existing, ...audioParts] : audioParts)
    const { error: uploadError } = await supabase.storage
      .from(BUCKET)
      .upload(path, mp3, {
        contentType: 'audio/mpeg',
        upsert: true,
        cacheControl: '3600',
      })

    if (uploadError) {
      return fail(uploadError.message || 'Failed to upload audio', 500)
    }

    const { data: publicData } = supabase.storage
      .from(BUCKET)
      .getPublicUrl(path)
    const audioUrl = `${publicData.publicUrl}?t=${Date.now()}`
    const audioDuration = durationSecondsFromMp3(mp3)

    const { error: updateError } = await supabase
      .from('stories')
      .update({
        audio_url: audioUrl,
        audio_duration: audioDuration,
        voice_id: voiceId,
        updated_at: new Date().toISOString(),
      })
      .eq('id', storyId)

    if (updateError) {
      return fail('Audio uploaded but failed to save audio_url', 500)
    }

    const done = endChunk >= chunks.length
    return jsonResponse({
      success: true,
      storyId,
      audioUrl,
      done,
      nextChunk: endChunk,
      totalChunks: chunks.length,
      message: done
        ? 'Audio generated successfully'
        : `Audio part ${endChunk} of ${chunks.length} generated`,
    })
  } catch (error) {
    const message =
      error instanceof Error ? error.message : 'Audio generation failed'
    const safe = redactSecret(message)
    return fail(safe, 500)
  }
})

function redactSecret(message: string) {
  if (/sk_[a-zA-Z0-9]{8,}|xi-api-key\s*[:=]/i.test(message)) {
    return 'ElevenLabs API key is invalid. Reset ELEVENLABS_API_KEY in Supabase secrets.'
  }
  return message
}
