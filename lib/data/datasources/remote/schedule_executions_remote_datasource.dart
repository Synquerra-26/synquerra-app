import 'dart:isolate';
import 'package:flutter/foundation.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/error/app_exceptions.dart';
import '../../network/dio_client.dart';
import '../../network/api_constants.dart';
import '../../models/schedule/schedule_execution_model.dart';
import '../graphql/analytics_queries.dart';

class ScheduleExecutionsRemoteDataSource {
  final DioClient _dioClient;

  ScheduleExecutionsRemoteDataSource(this._dioClient);

  Future<List<ScheduleExecutionModel>> getScheduleExecutions({
    required String deviceId,
    required userId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final formattedStartDate = startDate.toIso8601String();
    final formattedEndDate = endDate.toIso8601String();

    debugPrint(
      '[ScheduleExecutionsRemoteDataSource] getScheduleExecutions() '
      '→ deviceId: $deviceId'
      '$userId: $userId'
      ' startDate: $startDate'
      ' endDate: $endDate',
    );

    final response = await _dioClient.dio.post(
      ApiConstants.analyticsQuery,
      data: {
        'query': AnalyticsQueries.scheduleExecutionsByDeviceId(
          deviceId: deviceId,
          startDate: formattedStartDate,
          endDate: formattedEndDate,
          userId: userId,
        ),
      },
    );

    final body = response.data;
    if (body is! Map<String, dynamic>) {
      throw ServerException(message: 'Unexpected response format.');
    }

    // GraphQL errors come back as 200 with an errors key
    if (body.containsKey('errors')) {
      final errors = body['errors'] as List;
      final errorMsg = errors.isNotEmpty
          ? errors.first['message'] as String?
          : null;
      throw ServerException(
        message: errorMsg ?? 'Schedule executions query failed.',
      );
    }

    final data = body['data'] as Map<String, dynamic>?;
    final rawList = data?['scheduleExecutions'] as List<dynamic>? ?? [];
    AppLogger.d(
      'ScheduleExecutionsRemoteDataSource',
      'Raw count: ${rawList.length}',
    );

    // Parse list off the main thread
    final executions = await Isolate.run(
      () => rawList
          .map(
            (e) => ScheduleExecutionModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
    AppLogger.d(
      'ScheduleExecutionsRemoteDataSource',
      'Parsed ${executions.length} executions',
    );

    return executions;
  }
}
