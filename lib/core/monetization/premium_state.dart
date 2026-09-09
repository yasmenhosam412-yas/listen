import 'package:equatable/equatable.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:liste/core/monetization/monetization_config.dart';

class PremiumState extends Equatable {
  const PremiumState({
    required this.isPremium,
    required this.isLoading,
    required this.purchasePending,
    required this.storeAvailable,
    required this.products,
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
    storeAvailable: true,
    products: const [],
  );

  final bool isPremium;
  final bool isLoading;
  final bool purchasePending;
  final bool storeAvailable;
  final List<ProductDetails> products;
  final String? activeProductId;
  final DateTime? expiresAt;
  final String? paymentSource;
  final bool cancelsAtPeriodEnd;
  final String? error;

  bool get isPaymob => paymentSource == 'paymob';

  bool get canCancelInApp =>
      isPremium &&
      !cancelsAtPeriodEnd &&
      (isPaymob || paymentSource == null || paymentSource!.trim().isEmpty);

  ProductDetails? get monthly => _productById(
    products,
    (id) => id.contains('monthly'),
  );

  ProductDetails? get yearly => _productById(
    products,
    (id) => id.contains('yearly') || id.contains('annual'),
  );

  PremiumState copyWith({
    bool? isPremium,
    bool? isLoading,
    bool? purchasePending,
    bool? storeAvailable,
    List<ProductDetails>? products,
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
      storeAvailable: storeAvailable ?? this.storeAvailable,
      products: products ?? this.products,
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

  static ProductDetails? _productById(
    List<ProductDetails> products,
    bool Function(String id) match,
  ) {
    for (final product in products) {
      if (match(product.id)) return product;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    isPremium,
    isLoading,
    purchasePending,
    storeAvailable,
    products,
    activeProductId,
    expiresAt,
    paymentSource,
    cancelsAtPeriodEnd,
    error,
  ];
}
