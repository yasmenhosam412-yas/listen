import 'dart:async';

import 'package:liste/core/errors/network_error_flags.dart'
    if (dart.library.html) 'package:liste/core/errors/network_error_flags_stub.dart';

abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

Failure failureFromException(Object error) {
  if (error is Failure) return error;
  if (error is TimeoutException) {
    return const NetworkFailure('Request timed out');
  }
  if (isIoNetworkError(error)) {
    return const NetworkFailure();
  }
  return ServerFailure(error.toString());
}
