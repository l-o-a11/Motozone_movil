import 'package:flutter_test/flutter_test.dart';
import 'package:motozone_flutter/game/rider_motion.dart';

void main() {
  test('El freno tiene prioridad y soltarlo no hace saltar la velocidad', () {
    final rider = RiderMotion();
    for (var i = 0; i < 60; i++) {
      rider.update(
        1 / 60,
        targetX: 0,
        throttle: true,
        brake: true,
        nitro: true,
      );
    }
    expect(rider.speedKmh, 0);

    rider.update(
      1 / 60,
      targetX: 0,
      throttle: false,
      brake: false,
      nitro: false,
    );
    expect(rider.speedKmh, 0);
  });

  test(
    'El cambio de carril es gradual y mantiene el mismo ritmo a 30 y 60 FPS',
    () {
      RiderMotion run(int frames) {
        final rider = RiderMotion();
        for (var i = 0; i < frames; i++) {
          rider.update(
            0.5 / frames,
            targetX: 2.8,
            throttle: true,
            brake: false,
            nitro: false,
          );
        }
        return rider;
      }

      final rider = run(30);
      final slowerFrames = run(15);
      expect(rider.x, allOf(greaterThan(0), lessThan(2.8)));
      expect(rider.lean, isNegative);
      expect(rider.x, closeTo(slowerFrames.x, 0.001));
      expect(rider.speedKmh, closeTo(slowerFrames.speedKmh, 0.1));
    },
  );
}
