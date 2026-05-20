import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FindMyScreen extends StatefulWidget {
  const FindMyScreen({super.key});

  @override
  State<FindMyScreen> createState() => _FindMyScreenState();
}

class _FindMyScreenState extends State<FindMyScreen> {
  final _eventController = TextEditingController();
  bool _loading = false;
  String _currentLocation = '-';
  String _lastEvent = '-';
  String _lastTime = '-';

  @override
  void initState() {
    super.initState();
    _loadLast();
  }

  Future<void> _loadLast() async {
    final prefs = await SharedPreferences.getInstance();
    final nim = prefs.getString('user_nim') ?? 'unknown';
    final raw = prefs.getString('findmy_last_$nim');
    if (raw == null) return;

    try {
      final map = jsonDecode(raw);
      if (!mounted || map is! Map) return;
      setState(() {
        _lastEvent = map['event']?.toString() ?? '-';
        _currentLocation = map['location']?.toString() ?? '-';
        _lastTime = map['time']?.toString() ?? '-';
      });
    } catch (_) {
      // ignore
    }
  }

  Future<void> _updateLocation() async {
    final event = _eventController.text.trim();
    if (event.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi nama event terlebih dahulu')),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Layanan lokasi tidak aktif');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi ditolak');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      final locationText =
          '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
      final now = DateTime.now().toIso8601String();

      final prefs = await SharedPreferences.getInstance();
      final nim = prefs.getString('user_nim') ?? 'unknown';

      final payload = jsonEncode({
        'event': event,
        'location': locationText,
        'time': now,
      });

      await prefs.setString('findmy_last_$nim', payload);

      final history = prefs.getStringList('findmy_history_$nim') ?? [];
      history.insert(0, payload);
      await prefs.setStringList('findmy_history_$nim', history.take(30).toList());

      if (!mounted) return;
      setState(() {
        _lastEvent = event;
        _currentLocation = locationText;
        _lastTime = now;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi event berhasil diperbarui')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil lokasi: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _eventController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Find My Event')),
      body: AppBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            const AppHeroBanner(
              title: 'Find My',
              subtitle:
                  'Catat posisi terbaru saat kamu berada di kegiatan atau event tertentu agar lokasi terakhir mudah dilacak.',
              icon: Icons.my_location_outlined,
            ),
            const SizedBox(height: 16),
            AppPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AppSectionTitle(
                    title: 'Update Lokasi',
                    subtitle: 'Masukkan nama kegiatan lalu kirim titik lokasi saat ini.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _eventController,
                    style: const TextStyle(color: AppPalette.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Nama Event/Kegiatan',
                      prefixIcon: Icon(Icons.event_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loading ? null : _updateLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(_loading ? 'Memproses...' : 'Update Lokasi Saya'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(
                    title: 'Posisi Terakhir',
                    subtitle: 'Riwayat ringkas lokasi terakhir yang berhasil direkam.',
                  ),
                  const SizedBox(height: 12),
                  Text('Event: $_lastEvent'),
                  const SizedBox(height: 4),
                  Text('Lokasi: $_currentLocation'),
                  const SizedBox(height: 4),
                  Text('Waktu: $_lastTime'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
