import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'monetization_config.dart';
import 'paymob_service.dart';
import 'premium_state.dart';

/// Premium entitlement via Paymob (no Google Play / App Store IAP).
class PremiumCubit extends Cubit<PremiumState> {
  PremiumCubit({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        super(PremiumState.initial());

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  StreamSubscription<User?>? _authSub;
  SharedPreferences? _prefs;

  static const _kPremium = 'rawi_is_premium';
  static const _kProduct = 'rawi_premium_product_id';
  static const _kExpires = 'rawi_premium_expires_at';
  static const _kSource = 'rawi_premium_source';
  static const _kPhone = 'rawi_premium_phone';
  static const _kCancelAtEnd = 'rawi_premium_cancel_at_end';

  Future<void> init() async {
    if (MonetizationConfig.allFree) {
      if (!isClosed) {
        emit(state.copyWith(isPremium: true, isLoading: false));
      }
      return;
    }

    _prefs = await SharedPreferences.getInstance();
    _authSub ??= _auth.authStateChanges().listen((_) {
      unawaited(_syncForCurrentUser());
    });
    await _syncForCurrentUser();
    if (!isClosed) {
      emit(state.copyWith(isLoading: false));
    }
  }

  Future<void> onLogout() async {
    if (isClosed) return;
    if (MonetizationConfig.allFree) {
      emit(
        PremiumState.initial().copyWith(
          isPremium: true,
          isLoading: false,
        ),
      );
      return;
    }
    emit(PremiumState.initial().copyWith(isLoading: false));
  }

  String? get savedPhone => _prefs?.getString(_phoneKey());

  Future<void> savePhone(String phone) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setString(_phoneKey(), PaymobService.normalizePhone(phone));
  }

  Future<PaymobCheckoutSession?> createPaymobSession({
    required String productId,
    String? phone,
    String? firstName,
    String? email,
  }) async {
    if (state.purchasePending) return null;
    emit(state.copyWith(purchasePending: true, clearError: true));
    try {
      final user = _auth.currentUser;
      final resolvedPhone = (phone ?? user?.phoneNumber ?? '').trim();
      if (resolvedPhone.isNotEmpty) await savePhone(resolvedPhone);
      return await PaymobService.createIntention(
        productId: productId,
        phone: resolvedPhone,
        firstName: firstName ?? user?.displayName,
        email: email ?? user?.email,
      );
    } on PaymobException catch (e) {
      paymobLog('create session failed', e.message);
      if (!isClosed) {
        emit(state.copyWith(purchasePending: false, error: e.message));
      }
      return null;
    } catch (e, st) {
      paymobLog('create session crashed', '$e\n$st');
      if (!isClosed) {
        emit(state.copyWith(purchasePending: false, error: e.toString()));
      }
      return null;
    }
  }

  Future<void> confirmPaymobPayment(
    PaymobCheckoutSession session, {
    String? transactionId,
    bool silentIfUnpaid = false,
  }) async {
    paymobLog(
      'confirm start ref=${session.specialReference} txn=$transactionId silent=$silentIfUnpaid',
    );
    try {
      PaymobConfirmResult? result;
      final attempts = silentIfUnpaid ? 3 : 10;
      for (var attempt = 0; attempt < attempts; attempt++) {
        result = await PaymobService.confirm(
          specialReference: session.specialReference,
          intentionId: session.intentionId,
          clientSecret: session.clientSecret,
          transactionId: transactionId,
          productId: session.productId,
        );
        if (result.isPremium) break;
        paymobLog(
          'confirm attempt ${attempt + 1}/$attempts pending reason=${result.reason}',
        );
        await Future<void>.delayed(
          Duration(milliseconds: (silentIfUnpaid ? 400 : 900) * (attempt + 1)),
        );
      }
      if (result == null || !result.isPremium) {
        await _syncRemotePremium();
        if (state.isPremium) {
          if (!isClosed) {
            emit(state.copyWith(purchasePending: false, clearError: true));
          }
          return;
        }
        if (silentIfUnpaid) {
          paymobLog('confirm unpaid, staying silent reason=${result?.reason}');
          return;
        }
        final error = (result?.reason?.trim().isNotEmpty == true)
            ? result!.reason!
            : 'paymob_pending';
        paymobLog('confirm unpaid', error);
        if (!isClosed) {
          emit(
            state.copyWith(
              purchasePending: false,
              error: error,
            ),
          );
        }
        return;
      }
      await _grantPremium(
        productId: result.productId ?? session.productId,
        expiresAt: result.expiresAt ??
            DateTime.now().add(
              MonetizationConfig.premiumDurationFor(session.productId),
            ),
        source: 'paymob',
      );
    } on PaymobException catch (e) {
      paymobLog('confirm failed', e.message);
      if (!isClosed) {
        emit(state.copyWith(purchasePending: false, error: e.message));
      }
    } catch (e, st) {
      paymobLog('confirm crashed', '$e\n$st');
      if (!isClosed) {
        emit(state.copyWith(purchasePending: false, error: e.toString()));
      }
    }
  }

  void cancelPendingPurchase() {
    if (isClosed) return;
    emit(state.copyWith(purchasePending: false, clearError: true));
  }

  Future<bool> cancelSubscription() async {
    if (!state.isPremium || state.purchasePending) return false;
    if (!state.canCancelInApp) return false;
    emit(state.copyWith(purchasePending: true, clearError: true));
    try {
      final result = await PaymobService.cancel();
      final expiresAt = result.expiresAt ?? state.expiresAt;
      await _persist(
        isPremium: true,
        productId: state.activeProductId,
        expiresAt: expiresAt,
        source: state.paymentSource ?? 'paymob',
        cancelsAtPeriodEnd: true,
      );
      if (isClosed) return true;
      emit(
        state.copyWith(
          isPremium: true,
          expiresAt: expiresAt,
          cancelsAtPeriodEnd: true,
          purchasePending: false,
          isLoading: false,
          clearError: true,
        ),
      );
      return true;
    } on PaymobException catch (e) {
      paymobLog('cancel failed', e.message);
      if (!isClosed) {
        emit(state.copyWith(purchasePending: false, error: e.message));
      }
      return false;
    } catch (e, st) {
      paymobLog('cancel crashed', '$e\n$st');
      if (!isClosed) {
        emit(state.copyWith(purchasePending: false, error: e.toString()));
      }
      return false;
    }
  }

  Future<void> _syncForCurrentUser() async {
    final cached = _readCached();
    emit(
      state.copyWith(
        isPremium: cached.isPremium,
        activeProductId: cached.productId,
        expiresAt: cached.expiresAt,
        paymentSource: cached.source,
        cancelsAtPeriodEnd: cached.cancelsAtPeriodEnd,
        isLoading: true,
        clearError: true,
        clearActiveProduct: cached.productId == null,
        clearExpiry: cached.expiresAt == null,
        clearPaymentSource: cached.source == null,
      ),
    );
    await _syncRemotePremium();
    if (!isClosed) emit(state.copyWith(isLoading: false));
  }

  Future<void> _syncRemotePremium() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      final data = doc.data();
      if (data == null) return;
      final expiresAt = _dateFrom(data['premiumExpiresAt']);
      final active = data['isPremium'] == true &&
          (expiresAt == null || expiresAt.isAfter(DateTime.now()));
      final cancelsAtPeriodEnd = data['premiumCancelAtPeriodEnd'] == true;
      if (active) {
        await _grantPremium(
          productId: (data['premiumProductId'] as String?) ??
              MonetizationConfig.monthlyProductId,
          expiresAt: expiresAt,
          source: (data['premiumSource'] as String?) ?? 'paymob',
          cancelsAtPeriodEnd: cancelsAtPeriodEnd,
        );
      } else if ((data['premiumSource'] as String?) == 'paymob') {
        await _persist(
          isPremium: false,
          productId: null,
          expiresAt: null,
          source: null,
          cancelsAtPeriodEnd: false,
        );
        if (!isClosed) {
          emit(
            state.copyWith(
              isPremium: false,
              cancelsAtPeriodEnd: false,
              clearActiveProduct: true,
              clearExpiry: true,
              clearPaymentSource: true,
            ),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Premium Firestore sync failed: $e');
    }
  }

  Future<void> _grantPremium({
    required String? productId,
    DateTime? expiresAt,
    String source = 'paymob',
    bool cancelsAtPeriodEnd = false,
  }) async {
    final resolvedExpiry = expiresAt ??
        DateTime.now().add(
          MonetizationConfig.premiumDurationFor(
            productId ?? MonetizationConfig.monthlyProductId,
          ),
        );
    await _persist(
      isPremium: true,
      productId: productId,
      expiresAt: resolvedExpiry,
      source: source,
      cancelsAtPeriodEnd: cancelsAtPeriodEnd,
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        isPremium: true,
        activeProductId: productId,
        expiresAt: resolvedExpiry,
        paymentSource: source,
        cancelsAtPeriodEnd: cancelsAtPeriodEnd,
        purchasePending: false,
        isLoading: false,
        clearError: true,
      ),
    );
  }

  ({
    bool isPremium,
    String? productId,
    DateTime? expiresAt,
    String? source,
    bool cancelsAtPeriodEnd,
  }) _readCached() {
    final prefs = _prefs;
    if (prefs == null) {
      return (
        isPremium: false,
        productId: null,
        expiresAt: null,
        source: null,
        cancelsAtPeriodEnd: false,
      );
    }
    final source = prefs.getString(_sourceKey());
    final expiresAt = _millisToDate(prefs.getInt(_expiresKey()));
    var isPremium = prefs.getBool(_premiumKey()) ?? false;
    var cancelsAtPeriodEnd = prefs.getBool(_cancelAtEndKey()) ?? false;
    if (isPremium && expiresAt != null && expiresAt.isBefore(DateTime.now())) {
      isPremium = false;
      cancelsAtPeriodEnd = false;
    }
    return (
      isPremium: isPremium,
      productId: prefs.getString(_productKey()),
      expiresAt: expiresAt,
      source: source,
      cancelsAtPeriodEnd: cancelsAtPeriodEnd,
    );
  }

  Future<void> _persist({
    required bool isPremium,
    String? productId,
    DateTime? expiresAt,
    String? source,
    bool cancelsAtPeriodEnd = false,
  }) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setBool(_premiumKey(), isPremium);
    await prefs.setBool(_kPremium, isPremium);
    await prefs.setBool(_cancelAtEndKey(), cancelsAtPeriodEnd);
    if (productId == null || productId.isEmpty) {
      await prefs.remove(_productKey());
      await prefs.remove(_kProduct);
    } else {
      await prefs.setString(_productKey(), productId);
      await prefs.setString(_kProduct, productId);
    }
    if (expiresAt == null) {
      await prefs.remove(_expiresKey());
    } else {
      await prefs.setInt(_expiresKey(), expiresAt.millisecondsSinceEpoch);
    }
    if (source == null || source.isEmpty) {
      await prefs.remove(_sourceKey());
    } else {
      await prefs.setString(_sourceKey(), source);
    }
  }

  String _uidSuffix() => _auth.currentUser?.uid ?? 'anon';

  String _premiumKey() => '${_kPremium}_${_uidSuffix()}';

  String _productKey() => '${_kProduct}_${_uidSuffix()}';

  String _expiresKey() => '${_kExpires}_${_uidSuffix()}';

  String _sourceKey() => '${_kSource}_${_uidSuffix()}';

  String _cancelAtEndKey() => '${_kCancelAtEnd}_${_uidSuffix()}';

  String _phoneKey() => '${_kPhone}_${_uidSuffix()}';

  DateTime? _dateFrom(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw, isUtc: true).toLocal();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return DateTime.tryParse(raw)?.toLocal();
    }
    return null;
  }

  DateTime? _millisToDate(int? millis) {
    if (millis == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  @override
  Future<void> close() {
    _authSub?.cancel();
    return super.close();
  }
}
