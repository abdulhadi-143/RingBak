import 'package:flutter_test/flutter_test.dart';
import 'package:ringbak/features/tracking/domain/recommendation_engine.dart';

void main() {
  group('RecommendationEngine', () {
    test('returns wait when ring ETA <= 3 min', () {
      final res = RecommendationEngine.evaluate(
        ringEtaMinutes: 3,
        ringRideMinutes: 6,
        walkingMinutes: 5,
      );
      expect(res.type, RecommendationType.wait);
    });

    test('returns walk when walking is faster than wait + ride', () {
      final res = RecommendationEngine.evaluate(
        ringEtaMinutes: 7,
        ringRideMinutes: 5,
        walkingMinutes: 8,
      );
      expect(res.type, RecommendationType.walk);
    });

    test('never returns publicTransport when feature flag is off', () {
      final res = RecommendationEngine.evaluate(
        ringEtaMinutes: 10,
        ringRideMinutes: 6,
        walkingMinutes: 12,
        publicTransportEnabled: false,
        publicTransportTotalMinutes: 4,
      );
      expect(res.type, RecommendationType.walk);
    });

    test('returns publicTransport only when enabled and strictly faster', () {
      final res = RecommendationEngine.evaluate(
        ringEtaMinutes: 10,
        ringRideMinutes: 6,
        walkingMinutes: 12,
        publicTransportEnabled: true,
        publicTransportTotalMinutes: 5,
      );
      expect(res.type, RecommendationType.publicTransport);
    });
  });
}
