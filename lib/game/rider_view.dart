import 'dart:math' as math;

import 'package:flame_3d/camera.dart';
import 'package:flame_3d/game.dart';
import 'package:flame_3d/model.dart';

/// Pilot position for moto.glb. The asset is in metres and faces negative Z.
class RiderView {
  RiderView(this.camera);

  final CameraComponent3D camera;
  final _up = Vector3(0, 1, 0);
  final _rollAxis = Vector3(0, 0, 1);
  ModelComponent? _motorcycle;

  void mount(World3D world, Model model) {
    final motorcycle = ModelComponent(model: model);
    // The rider only sees the upper assembly at this fixed viewpoint.
    const visibleParts = {
      'Carenado',
      'Espejos',
      'Manubrio',
      'Sistema eléctrico',
      'Tanque',
    };
    for (final name in model.nodeNames.difference(visibleParts)) {
      motorcycle.hideNodeByName(name);
    }
    _motorcycle = motorcycle;
    world.add(motorcycle);
  }

  void update({
    required double x,
    required double lean,
    required double speedKmh,
    required double phase,
  }) {
    final sine = math.sin(lean);
    final cosine = math.cos(lean);
    final vibration = math.sin(phase * 23) * 0.009 * (speedKmh / 190);
    final eyeX = x - sine * 1.37;
    camera.position.setValues(eyeX, 1.37 * cosine + vibration, 0.52);
    camera.target.setValues(eyeX, 0.20, -13);
    camera.fovY = 56 + speedKmh * 0.033;
    _up.setValues(-sine, cosine, 0);
    camera.up = _up;

    final motorcycle = _motorcycle;
    if (motorcycle == null) return;
    motorcycle.x = x;
    motorcycle.rotation.setAxisAngle(_rollAxis, lean);
  }
}
