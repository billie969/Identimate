import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:identimate_test1/shared/widgets/empty_state_view.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key, required this.session});

  final AppUserSession session;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        const Text(
          'Riwayat',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppPalette.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Aktivitas absensi dan postingan untuk NPM ${session.npm}.',
          style: const TextStyle(
            color: AppPalette.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        AppPanel(
          child: EmptyStateView(
            icon: Icons.timeline_outlined,
            title: 'Belum ada aktivitas',
            subtitle: 'Setelah kamu melakukan absensi atau membuat postingan, riwayat akan tampil di halaman ini.',
          ),
        ),
      ],
    );
  }
}
