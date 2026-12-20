import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app_theme.dart';
import 'pages/abertura.dart';
import 'pages/auth_gate.dart';
import 'services/fcm_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(); // Usa as configs do google-services.json (Android)

  await FCMService.instance.init();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Eva',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AuthGate(),
      // Abertura animada por cima do app enquanto a primeira tela carrega.
      builder: (context, child) => AberturaEva(child: child!),
    );
  }
}
