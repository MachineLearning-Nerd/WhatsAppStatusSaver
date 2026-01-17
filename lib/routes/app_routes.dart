import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:whatsapp_status_saver/data/models/status_item.dart';
import 'package:whatsapp_status_saver/presentation/home/home_controller.dart';
import 'package:whatsapp_status_saver/presentation/home/home_screen.dart';
import 'package:whatsapp_status_saver/presentation/viewer/viewer_controller.dart';
import 'package:whatsapp_status_saver/presentation/viewer/viewer_screen.dart';

/// App route names
class AppRoutes {
  static const String home = '/';
  static const String viewer = '/viewer';
}

/// App route generator
class AppRouter {
  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.home:
        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => HomeController(),
            child: const HomeScreen(),
          ),
        );

      case AppRoutes.viewer:
        final args = settings.arguments as Map<String, dynamic>?;
        if (args == null || args['status'] == null) {
          return MaterialPageRoute(
            builder: (_) => const Scaffold(
              body: Center(child: Text('Error: No status data provided')),
            ),
          );
        }
        final status = args['status'] as StatusItem;

        return MaterialPageRoute(
          builder: (_) => ChangeNotifierProvider(
            create: (_) => ViewerController(currentStatus: status),
            child: const ViewerScreen(),
          ),
        );

      default:
        return MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(
              child: Text('Route not found'),
            ),
          ),
        );
    }
  }
}
