import '../../../domain/entities/alerts/alert_entity.dart';

class AlertModel {
  final String id;
  final String? deviceId;
  final String imei;
  final String topic;
  final String code;
  final String type;
  final String severity;
  final bool isAcknowledged;
  final String description;
  final String createdAt;

  const AlertModel({
    required this.id,
    this.deviceId,
    required this.imei,
    required this.topic,
    required this.code,
    required this.type,
    required this.severity,
    required this.isAcknowledged,
    required this.description,
    required this.createdAt,
  });

  factory AlertModel.fromJson(Map<String, dynamic> json) => AlertModel(
    id: json['id']?.toString() ?? '',
    deviceId: (json['device_id'] ?? json['deviceId'])?.toString(),
    imei: json['imei']?.toString() ?? '',
    topic: json['topic']?.toString() ?? '',
    code: json['code']?.toString() ?? '',
    type: json['type']?.toString() ?? 'alert',
    severity: json['severity']?.toString() ?? 'info',
    isAcknowledged:
        (json['is_acknowledged'] ?? json['isAcknowledged']) as bool? ?? false,
    description: (json['description'] ?? json['message'])?.toString() ?? '',
    createdAt: (json['created_at'] ?? json['createdAt'])?.toString() ?? '',
  );

  AlertEntity toEntity() => AlertEntity(
    id: id,
    imei: imei,
    topic: topic,
    code: code,
    type: type == 'alert' ? AlertType.alert : AlertType.error,
    severity: _parseSeverity(severity),
    isAcknowledged: isAcknowledged,
    description: description,
    createdAt: createdAt,
  );
}

AlertSeverity _parseSeverity(String value) {
  switch (value.toLowerCase()) {
    case 'info':
      return AlertSeverity.info;
    case 'advisory':
      return AlertSeverity.advisory;
    case 'warning':
      return AlertSeverity.warning;
    case 'medium':
      return AlertSeverity.medium;
    case 'high':
      return AlertSeverity.high;
    case 'critical':
      return AlertSeverity.critical;
    default:
      return AlertSeverity.info; // unknown -> least alarming
  }
}
