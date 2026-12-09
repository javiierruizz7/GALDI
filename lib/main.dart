import 'package:flutter/material.dart';

void main() {
  runApp(const GaldiApp());
}

class GaldiApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GALDI',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const Scaffold(
        body: Center(child: Text('GALDI')),
      ),
    );
  }
}
