import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const ConcretoApp());
}

class ConcretoApp extends StatelessWidget {
  const ConcretoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Concreto Armado',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}