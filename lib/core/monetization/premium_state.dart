import 'package:equatable/equatable.dart';
import 'package:liste/core/monetization/monetization_config.dart';

class PremiumState extends Equatable {
  const PremiumState({
    required this.isPremium,
    required this.isLoading,
  });

  factory PremiumState.initial() => PremiumState(
        isPremium: MonetizationConfig.allFree ||
            !MonetizationConfig.subscriptionsEnabled,
        isLoading: false,
      );

  final bool isPremium;
  final bool isLoading;

  PremiumState copyWith({
    bool? isPremium,
    bool? isLoading,
  }) {
    return PremiumState(
      isPremium: isPremium ?? this.isPremium,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [isPremium, isLoading];
}
