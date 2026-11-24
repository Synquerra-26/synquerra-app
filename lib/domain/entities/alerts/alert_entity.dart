import 'package:equatable/equatable.dart';

enum AlertSeverity { info, advisory, warning, medium, high, critical }

enum AlertType { alert, error }

class AlertEntity extends Equatable {
  final String id;
  final String imei;
  final String topic;
  final String code;
  final AlertType type;
  final AlertSeverity severity;
  final bool isAcknowledged;
  final String description;
  final String createdAt;

  const AlertEntity({
    required this.id,
    required this.imei,
    required this.topic,
    required this.code,
    required this.type,
    required this.severity,
    required this.isAcknowledged,
    required this.description,
    required this.createdAt,
  });

  bool get isCritical => severity == AlertSeverity.critical;

  @override
  List<Object?> get props => [
    id,
    imei,
    topic,
    code,
    type,
    severity,
    isAcknowledged,
    description,
    createdAt,
  ];
}
