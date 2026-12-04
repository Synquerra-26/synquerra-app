import 'dart:async';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import 'package:dio/dio.dart';
import '../../../core/utils/app_logger.dart';
import '../../network/api_constants.dart';

class _PusherAuthDelegate
    implements
        EndpointAuthorizableChannelAuthorizationDelegate<
          PrivateChannelAuthorizationData
        > {
  _PusherAuthDelegate(this._dio);
  final Dio _dio;

  @override
  get onAuthFailed => null;

  @override
  // get authorizationEndpoint => Uri.parse(ApiConstants.pusherAuth);
  @override
  // get authorizationHeaders => const <String, String>{};
  @override
  Future<PrivateChannelAuthorizationData> authorizationData(
    String socketId,
    String channelName,
  ) async {
    AppLogger.d('Realtime', 'auth → socket=$socketId channel=$channelName');
    final res = await _dio.post(
      ApiConstants.pusherAuth,
      data: {'socket_id': socketId, 'channel_name': channelName},
    );
    final body = res.data as Map<String, dynamic>;
    final auth = (body['auth'] ?? body['data']?['auth']) as String;
    return PrivateChannelAuthorizationData(authKey: auth);
  }

  // @override
  // void dispose() {}
}

class RealtimeConnection {
  RealtimeConnection(Dio dio) : _authDelegate = _PusherAuthDelegate(dio);
  final _PusherAuthDelegate _authDelegate;

  PusherChannelsClient? _client;
  StreamSubscription? _connSub;
  StreamSubscription? _lifecycleSub;
  StreamSubscription? _clientEventSub;
  bool _connected = false;

  final _channels = <String, PrivateChannel>{};
  final _channelSubs = <String, List<StreamSubscription>>{};
  final _errors = StreamController<String>.broadcast();
  Stream<String> get errors => _errors.stream;

  void _ensureClient() {
    if (_client != null) return;

    PusherChannelsPackageLogger.enableLogs();

    final scheme = ApiConstants.soketiUseTLS ? 'wss' : 'ws';

    AppLogger.d(
      'Realtime',
      'Connecting: $scheme://${ApiConstants.soketiHost}:'
          '${ApiConstants.soketiPort}/app/${ApiConstants.soketiKey}',
    );

    _client = PusherChannelsClient.websocket(
      options: PusherChannelsOptions.fromHost(
        scheme: scheme,
        host: ApiConstants.soketiHost,
        key: ApiConstants.soketiKey,
        port: ApiConstants.soketiPort,
        shouldSupplyMetadataQueries: true,
        metadata: PusherChannelsOptionsMetadata.byDefault(),
      ),
      connectionErrorHandler: (e, st, __) {
        AppLogger.d('Realtime', 'Connection error: $e\n$st');
        _connected = false;
        _errors.add(e.toString());
      },
    );

    _lifecycleSub = _client!.lifecycleStream.listen((s) {
      AppLogger.d('Realtime', 'Lifecycle: $s');
      if (s != PusherChannelsClientLifeCycleState.establishedConnection) {
        _connected = false;
      }
    });

    _clientEventSub = _client!.eventStream.listen((e) {
      AppLogger.d('Realtime', 'CLIENT event=${e.name} data=${e.data}');
    });

    // On every (re)connect: new socket_id -> subscribe again.
    // The delegate fetches a fresh auth automatically.
    _connSub = _client!.onConnectionEstablished.listen((_) {
      _connected = true;
      AppLogger.d('Realtime', 'Connected');
      for (final c in _channels.values) {
        AppLogger.d('Realtime', '↻ resubscribe on connect');
        c.subscribeIfNotUnsubscribed();
      }
    });

    _client!
        .connect()
        .then((_) => AppLogger.d('Realtime', 'connect() future completed'))
        .catchError((Object e, StackTrace st) {
          AppLogger.d('Realtime', 'connect() FAILED: $e\n$st');
          _errors.add(e.toString());
        });
  }

  PrivateChannel acquire(String name) {
    _ensureClient();
    final ch = _channels.putIfAbsent(name, () {
      AppLogger.d('Realtime', '+ channel created: $name');
      final c = _client!.privateChannel(
        name,
        authorizationDelegate: _authDelegate,
      );
      _channelSubs[name] = [
        c.bindToAll().listen(
          (e) => AppLogger.d(
            'Realtime',
            '[$name] RAW event=${e.name} data=${e.data}',
          ),
        ),
        c.whenSubscriptionSucceeded().listen(
          (_) => AppLogger.d('Realtime', '✔ SUBSCRIBED: $name'),
        ),
      ];
      return c;
    });
    if (_connected) {
      AppLogger.d('Realtime', '→ subscribing: $name');
      ch.subscribeIfNotUnsubscribed();
    } else {
      AppLogger.d('Realtime', '… $name queued, socket not connected yet');
    }
    return ch;
  }

  void release(String name) {
    final ch = _channels.remove(name);
    if (ch == null) {
      AppLogger.d('Realtime', '✘ release($name) ignored, not held');
      return;
    }
    AppLogger.d('Realtime', '✘ UNSUBSCRIBED: $name');
    final subs = _channelSubs.remove(name);
    if (subs != null) {
      for (final s in subs) {
        s.cancel();
      }
    }
    ch.unsubscribe();
  }

  Future<void> dispose() async {
    AppLogger.d('Realtime', 'dispose(): channels=${_channels.keys.toList()}');
    for (final n in _channels.keys.toList()) {
      release(n);
    }
    await _connSub?.cancel();
    await _lifecycleSub?.cancel();
    await _clientEventSub?.cancel();
    _connSub = null;
    _lifecycleSub = null;
    _clientEventSub = null;
    _client?.disconnect();
    _client = null;
    _connected = false;
    AppLogger.d('Realtime', 'Disconnected');
  }
}
