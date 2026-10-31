import 'package:flutter/material.dart';

void main() {
  runApp(const PuzzleRushApp());
}

class PuzzleRushApp extends StatelessWidget {
  const PuzzleRushApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'PuzzleRush',
      home: Scaffold(
        body: Center(
          child: Text('PuzzleRush'),
        ),
      ),
    );
  }
}
