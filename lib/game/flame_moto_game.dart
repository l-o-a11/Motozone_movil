import 'dart:async';
import 'dart:math' as math;

import 'package:flame_3d/camera.dart';
import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';
import 'package:flame_3d/model.dart';
import 'package:flame_3d/parser.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../core/scene_material.dart';
import '../utils/model_geometry.dart';
import 'highway_scene.dart';
import 'rider_model.dart';
import 'rider_motion.dart';
import 'rider_view.dart';
import 'time_trial.dart';

@immutable
class MotoHudState {
  final int speedKmh;
  final int score;
  final double distanceKm;
  final double nitroCharge;
  final bool nitroActive;
  final int lives;
  final bool paused;
  final bool gameOver;
  final bool finished;
  final int timeMs;

  const MotoHudState({
    this.speedKmh = 0,
    this.score = 0,
    this.distanceKm = 0,
    this.nitroCharge = 0,
    this.nitroActive = false,
    this.lives = 3,
    this.paused = false,
    this.gameOver = false,
    this.finished = false,
    this.timeMs = 0,
  });
}

class FlameMotoGame extends FlameGame3D<World3D, CameraComponent3D> {
  FlameMotoGame()
    : super(
        world: World3D(clearColor: const Color(0xFFF6CCA2)),
        camera: CameraComponent3D(),
      );

  final hud = ValueNotifier(const MotoHudState());
  final initializationError = ValueNotifier<String?>(null);
  final _rider = RiderMotion();
  final _trial = TimeTrial();
  final _random = math.Random();
  final _obstacles = <_RoadObstacle>[];
  late final _highway = HighwayScene(world);
  late final _riderView = RiderView(camera);

  int _targetLane = HighwayScene.laneCount ~/ 2;
  int _overtakePoints = 0;
  int _lives = 3;
  double _spawnClock = 1;
  double _hudClock = 0;
  double _nitroClock = 0;
  double _nitroCharge = 0;
  double _cameraClock = 0;
  bool _throttle = false;
  bool _brake = false;
  bool _paused = false;
  bool _removed = false;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _highway.mount();
    _updateView();
    final carMesh = solid(
      Vector3.zero(),
      Vector3(1.65, 1.3, 4.4),
      const Color(0xFFBF5D3B),
    ).mesh;
    final barrierMesh = solid(
      Vector3.zero(),
      Vector3(1.55, 0.85, 0.55),
      const Color(0xFFFF812B),
    ).mesh;
    final truckMesh = solid(
      Vector3.zero(),
      Vector3(2.35, 3.2, 8.6),
      const Color(0xFF35778A),
    ).mesh;
    for (var i = 0; i < 8; i++) {
      _addObstacle(_RoadObstacle(MeshComponent(mesh: carMesh), baseY: 0.65));
    }
    for (var i = 0; i < 3; i++) {
      _addObstacle(
        _RoadObstacle(
          MeshComponent(mesh: truckMesh),
          baseY: 1.6,
          kind: _TrafficKind.truck,
        ),
      );
      _addObstacle(
        _RoadObstacle(
          MeshComponent(mesh: barrierMesh),
          baseY: 0.425,
          kind: _TrafficKind.barrier,
        ),
      );
    }
    _resetObstacles();
    _publishHud();
    unawaited(_loadTrafficModel());
    await _loadMotorcycle();
  }

  void _addObstacle(_RoadObstacle obstacle) {
    obstacle.retire();
    _obstacles.add(obstacle);
    world.add(obstacle.component);
  }

  Future<void> _loadMotorcycle() async {
    try {
      final model = await loadRiderModel().timeout(const Duration(seconds: 45));
      if (_removed) return;
      _riderView.mount(world, model);
      _updateView();
    } catch (error) {
      if (_removed) return;
      debugPrint('No se pudo cargar moto.glb: $error');
      initializationError.value = 'No se pudo cargar el modelo de la moto';
    }
  }

  Future<void> _loadTrafficModel() async {
    try {
      final trafficSet = await ModelParser.parse(
        'models/cars/traffic.glb',
      ).timeout(const Duration(seconds: 20));
      if (_removed) return;
      _fitTrafficModel(
        trafficSet,
        'traffic_car1_nonwreck',
        _TrafficKind.car,
        length: 4.4,
      );
      _fitTrafficModel(
        trafficSet,
        'traffic_big_truck_nonwreck',
        _TrafficKind.truck,
        length: 8.6,
      );
    } catch (error) {
      if (_removed) return;
      debugPrint('No se pudo cargar el GLB del tráfico: $error');
      initializationError.value = 'Parte del tráfico usa geometría provisional';
    }
  }

  void _fitTrafficModel(
    Model trafficSet,
    String node,
    _TrafficKind kind, {
    required double length,
  }) {
    final variant = modelSubtree(trafficSet, node);
    // The light glows in this asset are flat effects with baked alpha.
    // Flame 3D 0.1.1+6 draws them opaque over the car body.
    final model = Model(
      nodes: {
        for (final node in variant.nodes.entries)
          if (node.value.mesh == null ||
              node.value.name?.startsWith('lights_') != true)
            node.key: node.value,
      },
      animations: variant.animations,
    );
    configureModelMaterials(model);
    final bounds = calculateModelBounds(model);
    final modelLength = bounds.max.z - bounds.min.z;
    if (!modelLength.isFinite || modelLength <= 0) {
      throw const FormatException('El vehículo no contiene mallas válidas.');
    }
    final scale = length / modelLength;
    final center = (bounds.min + bounds.max)..scale(0.5 * scale);
    // The front of this variant points along +Z in the source GLB.
    final modelOffset = Vector3(center.x, -bounds.min.y * scale, center.z);
    final normalizedBounds = Aabb3.minMax(
      Vector3(-bounds.max.x, bounds.min.y, -bounds.max.z) * scale + modelOffset,
      Vector3(-bounds.min.x, bounds.max.y, -bounds.min.z) * scale + modelOffset,
    );
    for (final car in _obstacles.where((obstacle) => obstacle.kind == kind)) {
      car.component.removeFromParent();
      car
        ..component = _TrafficModel(model, scale, modelOffset, normalizedBounds)
        ..baseY = modelOffset.y
        ..offsetX = modelOffset.x
        ..offsetZ = modelOffset.z
        ..sync();
      world.add(car.component);
    }
  }

  bool get _gameOver => _lives == 0;
  bool get _driving => !_paused && !_gameOver && !_trial.finished;

  @override
  void update(double dt) {
    super.update(dt);
    if (!_driving) return;

    var remaining = dt.clamp(0.0, 0.25).toDouble();
    while (remaining > 0 && _driving) {
      final step = math.min(remaining, 0.03);
      _advanceRace(step);
      remaining -= step;
    }
    _updateView();
    if (_hudClock >= 0.1 || _gameOver || _trial.finished) {
      _hudClock = 0;
      _publishHud();
    }
  }

  void _advanceRace(double frameTime) {
    _rider.update(
      frameTime,
      targetX: HighwayScene.laneCenter(_targetLane),
      throttle: _throttle,
      brake: _brake,
      nitro: _nitroClock > 0,
    );
    if (_nitroClock > 0) {
      _nitroClock = math.max(0, _nitroClock - frameTime);
    } else if (_rider.speedKmh >= _rider.config.startSpeed) {
      _nitroCharge = math.min(1, _nitroCharge + frameTime / 8);
    }

    final traveled = _trial.advance(
      _rider.speedKmh / 3.6 * frameTime,
      frameTime,
    );
    _cameraClock += frameTime;
    _highway.update(traveled);
    _updateTraffic(frameTime, traveled);
    _hudClock += frameTime;
    if (_trial.finished) _clearInput();
  }

  void _updateView() => _riderView.update(
    x: _rider.x,
    lean: _rider.lean,
    speedKmh: _rider.speedKmh,
    phase: _cameraClock,
  );

  void _updateTraffic(double dt, double traveled) {
    for (final car in _obstacles) {
      if (!car.active) continue;
      final previousZ = car.z;
      car.z += traveled - car.speedKmh / 3.6 * dt;
      final lateralGap = (HighwayScene.laneCenter(car.lane) - _rider.x).abs();
      final collisionLength = car.kind.collisionLength;

      if (math.min(previousZ, car.z) < collisionLength &&
          math.max(previousZ, car.z) > -collisionLength &&
          lateralGap < car.kind.collisionWidth) {
        car.retire();
        _lives--;
        _rider.speedKmh *= 0.35;
        if (_gameOver) {
          _clearInput();
          return;
        }
      } else if (car.z > 9 || car.z < -108) {
        car.retire();
      } else {
        if (car.kind != _TrafficKind.barrier &&
            !car.counted &&
            previousZ <= collisionLength &&
            car.z > collisionLength) {
          car.counted = true;
          _overtakePoints += car.kind == _TrafficKind.truck ? 150 : 100;
        }
        car.sync();
      }
    }

    _spawnClock -= dt;
    if (_spawnClock <= 0) {
      _spawnTraffic();
      _spawnClock = 0.85 + _random.nextDouble() * 0.55;
    }
  }

  void _spawnTraffic() {
    final roll = _random.nextDouble();
    final kind = roll < 0.24
        ? _TrafficKind.barrier
        : (roll < 0.55 ? _TrafficKind.truck : _TrafficKind.car);
    final obstacle = _obstacles
        .where((item) => !item.active && item.kind == kind)
        .firstOrNull;
    if (obstacle == null) return;
    final startLane = _random.nextInt(HighwayScene.laneCount);
    final spawnZ = -49 - _random.nextDouble() * 17;
    final occupied = <int>{
      for (final item in _obstacles)
        if (item.active &&
            (item.z - spawnZ).abs() <
                12 + item.kind.collisionLength + kind.collisionLength)
          item.lane,
    };
    if (occupied.length >= HighwayScene.laneCount - 1) return;
    for (var i = 0; i < HighwayScene.laneCount; i++) {
      final lane = (startLane + i) % HighwayScene.laneCount;
      if (occupied.contains(lane)) continue;
      obstacle.place(
        lane: lane,
        z: spawnZ,
        speedKmh: switch (kind) {
          _TrafficKind.barrier => 0,
          _TrafficKind.truck => 22 + _random.nextDouble() * 13,
          _TrafficKind.car => 24 + _random.nextDouble() * 24,
        },
      );
      return;
    }
  }

  void _resetObstacles() {
    for (final obstacle in _obstacles) {
      obstacle.retire();
    }
    _obstacles[0].place(lane: 0, z: -35, speedKmh: 31);
    _obstacles
        .firstWhere((obstacle) => obstacle.kind == _TrafficKind.truck)
        .place(lane: 2, z: -75, speedKmh: 32);
    _obstacles
        .firstWhere((obstacle) => obstacle.kind == _TrafficKind.barrier)
        .place(lane: 1, z: -54, speedKmh: 0);
  }

  void moveLane(int direction) {
    if (!_driving) return;
    _targetLane = (_targetLane + direction.sign).clamp(
      0,
      HighwayScene.laneCount - 1,
    );
  }

  void setThrottle(bool pressed) => _throttle = pressed && _driving;
  void setBrake(bool pressed) => _brake = pressed && _driving;

  void activateNitro() {
    if (_driving && _nitroCharge >= 1) {
      _nitroCharge = 0;
      _nitroClock = 2.5;
      _publishHud();
    }
  }

  void togglePause() => _setPaused(!_paused);

  void pauseRace() => _setPaused(true);

  void _setPaused(bool value) {
    if (_gameOver || _trial.finished || _paused == value) return;
    _paused = value;
    _clearInput();
    _publishHud();
  }

  void _clearInput() {
    _throttle = false;
    _brake = false;
  }

  void restart() {
    _targetLane = HighwayScene.laneCount ~/ 2;
    _overtakePoints = 0;
    _lives = 3;
    _trial.reset();
    _nitroClock = 0;
    _nitroCharge = 0;
    _spawnClock = 1;
    _hudClock = 0;
    _cameraClock = 0;
    _paused = false;
    _clearInput();
    _rider.reset();
    _highway.reset();
    _updateView();
    _resetObstacles();
    _publishHud();
  }

  void _publishHud() {
    hud.value = MotoHudState(
      speedKmh: _rider.speedKmh.round(),
      score: _trial.meters.round() + _overtakePoints,
      distanceKm: _trial.meters / 1000,
      nitroCharge: _nitroCharge,
      nitroActive: _nitroClock > 0,
      lives: _lives,
      paused: _paused,
      gameOver: _gameOver,
      finished: _trial.finished && !_gameOver,
      timeMs: _trial.milliseconds,
    );
  }

  @override
  void onRemove() {
    _removed = true;
    hud.dispose();
    initializationError.dispose();
    super.onRemove();
  }
}

enum _TrafficKind {
  car(2.4, 1.05),
  truck(4.55, 1.40),
  barrier(0.85, 0.98);

  const _TrafficKind(this.collisionLength, this.collisionWidth);
  final double collisionLength;
  final double collisionWidth;
}

class _RoadObstacle {
  _RoadObstacle(
    this.component, {
    required this.baseY,
    this.kind = _TrafficKind.car,
  });

  final _TrafficKind kind;
  Component3D component;
  double baseY;
  double offsetX = 0;
  double offsetZ = 0;
  double z = 0;
  double speedKmh = 0;
  int lane = 0;
  bool active = false;
  bool counted = false;

  void place({required int lane, required double z, required double speedKmh}) {
    this.lane = lane;
    this.z = z;
    this.speedKmh = speedKmh;
    active = true;
    counted = false;
    sync();
  }

  void sync() {
    component.position.setValues(
      HighwayScene.laneCenter(lane) + offsetX,
      baseY,
      active ? z + offsetZ : -2000,
    );
  }

  void retire() {
    active = false;
    sync();
  }
}

class _TrafficModel extends ModelComponent {
  _TrafficModel(Model model, double scale, this.offset, this.bounds)
    : super(
        model: model,
        scale: Vector3.all(scale),
        rotation: Quaternion.axisAngle(Vector3(0, 1, 0), math.pi),
      );

  final Vector3 offset;
  final Aabb3 bounds;
  final _worldBounds = Aabb3();

  @override
  bool shouldCull(CameraComponent3D camera) {
    final x = position.x - offset.x;
    final y = position.y - offset.y;
    final z = position.z - offset.z;
    _worldBounds.min.setValues(
      bounds.min.x + x,
      bounds.min.y + y,
      bounds.min.z + z,
    );
    _worldBounds.max.setValues(
      bounds.max.x + x,
      bounds.max.y + y,
      bounds.max.z + z,
    );
    return camera.frustum.intersectsWithAabb3(_worldBounds);
  }
}
