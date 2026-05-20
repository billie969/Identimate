import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'name_model.dart';

class FolderDetailScreen extends StatefulWidget {
  final int year;

  const FolderDetailScreen({super.key, required this.year});

  @override
  State<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends State<FolderDetailScreen> {
  List<NameModel> _names = [];
  bool _isLoading = true;
  bool _isAdmin = false;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _npmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNames = prefs.getStringList('names_${widget.year}') ?? [];
    final userRole = prefs.getString(SessionRole.roleKey) ?? SessionRole.viewer;

    if (!mounted) return;

    setState(() {
      _names = savedNames.map(_deserializeName).toList();
      _isAdmin = userRole == SessionRole.admin;
      _isLoading = false;
    });
  }

  Future<void> _saveNames() async {
    final prefs = await SharedPreferences.getInstance();
    final serializedNames =
        _names.map((e) => jsonEncode(e.toMap())).toList();
    await prefs.setStringList('names_${widget.year}', serializedNames);
  }

  NameModel _deserializeName(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return NameModel.fromMap(decoded);
      }
    } catch (_) {
      // Backward compatibility untuk format lama yang hanya menyimpan nama.
    }

    return NameModel(name: raw, npm: '-');
  }

  Future<void> _showAddNameDialog() async {
    if (!_isAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hanya admin yang bisa menambah nama')),
      );
      return;
    }

    _nameController.clear();
    _npmController.clear();

    final shouldAdd = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tambah Data Mahasiswa'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    hintText: 'Masukkan nama',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _npmController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                  decoration: const InputDecoration(
                    hintText: 'Masukkan NPM',
                  ),
                  onSubmitted: (_) => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (shouldAdd != true) return;

    final inputName = _nameController.text.trim();
    final inputNpm = _npmController.text.trim();

    if (inputName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama tidak boleh kosong')));
      return;
    }
    if (inputNpm.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('NPM tidak boleh kosong')));
      return;
    }
    if (!RegExp(r'^\d+$').hasMatch(inputNpm)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('NPM hanya boleh berisi angka')));
      return;
    }

    setState(() {
      _names.add(NameModel(name: inputName, npm: inputNpm));
    });
    await _saveNames();

    _nameController.clear();
    _npmController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data mahasiswa berhasil ditambahkan')),
    );
  }

  Future<void> _deleteName(int index) async {
    if (!_isAdmin) return;

    setState(() {
      _names.removeAt(index);
    });
    await _saveNames();

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Nama berhasil dihapus')));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _npmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Angkatan ${widget.year}'),
        actions: [
          if (_isAdmin)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _showAddNameDialog,
              tooltip: 'Tambah Data',
            ),
        ],
      ),
      body: AppBackground(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Angkatan ${widget.year}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppPalette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isAdmin
                              ? 'Kelola nama dan NPM. Total: ${_names.length}'
                              : 'Daftar mahasiswa. Total: ${_names.length}',
                          style: const TextStyle(
                            color: AppPalette.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _names.isEmpty
                        ? Center(
                            child: AppPanel(
                              margin: const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.person_outline,
                                    size: 72,
                                    color: AppPalette.textSecondary,
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Belum ada data',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppPalette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Angkatan ${widget.year} belum memiliki data mahasiswa.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: AppPalette.textSecondary),
                                  ),
                                  const SizedBox(height: 18),
                                  if (_isAdmin)
                                    FilledButton.icon(
                                      onPressed: _showAddNameDialog,
                                      icon: const Icon(Icons.add),
                                      label: const Text('Tambah Data'),
                                    ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            physics: const BouncingScrollPhysics(),
                            itemCount: _names.length,
                            itemBuilder: (context, index) {
                              final name = _names[index];
                              return _buildNameCard(name, index);
                            },
                          ),
                  ),
                ],
              ),
      ),
      floatingActionButton: _isAdmin
          ? FloatingActionButton(
              onPressed: _showAddNameDialog,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildNameCard(NameModel student, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppPalette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppPalette.border),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppPalette.accentSoft,
          child: Text(
            student.name.isNotEmpty ? student.name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(
          student.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppPalette.textPrimary,
          ),
        ),
        subtitle: Text(
          'NPM: ${student.npm}',
          style: const TextStyle(color: AppPalette.textSecondary),
        ),
        trailing: _isAdmin
            ? IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _deleteName(index),
              )
            : null,
      ),
    );
  }
}
