import 'package:equatable/equatable.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';

class FavState extends Equatable {
  final RequestState requestState;
  final List<String> favListUUIDS;
  final List<FavModel> favListEoisodes;
  final String? error;

  const FavState({
    this.requestState = RequestState.initial,
    this.favListUUIDS = const [],
    this.favListEoisodes = const [],
    this.error,
  });

  FavState copyWith({
    RequestState? requestState,
    List<String>? favListUUIDS,
    List<FavModel>? favListEoisodes,
    String? error,
  }) {
    return FavState(
      requestState: requestState ?? this.requestState,
      favListUUIDS: favListUUIDS ?? this.favListUUIDS,
      favListEoisodes: favListEoisodes ?? this.favListEoisodes,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [
        requestState,
        favListUUIDS,
        favListEoisodes,
        error,
      ];
}
