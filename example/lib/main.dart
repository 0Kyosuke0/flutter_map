import 'package:flutter/material.dart';
import 'package:flutter_map_example/pages/bundled_offline_map.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Offline Hiking Map',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF8dea88),
      ),
      home: const BundledOfflineMapPage(),
    );
  }
}
