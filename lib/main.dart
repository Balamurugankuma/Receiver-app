import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'background_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await requestPermissionsSafely();
  await initializeService();

  runApp(const ReceiverApp());
}

Future<void> requestPermissionsSafely() async {
  // Request all permissions together
  Map<Permission, PermissionStatus> statuses = await [
    Permission.notification,
    Permission.systemAlertWindow,
    Permission.ignoreBatteryOptimizations,
  ].request();

  // Optional: check results
  statuses.forEach((permission, status) {
    print("$permission => $status");
  });
}

class ReceiverApp extends StatelessWidget {
  const ReceiverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Text(
            "Receiver ID: user_456\nListening for calls...",
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
