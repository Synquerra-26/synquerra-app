// lib/presentation/app/app_router.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import '../../core/di/injection_container.dart';
import '../../domain/entities/device/device_entity.dart';
import '../../domain/entities/geofence/geofence_entity.dart';
import '../../domain/entities/geofence_mode/mode_condition_entity.dart';
import '../../domain/entities/schedule/schedule_entity.dart';
import '../../domain/entities/schedule/schedule_override_entity.dart';
import '../../domain/entities/signup/person_entity.dart';
import '../../domain/entities/signup/signup_profile_data.dart';
import '../blocs/alerts/alerts_bloc.dart';
import '../blocs/geofence/geofence_bloc.dart';
import '../blocs/device_list/device_list_bloc.dart';
import '../blocs/analytics/analytics_bloc.dart';
import '../blocs/landing/landing_bloc.dart';
// import '../blocs/link_device/link_device_bloc.dart';
import '../blocs/manage_devices/manage_devices_bloc.dart';
import '../blocs/manage_users/manage_users_bloc.dart';
import '../blocs/mode_condition/mode_condition_bloc.dart';
import '../blocs/modes/mode_bloc.dart';
import '../blocs/manage/manage_bloc.dart';
import '../blocs/profile/profile_bloc.dart';
import '../blocs/realtime/device_events_cubit.dart';
import '../blocs/schedule_form/schedule_form_bloc.dart';
import '../blocs/schedule_list/schedule_list_bloc.dart';
import '../blocs/schedule_override/schedule_overrides_bloc.dart';
import '../blocs/signup/signup_bloc.dart';
import '../screens/device_list/link_device_bottom_sheet.dart';
import '../screens/auth/signup_password_setup_screen.dart';
import '../screens/auth/signup_profile_screen.dart';
import '../screens/device_shell/device_shell_screen.dart';
import '../screens/geofence/add_geofence_page.dart';
import '../screens/geofence/geofence_list_page.dart';
import '../screens/geofence/geofence_map_picker_page.dart';
import '../screens/geofence/geofence_preview_page.dart';
import '../screens/main_shell/main_shell_screen.dart';
import '../screens/manage_devices/manage_devices_page.dart';
import '../screens/manage_users/add_member_screen.dart';
import '../screens/manage_users/manage_users_screen.dart';
import '../screens/modes/modes_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/update_profile_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/auth/login_screen.dart';
// import '../screens/device_list/device_list_screen.dart';
import '../screens/schedule_form/create_schedule_screen.dart';
import '../screens/user_schedule/schedule_detail_screen.dart';
import '../screens/user_schedule/schedule_exception_screen.dart';
import '../screens/user_schedule/schedules_list_screen.dart';

class DeviceDetailArgs {
  final DeviceEntity device;
  final DeviceListBloc deviceListBloc;
  const DeviceDetailArgs({required this.device, required this.deviceListBloc});
}

class AddGeofenceArgs {
  final GeofenceBloc bloc;
  final ModeConditionBloc modeConditionBloc;
  final String deviceId;
  final String carrier;
  final LatLng initialCenter;
  final GeofenceEntity? existing;
  final ModeConditionEntity? existingCondition;

  const AddGeofenceArgs({
    required this.bloc,
    required this.modeConditionBloc,
    required this.deviceId,
    required this.carrier,
    required this.initialCenter,
    this.existing,
    this.existingCondition,
  });
}

class GeofencePreviewArgs {
  final GeofenceEntity geofence;
  const GeofencePreviewArgs({required this.geofence});
}

class GeofenceMapPickerArgs {
  final LatLng initialCenter;
  final List<Coordinate>? initialPoints;
  const GeofenceMapPickerArgs({
    required this.initialCenter,
    this.initialPoints,
  });
}

class ManageDevicesArgs {
  final DeviceListBloc deviceListBloc;
  const ManageDevicesArgs({required this.deviceListBloc});
}

class ScheduleOverrideArgs {
  final String scheduleId;
  final ScheduleOverridesBloc bloc;
  final ScheduleOverrideEntity? existingOverride;

  const ScheduleOverrideArgs({
    required this.scheduleId,
    required this.bloc,
    this.existingOverride,
  });
}

class EditProfileArgs {
  final ProfileBloc bloc;
  final PersonEntity person;
  const EditProfileArgs({required this.bloc, required this.person});
}

class CreateScheduleArgs {
  final DeviceEntity device;
  final String? scheduleId;
  const CreateScheduleArgs({required this.device, this.scheduleId});
}

// ── Route names ───────────────────────────────────────────────────────────────

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String deviceList = '/device-list';
  static const String deviceDetail = '/device-detail';
  static const String manage = '/manage';
  static const String settings = '/settings';
  static const String geofence = '/geofence';
  static const String addGeofence = '/addGeofence';
  static const String modes = '/modes';
  static const String landing = 'landing';
  static const String signupProfile = '/signup-profile';
  static const String signupCredentials = '/signup-credentials';
  // static const String linkDevice = '/link-device';
  static const String geofencePreview = '/geofence-preview';
  static const String geofenceMapPicker = '/geofence-map-picker';
  static const String manageDevices = '/manage-devices';
  static const String manageUsers = '/manage-users';
  static const String addMember = '/add-member';
  static const String profile = '/profile';
  static const String schedulesList = '/schedules-list';
  static const String createSchedule = '/create-schedule';
  static const String scheduleOverride = '/schedule-override';
  static const String scheduleView = '/schedule-view';
  static const String editProfile = '/edit-profile';
}

// ── Router ────────────────────────────────────────────────────────────────────

class AppRouter {
  AppRouter._();
  static SignupBloc? _activeSignupBloc;

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _fade(settings, const SplashScreen());

      case AppRoutes.login:
        _activeSignupBloc = null;
        return _fade(settings, const LoginScreen());

      case AppRoutes.deviceList:
        return _slide(
          settings,
          MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => sl<DeviceListBloc>()),
              BlocProvider(create: (_) => sl<AlertsBloc>()),
              BlocProvider(
                create: (_) =>
                    sl<DeviceEventsCubit>()
                      ..start(sl<UserHolder>().user!.personId),
              ),
            ],
            child: const MainShellScreen(),
          ),
        );

      case AppRoutes.deviceDetail:
        final args = settings.arguments as DeviceDetailArgs;
        return _slide(
          settings,
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: args.deviceListBloc),
              BlocProvider(create: (_) => sl<LandingBloc>()),
              BlocProvider(create: (_) => sl<AnalyticsBloc>()),
              BlocProvider(create: (_) => sl<ScheduleListBloc>()),
              BlocProvider(create: (_) => sl<GeofenceBloc>()),
              BlocProvider(create: (_) => sl<ManageBloc>()),
              // BlocProvider(create: (_) => sl<DeviceEventsCubit>()),
            ],
            child: DeviceShellScreen(device: args.device),
          ),
        );

      case AppRoutes.geofence:
        final args = settings.arguments as Map<String, dynamic>;
        final deviceId = args['deviceId'] as String;
        final carrier = args['carrier'] as String;
        final center = args['center'] as LatLng;
        return _slide(
          settings,
          BlocProvider(
            create: (_) => sl<GeofenceBloc>(),
            child: GeofenceListPage(
              deviceId: deviceId,
              carrier: carrier,
              initialCenter: center,
            ),
          ),
        );

      case AppRoutes.addGeofence:
        final args = settings.arguments as AddGeofenceArgs;
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => MultiBlocProvider(
            providers: [
              BlocProvider<GeofenceBloc>.value(value: args.bloc),
              BlocProvider<ModeConditionBloc>.value(
                value: args.modeConditionBloc,
              ),
            ],
            child: AddGeofencePage(
              deviceId: args.deviceId,
              initialCenter: args.initialCenter,
              carrier: args.carrier,
              existing: args.existing,
              existingCondition: args.existingCondition,
            ),
          ),
        );

      case AppRoutes.geofencePreview:
        final args = settings.arguments as GeofencePreviewArgs;
        return _slide(settings, GeofencePreviewPage(geofence: args.geofence));

      case AppRoutes.geofenceMapPicker:
        final args = settings.arguments as GeofenceMapPickerArgs;
        return _slide<List<Coordinate>>(
          settings,
          GeofenceMapPickerPage(
            initialCenter: args.initialCenter,
            initialPoints: args.initialPoints,
          ),
        );

      case AppRoutes.modes:
        final args = settings.arguments as Map<String, dynamic>;
        final deviceId = args['deviceId'] as String;
        final currentModeName = args['currentModeName'] as String;
        return _slide(
          settings,
          BlocProvider(
            create: (_) => sl<ModeBloc>(),
            child: ModesScreen(
              deviceId: deviceId,
              currentModeName: currentModeName,
            ),
          ),
        );

      case AppRoutes.signupProfile:
        _activeSignupBloc = sl<SignupBloc>();
        return _fade(
          settings,
          BlocProvider.value(
            value: _activeSignupBloc!,
            child: const SignupProfileScreen(),
          ),
        );

      case AppRoutes.signupCredentials:
        final bloc = _activeSignupBloc ??= sl<SignupBloc>();
        final profileData = settings.arguments as SignupProfileData;
        return _fade(
          settings,
          BlocProvider.value(
            value: bloc,
            child: SignupPasswordSetupScreen(profileData: profileData),
          ),
        );
      // case AppRoutes.linkDevice:
      //   return _fade(
      //     settings,
      //     BlocProvider(
      //       create: (_) => sl<LinkDeviceBloc>(),
      //       child: const LinkDeviceBottomSheet(),
      //     ),
      //   );

      case AppRoutes.profile:
        return _slide(
          settings,
          BlocProvider(
            create: (_) => sl<ProfileBloc>(),
            child: const ProfileScreen(),
          ),
        );
      case AppRoutes.manageDevices:
        final args = settings.arguments as ManageDevicesArgs;
        return _slide(
          settings,
          MultiBlocProvider(
            providers: [
              BlocProvider.value(value: args.deviceListBloc),
              BlocProvider(
                create: (_) =>
                    sl<ManageDevicesBloc>(param1: args.deviceListBloc),
              ),
            ],
            child: const ManageDevicesPage(),
          ),
        );

      case AppRoutes.manageUsers:
        return _slide(
          settings,
          BlocProvider<ManageUsersBloc>(
            create: (_) => sl<ManageUsersBloc>(),
            child: const ManageUsersScreen(),
          ),
        );

      case AppRoutes.addMember:
        final bloc = settings.arguments as ManageUsersBloc;
        return _slide<bool>(
          settings,
          BlocProvider.value(value: bloc, child: const AddMemberScreen()),
        );
      case AppRoutes.editProfile:
        final args = settings.arguments as EditProfileArgs;
        return _slide(
          settings,
          BlocProvider.value(
            value: args.bloc,
            child: UpdateProfileScreen(person: args.person),
          ),
        );

      case AppRoutes.schedulesList:
        final device = settings.arguments as DeviceEntity;
        return _slide(
          settings,
          BlocProvider(
            create: (_) => sl<ScheduleListBloc>(),
            child: SchedulesListScreen(device: device),
          ),
        );
      case AppRoutes.createSchedule:
        final args = settings.arguments as CreateScheduleArgs;
        return _slide(
          settings,
          MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) =>
                    sl<DeviceListBloc>()..add(const DeviceListLoadRequested()),
              ),
              BlocProvider(create: (_) => sl<ScheduleFormBloc>()),
            ],
            child: CreateScheduleScreen(
              scheduleId: args.scheduleId,
              initialDevice: args.device,
            ),
          ),
        );
      case AppRoutes.scheduleOverride:
        final args = settings.arguments as ScheduleOverrideArgs;
        return _slide(
          settings,
          BlocProvider.value(
            value: args.bloc,
            child: ScheduleExceptionScreen(
              scheduleId: args.scheduleId,
              existingOverride: args.existingOverride,
            ),
          ),
        );

      case AppRoutes.scheduleView:
        final schedule = settings.arguments as ScheduleEntity;
        return _slide(settings, ScheduleDetailsScreen(schedule: schedule));

      default:
        return _fade(
          settings,
          const Scaffold(body: Center(child: Text('404 — Route not found'))),
        );
    }
  }

  // ── Transition helpers ──────────────────────────────────────────────────────

  /// Standard slide-up for main content screens.
  static MaterialPageRoute<T> _slide<T>(RouteSettings settings, Widget child) {
    return MaterialPageRoute(settings: settings, builder: (_) => child);
  }

  /// Fade for auth / splash (no back-stack feel).
  static PageRouteBuilder<T> _fade<T>(RouteSettings settings, Widget child) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => child,
      transitionsBuilder: (_, animation, __, c) =>
          FadeTransition(opacity: animation, child: c),
      transitionDuration: const Duration(milliseconds: 300),
    );
  }

  static Future<void> navigateToSignup(BuildContext context) async {
    _activeSignupBloc = sl<SignupBloc>();
    Navigator.pushNamed(context, AppRoutes.signupProfile);
  }
  // Add inside class AppRouter in lib/presentation/app/app_router.dart:

  // ── Centralized Route Navigators ──────────────────────────────────────────

  static Future<T?> pushDeviceDetail<T>(
    BuildContext context, {
    required DeviceEntity device,
    required DeviceListBloc deviceListBloc,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.deviceDetail,
      arguments: DeviceDetailArgs(
        device: device,
        deviceListBloc: deviceListBloc,
      ),
    );
  }

  static Future<T?> pushManageDevices<T>(
    BuildContext context, {
    required DeviceListBloc deviceListBloc,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.manageDevices,
      arguments: ManageDevicesArgs(deviceListBloc: deviceListBloc),
    );
  }

  static Future<T?> pushManageUsers<T>(BuildContext context) {
    return Navigator.pushNamed<T>(context, AppRoutes.manageUsers);
  }

  static Future<T?> pushAddMember<T>(
    BuildContext context, {
    required ManageUsersBloc bloc,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.addMember,
      arguments: bloc,
    );
  }

  static Future<T?> pushGeofenceList<T>(
    BuildContext context, {
    required String deviceId,
    required String carrier,
    required LatLng center,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.geofence,
      arguments: {'deviceId': deviceId, 'carrier': carrier, 'center': center},
    );
  }

  // lib/presentation/app/app_router.dart

  static Future<T?> pushProfile<T>(BuildContext context) {
    return Navigator.pushNamed<T>(context, AppRoutes.profile);
  }

  static Future<T?> pushAddGeofence<T>(
    BuildContext context, {
    required GeofenceBloc bloc,
    required ModeConditionBloc modeConditionBloc,
    required String deviceId,
    required String carrier,
    required LatLng initialCenter,
    GeofenceEntity? existing,
    ModeConditionEntity? existingCondition,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.addGeofence,
      arguments: AddGeofenceArgs(
        bloc: bloc,
        modeConditionBloc: modeConditionBloc,
        deviceId: deviceId,
        carrier: carrier,
        initialCenter: initialCenter,
        existing: existing,
        existingCondition: existingCondition,
      ),
    );
  }

  static Future<T?> pushModes<T>(
    BuildContext context, {
    required String deviceId,
    required String currentModeName,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.modes,
      arguments: {'deviceId': deviceId, 'currentModeName': currentModeName},
    );
  }

  static Future<String?> pushLinkDevice(BuildContext context) =>
      LinkDeviceBottomSheet.show(context);

  static Future<T?> pushSchedulesList<T>(
    BuildContext context, {
    required DeviceEntity device,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.schedulesList,
      arguments: device,
    );
  }

  static Future<T?> pushCreateSchedule<T>(
    BuildContext context, {
    required DeviceEntity device,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.createSchedule,
      arguments: CreateScheduleArgs(device: device),
    );
  }

  static Future<T?> pushEditSchedule<T>(
    BuildContext context, {
    required String scheduleId,
    required DeviceEntity device,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.createSchedule,
      arguments: CreateScheduleArgs(device: device, scheduleId: scheduleId),
    );
  }

  static Future<T?> pushScheduleOverride<T>(
    BuildContext context, {
    required String scheduleId,
    required ScheduleOverridesBloc bloc,
    ScheduleOverrideEntity? existingOverride,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.scheduleOverride,
      arguments: ScheduleOverrideArgs(
        scheduleId: scheduleId,
        bloc: bloc,
        existingOverride: existingOverride,
      ),
    );
  }

  static Future<T?> pushScheduleView<T>(
    BuildContext context, {
    required ScheduleEntity schedule,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.scheduleView,
      arguments: schedule,
    );
  }

  static Future<T?> pushEditProfile<T>(
    BuildContext context, {
    required ProfileBloc bloc,
    required PersonEntity person,
  }) {
    return Navigator.pushNamed<T>(
      context,
      AppRoutes.editProfile,
      arguments: EditProfileArgs(bloc: bloc, person: person),
    );
  }
}
