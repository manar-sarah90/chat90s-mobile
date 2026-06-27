import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/signalr_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'package:provider/provider.dart';
import 'state/chat_state.dart';
import 'routes/app_routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  if (token != null) {
    await SignalRService().init();
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => ChatState(),
      child: App90Mobile(initialRoute: token != null ? '/home' : '/login'),
    ),
  );
}

class App90Mobile extends StatelessWidget {
  final String initialRoute;

  const App90Mobile({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Chat 90s',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF1A1A2E),
        primaryColor: Colors.cyanAccent,
        hintColor: Colors.pinkAccent,
      ),
      initialRoute: initialRoute,
      onGenerateRoute: AppRoutes.onGenerateRoute,
    );
  }
}
