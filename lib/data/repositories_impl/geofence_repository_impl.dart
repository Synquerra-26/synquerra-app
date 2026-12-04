import 'package:dartz/dartz.dart';
import '../../domain/entities/geofence/geofence_entity.dart';
import '../../domain/failures/failure.dart';
import '../../domain/repositories/geofence_repository.dart';
import '../datasources/remote/geofence_remote_datasource.dart';
import 'repository_helper.dart';

class GeofenceRepositoryImpl implements GeofenceRepository {
  final GeofenceRemoteDataSource _remote;
  GeofenceRepositoryImpl({required GeofenceRemoteDataSource remote})
    : _remote = remote;

  @override
  Future<Either<Failure, List<GeofenceEntity>>> getDeviceGeofences(
    String deviceId,
  ) => safeListCall(
    call: () => _remote.getGeofences(deviceId),
    toEntity: (m) => m.toEntity(),
  );

  @override
  Future<Either<Failure, GeofenceEntity>> createGeofence({
    required String deviceId,
    required String carrier,
    required String name,
    required bool isActive,
    // required bool isSyncToDevice,
    required List<Coordinate> coordinates,
    required String color,
    String? locality,
    String? block,
    String? district,
    String? state,
    String? postcode,
    String? country,
    String? landmark,
    String? address,
  }) => safeCall(
    call: () => _remote.createGeofence(
      deviceId: deviceId,
      carrier: carrier,
      name: name,
      isActive: isActive,
      // isSyncToDevice: isSyncToDevice,
      coordinates: coordinates,
      color: color,
      locality: locality,
      block: block,
      district: district,
      state: state,
      postcode: postcode,
      country: country,
      landmark: landmark,
      address: address,
    ),
    toEntity: (m) => m.toEntity(),
  );

  @override
  Future<Either<Failure, GeofenceEntity>> editGeofence({
    required String deviceId,
    required String carrier,
    required String name,
    required bool isActive,
    // required bool isSyncToDevice,
    required List<Coordinate> coordinates,
    required String color,
    required String geofenceNumber,
    required String id,
    String? locality,
    String? block,
    String? district,
    String? state,
    String? postcode,
    String? country,
    String? landmark,
    String? address,
  }) => safeCall(
    call: () => _remote.editGeofence(
      deviceId: deviceId,
      carrier: carrier,
      name: name,
      isActive: isActive,
      // isSyncToDevice: isSyncToDevice,
      coordinates: coordinates,
      color: color,
      geofenceNumber: geofenceNumber,
      id: id,
      locality: locality,
      block: block,
      district: district,
      state: state,
      postcode: postcode,
      country: country,
      landmark: landmark,
      address: address,
    ),
    toEntity: (m) => m.toEntity(),
  );

  @override
  Future<Either<Failure, Unit>> deleteGeofence({
    required String deviceId,
    required String id,
  }) => safeCall(
    call: () => _remote.deleteGeofence(deviceId: deviceId, id: id),
    toEntity: (_) => unit,
  );

  @override
  Future<Either<Failure, Unit>> assignGeofence({
    required String geofenceId,
    required String geofenceNumber,
  }) => safeCall(
    call: () => _remote.assignGeofence(
      geofenceId: geofenceId,
      geofenceNumber: geofenceNumber,
    ),
    toEntity: (_) => unit,
  );

  @override
  Future<Either<Failure, Unit>> unassignGeofence({
    required String geofenceId,
  }) => safeCall(
    call: () => _remote.unassignGeofence(geofenceId: geofenceId),
    toEntity: (_) => unit,
  );
}
