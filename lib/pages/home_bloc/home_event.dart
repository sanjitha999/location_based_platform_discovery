part of 'home_bloc.dart';

@immutable
abstract class HomeEvent {}

class InitialHomeEvent extends HomeEvent{}

class DestinationChangeEvent extends HomeEvent {
  final LatLng destination;

  DestinationChangeEvent({required this.destination});
}
