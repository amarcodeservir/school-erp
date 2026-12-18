// lib/features/transport/presentation/transport_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:school_erp_parent_app/shared/widgets/main_scaffold.dart';
import 'package:school_erp_parent_app/shared/widgets/error_state_widget.dart';
import 'package:school_erp_parent_app/shared/widgets/empty_state_widget.dart';
import '../data/models/route_stop.dart';
import '../data/transport_state.dart';
import 'transport_controller.dart';

class TransportScreen extends ConsumerStatefulWidget {
  const TransportScreen({super.key});

  @override
  ConsumerState<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends ConsumerState<TransportScreen> {
  bool _hasInitialFit = false;

  bool _isValidLatLng(LatLng? point) {
    return point != null && (point.latitude != 0.0 && point.longitude != 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final transportState = ref.watch(transportControllerProvider);

    return MainScaffold(
      title: 'Transport Tracking',
      body: transportState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => ErrorStateWidget(
          error: err,
          onRetry: () {
            _hasInitialFit = false;
            ref.refresh(transportControllerProvider.future);
          },
        ),
        data: (state) {
          if (!state.isAssigned) {
            return EmptyStateWidget(
              title: 'No Transport Assigned',
              message: state.errorMessage ??
                  'Your child is not currently assigned to a school transport route.',
              icon: Icons.bus_alert_rounded,
            );
          }

          final vehicle = state.currentVehicle;
          final assignment = state.assignment;
          final liveLocation = state.vehicleLiveLocation;
          final routeStops = assignment?.route?.stops ?? [];
          final assignmentStop = assignment?.assignmentStop;
          final deviceLocation = state.deviceLocation;

          // Fit camera only once on initial data load
          if (!_hasInitialFit) {
            _hasInitialFit = true;
            final validPointsForBounds = <LatLng>[];
            if (_isValidLatLng(liveLocation?.latLng)) {
              validPointsForBounds.add(liveLocation!.latLng);
            }
            for (var stop in routeStops) {
              if (_isValidLatLng(stop.latLng)) {
                validPointsForBounds.add(stop.latLng);
              }
            }
            if (_isValidLatLng(assignmentStop?.latLng)) {
              validPointsForBounds.add(assignmentStop!.latLng);
            }
            if (_isValidLatLng(deviceLocation)) {
              validPointsForBounds.add(deviceLocation!);
            }

            final bounds = validPointsForBounds.isNotEmpty
                ? LatLngBounds.fromPoints(validPointsForBounds)
                : null;

            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (bounds != null && bounds.southWest != bounds.northEast) {
                state.mapController.fitCamera(
                  CameraFit.bounds(
                    bounds: bounds,
                    padding: const EdgeInsets.all(70.0),
                  ),
                );
              } else {
                final center = state.initialMapCenter;
                if (_isValidLatLng(center)) {
                  state.mapController.move(center!, 14.0);
                }
              }
            });
          }

          LatLng initialCenter =
              state.initialMapCenter ?? const LatLng(22.351114, 78.667743);
          if (!_isValidLatLng(initialCenter)) {
            initialCenter = const LatLng(22.351114, 78.667743);
          }

          return Column(
            children: [
              _VehicleInfoCard(
                vehicle: vehicle,
                liveLocation: liveLocation,
                assignmentStop: assignmentStop,
              ),
              // Map section
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: FlutterMap(
                      mapController: state.mapController,
                      options: MapOptions(
                        initialCenter: initialCenter,
                        initialZoom: 5.0,
                        interactionOptions: const InteractionOptions(
                          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                        ),
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName:
                              'com.projectworlds.school_erp_parent_app',
                        ),
                        PolylineLayer(
                          polylines: <Polyline<Object>>[
                            if (routeStops.length > 1)
                              Polyline(
                                points: routeStops
                                    .where(
                                        (stop) => _isValidLatLng(stop.latLng))
                                    .map((stop) => stop.latLng)
                                    .toList(),
                                color: Colors.blueAccent,
                                strokeWidth: 5.0,
                              ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            if (_isValidLatLng(liveLocation?.latLng))
                              Marker(
                                point: liveLocation!.latLng,
                                width: 60,
                                height: 60,
                                child: Center(
                                  child: Image.asset(
                                    'assets/images/bus-stop.png',
                                    width: 60,
                                    height: 60,
                                  ),
                                ),
                              ),
                            if (_isValidLatLng(deviceLocation))
                              Marker(
                                point: deviceLocation!,
                                width: 30,
                                height: 30,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade800,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(Icons.my_location,
                                      color: Colors.white, size: 18),
                                ),
                              ),
                            ...routeStops
                                .where((stop) => _isValidLatLng(stop.latLng))
                                .map((stop) => Marker(
                                      point: stop.latLng,
                                      width: 60,
                                      height: 70,
                                      child: Align(
                                        alignment: Alignment.topCenter,
                                        child: GestureDetector(
                                          onTap: () {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                  content: Text(
                                                      'Stop: ${stop.name}')),
                                            );
                                          },
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                stop.id == assignmentStop?.id
                                                    ? Icons
                                                        .person_pin_circle_rounded
                                                    : Icons
                                                        .location_on_rounded,
                                                color: stop.id ==
                                                        assignmentStop?.id
                                                    ? Colors.green.shade700
                                                    : Colors
                                                        .blueGrey.shade700,
                                                size: 35,
                                              ),
                                              if (stop.id ==
                                                  assignmentStop?.id)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 4,
                                                      vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        Colors.green.shade100,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                    border: Border.all(
                                                        color: Colors
                                                            .green.shade700,
                                                        width: 0.5),
                                                  ),
                                                  child: Text(
                                                    "Your Stop",
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                            fontSize: 9, // nano scale — map labels
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                )
                                              else
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 4,
                                                      vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                    border: Border.all(
                                                        color: Colors.blueGrey
                                                            .shade700,
                                                        width: 0.5),
                                                  ),
                                                  child: Text(
                                                    'Stop ${stop.stopOrder}',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .bodySmall
                                                        ?.copyWith(
                                                            fontSize: 9, // nano scale — map labels
                                                            fontWeight:
                                                                FontWeight
                                                                    .bold),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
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
              ),
              // Route schedule section
              if (routeStops.isNotEmpty)
                Expanded(
                  flex: 2,
                  child: _RouteSchedulePanel(
                    routeName: assignment?.route?.name ?? 'Route',
                    stops: routeStops,
                    assignmentStopId: assignmentStop?.id,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

// =============================================================================
// PREMIUM VEHICLE INFO CARD
// =============================================================================
class _VehicleInfoCard extends StatelessWidget {
  final dynamic vehicle;
  final dynamic liveLocation;
  final RouteStop? assignmentStop;

  const _VehicleInfoCard({
    required this.vehicle,
    required this.liveLocation,
    this.assignmentStop,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bool isLive = liveLocation != null;
    final String speedText = liveLocation?.speed != null
        ? '${liveLocation!.speed!.toStringAsFixed(0)} km/h'
        : '--';
    final String lastUpdated = liveLocation?.recordedAt != null
        ? _formatTime(liveLocation!.recordedAt!)
        : 'Tracking offline';

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primary.withOpacity(0.9),
            theme.colorScheme.primary.withOpacity(0.7),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          children: [
            // Top: Vehicle number + Live badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.directions_bus_rounded,
                      color: Colors.white, size: 24),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle?.vehicleNumber ?? 'N/A',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        vehicle?.model ?? 'Vehicle',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 11, // labelMedium scale
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isLive
                        ? Colors.green.shade400.withOpacity(0.9)
                        : Colors.orange.shade300.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isLive ? Icons.circle : Icons.circle_outlined,
                        size: 7,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isLive ? 'LIVE' : 'OFFLINE',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9, // nano scale — live badge
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(height: 1, color: Colors.white.withOpacity(0.15)),
            const SizedBox(height: 8),
            // Bottom: Driver info + Speed + Call
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        child: const Icon(Icons.person_rounded,
                            color: Colors.white, size: 16),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vehicle?.driverName ?? 'N/A',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12, // bodySmall scale
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              lastUpdated,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.65),
                                fontSize: 10, // labelSmall scale
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (isLive)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.speed_rounded,
                            color: Colors.white.withOpacity(0.8), size: 14),
                        const SizedBox(width: 3),
                        Text(
                          speedText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11, // labelMedium scale
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (vehicle?.driverPhone != null &&
                    vehicle!.driverPhone!.isNotEmpty)
                  InkWell(
                    onTap: () => _callDriver(vehicle!.driverPhone!),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.phone,
                          color: Colors.white, size: 18),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final hour = local.hour > 12 ? local.hour - 12 : local.hour;
    final amPm = local.hour >= 12 ? 'PM' : 'AM';
    final minute = local.minute.toString().padLeft(2, '0');
    return 'Updated ${hour == 0 ? 12 : hour}:$minute $amPm';
  }

  Future<void> _callDriver(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }
}

// =============================================================================
// ROUTE SCHEDULE PANEL — Stepper/Timeline style
// =============================================================================
class _RouteSchedulePanel extends StatelessWidget {
  final String routeName;
  final List<RouteStop> stops;
  final int? assignmentStopId;

  const _RouteSchedulePanel({
    required this.routeName,
    required this.stops,
    this.assignmentStopId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Icon(Icons.route_rounded,
                    size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Route: $routeName',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${stops.length} stops',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          // Stop list with timeline
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(
                top: 8,
                bottom: MediaQuery.of(context).padding.bottom + 12,
                left: 12,
                right: 12,
              ),
              itemCount: stops.length,
              itemBuilder: (context, index) {
                final stop = stops[index];
                final bool isMyStop = stop.id == assignmentStopId;
                final bool isFirst = index == 0;
                final bool isLast = index == stops.length - 1;

                return _StopTimelineItem(
                  stop: stop,
                  isMyStop: isMyStop,
                  isFirst: isFirst,
                  isLast: isLast,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StopTimelineItem extends StatelessWidget {
  final RouteStop stop;
  final bool isMyStop;
  final bool isFirst;
  final bool isLast;

  const _StopTimelineItem({
    required this.stop,
    required this.isMyStop,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color accentColor =
        isMyStop ? Colors.green.shade600 : Colors.blueGrey.shade400;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline column
          SizedBox(
            width: 32,
            child: Column(
              children: [
                // Top line
                if (!isFirst)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Colors.blueGrey.shade200,
                    ),
                  )
                else
                  const Expanded(child: SizedBox()),
                // Dot
                Container(
                  width: isMyStop ? 14 : 10,
                  height: isMyStop ? 14 : 10,
                  decoration: BoxDecoration(
                    color: accentColor,
                    shape: BoxShape.circle,
                    border: isMyStop
                        ? Border.all(color: Colors.green.shade300, width: 2)
                        : null,
                  ),
                ),
                // Bottom line
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: Colors.blueGrey.shade200,
                    ),
                  )
                else
                  const Expanded(child: SizedBox()),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Stop info
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isMyStop
                    ? Colors.green.shade50
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
                border: isMyStop
                    ? Border.all(color: Colors.green.shade200, width: 1)
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                stop.name,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight:
                                      isMyStop ? FontWeight.bold : FontWeight.w500,
                                  color: isMyStop
                                      ? Colors.green.shade800
                                      : null,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isMyStop)
                              Container(
                                margin: const EdgeInsets.only(left: 6),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade600,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'YOUR STOP',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 8, // pico scale — map badge only
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (stop.pickupTime != null || stop.dropTime != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Row(
                              children: [
                                if (stop.pickupTime != null) ...[
                                  Icon(Icons.arrow_upward_rounded,
                                      size: 12,
                                      color: Colors.orange.shade600),
                                  const SizedBox(width: 2),
                                  Text(
                                    stop.pickupTime!,
                                    style: TextStyle(
                                      fontSize: 11, // labelMedium scale
                                      color: Colors.orange.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (stop.pickupTime != null &&
                                    stop.dropTime != null)
                                  const SizedBox(width: 12),
                                if (stop.dropTime != null) ...[
                                  Icon(Icons.arrow_downward_rounded,
                                      size: 12,
                                      color: Colors.blue.shade600),
                                  const SizedBox(width: 2),
                                  Text(
                                    stop.dropTime!,
                                    style: TextStyle(
                                      fontSize: 11, // labelMedium scale
                                      color: Colors.blue.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  // Stop order badge
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accentColor.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${stop.stopOrder}',
                      style: TextStyle(
                        fontSize: 11, // labelMedium scale
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}