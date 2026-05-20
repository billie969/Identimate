import 'package:identimate_test1/core/app_database.dart';
import 'package:identimate_test1/core/session_role.dart';
import 'package:identimate_test1/features/home/domain/home_dashboard_summary.dart';
import 'package:identimate_test1/features/posts/data/post_repository.dart';
import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeRepository {
  HomeRepository({
    AppDatabase? database,
    PostRepository? postRepository,
  })  : _database = database ?? AppDatabase.instance,
        _postRepository = postRepository ?? PostRepository(database: database ?? AppDatabase.instance);

  final AppDatabase _database;
  final PostRepository _postRepository;

  Future<HomeDashboardSummary> getDashboardSummary(AppUserSession session) async {
    final prefs = await SharedPreferences.getInstance();
    final recentPosts = await _postRepository.getPostsByUser(session.npm, limit: 20);
    final postCount = await _postRepository.getPostCountByUser(session.npm);
    final attendanceCount =
        session.role == SessionRole.admin
            ? 0
            : await _database.countAttendanceByNim(session.npm);
    final lastLocation = prefs.getString('last_location_${session.npm}') ?? 'Belum terekam';
    final lastOpenedAt = DateTime.tryParse(prefs.getString('last_open_at_${session.npm}') ?? '');

    await prefs.setInt('postingan_${session.npm}', postCount);
    if ((prefs.getString('user_nim') ?? '') == session.npm) {
      await prefs.setInt('postingan', postCount);
    }

    return HomeDashboardSummary(
      session: session,
      postCount: postCount,
      attendanceCount: attendanceCount,
      lastKnownLocation: lastLocation,
      recentPosts: recentPosts,
      lastOpenedAt: lastOpenedAt,
    );
  }
}
