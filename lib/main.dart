import 'package:flutter/material.dart';
import 'package:apex_core/src/app.dart';
import 'package:apex_core/src/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final services = await AppServices.bootstrap();
  await services.auth.ensureSignedIn();

  runApp(ApexCoreApp(services: services));
}
