import 'package:dartz/dartz.dart';
import '../../entities/settings/reset_device_entity.dart';
import '../../failures/failure.dart';
import '../../repositories/settings_repository.dart';

class ResetDeviceUseCase {
  final SettingsRepository _repository;

  const ResetDeviceUseCase(this._repository);

  Future<Either<Failure, ResetDeviceEntity>> call({required String deviceId}) =>
      _repository.resetDevice(deviceId: deviceId);
}
