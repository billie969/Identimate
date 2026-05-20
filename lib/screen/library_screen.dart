import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'folder_detail_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final List<int> _years = List.generate(2025 - 1998 + 1, (index) => 1998 + index);
  final Map<int, int> _nameCounts = {};

  @override
  void initState() {
    super.initState();
    _loadNameCounts();
  }

  Future<void> _loadNameCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<int, int> newCounts = {};

    for (final year in _years) {
      final names = prefs.getStringList('names_$year') ?? [];
      newCounts[year] = names.length;
    }

    if (!mounted) return;
    setState(() {
      _nameCounts
        ..clear()
        ..addAll(newCounts);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Library'),
      ),
      body: AppBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: AppHeroBanner(
                title: 'Library',
                subtitle: 'Arsip mahasiswa per angkatan mulai 1998.',
                icon: Icons.folder_copy_outlined,
                actions: [
                  AppMetricChip(
                    icon: Icons.calendar_month_outlined,
                    label: 'Total folder',
                    value: '${_years.length}',
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.88,
                ),
                itemCount: _years.length,
                itemBuilder: (context, index) {
                  final year = _years[index];
                  return _buildFolderCard(context, year);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFolderCard(BuildContext context, int year) {
    final count = _nameCounts[year] ?? 0;

    return GestureDetector(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => FolderDetailScreen(year: year),
          ),
        );
        if (!mounted) return;
        _loadNameCounts();
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppPalette.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppPalette.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.folder,
                size: 48,
                color: AppPalette.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Angkatan $year',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppPalette.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$count Mahasiswa',
              style: const TextStyle(
                fontSize: 12,
                color: AppPalette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
