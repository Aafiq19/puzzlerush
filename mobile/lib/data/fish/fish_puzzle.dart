import 'dart:typed_data';

import '../../domain/fish_counts.dart';

class FishPuzzle {
  const FishPuzzle({
    required this.imageBytes,
    required this.fish,
    required this.chest,
  });

  final Uint8List imageBytes;
  final int fish;
  final int chest;

  FishCounts get counts => FishCounts(fish: fish, chest: chest);
}
