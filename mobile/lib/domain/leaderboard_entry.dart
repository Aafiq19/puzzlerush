class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.username,
    required this.score,
    required this.correct,
    required this.rescueUsed,
  });

  final int rank;
  final String username;
  final int score;
  final int correct;
  final bool rescueUsed;
}
