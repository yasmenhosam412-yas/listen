import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'monetization_config.dart';
import 'premium_state.dart';

class PremiumCubit extends Cubit<PremiumState> {
  PremiumCubit({InAppPurchase? iap})
    : _iap = iap ?? InAppPurchase.instance,
      super(PremiumState.initial());

  final InAppPurchase _iap;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  SharedPreferences? _prefs;
  bool _handlingPurchases = false;

  static const _kPremium = 'rawi_is_premium';
  static const _kProduct = 'rawi_premium_product_id';

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final cachedPremium = _prefs?.getBool(_kPremium) ?? false;
    final cachedProduct = _prefs?.getString(_kProduct);
    emit(
      state.copyWith(
        isPremium: cachedPremium,
        activeProductId: cachedProduct,
        isLoading: true,
        clearError: true,
      ),
    );

    if (kIsWeb) {
      emit(state.copyWith(isLoading: false, storeAvailable: false));
      return;
    }

    final available = await _iap.isAvailable();
    if (!available) {
      emit(state.copyWith(isLoading: false, storeAvailable: false));
      return;
    }

    _purchaseSub ??= _iap.purchaseStream.listen(
      _onPurchaseUpdates,
      onError: (Object error) {
        if (isClosed) return;
        emit(
          state.copyWith(
            purchasePending: false,
            isLoading: false,
            error: error.toString(),
          ),
        );
      },
    );

    await loadProducts();
    await _syncExistingPurchases();
    if (!isClosed) {
      emit(state.copyWith(isLoading: false));
    }
  }

  Future<void> loadProducts() async {
    if (kIsWeb) return;
    try {
      final response = await _iap.queryProductDetails(
        MonetizationConfig.productIds,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          products: response.productDetails,
          storeAvailable: true,
          clearError: true,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(error: e.toString(), storeAvailable: true));
    }
  }

  Future<void> buy(ProductDetails product) async {
    if (state.purchasePending) return;
    emit(state.copyWith(purchasePending: true, clearError: true));
    try {
      final param = PurchaseParam(productDetails: product);
      final ok = await _iap.buyNonConsumable(purchaseParam: param);
      if (!ok && !isClosed) {
        emit(
          state.copyWith(
            purchasePending: false,
            error: 'purchase_unavailable',
          ),
        );
      }
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(purchasePending: false, error: e.toString()));
    }
  }

  Future<void> restore() async {
    emit(state.copyWith(purchasePending: true, clearError: true));
    try {
      await _iap.restorePurchases();
      await _syncExistingPurchases();
    } catch (e) {
      if (isClosed) return;
      emit(state.copyWith(purchasePending: false, error: e.toString()));
      return;
    }
    if (!isClosed) {
      emit(state.copyWith(purchasePending: false));
    }
  }

  Future<void> _syncExistingPurchases() async {
    if (kIsWeb) return;
    try {
      if (Platform.isAndroid) {
        final addition = _iap
            .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
        final response = await addition.queryPastPurchases();
        await _applyPurchases(response.pastPurchases, revokeIfEmpty: true);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Premium sync failed: $e');
    }
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> purchases) async {
    await _applyPurchases(purchases, revokeIfEmpty: false);
  }

  Future<void> _applyPurchases(
    List<PurchaseDetails> purchases, {
    required bool revokeIfEmpty,
  }) async {
    if (_handlingPurchases) return;
    _handlingPurchases = true;
    try {
      var foundPremium = false;
      String? productId;
      String? error;

      for (final purchase in purchases) {
        final isPremiumSku = MonetizationConfig.productIds.contains(
          purchase.productID,
        );
        if (purchase.status == PurchaseStatus.error) {
          error = purchase.error?.message ?? 'purchase_failed';
        } else if (purchase.status == PurchaseStatus.canceled) {
          error = null;
        } else if (isPremiumSku &&
            (purchase.status == PurchaseStatus.purchased ||
                purchase.status == PurchaseStatus.restored)) {
          foundPremium = true;
          productId = purchase.productID;
        }

        if (purchase.pendingCompletePurchase) {
          try {
            await _iap.completePurchase(purchase);
          } catch (e) {
            if (kDebugMode) debugPrint('completePurchase failed: $e');
          }
        }
      }

      if (isClosed) return;

      if (foundPremium) {
        await _persist(isPremium: true, productId: productId);
        emit(
          state.copyWith(
            isPremium: true,
            activeProductId: productId,
            purchasePending: false,
            isLoading: false,
            clearError: true,
          ),
        );
        return;
      }

      if (revokeIfEmpty) {
        await _persist(isPremium: false, productId: null);
        emit(
          state.copyWith(
            isPremium: false,
            purchasePending: false,
            isLoading: false,
            clearActiveProduct: true,
            clearError: true,
          ),
        );
        return;
      }

      emit(
        state.copyWith(
          purchasePending: false,
          isLoading: false,
          error: error,
          clearError: error == null,
        ),
      );
    } finally {
      _handlingPurchases = false;
    }
  }

  Future<void> _persist({required bool isPremium, String? productId}) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.setBool(_kPremium, isPremium);
    if (productId == null || productId.isEmpty) {
      await prefs.remove(_kProduct);
    } else {
      await prefs.setString(_kProduct, productId);
    }
  }

  @override
  Future<void> close() {
    _purchaseSub?.cancel();
    return super.close();
  }
}
