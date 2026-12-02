class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://api.synquerra.com/';
  static const String devBaseUrl =
      'https://synquerraapi.devnik.in/'; // ⚠️ DEV ONLY

  static const String signIn = '/api/v1/auth/sign-in';
  static const String signUp = '/api/v1/auth/register-user';
  static const String orgMemberSignIn = '/api/v1/auth/org-member/sign-in';
  static String deleteUser(String userId) => '/api/v1/users/$userId';
  static const String refreshToken = '/api/v1/auth/refresh-token';
  static const String signOut = '/api/v1/auth/sign-out';
  static const String pusherAuth = '/api/v1/pusher/auth';

  // ── SignUp & Ownership ────────────────────────────
  static const String createPerson = '/api/v1/persons';
  static String linkDevice(String deviceId) =>
      '/api/v1/devices/$deviceId/owner';
  static String deviceAssignments(String personId) =>
      '/api/v1/devices/$personId/assignments';

  // ── User ────────────────────────────

  // static const String fetchUser = '/api/v1/auth/me';

  // ── User Profile ────────────────────────────────────
  static const String profile = '/api/v1/auth/profile';

  // ── Device ────────────────────────────────────────
  static const String devices = '/api/v1/users/devices';
  static String deviceById(String deviceId) => '/api/v1/devices/$deviceId';
  static String deviceList(String personId) =>
      '/api/v1/device-assignments/person/$personId/all-devices';
  static String personDevices(String personId) =>
      '/api/v1/device-assignments/person/$personId/devices';
  static String relationshipList = '/api/v1/users/relationships';

  // ── Alerts & Errors ───────────────────────────────
  static const String alerts = '/api/v1/alerts-errors/user';
  static const String errors = '/api/v1/alerts-errors/errors';
  static String alertsByPerson(String personId) =>
      '/api/v1/alerts-errors/person/$personId';
  static String alertsByDevice(String deviceId) =>
      '/api/v1/alerts-errors/device/alerts?device_id=$deviceId';
  // static String acknowledgeAlert(String alertId) =>
  //     '/api/v1/alerts-errors/$alertId/acknowledge';

  // ── Analytics ─────────────────────────────────────
  static const String analytics = '/api/v1/analytics/device-analytics-query';
  static const String analyticsQuery = '/api/v1/analytics/graphql';

  // ── Relationship ─────────────────────────────────────
  static const String createRelationshipByPhone = '/api/v1/users/search';
  static const String createRelation = '/api/v1/users/relationships';
  static const String createPersonWithRelationship =
      '/api/v1/users/create-with-relationship';
  static String removeRelationship(String relatedUserId) =>
      '/api/v1/users/relationships/$relatedUserId';

  // ── Geofences ─────────────────────────────────────
  // RESTful standard endpoints (Recommended)
  static String geofences(String deviceId) =>
      '/api/v1/geofences/$deviceId'; // GET (list with ?device_id=), POST (create)
  static String geofenceById(int geofenceId) =>
      '/api/v1/geofences/$geofenceId'; // PUT (edit), DELETE
  static const String assignGeofence = '/api/v1/geofences/assign';
  static String geofenceHistory(String deviceId) =>
      '/api/v1/geofences/device/$deviceId/geofence-history';
  static const String assigGeofence = '/api/v1/geofences/assign';

  // Legacy geofence aliases (also supported by backend)
  // static const String getGeofences = '/api/v1/geofences/list';
  static const String createGeofence = '/api/v1/geofences';
  static String editGeofence(String id) => '/api/v1/geofences/$id';
  static String deleteGeofence(String id) => '/api/v1/geofences/$id';

  // ── Modes ─────────────────────────────────────────
  static const String getModes = '/api/v1/modes/manual'; // List manual modes
  static const String allModes = '/api/v1/modes';
  static const String switchMode = '/api/v1/devices/switch-mode';
  static const String toggleAutoModeSwitch =
      '/api/v1/device-settings/toggle-auto-mode-switch';

  // ── Settings ─────────────────────────────────────────
  static const String getSettings = '/api/v1/device-settings/get';
  static const String updatephone = '/api/v1/device-settings/update-phones';
  static const String sendQueryCommand =
      '/api/v1/device-settings/send-query-command';
  static const String resetDevice = '/api/v1/device-settings/reset-device';

  // ── Mode Conditions ───────────
  static const String geofenceMode = '/api/v1/modes/query';
  static const String modeConditions = '/api/v1/mode-conditions';
  static const String modeConditionsQuery = '/api/v1/mode-conditions/query';

  // ── Schedules ─────────────────────────────────────
  static const String schedules = '/api/v1/schedules';
  static const String mySchedules = '/api/v1/schedules/me';
  static String targetUserSchedules = '/api/v1/schedules/graphql';
  static String scheduleById(String scheduleId) =>
      '/api/v1/schedules/$scheduleId';
  static String scheduleStatus(String scheduleId) =>
      '/api/v1/schedules/$scheduleId/status';

  // ── Schedule Overrides & Effective Rules ───────────
  static String scheduleOverrides(String scheduleId) =>
      '/api/v1/schedules/$scheduleId/overrides';
  static String scheduleOverrideById(String scheduleId, String overrideId) =>
      '/api/v1/schedules/$scheduleId/overrides/$overrideId';
  static String effectiveSchedule(String scheduleId) =>
      '/api/v1/schedules/$scheduleId/effective';

  // ── SOS ───────────
  static String acknowledgeSos(String alertId) =>
      '/api/v1/alerts/$alertId/acknowledge';
  static const String stopSos = '/api/v1/device-settings/stop-sos';

  // ── Realtime (Soketi) ─────────────────────────────
  static const String soketiHost = 'websocket.synquerra.com';
  static const int soketiPort = 443;
  static const String soketiKey = String.fromEnvironment('SOKETI_APP_KEY');
  static const bool soketiUseTLS = true;

  // ── LocationIQ ────────────────────────────────────
  static const String locationIqKey = String.fromEnvironment(
    'LOCATIONIQ_API_KEY',
  );
  // ── Timeouts ──────────────────────────────────────
  static const int connectTimeoutMs = 30000;
  static const int receiveTimeoutMs = 30000;
  static const int sendTimeoutMs = 30000;

  // ── Retry ─────────────────────────────────────────
  static const int maxRetries = 2;
  static const int retryDelayMs = 800;
}
