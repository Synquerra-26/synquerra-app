import 'dart:async';
import 'package:dart_pusher_channels/dart_pusher_channels.dart';
import '../../../core/utils/app_logger.dart';
import '../../network/api_constants.dart';

class RealtimeConnection {
  PusherChannelsClient? _client;
  StreamSubscription? _connSub;
  StreamSubscription? _lifecycleSub;
  StreamSubscription? _clientEventSub;
  bool _connected = false;

  final _channels = <String, PublicChannel>{};
  // Per-channel subscriptions so release() can cancel them (fixes small leak).
  final _channelSubs = <String, List<StreamSubscription>>{};
  final _errors = StreamController<String>.broadcast();
  Stream<String> get errors => _errors.stream;

  void _ensureClient() {
    if (_client != null) return;

    // 1. Built-in package logger: prints raw handshake / pusher:* messages.
    //    If your version doesn't have this, delete the line.
    PusherChannelsPackageLogger.enableLogs();

    final scheme = ApiConstants.soketiUseTLS ? 'wss' : 'ws';

    // 2. Log the exact config in use.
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

    // 3. Lifecycle state (connecting / established / disconnected ...).
    //    Also keeps _connected accurate on plain disconnects.
    _lifecycleSub = _client!.lifecycleStream.listen((s) {
      AppLogger.d('Realtime', 'Lifecycle: $s');
      if (s != PusherChannelsClientLifeCycleState.establishedConnection) {
        _connected = false;
      }
    });

    // 4. Every raw client-level event (pusher:connection_established,
    //    pusher:error with code 4001 = bad app key, etc).
    _clientEventSub = _client!.eventStream.listen((e) {
      AppLogger.d('Realtime', 'CLIENT event=${e.name} data=${e.data}');
    });

    // Fires on first connect AND every reconnect, so all channels resubscribe.
    _connSub = _client!.onConnectionEstablished.listen((_) {
      _connected = true;
      AppLogger.d('Realtime', 'Connected');
      for (final c in _channels.values) {
        AppLogger.d('Realtime', '↻ resubscribe on connect');
        c.subscribeIfNotUnsubscribed();
      }
    });

    // 5. Don't fire-and-forget connect(): surface failures.
    _client!
        .connect()
        .then((_) {
          AppLogger.d('Realtime', 'connect() future completed');
        })
        .catchError((Object e, StackTrace st) {
          AppLogger.d('Realtime', 'connect() FAILED: $e\n$st');
          _errors.add(e.toString());
        });
  }

  /// Returns the channel (cached by name) and subscribes when possible.
  PublicChannel acquire(String name) {
    _ensureClient();
    final ch = _channels.putIfAbsent(name, () {
      AppLogger.d('Realtime', '+ channel created: $name');
      final c = _client!.publicChannel(name);
      _channelSubs[name] = [
        // RAW: every event on this channel, whatever its name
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
