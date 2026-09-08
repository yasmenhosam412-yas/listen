import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/services/supabase_bootstrap.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PaymobCheckoutSession {
  const PaymobCheckoutSession({
    required this.checkoutUrl,
    required this.specialReference,
    required this.intentionId,
    required this.clientSecret,
    required this.productId,
  });

  final String checkoutUrl;
  final String specialReference;
  final String intentionId;
  final String clientSecret;
  final String productId;
}

class PaymobCancelResult {
  const PaymobCancelResult({
    required this.isPremium,
    required this.cancelsAtPeriodEnd,
    this.expiresAt,
  });

  final bool isPremium;
  final bool cancelsAtPeriodEnd;
  final DateTime? expiresAt;
}

class PaymobConfirmResult {
  const PaymobConfirmResult({
    required this.isPremium,
    this.productId,
    this.expiresAt,
    this.pending = false,
    this.reason,
  });

  final bool isPremium;
  final String? productId;
  final DateTime? expiresAt;
  final bool pending;
  final String? reason;
}

void paymobLog(String message, [Object? extra]) {
  debugPrint(extra == null ? '[PAYMOB] $message' : '[PAYMOB] $message | $extra');
}

class PaymobException implements Exception {
  const PaymobException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract final class PaymobService {
  static const _functionName = MonetizationConfig.paymobFunctionName;

  static Future<PaymobCheckoutSession> createIntention({
    required String productId,
    String? phone,
    String? firstName,
    String? lastName,
    String? email,
  }) async {
    paymobLog('create intention product=$productId');
    final data = await _invoke({
      'action': 'create',
      'productId': productId,
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone,
      if (firstName != null && firstName.trim().isNotEmpty)
        'firstName': firstName.trim(),
      if (lastName != null && lastName.trim().isNotEmpty)
        'lastName': lastName.trim(),
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
    });

    final clientSecret = (data['clientSecret'] ?? '').toString();
    final publicKey = (data['publicKey'] ?? MonetizationConfig.paymobPublicKey)
        .toString();
    final specialReference = (data['specialReference'] ?? '').toString();
    final intentionId = (data['intentionId'] ?? '').toString();
    paymobLog(
      'intention ok ref=$specialReference id=$intentionId secretLen=${clientSecret.length}',
    );
    if (clientSecret.isEmpty || publicKey.isEmpty) {
      throw const PaymobException('paymob_not_configured');
    }

    final checkoutUrl = Uri.https(
      MonetizationConfig.paymobCheckoutHost,
      '/unifiedcheckout/',
      {'publicKey': publicKey, 'clientSecret': clientSecret},
    ).toString();

    return PaymobCheckoutSession(
      checkoutUrl: checkoutUrl,
      specialReference: specialReference,
      intentionId: intentionId,
      clientSecret: clientSecret,
      productId: productId,
    );
  }

  static Future<PaymobCancelResult> cancel() async {
    paymobLog('cancel subscription');
    final data = await _invoke({'action': 'cancel'});
    final result = PaymobCancelResult(
      isPremium: data['isPremium'] == true,
      cancelsAtPeriodEnd: data['cancelAtPeriodEnd'] == true ||
          data['cancelled'] == true,
      expiresAt: _parseDate(data['expiresAt']),
    );
    paymobLog(
      'cancel premium=${result.isPremium} until=${result.expiresAt} end=${result.cancelsAtPeriodEnd}',
    );
    return result;
  }

  static Future<PaymobConfirmResult> confirm({
    required String specialReference,
    String? intentionId,
    String? clientSecret,
    String? transactionId,
    String? productId,
  }) async {
    final data = await _invoke({
      'action': 'confirm',
      'specialReference': specialReference,
      if (intentionId != null && intentionId.isNotEmpty)
        'intentionId': intentionId,
      if (clientSecret != null && clientSecret.isNotEmpty)
        'clientSecret': clientSecret,
      if (transactionId != null && transactionId.isNotEmpty)
        'transactionId': transactionId,
      if (productId != null && productId.isNotEmpty) 'productId': productId,
    });
    final result = PaymobConfirmResult(
      isPremium: data['isPremium'] == true,
      productId: (data['productId'] as String?)?.trim(),
      expiresAt: _parseDate(data['expiresAt']),
      pending: data['pending'] == true,
      reason: (data['reason'] ?? data['error'] ?? data['paymobStatus'])
          ?.toString(),
    );
    paymobLog(
      'confirm premium=${result.isPremium} pending=${result.pending} reason=${result.reason}',
    );
    return result;
  }

  static String? checkoutOutcome(Uri? uri) {
    if (uri == null) return null;
    final params = _allParams(uri);
    final host = uri.host.toLowerCase();
    final path = uri.path.toLowerCase();
    final isReturn = (uri.scheme == MonetizationConfig.paymobReturnScheme &&
            uri.host == MonetizationConfig.paymobReturnHost) ||
        path.contains('paymob-return') ||
        path.endsWith('/paymob/return') ||
        (host.contains('supabase.co') &&
            path.contains('functions/v1/paymob'));
    if (!isReturn) return null;
    if (_truthy(params['success']) ||
        (params['txn_response_code'] ?? '').toLowerCase() == 'approved') {
      return 'success';
    }
    if (params.containsKey('success') && !_truthy(params['success'])) {
      return 'failure';
    }
    return 'success';
  }

  static Map<String, String> _allParams(Uri uri) {
    final params = Map<String, String>.from(uri.queryParameters);
    var fragment = uri.fragment.trim();
    if (fragment.startsWith('/')) {
      final fragUri = Uri.tryParse('https://paymob.local$fragment');
      if (fragUri != null) params.addAll(fragUri.queryParameters);
    } else if (fragment.contains('=')) {
      if (fragment.startsWith('?')) fragment = fragment.substring(1);
      params.addAll(Uri.splitQueryString(fragment));
    }
    return params;
  }

  static String? transactionIdFrom(Uri? uri) {
    if (uri == null) return null;
    final params = _allParams(uri);
    final id = params['id'] ?? params['transaction_id'];
    if (id == null || id.trim().isEmpty) return null;
    return id.trim();
  }

  static String? failureReasonFrom(Uri? uri) {
    if (uri == null) return null;
    final params = _allParams(uri);
    final parts = <String>[];
    for (final key in [
      'success',
      'pending',
      'error_occured',
      'txn_response_code',
      'acq_response_code',
      'data.message',
      'message',
      'id',
      'merchant_order_id',
    ]) {
      final value = params[key] ?? params[key.replaceAll('.', '_')];
      if (value != null && value.trim().isNotEmpty) {
        parts.add('$key=$value');
      }
    }
    if (parts.isEmpty) return null;
    return parts.join(' ');
  }

  static String normalizePhone(String raw) {
    var digits = raw.replaceAll(RegExp(r'[^\d+]'), '');
    if (digits.startsWith('00')) digits = '+${digits.substring(2)}';
    if (digits.startsWith('0') && !digits.startsWith('00')) {
      digits = '+20${digits.substring(1)}';
    } else if (digits.startsWith('1') && digits.length == 10) {
      digits = '+20$digits';
    } else if (!digits.startsWith('+') && digits.startsWith('20')) {
      digits = '+$digits';
    }
    return digits;
  }

  static bool isValidPhone(String raw) {
    final phone = normalizePhone(raw);
    return RegExp(r'^\+20(10|11|12|15)\d{8}$').hasMatch(phone);
  }

  static Future<Map<String, dynamic>> _invoke(Map<String, dynamic> body) async {
    if (!isSupabaseReady) {
      paymobLog('supabase not ready');
      throw const PaymobException('paymob_not_configured');
    }
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      paymobLog('missing firebase id token');
      throw const PaymobException('paymob_sign_in_required');
    }

    paymobLog('invoke $_functionName action=${body['action']}');
    late final FunctionResponse response;
    try {
      response = await Supabase.instance.client.functions.invoke(
        _functionName,
        body: body,
        headers: {
          'Authorization': 'Bearer $idToken',
          'x-firebase-authorization': 'Bearer $idToken',
        },
      );
    } on FunctionException catch (e) {
      final details = _stringify(e.details);
      paymobLog('function exception status=${e.status}', details);
      throw PaymobException(
        _errorMessage(e.details, fallback: 'paymob_failed: ${e.status} $details'),
      );
    } catch (e, st) {
      paymobLog('invoke crashed', '$e\n$st');
      throw PaymobException(e.toString());
    }

    paymobLog('invoke status=${response.status} data=${_stringify(response.data)}');
    final data = _asMap(response.data);
    if (data == null) {
      throw PaymobException('paymob_failed: ${_stringify(response.data)}');
    }
    if (data['success'] == false) {
      final error = (data['error'] ?? data['reason'] ?? 'paymob_failed').toString();
      paymobLog('invoke returned success=false', error);
      throw PaymobException(error);
    }
    return data;
  }

  static Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw, isUtc: true).toLocal();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw)?.toLocal();
    }
    return null;
  }

  static bool _truthy(String? value) {
    final v = (value ?? '').trim().toLowerCase();
    return v == 'true' || v == '1' || v == 'yes' || v == 't';
  }

  static String _stringify(dynamic value, [int max = 1200]) {
    if (value == null) return 'null';
    try {
      final text = value is String ? value : jsonEncode(value);
      if (text.length <= max) return text;
      return '${text.substring(0, max)}…';
    } catch (_) {
      final text = value.toString();
      if (text.length <= max) return text;
      return '${text.substring(0, max)}…';
    }
  }

  static String _errorMessage(dynamic details, {required String fallback}) {
    if (details is Map) {
      final error = details['error'] ?? details['message'] ?? details['reason'];
      if (error != null && error.toString().trim().isNotEmpty) {
        return error.toString();
      }
      return _stringify(details);
    }
    if (details is String && details.trim().isNotEmpty) return details;
    if (details != null) return _stringify(details);
    return fallback;
  }
}
