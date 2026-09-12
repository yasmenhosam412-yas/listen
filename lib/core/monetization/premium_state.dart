import 'package:equatable/equatable.dart';
import 'package:liste/core/monetization/monetization_config.dart';

class PremiumState extends Equatable {
  const PremiumState({
    required this.isPremium,
    required this.isLoading,
    required this.purchasePending,
    this.activeProductId,
    this.expiresAt,
    this.paymentSource,
    this.cancelsAtPeriodEnd = false,
    this.error,
  });

  factory PremiumState.initial() => PremiumState(
        isPremium: MonetizationConfig.allFree,
        isLoading: !MonetizationConfig.allFree,
        purchasePending: false,
      );

  final bool isPremium;
  final bool isLoading;
  final bool purchasePending;
  final String? activeProductId;
  final DateTime? expiresAt;
  final String? paymentSource;
  final bool cancelsAtPeriodEnd;
  final String? error;

  bool get isPaymob => paymentSource == 'paymob';

  /// Paymob (or unset) subscriptions can be cancelled in-app.
  bool get canCancelInApp =>
      isPremium &&
      !cancelsAtPeriodEnd &&
      (isPaymob || paymentSource == null || paymentSource!.trim().isEmpty);

  PremiumState copyWith({
    bool? isPremium,
    bool? isLoading,
    bool? purchasePending,
    String? activeProductId,
    DateTime? expiresAt,
    String? paymentSource,
    bool? cancelsAtPeriodEnd,
    String? error,
    bool clearError = false,
    bool clearActiveProduct = false,
    bool clearExpiry = false,
    bool clearPaymentSource = false,
  }) {
    return PremiumState(
      isPremium: isPremium ?? this.isPremium,
      isLoading: isLoading ?? this.isLoading,
      purchasePending: purchasePending ?? this.purchasePending,
      activeProductId: clearActiveProduct
          ? null
          : (activeProductId ?? this.activeProductId),
      expiresAt: clearExpiry ? null : (expiresAt ?? this.expiresAt),
      paymentSource: clearPaymentSource
          ? null
          : (paymentSource ?? this.paymentSource),
      cancelsAtPeriodEnd: cancelsAtPeriodEnd ?? this.cancelsAtPeriodEnd,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
        isPremium,
        isLoading,
        purchasePending,
        activeProductId,
        expiresAt,
        paymentSource,
        cancelsAtPeriodEnd,
        error,
      ];
}
