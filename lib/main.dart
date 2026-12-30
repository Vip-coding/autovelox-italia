import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'models/radar.dart';

void main() {
  runApp(const AutoveloxApp());
}

class AutoveloxApp extends StatelessWidget {
  const AutoveloxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Velox Reali IT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final Distance _distance = const Distance();

  LatLng _currentPos = const LatLng(46.0664, 11.1257);
  double _currentSpeedKmh = 0;
  bool _onlyRealRadars = true;
  Radar? _nearestRadar;
  double? _nearestMeters;
  StreamSubscription<Position>? _posSub;

  @override
  void initState() {
    super.initState();
    _initGps();
  }

  Future<void> _initGps() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return;
    }

    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    ).listen((Position pos) {
      final newPos = LatLng(pos.latitude, pos.longitude);
      final speed = (pos.speed * 3.6).clamp(0.0, 300.0);

      Radar? closest;
      double minDist = double.infinity;

      for (final r in sampleRadars) {
        if (_onlyRealRadars && !r.isReale) continue;
        final d = _distance.as(LengthUnit.Meter, newPos, r.posizione);
        if (d < minDist) {
          minDist = d;
          closest = r;
        }
      }

      setState(() {
        _currentPos = newPos;
        _currentSpeedKmh = speed;
        _nearestRadar = (minDist <= 800) ? closest : null;
        _nearestMeters = (minDist <= 800) ? minDist : null;
      });
    });
  }

  @override
  void dispose() {
    _posSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibleRadars = _onlyRealRadars
        ? sampleRadars.where((r) => r.isReale).toList()
        : sampleRadars;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Velox Reali Italia'),
        actions: [
          Row(
            children: [
              const Text('Solo reali', style: TextStyle(fontSize: 12)),
              Switch(
                value: _onlyRealRadars,
                onChanged: (v) => setState(() => _onlyRealRadars = v),
              ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPos,
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'it.velox.autovelox_italia',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _currentPos,
                    width: 40,
                    height: 40,
                    child: const Icon(
                      Icons.navigation,
                      color: Colors.blueAccent,
                      size: 32,
                    ),
                  ),
                  ...visibleRadars.map((r) {
                    final color = r.tipo == RadarType.boxDissuasore
                        ? Colors.orange
                        : (r.tipo == RadarType.tutor
                            ? Colors.purpleAccent
                            : Colors.redAccent);
                    return Marker(
                      point: r.posizione,
                      width: 44,
                      height: 44,
                      child: GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${r.nome} • Limite ${r.limiteKmh} km/h • Affidabilità: ${r.trustScore}%',
                              ),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: Center(
                            child: Text(
                              '${r.limiteKmh}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
          if (_nearestRadar != null && _nearestMeters != null)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Card(
                color: Colors.red.shade900.withOpacity(0.95),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    '⚠️ ${_nearestRadar!.nome}\nLimite ${_nearestRadar!.limiteKmh} km/h • tra ${_nearestMeters!.toStringAsFixed(0)} m',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            bottom: 24,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${_currentSpeedKmh.toStringAsFixed(0)} km/h',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _mapController.move(_currentPos, 15),
        child: const Icon(Icons.my_location),
      ),
    );
  }
}
