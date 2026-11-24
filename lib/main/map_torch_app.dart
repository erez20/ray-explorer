import 'package:flutter/material.dart';
import 'package:map_torch/ui/routes/app_router.dart';
import 'package:map_torch/ui/theme/app_colors.dart';

class MapTorchApp extends StatefulWidget {
  const MapTorchApp({super.key});

  @override
  State<MapTorchApp> createState() => _MapTorchAppState();
}

class _MapTorchAppState extends State<MapTorchApp> {
  final _router = AppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Map Torch',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      ),
      routerConfig: _router.config(),
    );
  }
}
