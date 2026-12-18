// lib/features/transport/presentation/transport_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import '../data/models/route_stop.dart';
import 'transport_controller.dart';

class TransportScreen extends ConsumerWidget {
  const TransportScreen({super.key});

  // Helper to validate LatLng points, excluding LatLng(0,0) which is often a default for invalid data
  bool _isValidLatLng(LatLng? point) {
    return point != null && (point.latitude != 0.0 || point.longitude != 0.0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transportState = ref.watch(transportControllerProvider);

    return MainScaffold(
      title: 'Transport Tracking',
      body: transportState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (state) {
          if (!state.isAssigned) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  state.errorMessage ?? 'Your child is not currently assigned to a school transport route.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            );
          }

          final vehicle = state.currentVehicle;
          final assignment = state.assignment;
          final liveLocation = state.vehicleLiveLocation;
          final routeStops = assignment?.route?.stops ?? [];
          final assignmentStop = assignment?.assignmentStop;
          final deviceLocation = state.deviceLocation; // <<< ADDED: Device location

          // Filter out invalid (0,0) points for map bounds calculation
          final validPointsForBounds = <LatLng>[];
          if (_isValidLatLng(liveLocation?.latLng)) validPointsForBounds.add(liveLocation!.latLng);
          for (var stop in routeStops) {
            if (_isValidLatLng(stop.latLng)) validPointsForBounds.add(stop.latLng);
          }
          if (_isValidLatLng(assignmentStop?.latLng)) validPointsForBounds.add(assignmentStop!.latLng);
          if (_isValidLatLng(deviceLocation)) validPointsForBounds.add(deviceLocation!); // <<< ADDED: Include device location


          final LatLngBounds? bounds = validPointsForBounds.isNotEmpty ? LatLngBounds.fromPoints(validPointsForBounds) : null;

          LatLng initialCenter = state.initialMapCenter ?? LatLng(0, 0); // Fallback
          if (!_isValidLatLng(initialCenter)) {
            initialCenter = LatLng(22.351114, 78.667743); // Central India default
          }
          double initialZoom = 5.0; // Wider initial zoom for national view if specific points are sparse

          WidgetsBinding.instance.addPostFrameCallback((_) {
            // Check if bounds contain more than one distinct point, or if map controller has moved significantly
            if (bounds != null && bounds.southWest != bounds.northEast) { // Simple check for non-degenerate bounds
              state.mapController.fitCamera(
                CameraFit.bounds(
                  bounds: bounds,
                  padding: const EdgeInsets.all(70.0),
                ),
              );
            } else if (_isValidLatLng(initialCenter) && state.mapController.camera.zoom == initialZoom) {
              // Only move if the map hasn't been moved by the user or an initial fit,
              // and initialCenter is valid.
              state.mapController.move(initialCenter, initialZoom);
            }
          });


          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(8.0),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Vehicle: ${vehicle?.vehicleNumber ?? 'N/A'}', style: Theme.of(context).textTheme.titleMedium),
                      Text('Model: ${vehicle?.model ?? 'N/A'}'),
                      Text('Driver: ${vehicle?.driverName ?? 'N/A'}'),
                      Text('Driver Phone: ${vehicle?.driverPhone ?? 'N/A'}'),
                      if (liveLocation != null)
                        Text('Speed: ${liveLocation.speed?.toStringAsFixed(1) ?? 'N/A'} km/h'),
                      if (liveLocation != null)
                        Text('Last Updated: ${liveLocation.recordedAt?.toLocal().toString().substring(0, 16) ?? 'N/A'}'),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: FlutterMap(
                    mapController: state.mapController,
                    options: MapOptions(
                      initialCenter: initialCenter,
                      initialZoom: initialZoom,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.projectworlds.school_erp_parent_app',
                      ),
                      PolylineLayer(
                        polylines: <Polyline<Object>>[
                          if (routeStops.length > 1)
                            Polyline(
                              points: routeStops.where((stop) => _isValidLatLng(stop.latLng)).map((stop) => stop.latLng).toList(),
                              color: Colors.blueAccent,
                              strokeWidth: 5.0,
                            ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          // Bus marker
                          if (_isValidLatLng(liveLocation?.latLng))
                            Marker(
                              point: liveLocation!.latLng,
                              width: 60,
                              height: 60,
                              child: Center(
                                child: Image.asset(
                                  'assets/images/bus-stop.png', // Corrected asset name
                                  width: 60,
                                  height: 60,
                                ),
                              ),
                            ),
                          // Device Location Marker (Green Dot)
                          if (_isValidLatLng(deviceLocation))
                            Marker(
                              point: deviceLocation!,
                              width: 30,
                              height: 30,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.green.shade800,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: const Icon(Icons.my_location, color: Colors.white, size: 18),
                              ),
                            ),
                          // Route Stops markers
                          ...routeStops.where((stop) => _isValidLatLng(stop.latLng)).map((stop) => Marker(
                            point: stop.latLng,
                            width: 50,
                            height: 50,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: GestureDetector(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Stop: ${stop.name}')),
                                  );
                                },
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      stop.id == assignmentStop?.id ? Icons.person_pin_circle_rounded : Icons.location_on_rounded,
                                      color: stop.id == assignmentStop?.id ? Colors.green.shade700 : Colors.blueGrey.shade700,
                                      size: 35,
                                    ),
                                    if (stop.id == assignmentStop?.id)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.green.shade100,
                                          borderRadius: BorderRadius.circular(4),
                                          border: Border.all(color: Colors.green.shade700, width: 0.5)
                                        ),
                                        child: Text(
                                          "Your Stop",
                                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 9, fontWeight: FontWeight.bold),
                                        ),
                                      )
                                    else
                                      Text(
                                        stop.stopOrder.toString(),
                                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          )),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}