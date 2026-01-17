import 'package:flutter/material.dart';
import 'package:whatsapp_status_saver/core/theme/app_theme.dart';
import 'package:whatsapp_status_saver/routes/app_routes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WhatsAppStatusSaver());
}

class WhatsAppStatusSaver extends StatelessWidget {
  const WhatsAppStatusSaver({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WhatsApp Status Saver',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      initialRoute: AppRoutes.home,
      onGenerateRoute: AppRouter.generateRoute,
    );
  }
}
