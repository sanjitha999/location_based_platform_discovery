import 'dart:async';
import 'dart:math';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';
import 'package:maps_integration/consts.dart';
import 'package:maps_integration/map_utlis/map_utils.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key, required this.destination});
  final LatLng destination;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final Location _locationController = Location();
  final Completer<GoogleMapController> _mapController =
  Completer<GoogleMapController>();
  Timer? _timer;
  static const double _viewRange = 45;

  static const LatLng _sourceLoc = LatLng(13.1986, 77.7066); // Bangalore Airport
  LatLng? _destinationLoc;
  // static const LatLng _destinationLoc = LatLng(13.6324, 79.5435); // Tirupati Airport
  // static const LatLng _destinationLoc = LatLng(10.1518, 76.4019); // Cochin Airport
  // static const LatLng _destinationLoc = LatLng(12.2958, 76.6394); // Mysore
  // static const LatLng _destinationLoc = LatLng(19.0896, 72.8656); // mumbai airport
  // static const LatLng _destinationLoc = LatLng(13.1969, 78.6303); // 100km
  static LatLng? _midPoint;

  double _zoomLevel = 7.5; // Adjusted for better visibility
  LatLng? _curLoc;
  Map<PolylineId, Polyline> polyLines = {};

  @override
  void initState() {
    print("mYtest :: init");
    super.initState();
    _curLoc = _sourceLoc;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _destinationLoc = widget.destination;
      await initializeMap();
      await _fitMapToRoute(); // Fit the map to the route after initializing

      // Start the timer to call updateZoomAndMidPoint every 5 seconds
      _timer = Timer.periodic(const Duration(seconds: 5), (timer) async {
        print("MyTest :: timer ${timer.tick}");
        await updateZoomAndMidPoint();
      });
    });
  }

  @override
  void dispose() {
    // Cancel the timer when the widget is disposed to avoid memory leaks
    _timer?.cancel();
    super.dispose();
  }

  Future<void> initializeMap() async {

    await getLocationUpdates();
    final coordinates = await getPolyLinePoints(src: _sourceLoc, dest: _destinationLoc!);
    generatePolylineFromPoints(coordinates);
    double polylineLength = MapUtils().calculatePolylineLength(coordinates);
    _zoomLevel = MapUtils().getZoomLevelForDistance(polylineLength / 1000);
    print("The total polyline length is: ${polylineLength / 1000} km\nzoom is $_zoomLevel");

    // _zoomLevel = 9.5;
  }

  @override
  Widget build(BuildContext context) {
    return (_destinationLoc == null  || _midPoint ==null)
          ? Center(child: const CircularProgressIndicator())
          : GoogleMap(
        onMapCreated: (GoogleMapController controller) async {
          _mapController.complete(controller);
        },
        initialCameraPosition: CameraPosition(
          target: _midPoint!,
          zoom: _zoomLevel,
        ),
        markers: {
          Marker(
            markerId: const MarkerId("_curLocation"),
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueMagenta),
            position: _curLoc!,

          ),
          Marker(
            markerId: const MarkerId("_sourceLoc"),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
            position: _sourceLoc,
            flat: true,

          ),
          Marker(
            markerId: const MarkerId("_destinationLoc"),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            position: _destinationLoc!,
          ),
        },
        polylines: Set<Polyline>.of(polyLines.values),
    );
  }

  Future<void> _updateMapBearing(double bearing) async {
    final GoogleMapController controller = await _mapController.future;

    // Maintain the current position while updating only the bearing
    if (_curLoc != null) {
      // Offset the latitude to move the camera above the current location
      // Adjust this value to change how far the camera is moved away from the current location
       // Change this value for more/less offset
      const double offset = 0.5;
      // LatLng adjustedPosition = LatLng(_curLoc!.latitude , _curLoc!.longitude+offset);
      // LatLng adjustedPosition =
      // Convert the adjusted screen coordinates back to LatLng
      // adjustPositionForOffset(_sourceLoc!, bearing); // this works
      // await _adjustCameraBasedOnHeading(_curLoc!, _destinationLoc, bearing);
      CameraPosition newCameraPosition = CameraPosition(
        // target: LatLng(_curLoc!.latitude - 0.5, _curLoc!.longitude-0.5),
        // target: _curLoc!,
        target: _midPoint!,
        // target: adjustedLatLng,
        zoom: _zoomLevel,
        bearing: bearing,
        // tilt: 90,
      );
      await controller.animateCamera(CameraUpdate.newCameraPosition(newCameraPosition));
    }
  }

  Future<LatLng> _adjustCameraBasedOnHeading(
      LatLng currentLoc, LatLng destinationLoc, double currentHeading) async {
    final GoogleMapController controller = await _mapController.future;

    // Determine if heading towards or away from the destination
    bool headingTowardsDestination = _isHeadingTowardsDestination(currentHeading);

    // Get the current screen coordinates of the current location
    ScreenCoordinate currentScreenCoordinate = await controller
        .getScreenCoordinate(currentLoc);

    // Get screen height to calculate the offset in pixels
    final screenSize = MediaQuery
        .of(context)
        .size;
    final screenHeight = screenSize.height;

    // Set the Y offset: 10px from bottom if heading towards, 10px from top if heading away
    int yOffset = headingTowardsDestination
        ? (screenHeight - 70).toInt() // 10px from bottom
        : 70; // 10px from top

    // Adjust the screen coordinates accordingly
    ScreenCoordinate adjustedScreenCoordinate = ScreenCoordinate(
      x: currentScreenCoordinate.x,
      // Keep the X coordinate the same (center of the screen)
      y: yOffset,
    );

    // Convert the adjusted screen coordinate back to LatLng
    LatLng adjustedLatLng = await controller.getLatLng(
        adjustedScreenCoordinate);
    return adjustedLatLng;
  }

  double _calculateBearing(LatLng start, LatLng end) {
    double lat1 = _degreesToRadians(start.latitude);
    double lon1 = _degreesToRadians(start.longitude);
    double lat2 = _degreesToRadians(end.latitude);
    double lon2 = _degreesToRadians(end.longitude);

    double dLon = lon2 - lon1;
    double y = sin(dLon) * cos(lat2);
    double x = cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dLon);
    double bearing = atan2(y, x);

    return (_radiansToDegrees(bearing) + 360) % 360; // Normalize to 0-360 degrees
  }

  double _degreesToRadians(double degrees) {
    return degrees * pi / 180;
  }

  double _radiansToDegrees(double radians) {
    return radians * 180 / pi;
  }

  bool _isHeadingTowardsDestination(double currentHeading) {
    double bearingToDestination = _calculateBearing(_curLoc!, _destinationLoc!);
    double angleDifference = (bearingToDestination - currentHeading + 360) % 360;

    return angleDifference < 90 || angleDifference > 270;
  }


  Future<ScreenCoordinate> adjustSourcePositionOnScreen(
      // LatLng sourceLoc, double bearing, double distanceFromBottom) async {
      LatLng sourceLoc, double bearing,) async {
    final GoogleMapController controller = await _mapController.future;

    // Get the current screen coordinates of the source location
    ScreenCoordinate screenCoordinate =
        await controller.getScreenCoordinate(sourceLoc);

    // Get screen height to calculate the offset distance in pixels
    final screenSize = MediaQuery.of(context).size;
    final screenHeight = screenSize.height;

    // Calculate the y offset to position the source y distance from the bottom
    double yOffset = screenHeight - 10;

    // Adjust the y-coordinate of the screen, keeping the x-coordinate in the middle
    ScreenCoordinate adjustedScreenCoordinate = ScreenCoordinate(
      x: screenCoordinate.x, // Keep x-coordinate the same (mid of the screen)
      y: yOffset.toInt(), // Move y-coordinate upwards by the desired offset
    );
    return adjustedScreenCoordinate;
  }



  LatLng calculateMidpoint(List<LatLng> polylineCoordinates) {
    double totalLat = 0.0;
    double totalLng = 0.0;

    for (LatLng point in polylineCoordinates) {
      totalLat += point.latitude;
      totalLng += point.longitude;
    }

    return LatLng(totalLat / polylineCoordinates.length, totalLng / polylineCoordinates.length);
  }

  // Future<void> _positionMap(LatLng pos, double bearing) async {
  //   final GoogleMapController controller = await _mapController.future;
  //   CameraPosition _newCameraPosition =
  //   CameraPosition(target: pos, zoom: _zoomLevel, bearing: bearing);
  //   await controller.animateCamera(CameraUpdate.newCameraPosition(_newCameraPosition));
  // }

  Future<void> getLocationUpdates() async {
    bool _serviceEnabled = await _locationController.serviceEnabled();
    if (!_serviceEnabled) {
      _serviceEnabled = await _locationController.requestService();
    }

    PermissionStatus _permissionStatus = await _locationController.hasPermission();
    if (_permissionStatus == PermissionStatus.denied) {
      _permissionStatus = await _locationController.requestPermission();
      if (_permissionStatus != PermissionStatus.granted) {
        return;
      }
    }

    _locationController.onLocationChanged.listen((LocationData currLocation) async {
      if (currLocation.latitude != null && currLocation.longitude != null) {
        if(mounted){
          setState(() {
            _curLoc = LatLng(currLocation.latitude ?? 0, currLocation.longitude ?? 0);
          });
        }


        // Move the map to the current location
        // double currentBearing = currLocation.heading ?? 0.0;
        double currentBearing = MapUtils().calculateBearing(_curLoc!, _midPoint!);
        await _updateMapBearing(currentBearing);

        // await _positionMap(_curLoc!, currentBearing);
      }
    });
  }

  Future<List<LatLng>> getPolyLinePoints({required LatLng src, required LatLng dest}) async {
    List<LatLng> polyLineCoordinates = [];
    PolylinePoints polyLinePoints = PolylinePoints();

    try {
      // This calls the directions API for fetching the route between the specified source and destination
      PolylineResult result = await polyLinePoints.getRouteBetweenCoordinates(
        GOOGLE_MAPS_API_KEY,
        PointLatLng(src.latitude, src.longitude),
        PointLatLng(dest.latitude, dest.longitude),
        travelMode: TravelMode.driving,
      );
      if (result.points.isNotEmpty) {
        for (PointLatLng point in result.points) {
          polyLineCoordinates.add(LatLng(point.latitude, point.longitude));
        }
      }

      _midPoint = calculateMidpoint(polyLineCoordinates);
    } catch (e) {
      print("Error fetching polyline points: $e");
    }

    return polyLineCoordinates;
  }

  Future<void> updateZoomAndMidPoint() async {
    bool vehicalIsMoving = await MapUtils().checkIfMoving();
    const double viewRangeKm = 55; //90km
    //if object moving, for every 5 mins or so, update the the mid point
    // and zoom value
    try {
      if(vehicalIsMoving){
        final coordinates = await getPolyLinePoints(src: _curLoc!, dest: _destinationLoc!);
        final clampedCoordinates = MapUtils().getPolylinePointsUptoDistance(coordinates,viewRangeKm);
        double polylineLengthUptoRange = MapUtils().calculatePolylineLength(clampedCoordinates);
        print("MyTest polylineLengthUpto ${polylineLengthUptoRange/1000}");

        _midPoint = calculateMidpoint(clampedCoordinates);
        _zoomLevel = MapUtils().getZoomLevelForDistance(polylineLengthUptoRange/1000);
        // _zoomLevel = 10.8;
        print("The midpoint : $_midPoint");
        print("The _zoomLevel : $_zoomLevel");

        //Update the bearings
        double currentBearing = MapUtils().calculateBearing(_curLoc!, _midPoint!);
        await _updateMapBearing(currentBearing);
        final List<LatLng> visibleScreenCoordinates = await MapUtils().getVisibleRegion(await _mapController.future);
        print("MyTest :: visible screen coordinates $visibleScreenCoordinates");
        setState(() {

        });
      }

    } catch (e) {
      print("Error fetching polyline points: $e");
    }
  }

  void generatePolylineFromPoints(List<LatLng> polylineCoordinates) async {
    PolylineId id = const PolylineId("poly");
    Polyline polyline = Polyline(
      polylineId: id,
      color: Colors.blue,
      points: polylineCoordinates,
      width: 5,
    );
    if(mounted){
      setState(() {
        polyLines[id] = polyline;
      });
    }
  }

  Future<void> _fitMapToRoute() async {
    final GoogleMapController controller = await _mapController.future;

    // Get polyline points
    List<LatLng> polylinePoints = await getPolyLinePoints(src: _sourceLoc, dest: _destinationLoc!);

    if (polylinePoints.isNotEmpty) {
      // Calculate bounds based on the polyline points
      double southwestLat = polylinePoints[0].latitude;
      double southwestLng = polylinePoints[0].longitude;
      double northeastLat = polylinePoints[0].latitude;
      double northeastLng = polylinePoints[0].longitude;

      // Iterate through all points to determine bounds
      for (LatLng point in polylinePoints) {
        southwestLat = southwestLat < point.latitude ? southwestLat : point.latitude;
        southwestLng = southwestLng < point.longitude ? southwestLng : point.longitude;
        northeastLat = northeastLat > point.latitude ? northeastLat : point.latitude;
        northeastLng = northeastLng > point.longitude ? northeastLng : point.longitude;
      }

      // Create LatLngBounds using the calculated southwest and northeast corners
      LatLngBounds bounds = LatLngBounds(
        southwest: LatLng(southwestLat, southwestLng),
        northeast: LatLng(northeastLat, northeastLng),
      );

      // Define padding in pixels
      const double padding = 50.0;

      // Move the camera to fit the bounds
      await controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, padding));
    }
  }
}
