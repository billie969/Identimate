import 'package:flutter/material.dart';
import 'package:identimate_test1/app/app_routes.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.session,
    required this.onLogout,
    required this.onProfileUpdated,
  });

  final AppUserSession session;
  final Future<void> Function() onLogout;
  final Future<void> Function() onProfileUpdated;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _isLoggingOut = false;
  bool _isOpeningEditor = false;

  Future<void> _handleLogout() async {
    setState(() => _isLoggingOut = true);
    await widget.onLogout();
    if (mounted) {
      setState(() => _isLoggingOut = false);
    }
  }

  Future<void> _openEditProfile() async {
    setState(() => _isOpeningEditor = true);
    final updated = await Navigator.of(context).pushNamed(AppRoutes.editProfile);
    if (updated == true) {
      await widget.onProfileUpdated();
    }
    if (mounted) {
      setState(() => _isOpeningEditor = false);
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
      children: [
        const Text(
          'Profil',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: AppPalette.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Identitas dan pengaturan akun.',
          style: TextStyle(
            color: AppPalette.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: AppPalette.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      color: AppPalette.accent,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.session.name,
                          style: const TextStyle(
                            color: AppPalette.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'NPM ${widget.session.npm}',
                          style: const TextStyle(
                            color: AppPalette.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _InfoRow(
                label: 'Role',
                value: SessionRole.displayLabel(widget.session.role),
              ),
              const SizedBox(height: 10),
              _InfoRow(
                label: 'Login terakhir',
                value: _formatDate(widget.session.lastLoginAt),
              ),
              const SizedBox(height: 10),
              const _InfoRow(label: 'Status akun', value: 'Aktif'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppSectionTitle(
                title: 'Aksi Cepat',
                subtitle: 'Perubahan profil akan langsung tersinkron ke sesi aktif dan halaman utama.',
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _isOpeningEditor ? null : _openEditProfile,
                icon:
                    _isOpeningEditor
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.edit_outlined),
                label: Text(_isOpeningEditor ? 'Membuka editor...' : 'Edit profil'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.of(context).pushNamed(AppRoutes.register);
                },
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: const Text('Daftarkan akun lain'),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: _isLoggingOut ? null : _handleLogout,
                icon:
                    _isLoggingOut
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : const Icon(Icons.logout_outlined),
                label: Text(_isLoggingOut ? 'Memproses...' : 'Logout'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: const TextStyle(
              color: AppPalette.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppPalette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
