import 'dart:math';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapUtils {
  double getZoomLevelForDistance(double distanceInKm) {
    // Known zoom levels at specific distances
    const double zoomFor10Km = 11;   // For 10 km and below
    const double zoomFor40Km = 10.7;    // For 40 km
    const double zoomFor50Km = 10.5;     // For 50 km
    const double zoomFor70Km = 9.6;    // For 70 km
    const double zoomFor100Km = 9.5;   // For 100 km
    const double zoomFor130Km = 9.5;   // For 130 km
    const double zoomFor250Km = 8.5;   // For 250 km
    const double zoomFor500Km = 7.5;   // For 500 km
    const double zoomFor960Km = 6.0;   // For 960 km

    // Interpolation logic
    if (distanceInKm <= 10.0) {
      return zoomFor10Km;
    } else if (distanceInKm <= 40.0) {
      return zoomFor10Km + (distanceInKm - 10.0) * (zoomFor40Km - zoomFor10Km) / (40.0 - 10.0);
    } else if (distanceInKm <= 50.0) {
      return zoomFor40Km + (distanceInKm - 40.0) * (zoomFor50Km - zoomFor40Km) / (50.0 - 40.0);
    } else if (distanceInKm <= 70.0) {
      return zoomFor50Km + (distanceInKm - 50.0) * (zoomFor70Km - zoomFor50Km) / (70.0 - 50.0);
    } else if (distanceInKm <= 100.0) {
      return zoomFor70Km + (distanceInKm - 70.0) * (zoomFor100Km - zoomFor70Km) / (100.0 - 70.0);
    } else if (distanceInKm <= 130.0) {
      return zoomFor100Km; // Remains constant until 130 km
    } else if (distanceInKm <= 250.0) {
      // Interpolate between 130 km and 250 km
      return zoomFor130Km + (distanceInKm - 130.0) * (zoomFor250Km - zoomFor130Km) / (250.0 - 130.0);
    } else if (distanceInKm <= 500.0) {
      return zoomFor250Km + (distanceInKm - 250.0) * (zoomFor500Km - zoomFor250Km) / (500.0 - 250.0);
    } else if (distanceInKm <= 960.0) {
      return zoomFor500Km + (distanceInKm - 500.0) * (zoomFor960Km - zoomFor500Km) / (960.0 - 500.0);
    } else {
      return zoomFor960Km; // For distances greater than 960 km
    }
  }


  List<LatLng> getPolylinePointsUptoDistance(List<LatLng> polylinePoints, double maxDistanceInKm) {
    List<LatLng> resultPoints = [];
    double accumulatedDistance = 0.0;

    for (int i = 0; i < polylinePoints.length - 1; i++) {
      LatLng startPoint = polylinePoints[i];
      LatLng endPoint = polylinePoints[i + 1];

      // Calculate the distance between two consecutive polyline points
      double segmentDistance = Geolocator.distanceBetween(
        startPoint.latitude,
        startPoint.longitude,
        endPoint.latitude,
        endPoint.longitude,
      ) / 1000; // Convert to km

      // If adding this segment exceeds the max distance, stop and interpolate
      if (accumulatedDistance + segmentDistance > maxDistanceInKm) {
        // Find how far along this segment the 90km point is
        double remainingDistance = maxDistanceInKm - accumulatedDistance;
        double interpolationFactor = remainingDistance / segmentDistance;

        // Interpolate the final point
        LatLng interpolatedPoint = LatLng(
          startPoint.latitude + interpolationFactor * (endPoint.latitude - startPoint.latitude),
          startPoint.longitude + interpolationFactor * (endPoint.longitude - startPoint.longitude),
        );

        resultPoints.add(interpolatedPoint);
        break;
      } else {
        // Add this point to the result and update accumulated distance
        resultPoints.add(startPoint);
        accumulatedDistance += segmentDistance;
      }
    }

    return resultPoints;
  }

  Future<bool> checkIfMoving() async {
    Position position = await Geolocator.getCurrentPosition();
    print("MyTest :: Speed ${position.speed}");

    return position.speed>0;
  }

  Future<List<LatLng>> getVisibleRegion(GoogleMapController mapController) async {
    // Get the bounds of the visible region
    final LatLngBounds bounds = await mapController.getVisibleRegion();

    // Southwest and Northeast corners from the bounds
    LatLng southwest = bounds.southwest;
    LatLng northeast = bounds.northeast;

    // Calculate Northwest and Southeast corners
    LatLng northwest = LatLng(northeast.latitude, southwest.longitude);
    LatLng southeast = LatLng(southwest.latitude, northeast.longitude);

    // Return the four corners as a list of LatLng
    return [southwest, northeast, northwest, southeast];
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadiusKm = 6371.0;

    double dLat = _degreesToRadians(lat2 - lat1);
    double dLon = _degreesToRadians(lon2 - lon1);

    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) * cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) * sin(dLon / 2);

    double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c * 1000; // Distance in meters
  }

  double _degreesToRadians(double degrees) {
    return degrees * pi / 180;
  }

  double calculateBearing(LatLng source, LatLng destination) {
    double lat1 = source.latitude * pi / 180.0;
    double lon1 = source.longitude * pi / 180.0;

    double lat2 = destination.latitude * pi / 180.0;
    double lon2 = destination.longitude * pi / 180.0;

    double dLon = lon2 - lon1;

    double y = sin(dLon) * cos(lat2);
    double x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon);

    double bearing = atan2(y, x);

    // Convert the result from radians to degrees and normalize it
    bearing = bearing * 180.0 / pi;
    bearing = (bearing + 360) % 360; // Normalize between 0 and 360 degrees

    return bearing;
  }

  double calculateDistance(LatLng point1, LatLng point2) {
    const double R = 6371e3; // Earth radius in meters
    double lat1 = point1.latitude * pi / 180.0;
    double lon1 = point1.longitude * pi / 180.0;
    double lat2 = point2.latitude * pi / 180.0;
    double lon2 = point2.longitude * pi / 180.0;

    double dLat = lat2 - lat1;
    double dLon = lon2 - lon1;

    double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);
    double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    double distance = R * c; // Distance in meters
    return distance;
  }

  double calculatePolylineLength(List<LatLng> polylinePoints) {
    double totalDistance = 0.0;

    for (int i = 0; i < polylinePoints.length - 1; i++) {
      totalDistance += calculateDistance(polylinePoints[i], polylinePoints[i + 1]);
    }

    return totalDistance; // Total distance in meters
  }

}