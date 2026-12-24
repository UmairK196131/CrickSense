import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/api_client.dart';
import 'core/token_storage.dart';
import 'providers/auth_provider.dart';
import 'providers/settings_provider.dart';
import 'services/auth_service.dart';
import 'services/delivery_service.dart';
import 'services/profile_service.dart';
import 'services/report_service.dart';
import 'services/session_service.dart';
import 'services/video_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // One ApiClient is shared by every service (one place for the token and errors).
  final api = ApiClient(TokenStorage());
  final authProvider = AuthProvider(AuthService(api));
  api.onUnauthorized = authProvider.sessionExpired;
  final settings = SettingsProvider();
  await settings.load();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: api),
        Provider(create: (_) => AuthService(api)),
        Provider(create: (_) => ProfileService(api)),
        Provider(create: (_) => SessionService(api)),
        Provider(create: (_) => DeliveryService(api)),
        Provider(create: (_) => VideoService(api)),
        Provider(create: (_) => ReportService(api)),
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ],
      child: const CrickSenseApp(),
    ),
  );
}
