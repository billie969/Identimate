import 'dart:io';

import 'package:flutter/material.dart';
import 'package:identimate_test1/app/app_routes.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/features/home/data/home_repository.dart';
import 'package:identimate_test1/features/home/domain/home_dashboard_summary.dart';
import 'package:identimate_test1/features/posts/domain/activity_post.dart';
import 'package:identimate_test1/features/posts/presentation/screens/camera_capture_screen.dart';
import 'package:identimate_test1/features/posts/presentation/screens/create_post_screen.dart';
import 'package:identimate_test1/features/posts/presentation/screens/photo_preview_screen.dart';
import 'package:identimate_test1/features/posts/presentation/screens/post_detail_screen.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:identimate_test1/shared/widgets/app_stat_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.session,
    required this.onProfileUpdated,
  });

  final AppUserSession session;
  final Future<void> Function() onProfileUpdated;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _homeRepository = HomeRepository();

  HomeDashboardSummary? _summary;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.npm != widget.session.npm || oldWidget.session.name != widget.session.name) {
      _loadOverview();
    }
  }

  Future<void> _loadOverview() async {
    final summary = await _homeRepository.getDashboardSummary(widget.session);
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _isLoading = false;
    });
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).pushNamed(AppRoutes.editProfile);
    if (updated == true) {
      await widget.onProfileUpdated();
      await _loadOverview();
    }
  }

  Future<void> _startPostFlow() async {
    final capturedPath = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CameraCaptureScreen()),
    );
    if (!mounted || capturedPath == null) return;

    final approvedPath = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => PhotoPreviewScreen(imagePath: capturedPath),
      ),
    );
    if (!mounted || approvedPath == null) return;

    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CreatePostScreen(
          session: widget.session,
          imagePath: approvedPath,
        ),
      ),
    );
    if (!mounted || created != true) return;

    await _loadOverview();
  }

  Future<void> _openPostDetail(ActivityPost post) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(post: post),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Belum tercatat';
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 19) return 'Selamat sore';
    return 'Selamat malam';
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final displaySession = summary?.session ?? widget.session;

    return RefreshIndicator(
      onRefresh: _loadOverview,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_greeting()}, ${displaySession.name.split(' ').first}',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppPalette.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Ringkasan akun, aktivitas, dan dokumentasi terbaru kamu ada di sini.',
                      style: TextStyle(
                        color: AppPalette.textSecondary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loadOverview,
                icon: const Icon(Icons.refresh_outlined),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFE03539),
                  Color(0xFF871419),
                ],
              ),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.person_outline,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displaySession.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'NPM ${displaySession.npm}',
                            style: const TextStyle(
                              color: Color(0xFFFFDFE2),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              SessionRole.displayLabel(displaySession.role),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit profile',
                      onPressed: _openEditProfile,
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _ProfileMetaCard(
                        label: 'Login terakhir',
                        value: _formatDate(displaySession.lastLoginAt),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ProfileMetaCard(
                        label: 'Lokasi terakhir',
                        value: summary?.lastKnownLocation ?? 'Belum terekam',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppStatCard(
                  label: 'Postingan',
                  value: _isLoading ? '...' : '${summary?.postCount ?? 0}',
                  icon: Icons.collections_bookmark_outlined,
                  emphasize: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppStatCard(
                  label: 'Absensi',
                  value: _isLoading ? '...' : '${summary?.attendanceCount ?? 0}',
                  icon: Icons.fact_check_outlined,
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
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.textPrimary,
                ),
              ),
              OutlinedButton.icon(
                onPressed: _startPostFlow,
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: const Text('Tambah post'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_isLoading)
            const AppPanel(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if ((summary?.recentPosts ?? const <ActivityPost>[]).isEmpty)
            AppPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppSectionTitle(
                    title: 'Belum ada dokumentasi',
                    subtitle: 'Mulai ambil foto kegiatan agar feed homepage terisi sesuai akun aktif.',
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppPalette.backgroundSoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.photo_library_outlined,
                          size: 54,
                          color: AppPalette.textMuted,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Belum ada dokumentasi untuk ${displaySession.name}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppPalette.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Dokumentasi yang kamu simpan akan tampil di sini khusus untuk NPM ${displaySession.npm}.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppPalette.textMuted,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (final post in summary!.recentPosts)
                  _PostFeedCard(
                    post: post,
                    onTap: () => _openPostDetail(post),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _PostFeedCard extends StatelessWidget {
  const _PostFeedCard({
    required this.post,
    required this.onTap,
  });

  final ActivityPost post;
  final VoidCallback onTap;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$day/$month/${date.year} - $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppPalette.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.file(
              File(post.photoPath),
              width: double.infinity,
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 220,
                  alignment: Alignment.center,
                  color: AppPalette.surfaceSoft,
                  child: const Text(
                    'Foto tidak tersedia',
                    style: TextStyle(color: AppPalette.textSecondary),
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    post.caption,
                    style: const TextStyle(
                      color: AppPalette.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${post.authorName} - NPM ${post.authorNpm}',
                    style: const TextStyle(
                      color: AppPalette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatDate(post.createdAt),
                    style: const TextStyle(
                      color: AppPalette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMetaCard extends StatelessWidget {
  const _ProfileMetaCard({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFFFDADC),
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
