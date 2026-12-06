/// Smart recommendation outcome (Section 7.1).
enum RecommendationType { wait, walk, publicTransport }

class RecommendationResult {
  const RecommendationResult({
    required this.type,
    required this.waitMinutes,
  });

  final RecommendationType type;
  final int waitMinutes;
}

/// Pure Dart recommendation engine:
/// - Green `wait` if Ring ETA <= 3 min.
/// - Yellow `walk` if walking time < Ring ETA + ride time.
/// - Red `publicTransport` ONLY when `publicTransportEnabled` is true AND a
///   configured public line is faster (never faked).
abstract final class RecommendationEngine {
  static RecommendationResult evaluate({
    required int ringEtaMinutes,
    required int ringRideMinutes,
    required int walkingMinutes,
    bool publicTransportEnabled = false,
    int? publicTransportTotalMinutes,
  }) {
    if (ringEtaMinutes <= 3) {
      return RecommendationResult(
        type: RecommendationType.wait,
        waitMinutes: ringEtaMinutes,
      );
    }

    final totalRingMinutes = ringEtaMinutes + ringRideMinutes;
    if (publicTransportEnabled &&
        publicTransportTotalMinutes != null &&
        publicTransportTotalMinutes < walkingMinutes &&
        publicTransportTotalMinutes < totalRingMinutes) {
      return RecommendationResult(
        type: RecommendationType.publicTransport,
        waitMinutes: ringEtaMinutes,
      );
    }

    if (walkingMinutes < totalRingMinutes) {
      return RecommendationResult(
        type: RecommendationType.walk,
        waitMinutes: ringEtaMinutes,
      );
    }

    return RecommendationResult(
      type: RecommendationType.wait,
      waitMinutes: ringEtaMinutes,
    );
  }
}
