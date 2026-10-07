import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/monetization/premium_state.dart';

class PremiumCubit extends Cubit<PremiumState> {
  PremiumCubit() : super(PremiumState.initial());

  void onLogout() {
    if (isClosed) return;
    emit(PremiumState.initial());
  }
}
