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

  List<LatLng> _routePoints = []; // ← JSONから読み込むルートデータ

  @override
  void initState() {
    super.initState();
    _loadRouteData(); // JSONのルート読み込み
    _startLocationStream(); // GPSの常時監視
  }

  /// 📍 JSONファイルからルートデータを読み込む
  Future<void> _loadRouteData() async {
    try {
      final String jsonStr =
          await rootBundle.loadString('assets/routes/mountain_route.json');
      final Map<String, dynamic> data =
          json.decode(jsonStr) as Map<String, dynamic>;

      // List<dynamic> への明示的キャスト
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

  /// 🔁 常時位置情報を監視する関数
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
      distanceFilter: 5, // 5m動いたら更新
    );

    await _positionStream?.cancel();

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((Position position) {
      final newPos = LatLng(position.latitude, position.longitude);

      setState(() {
        _currentPosition = newPos;
      });

      // マップ追従（必要に応じてコメントアウト可能）
      _mapController.move(newPos, _mapController.camera.zoom);
    });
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
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: LatLng(36.2387, 137.9688),
          initialZoom: 13,
          minZoom: 12,
          maxZoom: 18,
        ),
        children: [
          /// 🗺️ タイルレイヤー（オフライン地図）
          TileLayer(
            tileProvider: AssetTileProvider(),
            maxZoom: 18,
            urlTemplate: 'assets/map/newmatsumoto/{z}/{x}/{y}.png',
          ),

          /// 🟢 登山ルートを線で表示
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

      /// 🎯 現在地ボタン
      floatingActionButton: FloatingActionButton(
        onPressed: _startLocationStream,
        child: const Icon(Icons.gps_fixed),
      ),
    );
  }
}
