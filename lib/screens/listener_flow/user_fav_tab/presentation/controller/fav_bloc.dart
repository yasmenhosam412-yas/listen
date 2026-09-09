import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/data/models/fav_model.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/domian/usecases/get_user_favourites_usecases.dart';
import 'package:liste/screens/listener_flow/user_fav_tab/presentation/controller/fav_event.dart';

import '../../domian/usecases/toggle_fav_usecase.dart';
import 'fav_state.dart';

class FavBloc extends Bloc<FavEvent, FavState> {
  final GetUserFavouriteUseCase getUserFavouriteUseCase;
  final ToggleFavUseCase toggleFavUseCase;

  FavBloc(this.getUserFavouriteUseCase, this.toggleFavUseCase)
    : super(const FavState()) {
    on<GetAllFav>(_onGetAllFav);
    on<ToggleFavEvent>(_onToggleFav);
    on<ResetFavEvent>(_onResetFav);
  }

  void _onResetFav(ResetFavEvent event, Emitter<FavState> emit) {
    emit(const FavState());
  }

  Future<void> _onGetAllFav(GetAllFav event, Emitter<FavState> emit) async {
    emit(state.copyWith(requestState: RequestState.loading));

    final response = await getUserFavouriteUseCase.call();
    response.fold(
      (failure) => emit(
        state.copyWith(
          requestState: RequestState.error,
          error: failure.message,
        ),
      ),
      (episodes) => emit(
        state.copyWith(
          requestState: RequestState.loaded,
          favListEoisodes: episodes,
          favListUUIDS: episodes.map((e) => e.uuid ?? "").toList(),
        ),
      ),
    );
  }

  Future<void> _onToggleFav(
    ToggleFavEvent event,
    Emitter<FavState> emit,
  ) async {
    final originalState = state;
    final isRemoving = state.favListUUIDS.contains(event.episode.uuid);

    if (isRemoving) {
      final newEpisodes = List<FavModel>.from(state.favListEoisodes)
        ..removeWhere((e) => e.uuid == event.episode.uuid);
      final newUUIDs = List<String>.from(state.favListUUIDS)
        ..remove(event.episode.uuid);
      emit(
        state.copyWith(favListEoisodes: newEpisodes, favListUUIDS: newUUIDs),
      );
    } else {
      final favModel = FavModel(
        uuid: event.episode.uuid,
        audioUrl: event.episode.mediaUrl,
        imageUrl: event.episode.imageUrl,
        subtitle: event.episode.title,
        podcastSeries: event.podcastSerisec,
        description: event.episode.description,
        source: event.episode.source ?? '',
        seriesId: (event.episode.userId ?? '').trim().isNotEmpty
            ? event.episode.userId
            : event.episode.uuid,
        podcastName: event.episode.podcastName,
        categoryName: event.episode.categoryName,
      );

      final newEpisodes = List<FavModel>.from(state.favListEoisodes)
        ..add(favModel);
      final newUUIDs = List<String>.from(state.favListUUIDS)
        ..add(event.episode.uuid);
      emit(
        state.copyWith(favListEoisodes: newEpisodes, favListUUIDS: newUUIDs),
      );
    }

    final toggleResponse = await toggleFavUseCase.call(
      event.episode,
      event.podcastSerisec,
    );

    toggleResponse.fold(
      (failure) {
        emit(
          originalState.copyWith(
            requestState: RequestState.error,
            error: failure.message,
          ),
        );
      },
      (_) {
        if (state.requestState != RequestState.loaded) {
          emit(state.copyWith(requestState: RequestState.loaded));
        }
      },
    );
  }
}
