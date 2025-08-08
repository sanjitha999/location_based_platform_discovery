import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:maps_integration/pages/home_screen.dart';
import 'package:meta/meta.dart';

part 'home_event.dart';

part 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  HomeBloc() : super(HomeInitial()) {
    on<InitialHomeEvent>(_onInitialHomeEvent);
    on<DestinationChangeEvent>(_onDestinationChangeEvent);
  }

  Future<void> _onInitialHomeEvent(
      InitialHomeEvent event, Emitter<HomeState> emit) async {
    LatLng destination = Locations.tirupati.latLng;
    emit(ContentState(destination: destination));
  }

  Future<void> _onDestinationChangeEvent(
      DestinationChangeEvent event, Emitter<HomeState> emit) async {
    emit(ContentState(destination: event.destination));
  }
}
