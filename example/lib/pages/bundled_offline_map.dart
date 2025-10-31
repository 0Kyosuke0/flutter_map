import 'dart:async'; // ← 追加
import 'package:flutter/material.dart';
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
  StreamSubscription<Position>? _positionStream; // ← 追加（位置情報監視用）

  @override
  void initState() {
    super.initState();
    _startLocationStream(); // ← 常時取得を開始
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

    // ストリームの設定
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5, // 5m動いたら更新（必要に応じて調整）
    );

    // すでに購読中なら一度キャンセル
    await _positionStream?.cancel();

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((Position position) {
      final newPos = LatLng(position.latitude, position.longitude);

      setState(() {
        _currentPosition = newPos;
      });

      // ✅ マップ中心を追従させたい場合のみ（コメント解除）
      // _mapController.move(newPos, _mapController.camera.zoom);
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel(); // ← ストリームを停止してメモリリーク防止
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
          TileLayer(
            tileProvider: AssetTileProvider(),
            maxZoom: 18,
            urlTemplate: 'assets/map/newmatsumoto/{z}/{x}/{y}.png',
          ),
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
    );
  }
}
