import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class CloudinaryService {
  static const String cloudName = "dxrgrjjcy";
  static const String uploadPreset = "sounds";
  static const String videoUploadPreset = "videos";

  static final Dio _dio = Dio();

  static Future<Response> _safePost({
    required String url,
    required Future<FormData> Function() formDataBuilder,
    int retries = 2,
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken, // Added cancelToken
  }) async {
    int attempt = 0;

    while (true) {
      try {
        final formData = await formDataBuilder();
        return await _dio.post(
          url,
          data: formData,
          cancelToken: cancelToken,
          options: Options(headers: {'Content-Type': 'multipart/form-data'}),
          onSendProgress: onProgress,
        );
      } on DioException catch (e) {
        if (CancelToken.isCancel(e)) rethrow;
        if (attempt >= retries) {
          if (e.response?.statusCode == 404) {
            throw "Resource not found. Please check your link or file.";
          }
          if (e.response != null) {
            final errorMsg =
                e.response?.data?['error']?['message'] ?? e.message;
            throw "Upload failed: $errorMsg";
          }
          rethrow;
        }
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
    if (!file.existsSync()) throw "File not found at path: $path";
    final sizeMB = file.lengthSync() / (1024 * 1024);
    if (sizeMB > maxSizeMB) {
      throw "File too large (${sizeMB.toStringAsFixed(2)} MB). Max limit is ${maxSizeMB}MB.";
    }
  }

  /// Appends multiple transformations and forces high-quality MP3 delivery
  static String applyAudioTransformations(
    String url,
    List<String> transformations,
  ) {
    if (transformations.isEmpty) {
      return url.replaceAll(
        RegExp(r'\.(m4a|mp4|aac|wav|webm)$', caseSensitive: false),
        ".mp3",
      );
    }

    final transformationString = transformations.join(",");

    String deliveredUrl = url.replaceAll(
      RegExp(r'\.(m4a|mp4|aac|wav|webm)$', caseSensitive: false),
      ".mp3",
    );

    if (deliveredUrl.contains("/upload/")) {
      return deliveredUrl.replaceFirst(
        "/upload/",
        "/upload/$transformationString/",
      );
    }

    return deliveredUrl;
  }

  static Future<String> uploadImage(
    String imagePath, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken, // Added cancelToken
  }) async {
    _validateFile(imagePath, maxSizeMB: 10);

    final file = File(imagePath);
    final rawName = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : 'profile.jpg';
    // Some older Android devices choke on non-ASCII / extension-less cache names.
    final safeName = rawName.contains('.')
        ? rawName.replaceAll(RegExp(r'[^\w.\-]'), '_')
        : 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final response = await _safePost(
      url: "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
      formDataBuilder: () async => FormData.fromMap({
        'file': await MultipartFile.fromFile(imagePath, filename: safeName),
        'upload_preset': uploadPreset,
      }),
      onProgress: onProgress,
      cancelToken: cancelToken,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw "Image upload failed. Please try again.";
    }
  }

  static Future<String> uploadMedia(
    String mediaPath, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
    String? uploadPresetOverride,
  }) async {
    final file = File(mediaPath);
    _validateFile(mediaPath, maxSizeMB: 800);
    final sizeMB = file.lengthSync() / (1024 * 1024);

    final endpoint = sizeMB > 100
        ? "https://api.cloudinary.com/v1_1/$cloudName/video/upload_large"
        : "https://api.cloudinary.com/v1_1/$cloudName/video/upload";

    final response = await _safePost(
      url: endpoint,
      formDataBuilder: () async {
        return FormData.fromMap({
          'file': await MultipartFile.fromFile(
            mediaPath,
            filename: file.path.split("/").last,
          ),
          'upload_preset': uploadPresetOverride ?? uploadPreset,
        });
      },
      onProgress: onProgress,
      cancelToken: cancelToken,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw "Media upload failed. Please check your connection.";
    }
  }

  static Future<String> uploadAudio(
    String audioPath, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    return uploadMedia(
      audioPath,
      onProgress: onProgress,
      cancelToken: cancelToken,
      uploadPresetOverride: uploadPreset,
    );
  }

  static Future<String> uploadVideo(
    String videoPath, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      return await uploadMedia(
        videoPath,
        onProgress: onProgress,
        cancelToken: cancelToken,
        uploadPresetOverride: videoUploadPreset,
      );
    } catch (_) {
      return await uploadMedia(
        videoPath,
        onProgress: onProgress,
        cancelToken: cancelToken,
        uploadPresetOverride: uploadPreset,
      );
    }
  }

  static Future<String> uploadAudioBytes(
    Uint8List bytes, {
    String filename = 'audio.webm',
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final response = await _safePost(
      url: "https://api.cloudinary.com/v1_1/$cloudName/video/upload",
      formDataBuilder: () async => FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: filename),
        'upload_preset': uploadPreset,
      }),
      onProgress: onProgress,
      cancelToken: cancelToken,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw "Audio upload failed.";
    }
  }

  static Future<String> uploadMediaFromUrl(
    String mediaUrl, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      mediaUrl = mediaUrl.trim();
      String? tempPath;

      if (mediaUrl.contains("youtube.com") || mediaUrl.contains("youtu.be")) {
        throw "YouTube links are not supported directly. Please upload the file.";
      }

      if (mediaUrl.contains("drive.google.com")) {
        final regex = RegExp(r'/d/([a-zA-Z0-9_-]+)');
        final match = regex.firstMatch(mediaUrl);

        if (match != null && match.groupCount >= 1) {
          final fileId = match.group(1);
          final directUrl =
              "https://drive.google.com/uc?export=download&id=$fileId";

          final response = await http.get(Uri.parse(directUrl));
          if (response.statusCode != 200) {
            throw "Failed to access file from Google Drive.";
          }

          final tempDir = Directory.systemTemp;
          tempPath =
              '${tempDir.path}/media_${DateTime.now().millisecondsSinceEpoch}.mp3';
          final tempFile = File(tempPath);
          await tempFile.writeAsBytes(response.bodyBytes);

          mediaUrl = tempPath;
        } else {
          throw "Invalid Google Drive URL.";
        }
      }
      String uploadedUrl;
      if (tempPath != null) {
        uploadedUrl = await CloudinaryService.uploadMedia(
          mediaUrl,
          onProgress: onProgress,
          cancelToken: cancelToken,
        );
        File(tempPath).deleteSync();
      } else {
        uploadedUrl = await CloudinaryService.uploadMediaFromDirectUrl(
          mediaUrl,
          onProgress: onProgress,
          cancelToken: cancelToken,
        );
      }

      return uploadedUrl;
    } catch (e) {
      if (e is DioException) {
        if (e.response?.statusCode == 404) {
          throw "The resource was not found (404).";
        }
      }
      rethrow;
    }
  }

  static Future<String> uploadAudioFromUrl(
    String audioUrl, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async => uploadMediaFromUrl(
    audioUrl,
    onProgress: onProgress,
    cancelToken: cancelToken,
  );

  static Future<String> uploadMediaFromDirectUrl(
    String mediaUrl, {
    void Function(int sent, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final response = await _safePost(
      url: "https://api.cloudinary.com/v1_1/$cloudName/video/upload",
      formDataBuilder: () async =>
          FormData.fromMap({'file': mediaUrl, 'upload_preset': uploadPreset}),
      onProgress: onProgress,
      cancelToken: cancelToken,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['secure_url'];
    } else {
      throw "External media upload failed.";
    }
  }
}
