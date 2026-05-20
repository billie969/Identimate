import 'package:identimate_test1/core/app_database.dart';
import 'package:identimate_test1/features/posts/domain/activity_post.dart';
import 'package:identimate_test1/photo_model.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PostRepository {
  PostRepository({AppDatabase? database}) : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<void> createPost({
    required AppUserSession session,
    required String photoPath,
    required String caption,
  }) async {
    final createdAt = DateTime.now();
    final post = ActivityPost(
      id: _buildPostId(
        userNpm: session.npm,
        photoPath: photoPath,
        createdAt: createdAt,
      ),
      userNpm: session.npm,
      authorName: session.name,
      authorNpm: session.npm,
      photoPath: photoPath,
      caption: caption.trim(),
      createdAt: createdAt,
    );

    await _database.upsertPost(post.toMap());
    await _syncLegacyPostCount(session.npm);
  }

  Future<List<ActivityPost>> getPostsByUser(
    String userNpm, {
    int? limit,
  }) async {
    await _migrateLegacyPostsIfNeeded(userNpm);
    final rows = await _database.fetchPostsByUser(userNpm, limit: limit);
    return rows.map(ActivityPost.fromMap).toList();
  }

  Future<int> getPostCountByUser(String userNpm) async {
    await _migrateLegacyPostsIfNeeded(userNpm);
    return _database.countPostsByUser(userNpm);
  }

  Future<ActivityPost?> getPostById(String id) async {
    final row = await _database.findPostById(id);
    if (row == null) return null;
    return ActivityPost.fromMap(row);
  }

  Future<void> _migrateLegacyPostsIfNeeded(String userNpm) async {
    final prefs = await SharedPreferences.getInstance();
    final rawPosts = prefs.getStringList('photo_posts_$userNpm') ?? const <String>[];
    for (final raw in rawPosts) {
      final legacyPost = PhotoModel.fromJson(raw);
      final fallbackName =
          legacyPost.name.isNotEmpty ? legacyPost.name : 'Mahasiswa $userNpm';
      final fallbackNpm =
          legacyPost.npm.isNotEmpty ? legacyPost.npm : userNpm;
      final createdAt = legacyPost.date;

      final post = ActivityPost(
        id: _buildPostId(
          userNpm: userNpm,
          photoPath: legacyPost.path,
          createdAt: createdAt,
        ),
        userNpm: userNpm,
        authorName: fallbackName,
        authorNpm: fallbackNpm,
        photoPath: legacyPost.path,
        caption: 'Dokumentasi kegiatan',
        createdAt: createdAt,
      );
      await _database.upsertPost(post.toMap());
    }

    await _syncLegacyPostCount(userNpm);
  }

  Future<void> _syncLegacyPostCount(String userNpm) async {
    final prefs = await SharedPreferences.getInstance();
    final count = await _database.countPostsByUser(userNpm);
    await prefs.setInt('postingan_$userNpm', count);
    if ((prefs.getString('user_nim') ?? '') == userNpm) {
      await prefs.setInt('postingan', count);
    }
  }

  String _buildPostId({
    required String userNpm,
    required String photoPath,
    required DateTime createdAt,
  }) {
    return '${userNpm}_${createdAt.microsecondsSinceEpoch}_${photoPath.hashCode.abs()}';
  }
}
