import 'package:ringbak/features/map/domain/campus_stop.dart';

/// Repository for campus stops and points of interest.
abstract interface class StopRepository {
  Future<List<CampusStop>> getStops(String uniId);
  Stream<List<CampusStop>> watchStops(String uniId);
}
