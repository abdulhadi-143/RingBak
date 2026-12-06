import 'package:ringbak/features/notifications/domain/announcement.dart';

/// Repository for campus announcements.
abstract interface class AnnouncementRepository {
  Stream<List<Announcement>> watchAnnouncements(String uniId);
}
