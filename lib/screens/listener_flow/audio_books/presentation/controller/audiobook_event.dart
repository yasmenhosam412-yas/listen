part of 'audiobook_bloc.dart';

@immutable
sealed class AudiobookEvent {}

class GetAudioBooks extends AudiobookEvent {}
