import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:identimate_test1/photo_model.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  List<CameraDescription>? cameras;
  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _mirrorPreview = false;
  bool _isFrontCamera = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    if (kIsWeb) {
      if (!mounted) return;
      setState(() {});
      return;
    }

    try {
      cameras = await availableCameras();

      if (cameras == null || cameras!.isEmpty) {
        if (!mounted) return;
        setState(() {});
        return;
      }

      CameraDescription selectedCamera;
      try {
        selectedCamera = cameras!.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
          orElse: () => cameras!.first,
        );
      } catch (_) {
        selectedCamera = cameras!.first;
      }

      _cameraController = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _cameraController!.initialize();

      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
        _mirrorPreview = false;
        _isFrontCamera =
            selectedCamera.lensDirection == CameraLensDirection.front;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengakses kamera: $e')));
    }
  }

  Future<void> _takePicture() async {
    if (!_isCameraInitialized || _cameraController == null) return;

    try {
      final XFile image = await _cameraController!.takePicture();
      final directory = await getApplicationDocumentsDirectory();
      final path =
          '${directory.path}/identimate_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await image.saveTo(path);
      await _fixMirroredFileIfNeeded(path);

      if (!mounted) return;
      final photo = PhotoModel.fromPath(path);
      Navigator.of(context).pop(photo);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
    }
  }

  Future<void> _fixMirroredFileIfNeeded(String path) async {
    if (!_isFrontCamera) return;

    final file = File(path);
    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return;

    final flipped = img.flipHorizontal(decoded);
    final encoded = img.encodeJpg(flipped, quality: 95);
    await file.writeAsBytes(encoded, flush: true);
  }

  @override
  Widget build(BuildContext context) {
    final preview =
        _isCameraInitialized && _cameraController != null
            ? _buildPreview()
            : const Center(child: CircularProgressIndicator());

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: const Text('Kamera')),
      body: preview,
      floatingActionButton: _isCameraInitialized
          ? FloatingActionButton(
              onPressed: _takePicture,
              child: const Icon(Icons.camera_alt),
            )
          : null,
    );
  }

  Widget _buildPreview() {
    final controller = _cameraController!;
    final previewSize = controller.value.previewSize;
    if (previewSize == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final rawPreview = SizedBox(
      width: previewSize.height,
      height: previewSize.width,
      child: CameraPreview(controller),
    );

    final safePreview = ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: _mirrorPreview
            ? Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..scaleByDouble(-1.0, 1.0, 1.0, 1.0),
                child: rawPreview,
              )
            : rawPreview,
      ),
    );

    return ColoredBox(
      color: Colors.black,
      child: SizedBox.expand(child: safePreview),
    );
  }
}


