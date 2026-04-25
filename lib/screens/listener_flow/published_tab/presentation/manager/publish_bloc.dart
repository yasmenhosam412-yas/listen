import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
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
    on<GetAllPublishedEvent>((event, emit) async {
      emit(state.copyWith(requestState: RequestState.loading));
      
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      
      final response = await getAllPublishedUseCase.call(currentUserId: currentUserId);
      response.fold(
        (l) {
          emit(
            state.copyWith(
              requestState: RequestState.error,
              errorMessage: l.message,
            ),
          );
        },
        (r) {
          emit(
            state.copyWith(
              requestState: RequestState.loaded,
              publishedPodcasts: r,
            ),
          );
        },
      );
    });

    on<StaticsEvent>((event, emit) async {
      try {
        await staticsUSeCase.call(
          event.userId,
          event.uuid,
          event.field,
          username: event.username,
          rating: event.rate,
          comment: event.review,
          userID: event.userID,
          episode: event.episode,
        );
      } catch (e) {
        if (kDebugMode) {
          print(e);
        }
      }
    });

    on<ResetPublishEvent>((event, emit) => emit(PublishState()));
  }
}
