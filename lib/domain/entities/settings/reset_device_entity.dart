import 'package:equatable/equatable.dart';

class ResetDeviceEntity extends Equatable {
  final String? deviceId;
  final String? imei;
  final String? action;
  final String? command;
  final String? resetValue;
  final String? topic;
  final String? message;

  const ResetDeviceEntity({
    this.deviceId,
    this.imei,
    this.action,
    this.command,
    this.resetValue,
    this.topic,
    this.message,
  });

  static const Object _unset = Object();

  ResetDeviceEntity copyWith({
    Object? deviceId = _unset,
    Object? imei = _unset,
    Object? action = _unset,
    Object? command = _unset,
    Object? resetValue = _unset,
    Object? topic = _unset,
    Object? message = _unset,
  }) {
    return ResetDeviceEntity(
      deviceId: identical(deviceId, _unset)
          ? this.deviceId
          : deviceId as String?,
      imei: identical(imei, _unset) ? this.imei : imei as String?,
      action: identical(action, _unset) ? this.action : action as String?,
      command: identical(command, _unset) ? this.command : command as String?,
      resetValue: identical(resetValue, _unset)
          ? this.resetValue
          : resetValue as String?,
      topic: identical(topic, _unset) ? this.topic : topic as String?,
      message: identical(message, _unset) ? this.message : message as String?,
    );
  }

  @override
  List<Object?> get props => [
    deviceId,
    imei,
    action,
    command,
    resetValue,
    topic,
    message,
  ];
}
