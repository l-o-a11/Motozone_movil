import 'package:flutter_test/flutter_test.dart';
import 'package:motozone_flutter/game/time_trial.dart';

void main() {
  test('Cronometra hasta el cruce exacto de la meta de 1 km', () {
    final trial = TimeTrial();
    expect(trial.advance(990, 20), 990);
    expect(trial.advance(20, 1), 10);
    expect(trial.finished, isTrue);
    expect(trial.meters, 1000);
    expect(trial.milliseconds, 20500);
    expect(formatRaceTime(trial.milliseconds), '00:20.50');
    expect(trial.advance(25, 1), 0);
    expect(trial.milliseconds, 20500);
  });

  test('Cuenta el tiempo detenido y reinicia al iniciar otra carrera', () {
    final trial = TimeTrial()..advance(0, 1);
    expect(trial.milliseconds, 1000);
    trial.reset();
    expect(trial.milliseconds, 0);
    expect(trial.meters, 0);
    expect(trial.finished, isFalse);
  });
}
