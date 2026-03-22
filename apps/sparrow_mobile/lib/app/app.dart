import 'package:flutter/material.dart';

import 'design/app_theme.dart';
import 'screens/sparrow_shell.dart';

class SparrowMobileApp extends StatelessWidget {
  const SparrowMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sparrow Mobile',
      debugShowCheckedModeBanner: false,
      theme: SparrowAppTheme.darkTheme,
      home: const SparrowShell(),
    );
  }
}
