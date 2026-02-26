import 'dart:convert';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:uuid/uuid.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

/// Initialize foreground background service
Future<void> initializeService() async {
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'call_channel',
    'Call Service',
    description: 'Foreground service for incoming calls',
    importance: Importance.low,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart, // <-- THIS WAS MISSING
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'call_channel',
      initialNotificationTitle: 'Call Service Active',
      initialNotificationContent: 'Listening for incoming calls...',
      foregroundServiceNotificationId: 999,
    ),
    iosConfiguration: IosConfiguration(),
  );
}

/// THIS FUNCTION WAS MISSING — REQUIRED FOR BACKGROUND

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  const receiverId = "user_456";
  final clientId = "receiver_${const Uuid().v4()}";

  final client = MqttServerClient('broker.emqx.io', clientId);
  client.port = 1883;
  client.keepAlivePeriod = 20;
  client.autoReconnect = true;

  try {
    await client.connect();
  } catch (e) {
    print("MQTT Connection Error: $e");
  }

  client.subscribe("call/$receiverId", MqttQos.atLeastOnce);

  client.updates?.listen((event) async {
    final rec = event[0].payload as MqttPublishMessage;
    final msg = MqttPublishPayload.bytesToStringAsString(rec.payload.message);

    final data = jsonDecode(msg);

    if (data['type'] == "incoming_call") {
      await _showIncomingCall(
        data['callerName'] ?? "Unknown",
        data['callId'] ?? const Uuid().v4(),
      );
    }

    if (data['type'] == "end_call") {
      await FlutterCallkitIncoming.endAllCalls();
    }
  });
}

/// SHOW CALL UI

Future<void> _showIncomingCall(String name, String id) async {
  final params = CallKitParams(
    id: id,
    nameCaller: name,
    appName: 'Receiver App',
    handle: 'Incoming Call',
    type: 0,
    duration: 30000,
    textAccept: 'Accept',
    textDecline: 'Decline',
    android: const AndroidParams(
      isCustomNotification: true,
      isShowFullLockedScreen: true,
      backgroundColor: '#0955fa',
      actionColor: '#4CAF50',
    ),
  );

  await FlutterCallkitIncoming.showCallkitIncoming(params);
}
