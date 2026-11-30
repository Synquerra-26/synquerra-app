/// GraphQL queries related to device analytics.
class AnalyticsQueries {
  AnalyticsQueries._();

  /// Builds the `analyticsDataByDeviceId` query matching the exact selection set.
  static String analyticsByDeviceId({
    required String deviceId,
    int skip = 0,
    int? limit,
    int? dataInterval,
    String? startDate,
    String? endDate,
    bool uniqueGeofence = true,
    bool uniqueH3R12 = true,
  }) {
    return '''
      query {
        analyticsDataByDeviceId(
          deviceId: "$deviceId",
          skip: $skip
          ${limit != null ? ', limit: $limit' : ''}
          ${dataInterval != null ? ', dataInterval: $dataInterval' : ''}
          ${startDate != null ? ', startDate: "$startDate"' : ''}
          ${endDate != null ? ', endDate: "$endDate"' : ''}
          
        ) {
          id
          imei
          geoid
          packet
          latitude
          longitude
          speed
          battery
          signal
          temperature 
          gnssQuality
          deviceTimestamp
          type
          geofence {
            geofenceName
            geofenceNumber
            geofenceId
          }
          address {
            address
          }
          mode {
            name
          }
        }
      }
    ''';
  }

  /// Builds the `scheduleExecutions` query for a device.
  ///
  /// [userId] is optional; when null it is sent as `null` to the server.
  static String scheduleExecutionsByDeviceId({
    required String deviceId,
    required String startDate,
    required String endDate,

    String? userId,
  }) {
    final userIdArg = userId != null ? '"$userId"' : 'null';

    return '''
      query AnalyticsDataByDeviceId {
        scheduleExecutions(userId: $userIdArg, deviceId: "$deviceId", startDate: "$startDate", endDate: "$endDate") {
          status
          firstEntryTime
          lastExitTime
          schedule {
            title
            startTime
            endTime
          }
        }
      }
    ''';
  }
}
