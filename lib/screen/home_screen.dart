import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/photo_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'camera_screen.dart';
import 'library_screen.dart';
import 'login_screen.dart';
import 'photo_caption_screen.dart';

class HomepageScreen extends StatefulWidget {
  const HomepageScreen({super.key});

  @override
  State<HomepageScreen> createState() => _HomepageScreenState();
}

class _HomepageScreenState extends State<HomepageScreen> {
  String userName = 'Mahasiswa';
  String userNim = '2415061';
  String roleLabel = 'Mahasiswa';
  int jumlahPostingan = 0;
  int jumlahAngkatan = 2024;
  List<PhotoModel> _photos = [];

  @override
  void initState() {
    super.initState();
    _bootstrapHome();
  }

  Future<void> _bootstrapHome() async {
    await _loadUserData();
    await _trackOpenLocation();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final currentNim = prefs.getString('user_nim') ?? '2415061';
    final rawPhotos = prefs.getStringList('photo_posts_$currentNim') ?? [];

    final parsedPhotos = <PhotoModel>[];
    for (final raw in rawPhotos) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          parsedPhotos.add(PhotoModel.fromMap(decoded));
        } else if (decoded is Map) {
          parsedPhotos.add(PhotoModel.fromMap(Map<String, dynamic>.from(decoded)));
        } else {
          parsedPhotos.add(PhotoModel.fromJson(raw));
        }
      } catch (_) {
        parsedPhotos.add(PhotoModel.fromJson(raw));
      }
    }

    final role = prefs.getString(SessionRole.roleKey) ?? SessionRole.viewer;

    if (!mounted) return;
    setState(() {
      userName = prefs.getString('user_name') ?? 'Mahasiswa';
      userNim = currentNim;
      roleLabel = role == SessionRole.admin ? 'Admin' : 'Mahasiswa';
      jumlahAngkatan = prefs.getInt('angkatan') ?? 2024;
      _photos = parsedPhotos;
      jumlahPostingan = _photos.length;
    });

    await prefs.setInt('postingan_$currentNim', jumlahPostingan);
    await prefs.setInt('postingan', jumlahPostingan);
  }

  Future<void> _trackOpenLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.low),
      );

      final prefs = await SharedPreferences.getInstance();
      final nim = prefs.getString('user_nim') ?? userNim;
      final locationText = '${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
      final openedAt = DateTime.now().toIso8601String();

      await prefs.setString('last_location_$nim', locationText);
      await prefs.setString('last_open_at_$nim', openedAt);
    } catch (_) {
      // Lokasi opsional.
    }
  }

  Future<void> _savePhotos() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('photo_posts_$userNim', _photos.map((p) => p.toJson()).toList());
    await prefs.setInt('postingan_$userNim', _photos.length);
    await prefs.setInt('postingan', _photos.length);
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _takePhoto() async {
    final capturedPhoto = await Navigator.of(context).push<PhotoModel>(
      MaterialPageRoute(builder: (context) => const CameraScreen()),
    );
    if (!mounted || capturedPhoto == null) return;

    final describedPhoto = await Navigator.of(context).push<PhotoModel>(
      MaterialPageRoute(builder: (context) => PhotoCaptionScreen(photo: capturedPhoto)),
    );
    if (!mounted || describedPhoto == null) return;

    setState(() {
      _photos.insert(0, describedPhoto);
      jumlahPostingan = _photos.length;
    });

    await _savePhotos();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Foto berhasil disimpan ke homepage')),
    );
  }

  Future<void> _showEditProfileDialog() async {
    final nameController = TextEditingController(text: userName);
    final nimController = TextEditingController(text: userNim);

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Profile'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nama',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nimController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'NPM',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (shouldSave != true) {
      nameController.dispose();
      nimController.dispose();
      return;
    }

    final newName = nameController.text.trim();
    final newNim = nimController.text.trim();
    nameController.dispose();
    nimController.dispose();

    if (newName.isEmpty || newNim.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama dan NPM wajib diisi')),
      );
      return;
    }

    if (!RegExp(r'^\d+$').hasMatch(newNim)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NPM hanya boleh berisi angka')),
      );
      return;
    }

    final previousNim = userNim;
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('user_name', newName);
    await prefs.setString('user_nim', newNim);
    await prefs.setString('registered_name_$newNim', newName);

    if (previousNim != newNim) {
      final oldPassword = prefs.getString('registered_password_$previousNim');
      if (oldPassword != null) {
        await prefs.setString('registered_password_$newNim', oldPassword);
        await prefs.remove('registered_password_$previousNim');
      }

      final oldPhotos = prefs.getStringList('photo_posts_$previousNim');
      if (oldPhotos != null) {
        await prefs.setStringList('photo_posts_$newNim', oldPhotos);
        await prefs.remove('photo_posts_$previousNim');
      }

      final oldPostingan = prefs.getInt('postingan_$previousNim');
      if (oldPostingan != null) {
        await prefs.setInt('postingan_$newNim', oldPostingan);
        await prefs.remove('postingan_$previousNim');
      }

      await prefs.remove('registered_name_$previousNim');
    }

    if (!mounted) return;
    setState(() {
      userName = newName;
      userNim = newNim;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile berhasil diperbarui')),
    );
  }

  void _onTapNav(int index) {
    if (index == 0) return;
    if (index == 1) {
      _takePhoto();
      return;
    }
    if (index == 2) {
      Navigator.pushNamed(context, '/attendance');
      return;
    }
    if (index == 3) {
      Navigator.pushNamed(context, '/find-my');
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const LibraryScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.background,
      body: Stack(
        children: [
          const AppBackground(child: SizedBox.expand()),
          const Positioned.fill(child: IgnorePointer(child: _GridOverlay())),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _loadUserData,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
                children: [
                  _ProfileHeaderCard(
                    name: userName,
                    nim: userNim,
                    role: roleLabel,
                    onEdit: _showEditProfileDialog,
                    onLogout: _logout,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          title: 'Total Postingan',
                          value: '$jumlahPostingan',
                          icon: Icons.feed_outlined,
                          emphasize: true,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatCard(
                          title: 'Angkatan',
                          value: '$jumlahAngkatan',
                          icon: Icons.event_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Feed Kegiatan',
                        style: TextStyle(
                          fontSize: 29 / 1.6,
                          fontWeight: FontWeight.w700,
                          color: AppPalette.textPrimary,
                        ),
                      ),
                      OutlinedButton(
                        onPressed: _loadUserData,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(10, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                          side: const BorderSide(color: AppPalette.accentSoft),
                          foregroundColor: AppPalette.accent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Refresh'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_photos.isEmpty)
                    const _EmptyFeedCard()
                  else
                    _PhotoFeedList(photos: _photos),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _HomeBottomBar(
        currentIndex: 0,
        onTap: _onTapNav,
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  final String name;
  final String nim;
  final String role;
  final VoidCallback onEdit;
  final VoidCallback onLogout;

  const _ProfileHeaderCard({
    required this.name,
    required this.nim,
    required this.role,
    required this.onEdit,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEA2B2F), Color(0xFFB80F17)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.18),
            ),
            child: const Icon(Icons.person_outline, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 33 / 1.6,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'NPM: $nim',
                  style: const TextStyle(
                    color: Color(0xFFFFD9DC),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    role,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit Profile',
            onPressed: onEdit,
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: onLogout,
            icon: const Icon(Icons.logout, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool emphasize;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D22),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: emphasize ? const Color(0xFF7E1D25) : const Color(0xFF2D333C),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: emphasize ? const Color(0xFFD84A4A) : const Color(0xFF7F8791),
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF8F97A3),
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    color: emphasize ? AppPalette.accent : AppPalette.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 24 / 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFeedCard extends StatelessWidget {
  const _EmptyFeedCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 230,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF402128)),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.description_outlined, size: 50, color: Color(0xFF9097A1)),
            SizedBox(height: 10),
            Text(
              'Belum ada postingan',
              style: TextStyle(
                color: Color(0xFFC2C7CE),
                fontSize: 25 / 1.6,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 6),
            Text(
              'Mulai dokumentasi dengan klik tombol Kamera',
              style: TextStyle(
                color: Color(0xFF8A919B),
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoFeedList extends StatelessWidget {
  final List<PhotoModel> photos;

  const _PhotoFeedList({required this.photos});

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: photos.map((item) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: const Color(0xFF1A1D22),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF402128)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.file(
                File(item.path),
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    height: 220,
                    alignment: Alignment.center,
                    color: const Color(0xFF13161A),
                    child: const Text(
                      'Foto tidak ditemukan',
                      style: TextStyle(color: Color(0xFF9AA2AE)),
                    ),
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name.isEmpty ? 'Tanpa Nama' : item.name,
                      style: const TextStyle(
                        color: AppPalette.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('NPM: ${item.npm.isEmpty ? '-' : item.npm}', style: const TextStyle(color: Color(0xFFB8BEC8))),
                    const SizedBox(height: 4),
                    Text(_formatDate(item.date), style: const TextStyle(color: Color(0xFF8E97A2), fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _HomeBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _HomeBottomBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF171A1F),
        border: Border(top: BorderSide(color: AppPalette.accent.withValues(alpha: 0.4))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _HomeNavItem(
              icon: Icons.home_outlined,
              label: 'Home',
              selected: currentIndex == 0,
              onTap: () => onTap(0),
            ),
            _HomeNavItem(
              icon: Icons.photo_camera_outlined,
              label: 'Kamera',
              selected: currentIndex == 1,
              onTap: () => onTap(1),
            ),
            _HomeNavItem(
              icon: Icons.assignment_outlined,
              label: 'Absensi',
              selected: currentIndex == 2,
              onTap: () => onTap(2),
            ),
            _HomeNavItem(
              icon: Icons.place_outlined,
              label: 'Lokasi',
              selected: currentIndex == 3,
              onTap: () => onTap(3),
            ),
            _HomeNavItem(
              icon: Icons.folder_open_outlined,
              label: 'Library',
              selected: currentIndex == 4,
              onTap: () => onTap(4),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _HomeNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppPalette.accent : const Color(0xFF8E97A2);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridOverlay extends StatelessWidget {
  const _GridOverlay();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GridPainter());
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0x11A24B52)
      ..strokeWidth = 1;

    const step = 42.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
