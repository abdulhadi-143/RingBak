import 'package:ringbak/features/map/domain/campus_route.dart';

/// Repository for campus shuttle routes.
abstract interface class RouteRepository {
  Future<List<CampusRoute>> getRoutes(String uniId);
  Stream<List<CampusRoute>> watchRoutes(String uniId);
}
