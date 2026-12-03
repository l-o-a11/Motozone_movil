import 'dart:async';
import 'dart:math' as math;

import 'package:flame_3d/camera.dart';
import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';
import 'package:flame_3d/model.dart';
import 'package:flame_3d/parser.dart';
import 'package:flame_3d/resources.dart';
import 'package:flutter/material.dart';
import '../utils/model_geometry.dart';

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

  const MotoHudState({
    this.speedKmh = 0,
    this.score = 0,
    this.distanceKm = 0,
    this.nitroCharge = 0,
    this.nitroActive = false,
    this.lives = 3,
    this.paused = false,
    this.gameOver = false,
  });
}

class FlameMotoGame extends FlameGame3D<World3D, CameraComponent3D> {
  FlameMotoGame()
      : super(
          world: World3D(clearColor: const Color(0xFF92C9E8)),
          camera: CameraComponent3D(
            position: Vector3(0, 2.7, 7.5),
            target: Vector3(0, 0.9, -18),
            projection: CameraProjection.perspective,
          ),
        );

  final ValueNotifier<MotoHudState> hud =
      ValueNotifier<MotoHudState>(const MotoHudState());
  final ValueNotifier<String?> initializationError = ValueNotifier(null);
  final math.Random _random = math.Random();
  final List<_TrafficCar> _traffic = [];
  final List<MeshComponent> _roadMarkers = [];

  late Component3D _bike;
  double _bikeBaseY = 0.55;
  double _trafficScale = 1;
  double _trafficY = 0;
  int _targetLane = 1;
  int _score = 0;
  int _overtakePoints = 0;
  int _lives = 3;
  double _speedKmh = _cruiseSpeedKmh;
  double _distanceKm = 0;
  double _spawnClock = 1.0;
  double _hudClock = 0;
  double _nitroClock = 0;
  double _nitroCharge = 0;
  bool _throttle = false;
  bool _brake = false;
  bool _paused = false;
  bool _gameOver = false;
  bool _removed = false;

  static const _laneX = [-2.15, 0.0, 2.15];
  static const _trafficAsset = 'models/cars/traffic.glb';
  static const _motorcycleAsset = 'models/motorcycles/moto.glb';
  static const _cruiseSpeedKmh = 38.0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _bike = BikePlaceholder()..position = Vector3(0, 0.55, 4.0);
    world.addAll([
      LightComponent.ambient(intensity: 2.2),
      MeshComponent(
        position: Vector3(0, -0.12, -38),
        mesh: PlaneMesh(
          size: Vector2(9, 100),
          material: SpatialMaterial(
            albedoTexture: ColorTexture(const Color(0xFF303640)),
          ),
        ),
      ),
      MeshComponent(
        position: Vector3(0, -0.2, -38),
        mesh: PlaneMesh(
          size: Vector2(120, 120),
          material: SpatialMaterial(
            albedoTexture: ColorTexture(const Color(0xFF55734E)),
          ),
        ),
      ),
      _bike,
    ]);

    for (var z = -2.0; z >= -70; z -= 6.0) {
      for (final x in const [-1.08, 1.08]) {
        final marker = MeshComponent(
          position: Vector3(x, -0.045, z),
          mesh: PlaneMesh(
            size: Vector2(0.055, 2.4),
            material: SpatialMaterial(
              albedoTexture: ColorTexture(const Color(0xFFDDE5EA)),
            ),
          ),
        );
        _roadMarkers.add(marker);
        world.add(marker);
      }
    }

    for (var i = 0; i < 5; i++) {
      final car = _TrafficCar(component: _fallbackTrafficCar())
        ..active = false;
      car.component.position = Vector3(0, _trafficY, -1000);
      _traffic.add(car);
      world.add(car.component);
    }
    _publishHud();
    unawaited(_loadTrafficModel());
    unawaited(_loadMotorcycleModel());
  }

  Future<void> _loadTrafficModel() async {
    try {
      final trafficSet = await ModelParser.parse(_trafficAsset)
          .timeout(const Duration(seconds: 20));
      if (_removed) return;
      final model = modelSubtree(trafficSet, 'traffic_car1_nonwreck');

      final bounds = calculateModelBounds(model);
      final longestSide = math.max(
        bounds.max.x - bounds.min.x,
        math.max(bounds.max.y - bounds.min.y, bounds.max.z - bounds.min.z),
      );
      _trafficScale = 3.6 / math.max(longestSide, 0.001);
      final centerX = (bounds.min.x + bounds.max.x) * 0.5;
      final centerZ = (bounds.min.z + bounds.max.z) * 0.5;
      for (final car in _traffic) {
        final oldPosition = car.component.position;
        final modelCar = _TrafficModel(
          model: model,
          scale: _trafficScale,
          offset: Vector3(
            -centerX * _trafficScale,
            -bounds.min.y * _trafficScale,
            -centerZ * _trafficScale,
          ),
        )..position = Vector3(oldPosition.x, 0, oldPosition.z);
        car.component.removeFromParent();
        car.component = modelCar;
        world.add(modelCar);
      }
    } catch (error) {
      if (!_removed) {
        initializationError.value = 'Tráfico 3D no disponible: $error';
      }
    }
  }

  Future<void> _loadMotorcycleModel() async {
    try {
      final model = await ModelParser.parse(_motorcycleAsset)
          .timeout(const Duration(seconds: 30));
      if (_removed) return;

      final bounds = calculateModelBounds(model);
      final longestSide = math.max(
        bounds.max.x - bounds.min.x,
        math.max(bounds.max.y - bounds.min.y, bounds.max.z - bounds.min.z),
      );
      final scale = 1.85 / math.max(longestSide, 0.001);
      final motorcycle = _MotorcycleModel(
        model: model,
        scale: scale,
        offset: Vector3(
          -(bounds.min.x + bounds.max.x) * 0.5 * scale,
          -bounds.min.y * scale,
          -(bounds.min.z + bounds.max.z) * 0.5 * scale,
        ),
      )..position = Vector3(_bike.position.x, -0.12, _bike.position.z);

      _bike.removeFromParent();
      _bike = motorcycle;
      _bikeBaseY = -0.12;
      world.add(motorcycle);
    } catch (error) {
      if (!_removed) {
        initializationError.value = 'Moto 3D no disponible: $error';
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_paused || _gameOver) return;

    final frameTime = dt.clamp(0.0, 0.05).toDouble();
    final acceleration = (_throttle
            ? 58.0
            : (_speedKmh > _cruiseSpeedKmh ? -16.0 : 0.0)) +
        (_nitroClock > 0 ? 42.0 : 0.0);
    final braking = _brake ? 105.0 : 0.0;
    final minimumSpeed = _brake ? 0.0 : _cruiseSpeedKmh;
    _speedKmh = (_speedKmh + (acceleration - braking) * frameTime)
        .clamp(minimumSpeed, _nitroClock > 0 ? 260.0 : 190.0)
        .toDouble();
    if (_nitroClock > 0) {
      _nitroClock = math.max(0, _nitroClock - frameTime).toDouble();
    } else if (_speedKmh >= _cruiseSpeedKmh) {
      _nitroCharge = math.min(1, _nitroCharge + frameTime / 8).toDouble();
    }

    final targetX = _laneX[_targetLane];
    final laneDelta = targetX - _bike.position.x;
    _bike.position.x += (laneDelta * math.min(1, frameTime * 8)).toDouble();
    _bike.rotation.setAxisAngle(Vector3(0, 0, 1), -laneDelta * 0.12);

    final worldSpeed = _speedKmh / 3.6;
    _distanceKm += worldSpeed * frameTime / 1000;
    _score = (_distanceKm * 1000).round() + _overtakePoints;

    for (final marker in _roadMarkers) {
      marker.position.z += worldSpeed * frameTime;
      if (marker.position.z > 8) marker.position.z -= 72;
    }

    for (final car in _traffic) {
      if (!car.active) continue;
      car.component.position.z += worldSpeed * frameTime * 0.72;
      if (!car.counted && car.component.position.z > 2.3) {
        car.counted = true;
        if ((car.component.position.x - _bike.position.x).abs() > 0.9) {
          _overtakePoints += 100;
        }
      }
      if (car.component.position.z > 7.4) {
        car.active = false;
        car.component.position.z = -1000;
      } else if ((car.component.position.x - _bike.position.x).abs() < 1.05 &&
          (car.component.position.z - _bike.position.z).abs() < 1.7) {
        car.active = false;
        car.component.position.z = -1000;
        _lives--;
        _speedKmh *= 0.35;
        if (_lives <= 0) _gameOver = true;
      }
    }

    _spawnClock -= frameTime;
    if (_spawnClock <= 0) {
      _spawnTraffic();
      _spawnClock =
          (math.max(0.8, 2.1 - _distanceKm * 0.015) +
                  _random.nextDouble() * 0.5)
              .toDouble();
    }

    _hudClock += frameTime;
    if (_hudClock >= 0.1 || _gameOver) {
      _hudClock = 0;
      _publishHud();
    }
  }

  void _spawnTraffic() {
    final car = _traffic.firstWhere(
      (candidate) => !candidate.active,
      orElse: () => _traffic.reduce(
          (a, b) => a.component.position.z < b.component.position.z ? a : b),
    );
    // Keep traffic out of the rider's lane when it first appears. Cars are
    // still obstacles if the player steers into them, but never materialize
    // directly on top of the motorcycle.
    final occupiedLane = _laneX.indexWhere(
      (x) => (x - _bike.position.x).abs() < 1.05,
    );
    final playerLane = occupiedLane < 0 ? _targetLane : occupiedLane;
    final safeStartLanes = [0, 1, 2]
        .where((lane) => lane != playerLane && lane != _targetLane)
        .toList();
    final lane = safeStartLanes.isNotEmpty
        ? safeStartLanes[_random.nextInt(safeStartLanes.length)]
        : (playerLane + 1) % 3;
    car
      ..active = true
      ..counted = false
      ..component.position = Vector3(
        _laneX[lane],
        _trafficY,
        -40 - _random.nextDouble() * 5,
      );
  }

  void moveLane(int direction) {
    if (_paused || _gameOver) return;
    if (direction == 0) return;
    _targetLane = (_targetLane + direction.sign).clamp(0, 2).toInt();
    _bike.position.x = _laneX[_targetLane];
  }

  void setThrottle(bool pressed) => _throttle = pressed;
  void setBrake(bool pressed) => _brake = pressed;

  void activateNitro() {
    if (!_paused && !_gameOver && _nitroCharge >= 1) {
      _nitroCharge = 0;
      _nitroClock = 2.5;
      _publishHud();
    }
  }

  void togglePause() {
    if (_gameOver) return;
    _paused = !_paused;
    _publishHud();
  }

  void restart() {
    _targetLane = 1;
    _score = 0;
    _overtakePoints = 0;
    _lives = 3;
    _speedKmh = _cruiseSpeedKmh;
    _distanceKm = 0;
    _nitroClock = 0;
    _nitroCharge = 0;
    _spawnClock = 1.0;
    _paused = false;
    _gameOver = false;
    _bike.position = Vector3(0, _bikeBaseY, 4.0);
    for (final car in _traffic) {
      car
        ..active = false
        ..counted = false
        ..component.position.z = -1000;
    }
    _publishHud();
  }

  void _publishHud() {
    hud.value = MotoHudState(
      speedKmh: _speedKmh.round(),
      score: _score,
      distanceKm: _distanceKm,
      nitroCharge: _nitroCharge,
      nitroActive: _nitroClock > 0,
      lives: _lives,
      paused: _paused,
      gameOver: _gameOver,
    );
  }

  @override
  void onRemove() {
    _removed = true;
    hud.dispose();
    initializationError.dispose();
    super.onRemove();
  }

  Component3D _fallbackTrafficCar() => _FallbackTrafficCar();
}

class _TrafficModel extends Component3D {
  _TrafficModel({
    required Model model,
    required double scale,
    required Vector3 offset,
  }) : super(
         children: [
           ModelComponent(
             model: model,
             scale: Vector3.all(scale),
             position: offset,
           ),
         ],
       );
}

class _MotorcycleModel extends Component3D {
  factory _MotorcycleModel({
    required Model model,
    required double scale,
    required Vector3 offset,
  }) {
    final mesh = ModelComponent(
      model: model,
      scale: Vector3.all(scale),
      position: offset,
    );
    mesh.rotation.setAxisAngle(Vector3(0, 1, 0), math.pi);
    return _MotorcycleModel._(mesh);
  }

  _MotorcycleModel._(ModelComponent mesh) : super(children: [mesh]);
}

class _FallbackTrafficCar extends Component3D {
  _FallbackTrafficCar()
      : super(
          children: [
            MeshComponent(
              position: Vector3(0, 0.34, 0),
              mesh: CuboidMesh(
                size: Vector3(0.9, 0.55, 1.65),
                material: SpatialMaterial(
                  albedoTexture: ColorTexture(const Color(0xFFEF6C00)),
                ),
              ),
            ),
            MeshComponent(
              position: Vector3(0, 0.68, -0.1),
              mesh: CuboidMesh(
                size: Vector3(0.68, 0.28, 0.66),
                material: SpatialMaterial(
                  albedoTexture: ColorTexture(const Color(0xFF263238)),
                ),
              ),
            ),
          ],
        );
}

class _TrafficCar {
  Component3D component;
  bool active = true;
  bool counted = false;

  _TrafficCar({required this.component});
}

class BikePlaceholder extends Component3D {
  BikePlaceholder()
      : super(
          children: [
            MeshComponent(
              position: Vector3(0, 0.28, 0),
              mesh: CuboidMesh(
                size: Vector3(0.62, 0.42, 1.08),
                material: SpatialMaterial(
                  albedoTexture: ColorTexture(const Color(0xFFE53935)),
                ),
              ),
            ),
            MeshComponent(
              position: Vector3(0, 0.62, -0.18),
              mesh: CuboidMesh(
                size: Vector3(0.38, 0.48, 0.42),
                material: SpatialMaterial(
                  albedoTexture: ColorTexture(const Color(0xFF42A5F5)),
                ),
              ),
            ),
            MeshComponent(
              position: Vector3(0, 0.66, 0.5),
              mesh: CuboidMesh(
                size: Vector3(1.0, 0.08, 0.08),
                material: SpatialMaterial(
                  albedoTexture: ColorTexture(const Color(0xFFCFD8DC)),
                ),
              ),
            ),
          ],
        );
}
