import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/features/profile/data/profile_exception.dart';
import 'package:identimate_test1/features/profile/data/profile_repository.dart';
import 'package:identimate_test1/shared/widgets/app_page_scaffold.dart';
import 'package:identimate_test1/sharedwidgets/app_page_scaffold.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _npmController = TextEditingController();
  final _profileRepository = ProfileRepository();

  bool _isLoading = true;
  bool _isSaving = false;
  bool _isAdminSession = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final session = await _profileRepository.getActiveSession();
    final user = await _profileRepository.getActiveUser();
    if (!mounted) return;

    _isAdminSession = session?.role == 'admin';
    _nameController.text = user?.name ?? session?.name ?? '';
    _npmController.text = user?.npm ?? session?.npm ?? '';

    setState(() => _isLoading = false);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      await _profileRepository.updateActiveProfile(
        name: _nameController.text,
        npm: _npmController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
      Navigator.of(context).pop(true);
    } on ProfileException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan profil gagal disimpan.')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _npmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: AppBackground(child: Center(child: CircularProgressIndicator())),
      );
    }

    return AppPageScaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AppSectionTitle(
            title: 'Edit profil',
            subtitle:
                'Nama dan NPM memperbarui sesi aktif dan beranda.',
          ),
          const SizedBox(height: 18),
          AppPanel(
            child: _isAdminSession
                ? const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSectionTitle(
                        title: 'Akun admin terkunci',
                        subtitle:
                            'Akun demo admin dipertahankan tetap statis agar skenario testing login tidak berubah.',
                      ),
                      SizedBox(height: 18),
                      Text(
                        'Silakan gunakan akun mahasiswa jika ingin mencoba alur edit profil.',
                        style: TextStyle(
                          color: AppPalette.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  )
                : Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppSectionTitle(
                          title: 'Informasi dasar',
                          subtitle:
                              'Gunakan identitas yang akan dipakai konsisten di homepage dan fase berikutnya.',
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nama lengkap',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama wajib diisi';
                            }
                            if (value.trim().length < 3) {
                              return 'Nama minimal 3 karakter';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _npmController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(10),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'NPM',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'NPM wajib diisi';
                            }
                            if (value.trim().length < 7) {
                              return 'NPM minimal 7 digit';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: _isSaving ? null : _save,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Simpan perubahan'),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
