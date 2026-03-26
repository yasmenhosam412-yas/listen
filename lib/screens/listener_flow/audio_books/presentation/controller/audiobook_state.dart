part of 'audiobook_bloc.dart';

@immutable
sealed class AudiobookState {}

final class AudiobookInitial extends AudiobookState {}
final class AudiobookLoading extends AudiobookState {}
final class AudiobookLoaded extends AudiobookState {
  final List<BooksEntity> books;

  AudiobookLoaded(this.books);
}
final class AudiobookError extends AudiobookState {
  final String error;

  AudiobookError({required this.error});
}
