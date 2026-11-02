class FishCounts {
  const FishCounts({required this.fish, required this.chest});

  final int fish;
  final int chest;

  bool get equalShareValid =>
      chest >= 2 && fish > 0 && fish % chest == 0;

  bool get differenceValid => fish != chest;
}
