// lib/features/transport/presentation/transport_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart'; // <<< Reverted to the correct import
import 'package:latlong2/latlong.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import '../data/models/route_stop.dart';
import 'transport_controller.dart';

class TransportScreen extends ConsumerWidget {
  const TransportScreen({super.key});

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

          // Determine all points that should be visible on the map
          final allPoints = <LatLng>[];
          if (liveLocation != null) allPoints.add(liveLocation.latLng);
          for (var stop in routeStops) {
            allPoints.add(stop.latLng);
          }
          if (assignmentStop != null) allPoints.add(assignmentStop.latLng);

          // Calculate bounds to fit all points, if there are points
          final LatLngBounds? bounds = allPoints.isNotEmpty ? LatLngBounds.fromPoints(allPoints) : null;

          // **Map Initialization Logic for initial view and fitting bounds**
          LatLng initialCenter = state.initialMapCenter ?? LatLng(0, 0); // Fallback
          double initialZoom = 14.0; // Slightly lower default zoom for better overview

          // Use a `WidgetsBinding.instance.addPostFrameCallback` to fit camera
          // This ensures the map is rendered before we try to manipulate its camera.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (bounds != null) {
              state.mapController.fitCamera(
                CameraFit.bounds(
                  bounds: bounds,
                  padding: const EdgeInsets.all(70.0), // Increased padding
                ),
              );
            } else if (initialCenter != LatLng(0,0)) { // Fallback to initialCenter if no bounds to fit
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
                      // InteractiveFlag values are not constants by default.
                      // Use their static members directly.
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate, // Fixed constant expression
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.projectworlds.school_erp_parent_app',
                      ),
                      // PolylineLayer now explicitly uses Polyline<Object>
                      PolylineLayer(
                        polylines: <Polyline<Object>>[
                          if (routeStops.length > 1)
                            Polyline(
                              points: routeStops.map((stop) => stop.latLng).toList(),
                              color: Colors.blueAccent,
                              strokeWidth: 5.0,
                            ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          // Bus marker
                          if (liveLocation != null)
                            Marker(
                              point: liveLocation.latLng,
                              width: 60,
                              height: 60,
                              // No direct 'anchor' parameter for Marker 7.0.2
                              child: Center( // Use Center to visually anchor in the middle
                                child: Image.asset(
                                  'assets/images/bus_icon.png',
                                  width: 60,
                                  height: 60,
                                ),
                              ),
                            ),
                          // Route Stops markers
                          ...routeStops.map((stop) => Marker(
                            point: stop.latLng,
                            width: 50,
                            height: 50,
                            // No direct 'anchor' parameter for Marker 7.0.2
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