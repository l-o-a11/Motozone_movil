import 'dart:math' as math;

class RiderMotion {
  RiderMotion({this.config = const RiderMotionConfig()})
    : speedKmh = config.startSpeed;

  final RiderMotionConfig config;
  double speedKmh;
  double x = 0;
  double lean = 0;

  void update(
    double dt, {
    required double targetX,
    required bool throttle,
    required bool brake,
    required bool nitro,
  }) {
    final drag =
        config.rollingResistance + config.airResistance * speedKmh * speedKmh;
    final drive =
        (throttle ? config.acceleration : 0.0) +
        (nitro ? config.boostAcceleration : 0.0);
    final speedLimit = nitro ? config.boostLimit : config.speedLimit;
    final acceleration = brake
        ? -config.braking
        : (speedKmh > speedLimit ? -drag : drive - drag);
    speedKmh = (speedKmh + acceleration * dt)
        .clamp(0.0, math.max(speedLimit, speedKmh))
        .toDouble();

    final gap = targetX - x;
    x += gap * (1 - math.exp(-config.steering * dt));
    final targetLean = (-gap * 0.055).clamp(-0.16, 0.16);
    lean += (targetLean - lean) * (1 - math.exp(-10 * dt));
  }

  void reset() {
    speedKmh = config.startSpeed;
    x = 0;
    lean = 0;
  }
}

class RiderMotionConfig {
  const RiderMotionConfig({
    this.startSpeed = 38,
    this.acceleration = 58,
    this.braking = 105,
    this.rollingResistance = 3,
    this.airResistance = 0.00024,
    this.speedLimit = 190,
    this.boostAcceleration = 42,
    this.boostLimit = 260,
    this.steering = 7,
  });

  final double startSpeed;
  final double acceleration;
  final double braking;
  final double rollingResistance;
  final double airResistance;
  final double speedLimit;
  final double boostAcceleration;
  final double boostLimit;
  final double steering;
}
