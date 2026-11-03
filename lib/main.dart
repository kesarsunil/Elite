import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login_selection_page.dart';
import 'services/notification_service.dart';
import 'widgets/ai_assistant_bot.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Add error handling for hot reload issues
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize notifications
  await NotificationService().initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'College Management System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      navigatorKey: navigatorKey,
      builder: (context, child) {
        return Scaffold(
          body: child,
          floatingActionButton: const AiAssistantFab(),
          floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
        );
      },
      home: const LoginSelectionPage(),
      // Add navigation observer for better error handling
      navigatorObservers: [],
      // Handle navigation errors gracefully
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          settings: settings,
          builder: (context) => const LoginSelectionPage(),
        );
      },
    );
  }
}
