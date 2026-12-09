import 'package:flutter/material.dart';

void main() {
  runApp(const SocietyManagementApp());
}

class SocietyManagementApp extends StatelessWidget {
  const SocietyManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Society Management App',
      home: Scaffold(
        body: Center(
          child: Text('Society Management App — Ready for implementation'),
        ),
      ),
    );
  }
}
