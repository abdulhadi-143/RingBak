enum AnnouncementSeverity { info, warning, critical }

class Announcement {
  const Announcement({
    required this.id,
    required this.titles,
    required this.bodies,
    required this.severity,
    required this.publishedAt,
    this.expiresAt,
  });

  final String id;
  final Map<String, String> titles;
  final Map<String, String> bodies;
  final AnnouncementSeverity severity;
  final DateTime publishedAt;
  final DateTime? expiresAt;

  String localizedTitle(String languageCode) {
    return titles[languageCode] ?? titles['tr'] ?? titles.values.firstOrNull ?? '';
  }

  String localizedBody(String languageCode) {
    return bodies[languageCode] ?? bodies['tr'] ?? bodies.values.firstOrNull ?? '';
  }
}
