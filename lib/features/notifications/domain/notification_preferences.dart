/// FCM topic naming and notification preferences (Section 7.1).
class NotificationPreferences {
  const NotificationPreferences({
    this.arriving2Min = true,
    this.delays = true,
    this.emergencies = true,
  });

  final bool arriving2Min;
  final bool delays;
  final bool emergencies;

  NotificationPreferences copyWith({
    bool? arriving2Min,
    bool? delays,
    bool? emergencies,
  }) {
    return NotificationPreferences(
      arriving2Min: arriving2Min ?? this.arriving2Min,
      delays: delays ?? this.delays,
      emergencies: emergencies ?? this.emergencies,
    );
  }

  static String universityTopic(String uniId) => 'uni_$uniId';
  static String stopTopic(String uniId, String stopId) =>
      'uni_${uniId}_stop_$stopId';
}
