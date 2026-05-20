import 'package:flutter/material.dart';
import 'package:identimate_test1/core/app_chrome.dart';
import 'package:identimate_test1/screen/folder_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LibraryFoldersScreen extends StatefulWidget {
  const LibraryFoldersScreen({super.key});

  @override
  State<LibraryFoldersScreen> createState() => _LibraryFoldersScreenState();
}

class _LibraryFoldersScreenState extends State<LibraryFoldersScreen> {
  late final List<int> _years;
  final Map<int, int> _nameCounts = <int, int>{};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    final currentYear = DateTime.now().year;
    _years = List<int>.generate(
      currentYear - 1998 + 1,
      (index) => 1998 + index,
    );
    _loadNameCounts();
  }

  Future<void> _loadNameCounts() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<int, int> newCounts = <int, int>{};

    for (final year in _years) {
      final names = prefs.getStringList('names_$year') ?? const <String>[];
      newCounts[year] = names.length;
    }

    if (!mounted) return;
    setState(() {
      _nameCounts
        ..clear()
        ..addAll(newCounts);
      _isLoading = false;
    });
  }

  int get _totalStudents {
    return _nameCounts.values.fold(0, (sum, count) => sum + count);
  }

  Future<void> _openFolder(int year) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => FolderDetailScreen(year: year),
      ),
    );

    if (!mounted) return;
    await _loadNameCounts();
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadNameCounts,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        children: [
          const Text(
            'Library',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Arsip mahasiswa per angkatan disusun dalam folder agar admin mudah mengelola data dan mahasiswa mudah menelusuri daftar nama.',
            style: TextStyle(
              color: AppPalette.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Folder: ${_years.length} · Total data mahasiswa: $_totalStudents',
            style: const TextStyle(
              color: AppPalette.textMuted,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          if (_isLoading)
            const AppPanel(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final crossAxisCount = constraints.maxWidth >= 720 ? 3 : 2;

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.92,
                  ),
                  itemCount: _years.length,
                  itemBuilder: (context, index) {
                    final year = _years[index];
                    final count = _nameCounts[year] ?? 0;

                    return _FolderCard(
                      year: year,
                      count: count,
                      onTap: () => _openFolder(year),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }
}

class _FolderCard extends StatelessWidget {
  const _FolderCard({
    required this.year,
    required this.count,
    required this.onTap,
  });

  final int year;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        decoration: BoxDecoration(
          color: AppPalette.surface.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppPalette.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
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
                  size: 46,
                  color: AppPalette.accent,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Angkatan $year',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppPalette.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '$count mahasiswa',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppPalette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
