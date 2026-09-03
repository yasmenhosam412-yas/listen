import 'dart:typed_data';

import 'package:liste/core/errors/failure.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

bool isPdfBytes(List<int> bytes) {
  if (bytes.length < 5) return false;
  return bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46 &&
      bytes[4] == 0x2d; // %PDF-
}

String extractPdfText(Uint8List bytes) {
  late final PdfDocument document;
  try {
    document = PdfDocument(inputBytes: bytes);
  } catch (_) {
    throw ServerFailure(AppTexts.pdfReadFailed);
  }
  try {
    if (document.pages.count == 0) {
      throw ServerFailure(AppTexts.pdfNoText);
    }
    final text = PdfTextExtractor(document)
        .extractText(
          startPageIndex: 0,
          endPageIndex: document.pages.count - 1,
        )
        .trim();
    if (text.isEmpty) {
      throw ServerFailure(AppTexts.pdfNoText);
    }
    return text;
  } finally {
    document.dispose();
  }
}
