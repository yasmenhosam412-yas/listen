import 'package:equatable/equatable.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class PremiumState extends Equatable {
  const PremiumState({
    required this.isPremium,
    required this.isLoading,
    required this.purchasePending,
    required this.storeAvailable,
    required this.products,
    this.activeProductId,
    this.error,
  });

  factory PremiumState.initial() => const PremiumState(
    isPremium: false,
    isLoading: true,
    purchasePending: false,
    storeAvailable: true,
    products: [],
  );

  final bool isPremium;
  final bool isLoading;
  final bool purchasePending;
  final bool storeAvailable;
  final List<ProductDetails> products;
  final String? activeProductId;
  final String? error;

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
    String? error,
    bool clearError = false,
    bool clearActiveProduct = false,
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
    error,
  ];
}
