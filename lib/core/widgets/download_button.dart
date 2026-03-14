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

  const DownloadButton({
    required this.fileUrl,
    required this.fileName,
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        tooltip: AppTexts.downloadEpisode,
        onPressed: () => _downloadFile(context),
        icon: const Icon(Icons.download, color: AppColors.primary2, size: 24),
      ),
    );
  }
}
