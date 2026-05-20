import 'package:identimate_test1/shared/models/app_user_session.dart';
import 'package:identimate_test1/features/posts/domain/activity_post.dart';

class HomeDashboardSummary {
  const HomeDashboardSummary({
    required this.session,
    required this.postCount,
    required this.attendanceCount,
    required this.lastKnownLocation,
    required this.recentPosts,
    this.lastOpenedAt,
  });

  final AppUserSession session;
  final int postCount;
  final int attendanceCount;
  final String lastKnownLocation;
  final List<ActivityPost> recentPosts;
  final DateTime? lastOpenedAt;
}
