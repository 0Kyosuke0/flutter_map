import 'dart:async';
import 'dart:convert'; // JSON読み込み用
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle; // assets読み込み用
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_example/widgets/drawer/menu_drawer.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

class BundledOfflineMapPage extends StatefulWidget {
  static const String route = '/bundled_offline_map';
  const BundledOfflineMapPage({super.key});

  @override
  State<BundledOfflineMapPage> createState() => _BundledOfflineMapPageState();
}

class _BundledOfflineMapPageState extends State<BundledOfflineMapPage> {
  LatLng? _currentPosition;
  final MapController _mapController = MapController();
  StreamSubscription<Position>? _positionStream;

  List<LatLng> _routePoints = []; // JSONから読み込むルートデータ
  bool _isOffRoute = false; // ルート外フラグ
  final Distance _distance = const Distance(); // 距離計算用

  // 🔧 閾値（ルート逸脱・復帰の境界）
  final double _offRouteThreshold = 25.0; // 20m以上でルート外
  final double _rejoinThreshold = 18.0; // 15m以内でルート復帰,

  @override
  void initState() {
    super.initState();
    _loadRouteData();
    _startLocationStream();
  }

  /// 📍 JSONファイルからルートデータを読み込む
  Future<void> _loadRouteData() async {
    try {
      final String jsonStr =
          await rootBundle.loadString('assets/routes/mountain_route.json');
      final Map<String, dynamic> data =
          json.decode(jsonStr) as Map<String, dynamic>;

      final List<dynamic> points = data['points'] as List<dynamic>;

      setState(() {
        _routePoints = points.map((p) {
          final List<dynamic> coords = p as List<dynamic>;
          final double lat = (coords[0] as num).toDouble();
          final double lng = (coords[1] as num).toDouble();
          return LatLng(lat, lng);
        }).toList();
      });
    } catch (e) {
      debugPrint('ルートデータの読み込みに失敗しました: $e');
    }
  }

  /// 🔁 現在位置のストリーム監視
  Future<void> _startLocationStream() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;

    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 1, // 5m更新
    );

    await _positionStream?.cancel();

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((Position position) {
      final newPos = LatLng(position.latitude, position.longitude);

      setState(() {
        _currentPosition = newPos;
      });

      _checkIfOffRoute(newPos); // ← ルート逸脱・復帰判定

      _mapController.move(newPos, _mapController.camera.zoom);
    });
  }

  /// 🚨 現在地がルートから一定距離以上離れたかチェック（線分ベース）
  void _checkIfOffRoute(LatLng current) {
    if (_routePoints.length < 2) return;

    double minDistance = double.infinity;

    for (var i = 0; i < _routePoints.length - 1; i++) {
      final double d = _distanceToSegment(
        current,
        _routePoints[i],
        _routePoints[i + 1],
      );
      if (d < minDistance) {
        minDistance = d;
      }
    }

    // ✅ ルート外・復帰の判定（ヒステリシスあり）
    bool offRoute = _isOffRoute
        ? (minDistance > _rejoinThreshold) // ルート外のとき → 戻るまで維持
        : (minDistance > _offRouteThreshold); // 通常時 → 離れたら警告ON

    if (offRoute != _isOffRoute) {
      setState(() {
        _isOffRoute = offRoute;
      });
      if (_isOffRoute) {
        debugPrint('🚨 ルート外に逸脱しました（距離: ${minDistance.toStringAsFixed(1)}m）');
      } else {
        debugPrint('✅ ルートに復帰しました（距離: ${minDistance.toStringAsFixed(1)}m）');
      }
    }
  }

  /// 📏 点と線分の最短距離を計算
  double _distanceToSegment(LatLng p, LatLng a, LatLng b) {
    final double total = _distance(a, b);
    if (total == 0.0) return _distance(p, a);

    double t = ((p.longitude - a.longitude) * (b.longitude - a.longitude) +
            (p.latitude - a.latitude) * (b.latitude - a.latitude)) /
        ((b.longitude - a.longitude) * (b.longitude - a.longitude) +
            (b.latitude - a.latitude) * (b.latitude - a.latitude));

    t = t.clamp(0.0, 1.0);

    final LatLng projection = LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );

    return _distance(p, projection);
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bundled Offline Map')),
      drawer: const MenuDrawer(BundledOfflineMapPage.route),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(36.2387, 137.9688),
              initialZoom: 13,
              minZoom: 12,
              maxZoom: 18,
            ),
            children: [
              /// 🗺️ タイルレイヤー
              TileLayer(
                tileProvider: AssetTileProvider(),
                maxZoom: 18,
                urlTemplate: 'assets/map/newmatsumoto/{z}/{x}/{y}.png',
              ),

              /// 🟢 ルート線
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 4,
                      color: Colors.red,
                    ),
                  ],
                ),

              /// 📍 現在地マーカー
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 36,
                      ),
                    ),
                  ],
                ),
            ],
          ),

          /// 🚨 ルート外警告バー
          if (_isOffRoute)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                color: Colors.redAccent,
                padding: const EdgeInsets.all(12),
                child: const Text(
                  '⚠ 登山ルートから外れています！',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),

      /// 🎯 現在地ボタン
      floatingActionButton: FloatingActionButton(
        onPressed: _startLocationStream,
        child: const Icon(Icons.gps_fixed),
      ),
    );
  }
}
