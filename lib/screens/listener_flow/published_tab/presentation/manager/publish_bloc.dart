import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:liste/core/utils/bloc_enum.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/use_cases/get_published_usecase.dart';
import 'package:liste/screens/listener_flow/published_tab/domain/use_cases/statics_usecase.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_event.dart';
import 'package:liste/screens/listener_flow/published_tab/presentation/manager/publish_state.dart';

class PublishBloc extends Bloc<PublishEvent, PublishState> {
  final GetAllPublishedUseCase getAllPublishedUseCase;
  final StaticsUSeCase staticsUSeCase;

  PublishBloc(this.getAllPublishedUseCase, this.staticsUSeCase)
    : super(PublishState()) {
    on<PublishEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));
      final response = await getAllPublishedUseCase.call();
      response.fold(
        (l) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              errorMessage: l.message,
            ),
          );
          return l.message;
        },
        (r) {
          emit(
            state.copyWith(
              requestState: RequestState.loaded,
              publishedEpisodes: r,
            ),
          );
          return r;
        },
      );
    });
    on<StaticsEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));
      final response = await staticsUSeCase.call(
        event.userId,
        event.uuid,
        event.field,
        username: event.username,
        rating: event.rate,
        comment: event.review,
      );
      response.fold(
        (l) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              errorMessage: l.message,
            ),
          );
          return l.message;
        },
        (r) {
          emit(state.copyWith(requestState: RequestState.loaded));
          return r;
        },
      );
    });
  }
}
