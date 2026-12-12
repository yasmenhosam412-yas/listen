import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/monetization_config.dart';
import 'package:liste/core/monetization/premium_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PremiumCubit extends Cubit<PremiumState> {
  PremiumCubit() : super(PremiumState.initial()) {
    _load();
  }

  static const _premiumKey = 'rawi_listener_core_premium';

  /// Non-core features stay unlocked while selling listener core only.
  bool get unlocksNonCore {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled ||
        MonetizationConfig.sellListenerCoreOnly) {
      return true;
    }
    return state.isPremium;
  }

  Future<void> _load() async {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled) {
      emit(const PremiumState(isPremium: true, isLoading: false));
      return;
    }
    emit(state.copyWith(isLoading: true));
    final prefs = await SharedPreferences.getInstance();
    final premium = prefs.getBool(_premiumKey) ?? false;
    if (isClosed) return;
    emit(PremiumState(isPremium: premium, isLoading: false));
  }

  Future<void> activatePremium() async {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumKey, true);
    if (isClosed) return;
    emit(const PremiumState(isPremium: true, isLoading: false));
  }

  Future<void> clearPremium() async {
    if (MonetizationConfig.allFree ||
        !MonetizationConfig.subscriptionsEnabled) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumKey, false);
    if (isClosed) return;
    emit(const PremiumState(isPremium: false, isLoading: false));
  }

  void onLogout() {
    if (isClosed) return;
    // Keep local entitlement across logout; only reset loading flag.
    emit(PremiumState(isPremium: state.isPremium, isLoading: false));
  }
}
