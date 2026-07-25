import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';

class ErrorsHandle {
  static String getErrorMessage(BuildContext context, String errorCode) {
    errorCode = errorCode.toLowerCase();

    if (errorCode.contains("invalid-email")) {
      return AppTexts.invalidEmail;
    } else if (errorCode.contains("wrong-password") ||
        errorCode.contains("invalid-credential") ||
        errorCode.contains("invalid-login-credentials")) {
      return AppTexts.wrongEmailPass;
    } else if (errorCode.contains("user-not-found")) {
      return AppTexts.userNotFound;
    } else if (errorCode.contains("email-already-in-use")) {
      return AppTexts.emailAlreadyInUse;
    } else if (errorCode.contains("operation-not-allowed")) {
      return AppTexts.operationNotAllowed;
    } else if (errorCode.contains("weak-password")) {
      return AppTexts.weakPassword;
    } else if (errorCode.contains("too-many-requests") ||
        errorCode.contains("rate_limit")) {
      return AppTexts.rateLimitExceeded;
    } else if (errorCode.contains("network-request-failed") ||
        errorCode.contains("unavailable") ||
        errorCode.contains("timeout") ||
        errorCode.contains("socketexception") ||
        errorCode.contains("failed host lookup") ||
        errorCode.contains("connection abort") ||
        errorCode.contains("connection reset") ||
        errorCode.contains("network is unreachable") ||
        errorCode.contains("software caused connection") ||
        (errorCode.contains("network") && !errorCode.contains("malformed"))) {
      return AppTexts.noInternet;
    } else if (errorCode.contains("malformed")) {
      return AppTexts.invalidData;
    } else {
      return AppTexts.unexpectedError;
    }
  }
}
