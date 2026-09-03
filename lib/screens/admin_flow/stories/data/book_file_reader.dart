import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/admin_flow/stories/data/pdf_text_extractor.dart';

class BookFileContents {
  const BookFileContents({required this.title, required this.text});

  final String title;
  final String text;
}

class BookFileReader {
  static const int maxLocalBytes = 40 * 1024 * 1024;

  Future<PlatformFile?> pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'txt', 'html', 'htm'],
      withData: kIsWeb,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return null;
    return result.files.single;
  }

  Future<BookFileContents> read(PlatformFile file) async {
    final name = file.name.trim();
    final title = _titleFromName(name);
    final bytes = await _bytesOf(file);
    if (bytes == null || bytes.isEmpty) {
      throw ServerFailure(AppTexts.bookFileEmpty);
    }
    if (bytes.length > maxLocalBytes) {
      throw ServerFailure(AppTexts.bookFileTooLarge);
    }

    final ext = (file.extension ?? _extensionOf(name)).toLowerCase();
    final pdf = ext == 'pdf' || isPdfBytes(bytes);
    if (pdf) {
      return BookFileContents(title: title, text: extractPdfText(bytes));
    }

    final raw = utf8.decode(bytes, allowMalformed: true);
    if (ext == 'html' || ext == 'htm') {
      final text = _stripHtml(raw);
      if (text.isEmpty) throw ServerFailure(AppTexts.bookFileEmpty);
      return BookFileContents(title: title, text: text);
    }
    if (ext == 'txt' || ext == 'md' || ext.isEmpty) {
      final text = raw.trim();
      if (text.isEmpty) throw ServerFailure(AppTexts.bookFileEmpty);
      return BookFileContents(title: title, text: text);
    }
    throw ServerFailure(AppTexts.unsupportedBookFile);
  }

  static Future<Uint8List?> _bytesOf(PlatformFile file) async {
    if (file.bytes != null && file.bytes!.isNotEmpty) return file.bytes;
    final path = file.path;
    if (kIsWeb || path == null || path.isEmpty) return file.bytes;
    return File(path).readAsBytes();
  }

  static String _extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return '';
    return name.substring(dot + 1);
  }

  static String _titleFromName(String name) {
    final trimmed = name.trim();
    final dot = trimmed.lastIndexOf('.');
    if (dot <= 0) return trimmed;
    return trimmed.substring(0, dot);
  }

  static String _stripHtml(String raw) {
    return raw
        .replaceAll(
          RegExp(r'<script[\s\S]*?</script>', caseSensitive: false),
          ' ',
        )
        .replaceAll(
          RegExp(r'<style[\s\S]*?</style>', caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll(RegExp(r'&nbsp;', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
