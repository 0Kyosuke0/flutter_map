import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_example/widgets/drawer/menu_drawer.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart'; // ← 現在地取得用を追加

class BundledOfflineMapPage extends StatefulWidget {
  static const String route = '/bundled_offline_map';

  const BundledOfflineMapPage({super.key});

  @override
  State<BundledOfflineMapPage> createState() => _BundledOfflineMapPageState();
}

class _BundledOfflineMapPageState extends State<BundledOfflineMapPage> {
  LatLng? _currentPosition; // 現在地を保存
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    _getCurrentLocation(); // 起動時に現在地を取得
  }

  // /// 現在地を取得する関数
  // Future<void> _getCurrentLocation() async {
  //   // 位置情報の権限を確認・要求
  //   bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
  //   if (!serviceEnabled) {
  //     await Geolocator.openLocationSettings();
  //     return;
  //   }

  //   LocationPermission permission = await Geolocator.checkPermission();
  //   if (permission == LocationPermission.denied) {
  //     permission = await Geolocator.requestPermission();
  //     if (permission == LocationPermission.denied) {
  //       return;
  //     }
  //   }

  //   if (permission == LocationPermission.deniedForever) {
  //     return;
  //   }

  //   // 現在地を取得
  //   final position = await Geolocator.getCurrentPosition(
  //     desiredAccuracy: LocationAccuracy.high,
  //   );

  //   setState(() {
  //     _currentPosition = LatLng(position.latitude, position.longitude);
  //   });

  //   // 地図を現在地に移動
  //   _mapController.move(_currentPosition!, 14);
  // }

  Future<void> _getCurrentLocation() async {
    // 位置情報サービスが有効か確認
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings(); // 設定を開く
      return;
    }

    // 権限の確認
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return; // 権限がない場合は終了
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return; // 永久拒否の場合も終了
    }

    // ✅ GPSのみによる高精度取得
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.bestForNavigation,
    );

    setState(() {
      _currentPosition = LatLng(position.latitude, position.longitude);
    });

    // 地図を現在地に移動
    _mapController.move(_currentPosition!, 14);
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
          minZoom: 13,
          maxZoom: 18,
        ),
        children: [
          TileLayer(
            tileProvider: AssetTileProvider(),
            maxZoom: 18,
            urlTemplate: 'assets/map/newmatsumoto/{z}/{x}/{y}.png',
          ),

          // 現在地をマーカーで表示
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

      // 右下に「現在地取得」ボタンを追加（任意）
      floatingActionButton: FloatingActionButton(
        onPressed: _getCurrentLocation,
        child: const Icon(Icons.gps_fixed),
      ),
    );
  }
}
