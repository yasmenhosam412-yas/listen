import 'dart:io';

bool isIoNetworkError(Object error) {
  return error is SocketException ||
      error is HttpException ||
      error is HandshakeException ||
      error is TlsException ||
      error is CertificateException;
}
