// lib/src/features/insightmind/presentation/pages/biometric_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
import '../../providers/sensors_provider.dart';
import '../../providers/ppg_provider.dart';

class BiometricPage extends ConsumerStatefulWidget {
  const BiometricPage({super.key});

  @override
  ConsumerState<BiometricPage> createState() => _BiometricPageState();
}

class _BiometricPageState extends ConsumerState<BiometricPage> {
  CameraController? _controller;
  Future<void>? _initializeControllerFuture;

  // Variabel Tema agar kode tetap rapi
  final Color _deepDarkBrown = const Color(0xFF2D1B14);
  final Color _primaryBrown = const Color(0xFF634832);
  final Color _accentPink = const Color(0xFFE07A5F);
  final Color _creamHighlight = const Color(0xFFF4F1DE);

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak ada kamera tersedia')),
        );
        return;
      }

      final backCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      _initializeControllerFuture = _controller!.initialize();
      await _initializeControllerFuture;
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuka kamera: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ppg = ref.watch(ppgProvider);
    final accel = ref.watch(accelFeatureProvider);

    return Scaffold(
      backgroundColor: _creamHighlight, // Tema latar belakang
      appBar: AppBar(
        title: const Text(
          'Sensor & Biometrik',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        backgroundColor: _deepDarkBrown,
        foregroundColor: _creamHighlight,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // CAMERA PREVIEW
            Container(
              width: double.infinity,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
                minHeight: 200,
              ),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _deepDarkBrown, width: 3),
              ),
              clipBehavior: Clip.hardEdge,
              child: _controller != null && _controller!.value.isInitialized
                  ? FutureBuilder<void>(
                      future: _initializeControllerFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.done) {
                          return FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: _controller!.value.previewSize!.width,
                              height: _controller!.value.previewSize!.height,
                              child: CameraPreview(_controller!),
                            ),
                          );
                        } else if (snapshot.hasError) {
                          return Center(
                              child: Text('Error memuat kamera', 
                              style: TextStyle(color: _creamHighlight)));
                        } else {
                          return Center(
                              child: CircularProgressIndicator(color: _accentPink));
                        }
                      },
                    )
                  : Center(
                      child: Text('Memuat kamera...', 
                      style: TextStyle(color: _creamHighlight))),
            ),

            const SizedBox(height: 24),

            // PPG STATUS & KONTROL
            Card(
              elevation: 2,
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      ppg.capturing ? 'PPG Aktif (Sedang Mengukur)' : 'PPG Siap',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: ppg.capturing ? _accentPink : _deepDarkBrown,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildDataTile('Mean Luminance', ppg.mean.toStringAsFixed(4)),
                        _buildDataTile('Variance', ppg.variance.toStringAsFixed(4)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Jumlah Sample: ${ppg.samples.length}',
                      style: TextStyle(color: _primaryBrown, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: Icon(ppg.capturing ? Icons.stop : Icons.play_arrow),
                        label: Text(
                          ppg.capturing ? 'Stop Pengukuran' : 'Mulai PPG',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: ppg.capturing ? const Color(0xFFBC4749) : _primaryBrown,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                        ),
                        onPressed: () {
                          if (ppg.capturing) {
                            ref.read(ppgProvider.notifier).stopCapture();
                          } else {
                            ref.read(ppgProvider.notifier).startCapture();
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Letakkan jari di kamera belakang secara perlahan',
                      style: TextStyle(fontSize: 11, color: _primaryBrown.withOpacity(0.7)),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // ACCELEROMETER STATUS
            Card(
              elevation: 2,
              color: _deepDarkBrown, // Kontras dengan kartu atas
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'Accelerometer',
                      style: TextStyle(
                        fontSize: 16, 
                        fontWeight: FontWeight.bold, 
                        color: _creamHighlight
                      ),
                    ),
                    const SizedBox(height: 12),
                    accel.when(
                      data: (f) => Column(
                        children: [
                          _buildAccelRow('Mean Magnitude', f.mean.toStringAsFixed(4)),
                          const SizedBox(height: 4),
                          _buildAccelRow('Variance', f.variance.toStringAsFixed(4)),
                        ],
                      ),
                      loading: () => LinearProgressIndicator(color: _accentPink, backgroundColor: Colors.white10),
                      error: (_, __) => const Text('Error accelerometer', style: TextStyle(color: Colors.redAccent)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildDataTile(String title, String value) {
    return Column(
      children: [
        Text(title, style: TextStyle(fontSize: 12, color: _primaryBrown)),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _deepDarkBrown)),
      ],
    );
  }

  Widget _buildAccelRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: _creamHighlight.withOpacity(0.8), fontSize: 13)),
        Text(value, style: TextStyle(color: _creamHighlight, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
      ],
    );
  }
}