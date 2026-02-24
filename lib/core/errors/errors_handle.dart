import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';

class ErrorsHandle {
  static String getErrorMessage(BuildContext context, String errorCode) {
    errorCode = errorCode.toLowerCase();

    if (errorCode.contains("invalid-email")) {
      return AppTexts.invalidEmail;
    } else if (errorCode.contains("wrong-password")) {
      return AppTexts.wrongPassword;
    } else if (errorCode.contains("user-not-found")) {
      return AppTexts.userNotFound;
    } else if (errorCode.contains("email-already-in-use")) {
      return AppTexts.emailAlreadyInUse;
    } else if (errorCode.contains("operation-not-allowed")) {
      return AppTexts.operationNotAllowed;
    } else if (errorCode.contains("weak-password")) {
      return AppTexts.weakPassword;
    } else if (errorCode.contains("malformed")) {
      return AppTexts.wrongEmailPass;
    } else {
      return AppTexts.unexpectedError;
    }
  }
}
