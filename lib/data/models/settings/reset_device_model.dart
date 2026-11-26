import '../../../domain/entities/settings/reset_device_entity.dart';

class ResetDeviceModel {
  final String? deviceId;
  final String? imei;
  final String? action;
  final String? command;
  final String? resetValue;
  final String? topic;
  final String? message;

  const ResetDeviceModel({
    this.deviceId,
    this.imei,
    this.action,
    this.command,
    this.resetValue,
    this.topic,
    this.message,
  });

  factory ResetDeviceModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};

    final payload = data['payload'] is Map<String, dynamic>
        ? data['payload'] as Map<String, dynamic>
        : <String, dynamic>{};

    return ResetDeviceModel(
      deviceId: (data['device_id'] ?? json['device_id'])?.toString(),
      imei: (data['imei'] ?? json['imei'])?.toString(),
      action: (data['action'] ?? json['action']) as String?,
      command: (data['command'] ?? json['command']) as String?,
      resetValue: payload['RESET']?.toString(),
      topic: (data['topic'] ?? json['topic']) as String?,
      message: json['message'] as String?,
    );
  }

  ResetDeviceEntity toEntity() => ResetDeviceEntity(
    deviceId: deviceId,
    imei: imei,
    action: action,
    command: command,
    resetValue: resetValue,
    topic: topic,
    message: message,
  );
}
