import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/toasts.dart';

class DownloadButton extends StatelessWidget {
  final String fileUrl;
  final String fileName;
  final bool compact;

  const DownloadButton({
    required this.fileUrl,
    required this.fileName,
    this.compact = false,
    super.key,
  });

  Future<void> _downloadFile(BuildContext context) async {
    bool loading = false;
    try {
      loading = true;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.primary2),
        ),
      );

      final response = await Dio().get<List<int>>(
        fileUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      if (context.mounted) {
        Navigator.of(context).pop();
        loading = false;
      }

      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) throw AppTexts.noDataReceived;

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: AppTexts.saveAs,
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['mp3', 'm4a', 'wav'],
        bytes: Uint8List.fromList(bytes),
      );

      if (savePath != null) {
        Toasts.displayToast(AppTexts.fileSavedSuccessfully);
      }
    } catch (e) {
      if (loading && context.mounted) {
        Navigator.of(context).pop();
      }
      Toasts.displayToast(AppTexts.downloadFailed(e.toString()));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _downloadFile(context),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.download_rounded, size: 18, color: AppColors.primary2),
                const SizedBox(width: 8),
                Text(
                  AppTexts.download,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F1419),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () {
            _downloadFile(context);
          },
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(Icons.download, color:  Colors.black87, size: 20),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          AppTexts.download,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
