import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/services/supabase_bootstrap.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ElevenLabsGenerateResult {
  const ElevenLabsGenerateResult({
    required this.storyId,
    required this.audioUrl,
    required this.message,
    this.done = true,
    this.nextChunk = 0,
    this.totalChunks = 1,
    this.text,
  });

  final String storyId;
  final String audioUrl;
  final String message;
  final bool done;
  final int nextChunk;
  final int totalChunks;
  final String? text;
}

typedef StoryAudioProgress = void Function(int current, int total);

/// Client for story TTS. Calls the Supabase Edge Function only — never ElevenLabs.
class ElevenLabsService {
  ElevenLabsService({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static const String functionName = 'generate-story-audio';
  static const String defaultVoiceId = '9SPZl4Mlgwj7QT4gVprb';
  static const int maxUploadBytes = 3500 * 1024;

  Future<String> generateStoryAudio({
    required String storyId,
    required String text,
    required String voiceId,
    String? title,
    StoryAudioProgress? onProgress,
  }) async {
    var startChunk = 0;
    var audioUrl = '';

    while (true) {
      final result = await _invoke(
        storyId: storyId,
        text: text,
        voiceId: voiceId,
        title: title,
        startChunk: startChunk,
      );
      if (result.totalChunks > 0) {
        onProgress?.call(
          result.nextChunk.clamp(1, result.totalChunks),
          result.totalChunks,
        );
      }
      audioUrl = result.audioUrl;
      if (result.done) {
        if (audioUrl.isEmpty) {
          throw const ServerFailure('Audio URL was empty');
        }
        return audioUrl;
      }
      if (result.nextChunk <= startChunk) {
        throw const ServerFailure('Audio generation did not advance');
      }
      startChunk = result.nextChunk;
    }
  }

  Future<String> extractBookText({
    required String fileName,
    required List<int> bytes,
  }) async {
    if (bytes.isEmpty) {
      throw const ServerFailure('The uploaded file is empty');
    }
    if (bytes.length > maxUploadBytes) {
      throw const ServerFailure(
        'File is too large. Export the book as a .txt file and upload that.',
      );
    }
    final result = await _invoke(
      storyId: 'extract',
      text: ' ',
      voiceId: defaultVoiceId,
      extractOnly: true,
      fileName: fileName,
      fileBase64: base64Encode(bytes),
    );
    final extracted = result.text?.trim() ?? '';
    if (extracted.isEmpty) {
      throw const ServerFailure('No readable text found in this file');
    }
    return extracted;
  }

  Future<void> saveStory({
    required String storyId,
    required String text,
    required String voiceId,
    String? title,
  }) {
    return _invoke(
      storyId: storyId,
      text: text,
      voiceId: voiceId,
      title: title,
      skipGeneration: true,
    );
  }

  Future<ElevenLabsGenerateResult> _invoke({
    required String storyId,
    required String text,
    required String voiceId,
    String? title,
    bool skipGeneration = false,
    bool extractOnly = false,
    int startChunk = 0,
    String? fileName,
    String? fileBase64,
  }) async {
    if (!isSupabaseReady) {
      throw const ServerFailure('Supabase is not configured');
    }

    final trimmedId = storyId.trim();
    final trimmedText = text.trim();
    final trimmedVoice =
        voiceId.trim().isEmpty ? defaultVoiceId : voiceId.trim();
    if (!extractOnly && trimmedId.isEmpty) {
      throw const ServerFailure('storyId is required');
    }
    if (!extractOnly && fileBase64 == null && trimmedText.isEmpty) {
      throw const ServerFailure('Story text is required');
    }

    final idToken = await _auth.currentUser?.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw const AuthFailure('Please sign in first');
    }

    late final FunctionResponse response;
    try {
      response = await Supabase.instance.client.functions.invoke(
        functionName,
        body: {
          'storyId': trimmedId,
          'text': extractOnly ? ' ' : trimmedText,
          'voiceId': trimmedVoice,
          if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
          if (skipGeneration) 'skipGeneration': true,
          if (extractOnly) 'extractOnly': true,
          if (startChunk > 0) 'startChunk': startChunk,
          if (fileName != null && fileName.trim().isNotEmpty)
            'fileName': fileName.trim(),
          if (fileBase64 != null && fileBase64.isNotEmpty)
            'fileBase64': fileBase64,
        },
        headers: {
          'Authorization': 'Bearer $idToken',
          'x-firebase-authorization': 'Bearer $idToken',
        },
      );
    } on FunctionException catch (e) {
      throw ServerFailure(_safeError(e.details, fallbackStatus: e.status));
    } catch (e) {
      throw ServerFailure(_safeError(e));
    }

    final data = _asMap(response.data);
    if (data == null) {
      throw ServerFailure('Unexpected response (${response.status})');
    }
    if (kDebugMode) {
      debugPrint(
        'generate-story-audio status=${response.status} '
        'success=${data['success']} error=${data['error']}',
      );
    }

    final success = data['success'] == true;
    if (!success) {
      throw ServerFailure(_safeError(data['error'] ?? data['message']));
    }

    return ElevenLabsGenerateResult(
      storyId: (data['storyId'] ?? trimmedId).toString(),
      audioUrl: (data['audioUrl'] ?? '').toString(),
      message: (data['message'] ?? 'Audio generated successfully').toString(),
      done: data['done'] != false,
      nextChunk: _asInt(data['nextChunk']),
      totalChunks: _asInt(data['totalChunks'], fallback: 1),
      text: data['text']?.toString(),
    );
  }

  static Map<String, dynamic>? _asMap(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String && data.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static String _safeError(Object? details, {int? fallbackStatus}) {
    final message = _extractMessage(details)?.trim();
    if (message == null || message.isEmpty) {
      if (fallbackStatus == 401) {
        return 'Session expired or Edge Function JWT check is on. Redeploy with --no-verify-jwt.';
      }
      if (fallbackStatus == 404) {
        return 'Edge Function generate-story-audio is not deployed.';
      }
      return 'Audio generation failed';
    }
    final lower = message.toLowerCase();
    if (lower.contains('requested function was not found') ||
        lower.contains('function generate-story-audio is not deployed')) {
      return 'generate-story-audio is not deployed on Supabase yet.';
    }
    if (lower.contains('invalid jwt') || lower.contains('invalid claim')) {
      return 'Session rejected by Supabase. Redeploy generate-story-audio with --no-verify-jwt.';
    }
    if (RegExp(r'sk_[a-zA-Z0-9]{10,}|xi-api-key\s*[:=]').hasMatch(message)) {
      return 'Text-to-speech authentication failed. Check ELEVENLABS_API_KEY.';
    }
    return message;
  }

  static String? _extractMessage(Object? details) {
    if (details == null) return null;
    if (details is String && details.trim().isNotEmpty) {
      return _plainText(details);
    }
    if (details is Failure) return details.message;
    if (details is Map) {
      final map = Map<Object?, Object?>.from(details);
      for (final key in ['error', 'message', 'msg', 'reasonPhrase']) {
        final value = map[key];
        if (value is String && value.trim().isNotEmpty) return value;
        if (value is Map) {
          final nested = _extractMessage(value);
          if (nested != null) return nested;
        }
      }
      final detail = map['detail'];
      if (detail != null) return _extractMessage(detail);
    }
    return details.toString();
  }

  static String _plainText(String raw) {
    final trimmed = raw.trim();
    if (trimmed.startsWith('<')) return 'Audio generation failed';
    return trimmed;
  }
}
