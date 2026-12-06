import 'package:ringbak/features/map/domain/university_config.dart';

enum OfflineMapStatus {
  notDownloaded,
  downloading,
  ready,
  unavailablePendingSurvey,
  error,
}

class OfflineMapState {
  const OfflineMapState({
    required this.status,
    this.progress = 0.0,
    this.estimatedSizeMb,
    this.errorMessage,
  });

  final OfflineMapStatus status;
  final double progress;
  final double? estimatedSizeMb;
  final String? errorMessage;

  OfflineMapState copyWith({
    OfflineMapStatus? status,
    double? progress,
    double? estimatedSizeMb,
    String? errorMessage,
  }) {
    return OfflineMapState(
      status: status ?? this.status,
      progress: progress ?? this.progress,
      estimatedSizeMb: estimatedSizeMb ?? this.estimatedSizeMb,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

/// Manages offline vector-tile region downloads per university campus.
abstract interface class OfflineMapManager {
  Stream<OfflineMapState> watchState(String uniId);
  Future<OfflineMapState> checkStatus(UniversityConfig config);
  Future<void> downloadRegion(UniversityConfig config, {required bool isDark});
  void dispose();
}
