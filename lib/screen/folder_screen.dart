import 'package:flutter/material.dart';
import 'name_model.dart';

class FolderDetailScreen extends StatefulWidget {
  final int year;

  const FolderDetailScreen({super.key, required this.year});

  @override
  State<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends State<FolderDetailScreen> {
  final List<NameModel> _names = [];
  bool _isLoading = true;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _npmController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNames();
  }

  Future<void> _loadNames() async {
    // Simulasi load data (nanti bisa diganti dengan database/API)
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    setState(() {
      _isLoading = false;
    });
  }

  void _addName() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Nama tidak boleh kosong')));
      return;
    }
    if (_npmController.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('NPM tidak boleh kosong')));
      return;
    }

    setState(() {
      _names.add(
        NameModel(name: _nameController.text.trim(), npm: _npmController.text.trim()),
      );
    });

    _nameController.clear();
    _npmController.clear();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Data berhasil ditambahkan')));
  }

  void _deleteName(int index) async {
    setState(() {
      _names.removeAt(index);
    });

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
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text('Angkatan ${widget.year}'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _addName,
            tooltip: 'Tambah Data',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _names.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 80,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Belum ada data',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Angkatan ${widget.year} belum memiliki data',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _addName,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Data'),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _names.length,
              itemBuilder: (context, index) {
                final student = _names[index];
                return _buildNameCard(student, index);
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addName,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildNameCard(NameModel student, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple,
          child: Text(
            student.name.isNotEmpty ? student.name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(
          student.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('NPM: ${student.npm}'),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _deleteName(index),
        ),
      ),
    );
  }
}
