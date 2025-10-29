import 'package:equatable/equatable.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/popular_content_model.dart';
import 'package:liste/screens/listener_flow/user_home_tab/data/models/search_responce.dart';

class FavEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class ToggleFavEvent extends FavEvent {
  final EpisodeModel episode;
  final List<EpisodeModel> podcastSerisec;

  ToggleFavEvent( {required this.episode,required this.podcastSerisec,});

  @override
  List<Object?> get props => [episode];
}

class GetAllFav extends FavEvent {
  @override
  List<Object?> get props => [];
}
