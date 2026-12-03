import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';

enum RoadEntityType {
  car,
  truck,
  pothole,
  coneBarrier,
  oilSlick,
  turboOrb,
  shieldOrb,
  coin,
}

class RoadEntity {
  final int id;
  final int lane;
  final RoadEntityType type;
  double y;
  final double speedFactor;
  bool countedDodged = false;

  RoadEntity({
    required this.id,
    required this.lane,
    required this.type,
    required this.y,
    this.speedFactor = 1.0,
  });

  bool get isCollectible =>
      type == RoadEntityType.turboOrb ||
      type == RoadEntityType.shieldOrb ||
      type == RoadEntityType.coin;

  double get heightNorm {
    switch (type) {
      case RoadEntityType.truck:
        return 0.16;
      case RoadEntityType.car:
        return 0.11;
      case RoadEntityType.pothole:
      case RoadEntityType.coneBarrier:
      case RoadEntityType.oilSlick:
        return 0.065;
      case RoadEntityType.turboOrb:
      case RoadEntityType.shieldOrb:
      case RoadEntityType.coin:
        return 0.055;
    }
  }
}

class ParticleEffect {
  double x;
  double y;
  double vx;
  double vy;
  double life;
  double maxLife;
  Color color;
  double size;

  ParticleEffect({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.color,
    required this.size,
  });
}

class MotoGameScreen extends StatefulWidget {
  const MotoGameScreen({super.key});

  @override
  State<MotoGameScreen> createState() => _MotoGameScreenState();
}

class _MotoGameScreenState extends State<MotoGameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final math.Random _rng = math.Random();

  bool _isPlaying = false;
  bool _isPaused = false;
  bool _isGameOver = false;

  int _targetLane = 1;
  double _currentLanePos = 1.0;
  double _bikeTilt = 0.0;
  int _lives = 3;
  bool _hasShield = false;
  double _invulnTimer = 0.0;
  double _shakeTimer = 0.0;
  double _nitroCharge = 0.40;
  double _nitroActiveTimer = 0.0;

  double _roadScroll = 0.0;
  double _spawnTimer = 0.0;
  double _distanceMeters = 0.0;
  int _score = 0;
  int _dodgedCount = 0;
  int _coinsCollected = 0;
  int _comboMultiplier = 1;
  double _comboTimer = 0.0;
  String _floatingMessage = '';
  double _floatingMsgTimer = 0.0;

  int _nextEntityId = 1;
  Duration? _lastElapsed;

  final List<RoadEntity> _entities = [];
  final List<ParticleEffect> _particles = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double get _currentSpeedFactor {
    final base = 1.0 + (_distanceMeters / 480.0).clamp(0.0, 1.8);
    return _nitroActiveTimer > 0 ? base * 1.55 : base;
  }

  int get _displayKmh {
    return (95 * _currentSpeedFactor).round().clamp(95, 290);
  }

  void _startGame() {
    setState(() {
      _isPlaying = true;
      _isPaused = false;
      _isGameOver = false;
      _targetLane = 1;
      _currentLanePos = 1.0;
      _bikeTilt = 0.0;
      _lives = 3;
      _hasShield = false;
      _invulnTimer = 0.0;
      _shakeTimer = 0.0;
      _nitroCharge = 0.5;
      _nitroActiveTimer = 0.0;
      _roadScroll = 0.0;
      _spawnTimer = 0.3;
      _distanceMeters = 0.0;
      _score = 0;
      _dodgedCount = 0;
      _coinsCollected = 0;
      _comboMultiplier = 1;
      _comboTimer = 0.0;
      _floatingMessage = '';
      _floatingMsgTimer = 0.0;
      _entities.clear();
      _particles.clear();
      _lastElapsed = null;
    });
    if (!_ticker.isActive) {
      _ticker.start();
    }
  }

  void _togglePause() {
    if (!_isPlaying || _isGameOver) return;
    setState(() => _isPaused = !_isPaused);
  }

  void _moveLane(int delta) {
    if (!_isPlaying || _isPaused || _isGameOver) return;
    setState(() {
      _targetLane = (_targetLane + delta).clamp(0, 2);
    });
  }

  void _setLane(int lane) {
    if (!_isPlaying || _isPaused || _isGameOver) return;
    setState(() {
      _targetLane = lane.clamp(0, 2);
    });
  }

  void _activateNitro() {
    if (!_isPlaying || _isPaused || _isGameOver) return;
    if (_nitroCharge >= 0.45 && _nitroActiveTimer <= 0) {
      setState(() {
        _nitroCharge = 0.0;
        _nitroActiveTimer = 2.8;
        _showFloatingText('¡NITRO 300 KM/H!');
        _spawnExplosionParticles(
          0.5,
          0.8,
          Colors.cyanAccent,
          count: 24,
        );
      });
    }
  }

  void _showFloatingText(String msg) {
    _floatingMessage = msg;
    _floatingMsgTimer = 1.2;
  }

  void _spawnExplosionParticles(double normX, double normY, Color color,
      {int count = 16}) {
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * math.pi * 2;
      final speed = 0.15 + _rng.nextDouble() * 0.4;
      _particles.add(
        ParticleEffect(
          x: normX,
          y: normY,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed,
          life: 0.0,
          maxLife: 0.4 + _rng.nextDouble() * 0.35,
          color: color,
          size: 3.0 + _rng.nextDouble() * 5.0,
        ),
      );
    }
  }

  void _onTick(Duration elapsed) {
    if (!_isPlaying || _isPaused || _isGameOver) {
      _lastElapsed = elapsed;
      return;
    }

    final prev = _lastElapsed;
    _lastElapsed = elapsed;
    if (prev == null) return;

    final dt = ((elapsed - prev).inMicroseconds / 1000000.0).clamp(0.0, 0.05);

    setState(() {
      final speed = _currentSpeedFactor;

      final diff = _targetLane - _currentLanePos;
      _currentLanePos += diff * math.min(1.0, dt * 14.0);
      _bikeTilt = diff * 0.38;

      _roadScroll = (_roadScroll + dt * 0.95 * speed) % 1.0;
      _distanceMeters += dt * 28.0 * speed;

      if (_comboTimer > 0) {
        _comboTimer -= dt;
        if (_comboTimer <= 0) _comboMultiplier = 1;
      }

      if (_floatingMsgTimer > 0) {
        _floatingMsgTimer -= dt;
      }

      _score = _distanceMeters.round() +
          (_dodgedCount * 20 * _comboMultiplier) +
          (_coinsCollected * 50);

      if (_invulnTimer > 0) _invulnTimer = math.max(0.0, _invulnTimer - dt);
      if (_shakeTimer > 0) _shakeTimer = math.max(0.0, _shakeTimer - dt);
      if (_nitroActiveTimer > 0) {
        _nitroActiveTimer = math.max(0.0, _nitroActiveTimer - dt);
      } else {
        _nitroCharge = math.min(1.0, _nitroCharge + dt * 0.05);
      }

      _spawnTimer -= dt * speed;
      if (_spawnTimer <= 0) {
        _spawnWave();
        _spawnTimer = math.max(0.50, 1.10 - (_distanceMeters / 1500.0)) +
            _rng.nextDouble() * 0.28;
      }

      for (int i = _particles.length - 1; i >= 0; i--) {
        final p = _particles[i];
        p.life += dt;
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        if (p.life >= p.maxLife) {
          _particles.removeAt(i);
        }
      }

      const playerY = 0.80;
      const playerHalfH = 0.055;

      for (int i = _entities.length - 1; i >= 0; i--) {
        final ent = _entities[i];
        ent.y += dt * 0.58 * speed * ent.speedFactor;

        if (!ent.isCollectible && !ent.countedDodged && ent.y > playerY + 0.08) {
          ent.countedDodged = true;
          _dodgedCount++;
          if ((_currentLanePos - ent.lane).abs() < 0.65) {
            _comboMultiplier = math.min(5, _comboMultiplier + 1);
            _comboTimer = 2.5;
            _showFloatingText('¡ESQUIVE PRO x$_comboMultiplier!');
          }
        }

        final sameLane = (_currentLanePos - ent.lane).abs() < 0.44;
        final entHalfH = ent.heightNorm * 0.5;
        final overlapY = (ent.y - playerY).abs() < (playerHalfH + entHalfH * 0.80);

        if (sameLane && overlapY) {
          if (ent.isCollectible) {
            if (ent.type == RoadEntityType.turboOrb) {
              _nitroCharge = math.min(1.0, _nitroCharge + 0.45);
              _showFloatingText('+TURBO NITRO');
            } else if (ent.type == RoadEntityType.shieldOrb) {
              _hasShield = true;
              _showFloatingText('ESCUDO ACTIVADO');
            } else if (ent.type == RoadEntityType.coin) {
              _coinsCollected++;
              _showFloatingText('+50 PTS REPUESTO');
            }
            _spawnExplosionParticles(
              0.5,
              0.8,
              ent.type == RoadEntityType.coin
                  ? Colors.amber
                  : MotoColors.electricBlue,
              count: 12,
            );
            _entities.removeAt(i);
            continue;
          } else if (_nitroActiveTimer <= 0 && _invulnTimer <= 0) {
            _entities.removeAt(i);
            if (_hasShield) {
              _hasShield = false;
              _invulnTimer = 1.0;
              _spawnExplosionParticles(0.5, 0.8, Colors.cyan, count: 20);
              _showFloatingText('¡ESCUDO ABSORBIÓ IMPACTO!');
            } else {
              _lives--;
              _invulnTimer = 1.35;
              _shakeTimer = 0.35;
              _spawnExplosionParticles(0.5, 0.8, Colors.orangeAccent, count: 26);
              if (_lives <= 0) {
                _triggerGameOver();
                return;
              }
            }
            continue;
          }
        }

        if (ent.y > 1.25) {
          _entities.removeAt(i);
        }
      }
    });
  }

  void _spawnWave() {
    final lanes = [0, 1, 2]..shuffle(_rng);
    final obstacleCount = (_distanceMeters > 150 && _rng.nextDouble() < 0.48) ? 2 : 1;

    for (int i = 0; i < obstacleCount; i++) {
      final typeRoll = _rng.nextDouble();
      late RoadEntityType type;
      double speedFactor = 1.0;

      if (typeRoll < 0.32) {
        type = RoadEntityType.car;
        speedFactor = 0.72;
      } else if (typeRoll < 0.50) {
        type = RoadEntityType.truck;
        speedFactor = 0.60;
      } else if (typeRoll < 0.70) {
        type = RoadEntityType.pothole;
        speedFactor = 1.0;
      } else if (typeRoll < 0.86) {
        type = RoadEntityType.coneBarrier;
        speedFactor = 1.0;
      } else {
        type = RoadEntityType.oilSlick;
        speedFactor = 1.0;
      }

      _entities.add(
        RoadEntity(
          id: _nextEntityId++,
          lane: lanes[i],
          type: type,
          y: -0.15 - (i * 0.04),
          speedFactor: speedFactor,
        ),
      );
    }

    final freeLane = lanes.last;
    final itemRoll = _rng.nextDouble();
    if (itemRoll < 0.45) {
      late RoadEntityType collectibleType;
      if (itemRoll < 0.22) {
        collectibleType = RoadEntityType.coin;
      } else if (itemRoll < 0.36 && !_hasShield) {
        collectibleType = RoadEntityType.shieldOrb;
      } else {
        collectibleType = RoadEntityType.turboOrb;
      }

      _entities.add(
        RoadEntity(
          id: _nextEntityId++,
          lane: freeLane,
          type: collectibleType,
          y: -0.18,
          speedFactor: 1.0,
        ),
      );
    }
  }

  void _triggerGameOver() {
    _isGameOver = true;
    _isPlaying = false;
    _ticker.stop();
    final store = MotoStoreProvider.of(context);
    store.submitGameScore(_score);
  }

  @override
  Widget build(BuildContext context) {
    final store = MotoStoreProvider.of(context);
    final shakeX = _shakeTimer > 0 ? math.sin(_shakeTimer * 55) * 8.0 : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: MotoColors.cardSurface.withOpacity(0.94),
              border: Border.all(
                color: MotoColors.electricBlue.withOpacity(0.55),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'PTS $_score',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        if (_comboMultiplier > 1) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'x$_comboMultiplier',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      '${_distanceMeters.round()} m · $_displayKmh km/h · 🪙 $_coinsCollected',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFA5B4FC),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    if (_hasShield)
                      const Padding(
                        padding: EdgeInsets.only(right: 6),
                        child: Icon(Icons.shield, color: Colors.cyanAccent, size: 18),
                      ),
                    ...List.generate(3, (i) {
                      return Icon(
                        Icons.favorite,
                        size: 18,
                        color: i < _lives ? MotoColors.electricBlue : Colors.white24,
                      );
                    }),
                    const SizedBox(width: 8),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _togglePause,
                      icon: Icon(_isPaused ? Icons.play_arrow : Icons.pause),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Transform.translate(
              offset: Offset(shakeX, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return GestureDetector(
                      onHorizontalDragEnd: (details) {
                        final v = details.primaryVelocity ?? 0;
                        if (v < -120) _moveLane(-1);
                        if (v > 120) _moveLane(1);
                      },
                      onTapDown: (details) {
                        if (!_isPlaying || _isPaused) return;
                        final third = constraints.maxWidth / 3;
                        final dx = details.localPosition.dx;
                        if (dx < third) {
                          _setLane(0);
                        } else if (dx < third * 2) {
                          _setLane(1);
                        } else {
                          _setLane(2);
                        }
                      },
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(
                            painter: _3DHighwayGamePainter(
                              roadScroll: _roadScroll,
                              currentLanePos: _currentLanePos,
                              bikeTilt: _bikeTilt,
                              entities: _entities,
                              particles: _particles,
                              hasShield: _hasShield,
                              nitroActive: _nitroActiveTimer > 0,
                              blinkOff: _invulnTimer > 0 &&
                                  ((_invulnTimer * 16).floor().isOdd),
                            ),
                          ),
                          if (_floatingMsgTimer > 0)
                            Positioned(
                              top: 40,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.75),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: MotoColors.electricBlue,
                                    ),
                                  ),
                                  child: Text(
                                    _floatingMessage,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if (!_isPlaying && !_isGameOver)
                            _GameOverlayCard(
                              title: 'MOTO RUSH 3D SUPERBIKE',
                              subtitle:
                                  'Pilotea la Agusta Bravo 1000 RR (moto.blend 3D) en pista de alta velocidad.\n\nEsquiva tráfico, junta repuestos 🪙 y activa Nitro para batir tu récord.',
                              buttonLabel: 'ARRANCAR MOTOR 3D',
                              bestScore: store.bestGameScore,
                              onPressed: _startGame,
                            ),
                          if (_isPaused && !_isGameOver)
                            _GameOverlayCard(
                              title: 'JUEGO EN PAUSA',
                              subtitle: 'Puntaje actual: $_score pts',
                              buttonLabel: 'CONTINUAR',
                              bestScore: store.bestGameScore,
                              onPressed: _togglePause,
                            ),
                          if (_isGameOver)
                            _GameOverlayCard(
                              title: 'FIN DEL RECORRIDO 3D',
                              subtitle:
                                  'Puntaje Final: $_score pts\nDistancia: ${_distanceMeters.round()} m · Repuestos: 🪙 $_coinsCollected\nVehículos esquivados: $_dodgedCount',
                              buttonLabel: 'VOLVER A RODAR',
                              bestScore: math.max(store.bestGameScore, _score),
                              onPressed: _startGame,
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MotoColors.darkBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _moveLane(-1),
                  icon: const Icon(Icons.chevron_left),
                  label: const Text('IZQ',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _nitroCharge >= 0.45
                        ? MotoColors.electricBlue
                        : Colors.white12,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _activateNitro,
                  child: Text(
                    _nitroActiveTimer > 0
                        ? 'NITRO ACTIVE!'
                        : 'NITRO ${(_nitroCharge * 100).round()}%',
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MotoColors.darkBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _moveLane(1),
                  icon: const Icon(Icons.chevron_right),
                  label: const Text('DER',
                      style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GameOverlayCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String buttonLabel;
  final int bestScore;
  final VoidCallback onPressed;

  const _GameOverlayCard({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.bestScore,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: MotoColors.voidBlack.withOpacity(0.82),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: MotoColors.cardSurface,
          border: Border.all(color: MotoColors.electricBlue, width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.two_wheeler,
                color: MotoColors.electricBlue, size: 46),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Colors.white70),
            ),
            const SizedBox(height: 10),
            Text(
              'Récord: $bestScore pts',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFFA5B4FC),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: MotoColors.electricBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: onPressed,
                child: Text(
                  buttonLabel,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _3DHighwayGamePainter extends CustomPainter {
  final double roadScroll;
  final double currentLanePos;
  final double bikeTilt;
  final List<RoadEntity> entities;
  final List<ParticleEffect> particles;
  final bool hasShield;
  final bool nitroActive;
  final bool blinkOff;

  _3DHighwayGamePainter({
    required this.roadScroll,
    required this.currentLanePos,
    required this.bikeTilt,
    required this.entities,
    required this.particles,
    required this.hasShield,
    required this.nitroActive,
    required this.blinkOff,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final skyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF020617),
        const Color(0xFF0F172A),
      ],
    );
    canvas.drawRect(
        Offset.zero & size, Paint()..shader = skyGradient.createShader(Offset.zero & size));

    final horizonY = size.height * 0.28;
    final vanishingX = size.width * 0.50;

    final topWidth = size.width * 0.18;
    final bottomWidth = size.width * 0.92;

    final roadPath = Path()
      ..moveTo(vanishingX - topWidth / 2, horizonY)
      ..lineTo(vanishingX + topWidth / 2, horizonY)
      ..lineTo(vanishingX + bottomWidth / 2, size.height)
      ..lineTo(vanishingX - bottomWidth / 2, size.height)
      ..close();

    final roadGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF1E1B4B),
        const Color(0xFF020617),
      ],
    );
    canvas.drawPath(roadPath, Paint()..shader = roadGradient.createShader(roadPath.getBounds()));

    final borderPaint = Paint()
      ..color = MotoColors.electricBlue
      ..strokeWidth = 3.5;
    canvas.drawLine(
      Offset(vanishingX - topWidth / 2, horizonY),
      Offset(vanishingX - bottomWidth / 2, size.height),
      borderPaint,
    );
    canvas.drawLine(
      Offset(vanishingX + topWidth / 2, horizonY),
      Offset(vanishingX + bottomWidth / 2, size.height),
      borderPaint,
    );

    for (int i = 0; i < 8; i++) {
      final yProgress = (i / 8.0 + roadScroll * 0.12) % 1.0;
      final curY = horizonY + yProgress * (size.height - horizonY);
      final curW = topWidth + yProgress * (bottomWidth - topWidth);
      final leftX = vanishingX - curW / 2;
      final rightX = vanishingX + curW / 2;

      final postPaint = Paint()
        ..color = MotoColors.electricBlue.withOpacity(0.35 + yProgress * 0.45)
        ..strokeWidth = 2.0;
      canvas.drawLine(Offset(leftX - 8, curY), Offset(leftX - 8, curY - 14 * yProgress), postPaint);
      canvas.drawLine(Offset(rightX + 8, curY), Offset(rightX + 8, curY - 14 * yProgress), postPaint);
    }

    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(0.55)
      ..strokeWidth = 2.2;

    for (int divider = 1; divider <= 2; divider++) {
      final laneFrac = divider / 3.0;
      for (double yFrac = 0.0; yFrac < 1.0; yFrac += 0.08) {
        final f1 = (yFrac + roadScroll * 0.08) % 1.0;
        final f2 = (f1 + 0.04).clamp(0.0, 1.0);

        final y1 = horizonY + f1 * (size.height - horizonY);
        final y2 = horizonY + f2 * (size.height - horizonY);

        final w1 = topWidth + f1 * (bottomWidth - topWidth);
        final w2 = topWidth + f2 * (bottomWidth - topWidth);

        final x1 = (vanishingX - w1 / 2) + w1 * laneFrac;
        final x2 = (vanishingX - w2 / 2) + w2 * laneFrac;

        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), dashPaint);
      }
    }

    for (final ent in entities) {
      final yFrac = ent.y.clamp(0.0, 1.2);
      final curY = horizonY + yFrac * (size.height - horizonY);
      final curW = topWidth + yFrac * (bottomWidth - topWidth);
      final laneCenterFrac = (ent.lane + 0.5) / 3.0;
      final cx = (vanishingX - curW / 2) + curW * laneCenterFrac;

      _draw3DEntity(canvas, ent, cx, curY, curW / 3.0, size.height, yFrac);
    }

    for (final p in particles) {
      final px = p.x * size.width;
      final py = p.y * size.height;
      final alpha = (1.0 - (p.life / p.maxLife)).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(px, py),
        p.size,
        Paint()..color = p.color.withOpacity(alpha),
      );
    }

    if (!blinkOff) {
      final yFrac = 0.82;
      final curY = horizonY + yFrac * (size.height - horizonY);
      final curW = topWidth + yFrac * (bottomWidth - topWidth);
      final laneCenterFrac = (currentLanePos + 0.5) / 3.0;
      final px = (vanishingX - curW / 2) + curW * laneCenterFrac;

      _drawAgustaBravo3DBike(canvas, px, curY, bikeTilt, curW / 3.0);
    }

    if (nitroActive) {
      final speedLinePaint = Paint()
        ..color = Colors.cyanAccent.withOpacity(0.25)
        ..strokeWidth = 1.8;
      final rng = math.Random(12);
      for (int i = 0; i < 16; i++) {
        final x = rng.nextDouble() * size.width;
        final y1 = rng.nextDouble() * size.height;
        canvas.drawLine(Offset(x, y1), Offset(x, y1 + 45), speedLinePaint);
      }
    }
  }

  void _draw3DEntity(
    Canvas canvas,
    RoadEntity ent,
    double cx,
    double cy,
    double laneWidth,
    double height,
    double scaleFrac,
  ) {
    final w = laneWidth * 0.72;
    final h = ent.heightNorm * height * (0.4 + scaleFrac * 0.6);

    switch (ent.type) {
      case RoadEntityType.car:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
          const Radius.circular(8),
        );
        canvas.drawRRect(rect, Paint()..color = const Color(0xFF1E293B));
        canvas.drawRRect(
          rect,
          Paint()
            ..color = MotoColors.electricBlue
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx - w * 0.38, cy + h * 0.35, w * 0.22, 5),
          Paint()..color = Colors.redAccent,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx + w * 0.16, cy + h * 0.35, w * 0.22, 5),
          Paint()..color = Colors.redAccent,
        );
        break;

      case RoadEntityType.truck:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 1.1, height: h),
          const Radius.circular(8),
        );
        canvas.drawRRect(rect, Paint()..color = const Color(0xFF334155));
        canvas.drawRect(
          Rect.fromLTWH(cx - w * 0.42, cy + h * 0.4, w * 0.24, 6),
          Paint()..color = Colors.red,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx + w * 0.18, cy + h * 0.4, w * 0.24, 6),
          Paint()..color = Colors.red,
        );
        break;

      case RoadEntityType.pothole:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.9, height: h * 0.8),
          Paint()..color = const Color(0xFF020617),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.9, height: h * 0.8),
          Paint()
            ..color = Colors.amberAccent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        break;

      case RoadEntityType.coneBarrier:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: w * 0.9, height: h * 0.6),
            const Radius.circular(4),
          ),
          Paint()..color = Colors.deepOrange,
        );
        break;

      case RoadEntityType.oilSlick:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.9, height: h * 0.8),
          Paint()..color = Colors.black.withOpacity(0.85),
        );
        break;

      case RoadEntityType.turboOrb:
        canvas.drawCircle(Offset(cx, cy), 14 * scaleFrac,
            Paint()..color = MotoColors.electricBlue.withOpacity(0.4));
        canvas.drawCircle(
            Offset(cx, cy), 8 * scaleFrac, Paint()..color = MotoColors.electricBlue);
        break;

      case RoadEntityType.shieldOrb:
        canvas.drawCircle(Offset(cx, cy), 14 * scaleFrac,
            Paint()..color = Colors.cyanAccent.withOpacity(0.4));
        canvas.drawCircle(
            Offset(cx, cy), 8 * scaleFrac, Paint()..color = Colors.cyanAccent);
        break;

      case RoadEntityType.coin:
        canvas.drawCircle(Offset(cx, cy), 13 * scaleFrac,
            Paint()..color = Colors.amber.withOpacity(0.4));
        canvas.drawCircle(
            Offset(cx, cy), 7.5 * scaleFrac, Paint()..color = Colors.amberAccent);
        break;
    }
  }

  void _drawAgustaBravo3DBike(
    Canvas canvas,
    double px,
    double py,
    double tilt,
    double laneWidth,
  ) {
    canvas.save();
    canvas.translate(px, py);
    canvas.rotate(tilt);

    final beam = Path()
      ..moveTo(-6, -26)
      ..lineTo(-32, -110)
      ..lineTo(32, -110)
      ..lineTo(6, -26)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            MotoColors.electricBlue.withOpacity(0.55),
            Colors.transparent,
          ],
        ).createShader(const Rect.fromLTWH(-32, -110, 64, 84)),
    );

    if (nitroActive) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 36), width: 16, height: 32),
        Paint()..color = Colors.cyanAccent.withOpacity(0.9),
      );
    }

    if (hasShield) {
      canvas.drawCircle(
        Offset.zero,
        42,
        Paint()
          ..color = Colors.cyanAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-7, 18, 14, 22),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF0F172A),
    );

    canvas.drawRect(
      const Rect.fromLTWH(-12, 28, 5, 4),
      Paint()..color = Colors.amber,
    );
    canvas.drawRect(
      const Rect.fromLTWH(-6, 28, 5, 4),
      Paint()..color = Colors.amber,
    );
    canvas.drawRect(
      const Rect.fromLTWH(1, 28, 5, 4),
      Paint()..color = Colors.amber,
    );
    canvas.drawRect(
      const Rect.fromLTWH(7, 28, 5, 4),
      Paint()..color = Colors.amber,
    );

    final body = Path()
      ..moveTo(0, -32)
      ..lineTo(16, -10)
      ..lineTo(14, 20)
      ..lineTo(0, 28)
      ..lineTo(-14, 20)
      ..lineTo(-16, -10)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFDC2626));
    canvas.drawPath(
      body,
      Paint()
        ..color = MotoColors.electricBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    final wingletLeft = Path()
      ..moveTo(-16, -10)
      ..lineTo(-26, -14)
      ..lineTo(-22, -2)
      ..close();
    final wingletRight = Path()
      ..moveTo(16, -10)
      ..lineTo(26, -14)
      ..lineTo(22, -2)
      ..close();
    canvas.drawPath(wingletLeft, Paint()..color = const Color(0xFF334155));
    canvas.drawPath(wingletRight, Paint()..color = const Color(0xFF334155));

    canvas.drawCircle(const Offset(0, 0), 8.5, Paint()..color = Colors.white);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, 0), radius: 8.5),
      -2.4,
      1.6,
      false,
      Paint()
        ..color = MotoColors.electricBlue
        ..strokeWidth = 3.0
        ..style = PaintingStyle.stroke,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _3DHighwayGamePainter oldDelegate) => true;
}
