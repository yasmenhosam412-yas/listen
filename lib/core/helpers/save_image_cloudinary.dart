import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String cloudName = "dxrgrjjcy";
  static const String uploadPreset = "sounds";

  static final Dio _dio = Dio();

  static Future<Response> _safePost({
    required String url,
    required Future<FormData> Function() formDataBuilder,
    int retries = 2,
    void Function(int sent, int total)? onProgress,
  }) async {
    int attempt = 0;

    while (true) {
      try {
        final formData = await formDataBuilder();
        return await _dio.post(
          url,
          data: formData,
          options: Options(headers: {'Content-Type': 'multipart/form-data'}),
          onSendProgress: onProgress,
        );
      } on DioException catch (e) {
        if (e.response != null) {
          if (kDebugMode) {
            print("Cloudinary Error Response: ${e.response?.data}");
          }
        }
        if (attempt >= retries) rethrow;
        attempt++;
        await Future.delayed(const Duration(seconds: 2));
      } catch (e) {
        if (attempt >= retries) rethrow;
        attempt++;
        await Future.delayed(const Duration(seconds: 2));
      }
    }
  }

  static void _validateFile(String path, {double maxSizeMB = 25}) {
    final file = File(path);
    final sizeMB = file.lengthSync() / (1024 * 1024);
    if (sizeMB > maxSizeMB) {
      throw Exception("File too large (${sizeMB.toStringAsFixed(2)} MB)");
    }
  }

  /// Appends multiple transformations and forces high-quality MP3 delivery
  static String applyAudioTransformations(String url, List<String> transformations) {
    if (transformations.isEmpty) {
       // Even with no FX, force mp3 for better player compatibility
       return url.replaceAll(RegExp(r'\.(m4a|mp4|aac|wav|webm)$', caseSensitive: false), ".mp3");
    }
    
    // Join transformations with commas
    final transformationString = transformations.join(",");
    
    // 1. Force mp3 extension
    String deliveredUrl = url.replaceAll(RegExp(r'\.(m4a|mp4|aac|wav|webm)$', caseSensitive: false), ".mp3");

    // 2. Insert transformations into the path
    if (deliveredUrl.contains("/upload/")) {
       return deliveredUrl.replaceFirst("/upload/", "/upload/$transformationString/");
    }

    return deliveredUrl;
  }

  static Future<String> uploadImage(
    String imagePath, {
    void Function(int sent, int total)? onProgress,
  }) async {
    _validateFile(imagePath, maxSizeMB: 10);

    final response = await _safePost(
      url: "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      formDataBuilder: () async => FormData.fromMap({
        'file': await MultipartFile.fromFile(imagePath),
        'upload_preset': uploadPreset,
      }),
      onProgress: onProgress,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw Exception("Image upload failed: ${response.data}");
    }
  }

  static Future<String> uploadAudio(
    String audioPath, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final file = File(audioPath);
    final sizeMB = file.lengthSync() / (1024 * 1024);

    final endpoint =
        sizeMB > 200
            ? "https://api.cloudinary.com/v1_1/$cloudName/video/upload_large"
            : "https://api.cloudinary.com/v1_1/$cloudName/video/upload";

    final response = await _safePost(
      url: endpoint,
      formDataBuilder: () async {
        return FormData.fromMap({
          'file': await MultipartFile.fromFile(
            audioPath,
            filename: file.path.split("/").last,
          ),
          'upload_preset': uploadPreset,
        });
      },
      onProgress: onProgress,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw Exception("Audio upload failed: ${response.data}");
    }
  }

  static Future<String> uploadAudioBytes(
    Uint8List bytes, {
    String filename = 'audio.webm',
    void Function(int sent, int total)? onProgress,
  }) async {
    final response = await _safePost(
      url: "https://api.cloudinary.com/v1_1/$cloudName/video/upload",
      formDataBuilder: () async => FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
        'upload_preset': uploadPreset,
      }),
      onProgress: onProgress,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw Exception(
        "Audio upload from bytes failed: ${response.statusCode} ${response.data}",
      );
    }
  }

  static Future<String> uploadAudioFromUrl(
    String audioUrl, {
    void Function(int sent, int total)? onProgress,
  }) async {
    try {
      audioUrl = audioUrl.trim();
      String? tempPath;

      if (audioUrl.contains("drive.google.com")) {
        final regex = RegExp(r'/d/([a-zA-Z0-9_-]+)');
        final match = regex.firstMatch(audioUrl);

        if (match != null && match.groupCount >= 1) {
          final fileId = match.group(1);
          final directUrl =
              "https://drive.google.com/uc?export=download&id=$fileId";

          final response = await http.get(Uri.parse(directUrl));
          if (response.statusCode != 200) {
            throw Exception("Failed to download audio from Google Drive");
          }

          final tempDir = Directory.systemTemp;
          tempPath =
              '${tempDir.path}/audio_${DateTime.now().millisecondsSinceEpoch}.mp3';
          final tempFile = File(tempPath);
          await tempFile.writeAsBytes(response.bodyBytes);

          audioUrl = tempPath;
        } else {
          throw Exception("Invalid Google Drive URL");
        }
      }
      String uploadedUrl;
      if (tempPath != null) {
        uploadedUrl = await CloudinaryService.uploadAudio(
          audioUrl,
          onProgress: onProgress,
        );
        File(tempPath).deleteSync();
      } else {
        uploadedUrl = await CloudinaryService.uploadAudioFromDirectUrl(
          audioUrl,
          onProgress: onProgress,
        );
      }

      return uploadedUrl;
    } catch (e) {
      rethrow;
    }
  }

  static Future<String> uploadAudioFromDirectUrl(
    String audioUrl, {
    void Function(int sent, int total)? onProgress,
  }) async {
    final response = await _safePost(
      url: "https://api.cloudinary.com/v1_1/$cloudName/raw/upload",
      formDataBuilder: () async =>
          FormData.fromMap({'file': audioUrl, 'upload_preset': uploadPreset}),
      onProgress: onProgress,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw Exception("Audio upload from URL failed: ${response.data}");
    }
  }
}
