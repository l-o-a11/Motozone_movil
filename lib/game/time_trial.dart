class TimeTrial {
  TimeTrial({this.targetMeters = 1000});

  final double targetMeters;
  double meters = 0;
  double elapsedSeconds = 0;

  bool get finished => meters >= targetMeters;
  int get milliseconds => (elapsedSeconds * 1000).round();

  double advance(double distance, double seconds) {
    if (finished) return 0;
    final remaining = targetMeters - meters;
    if (distance >= remaining) {
      elapsedSeconds += seconds * remaining / distance;
      meters = targetMeters;
      return remaining;
    }
    elapsedSeconds += seconds;
    meters += distance;
    return distance;
  }

  void reset() {
    meters = 0;
    elapsedSeconds = 0;
  }
}

String formatRaceTime(int milliseconds) {
  final minutes = (milliseconds ~/ 60000).toString().padLeft(2, '0');
  final seconds = (milliseconds ~/ 1000 % 60).toString().padLeft(2, '0');
  final hundredths = (milliseconds ~/ 10 % 100).toString().padLeft(2, '0');
  return '$minutes:$seconds.$hundredths';
}
