import 'dart:io';

import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/features/posts/data/post_repository.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({
    super.key,
    required this.session,
    required this.imagePath,
  });

  final AppUserSession session;
  final String imagePath;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _captionController = TextEditingController();
  final _postRepository = PostRepository();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _captionController.text = 'Dokumentasi kegiatan mahasiswa';
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _savePost() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await _postRepository.createPost(
        session: widget.session,
        photoPath: widget.imagePath,
        caption: _captionController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Dokumentasi berhasil disimpan ke homepage.')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan dokumentasi: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lengkapi Dokumentasi')),
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AppSectionTitle(
                  title: 'Posting dokumentasi',
                  subtitle:
                      'Foto akan masuk ke feed beranda untuk akun yang sedang aktif.',
                ),
                const SizedBox(height: 16),
                AppPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.file(
                          File(widget.imagePath),
                          height: 240,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return Container(
                              height: 240,
                              alignment: Alignment.center,
                              color: AppPalette.surfaceSoft,
                              child: const Text('Foto tidak dapat ditampilkan'),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppPalette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Identitas post',
                              style: TextStyle(
                                color: AppPalette.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              widget.session.name,
                              style: const TextStyle(
                                color: AppPalette.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'NPM ${widget.session.npm}',
                              style: const TextStyle(
                                color: AppPalette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Form(
                        key: _formKey,
                        child: TextFormField(
                          controller: _captionController,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Keterangan foto',
                            alignLabelWithHint: true,
                            hintText: 'Jelaskan kegiatan yang sedang didokumentasikan.',
                            prefixIcon: Icon(Icons.notes_outlined),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Keterangan foto wajib diisi';
                            }
                            if (value.trim().length < 8) {
                              return 'Keterangan foto minimal 8 karakter';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _isSaving ? null : _savePost,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: Text(_isSaving ? 'Menyimpan...' : 'Simpan dokumentasi'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
