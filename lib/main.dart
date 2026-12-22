import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/store.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.init();
  runApp(const MagistalApp());
}

class MagistalApp extends StatelessWidget {
  const MagistalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR склад WB',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      home: const HomeScreen(),
    );
  }
}
