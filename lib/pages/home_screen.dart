import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:maps_integration/pages/home_bloc/home_bloc.dart';
import 'package:maps_integration/pages/map_page.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          if (state is ContentState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: MediaQuery.of(context).size.height / 4,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: Colors.orange,
                    // borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Center(
                        child: SizedBox(
                          child: _buildDestinationChips(context),
                        ),
                      ),
                    ),
                  ),
                ),
                Container(
                  height: 20,
                  width: double.infinity,
                  color: Colors.orange,
                ),
                Expanded(
                  child: MapPage(
                      destination: state.destination,
                      key: ValueKey(state.destination)),
                ),
              ],
            );
          } else {
            return const SizedBox();
          }
        },
      ),
    );
  }

  Widget _buildDestinationChips(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(30),
      child: Wrap(
        alignment: WrapAlignment.spaceEvenly,
        spacing: 12, // Horizontal spacing between chips
        runSpacing: 20, // Vertical spacing between lines of chips
        children: List.generate(Locations.values.length, (index) {
          final location = Locations.values[index];

          return GestureDetector(
            onTap: () {
              print("tapping ${location.name}");
              // Navigate to MapPage with the selected location
              BlocProvider.of<HomeBloc>(context)
                  .add(DestinationChangeEvent(destination: location.latLng));
            },
            child: Container(
              // width: 75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              // Chip color
              alignment: Alignment.center,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  textAlign: TextAlign.center,
                  location.locationName,
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

enum Locations {
  tirupati, // Index 0
  cochin, // Index 1
  mysore, // Index 2
  mumbai, // Index 3
  // hundredKm, // Index 4
}

extension LocationExtension on Locations {
  LatLng get latLng {
    switch (this) {
      case Locations.tirupati:
        return const LatLng(13.6324, 79.5435); // Tirupati Airport
      case Locations.cochin:
        return const LatLng(10.1518, 76.4019); // Cochin Airport
      case Locations.mysore:
        return const LatLng(12.2958, 76.6394); // Mysore
      case Locations.mumbai:
        return const LatLng(19.0896, 72.8656); // Mumbai Airport
      // case Locations.hundredKm:
      //   return LatLng(13.1969, 78.6303); // Location 100km
      default:
        throw Exception("Location not found");
    }
  }

  String get locationName {
    switch (this) {
      case Locations.tirupati:
        return "Tirupati Airport";
      case Locations.cochin:
        return "Cochin Airport";
      case Locations.mysore:
        return "Mysore";
      case Locations.mumbai:
        return "Mumbai Airport";
      // case Locations.hundredKm:
      //   return "100km Location";
      default:
        throw Exception("Location not found");
    }
  }
}
