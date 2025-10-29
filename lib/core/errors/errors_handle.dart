import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';

class ErrorsHandle {
  static String getErrorMessage(BuildContext context, String errorCode) {
    errorCode = errorCode.toLowerCase();

    if (errorCode.contains("invalid-email")) {
      return AppTexts.invalid_email;
    } else if (errorCode.contains("wrong-password")) {
      return AppTexts.wrong_password;
    } else if (errorCode.contains("user-not-found")) {
      return AppTexts.user_not_found;
    } else if (errorCode.contains("email-already-in-use")) {
      return AppTexts.email_already_in_use;
    } else if (errorCode.contains("operation-not-allowed")) {
      return AppTexts.operation_not_allowed;
    } else if (errorCode.contains("weak-password")) {
      return AppTexts.weak_password;
    } else if (errorCode.contains("malformed")) {
      return AppTexts.wrongEmailPass;
    } else {
      return AppTexts.unexpected_error;
    }
  }
}
