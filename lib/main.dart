import 'package:flutter/material.dart';

import 'screens/geo_capture_home_page.dart';
import 'viewmodels/geo_capture_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GeoTagApp());
}

class GeoTagApp extends StatelessWidget {
  const GeoTagApp({
    super.key,
    this.viewModel,
    this.autoInitCamera = true,
  });

  final GeoCaptureViewModel? viewModel;
  final bool autoInitCamera;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeoTag Capture',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F8),
      ),
      home: GeoCaptureHomePage(
        viewModel: viewModel,
        autoInitCamera: autoInitCamera,
      ),
    );
  }
}
