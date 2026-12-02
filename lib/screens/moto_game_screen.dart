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
      type == RoadEntityType.turboOrb || type == RoadEntityType.shieldOrb;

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
        return 0.055;
    }
  }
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
  double _nitroCharge = 0.35;
  double _nitroActiveTimer = 0.0;

  double _roadScroll = 0.0;
  double _spawnTimer = 0.0;
  double _distanceMeters = 0.0;
  int _score = 0;
  int _dodgedCount = 0;
  int _nextEntityId = 1;
  Duration? _lastElapsed;

  final List<RoadEntity> _entities = [];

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
    final base = 1.0 + (_distanceMeters / 520.0).clamp(0.0, 1.5);
    return _nitroActiveTimer > 0 ? base * 1.45 : base;
  }

  int get _displayKmh {
    return (88 * _currentSpeedFactor).round().clamp(88, 255);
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
      _nitroCharge = 0.4;
      _nitroActiveTimer = 0.0;
      _roadScroll = 0.0;
      _spawnTimer = 0.35;
      _distanceMeters = 0.0;
      _score = 0;
      _dodgedCount = 0;
      _entities.clear();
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
    if (_nitroCharge >= 0.5 && _nitroActiveTimer <= 0) {
      setState(() {
        _nitroCharge = 0.0;
        _nitroActiveTimer = 2.6;
      });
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
      _currentLanePos += diff * math.min(1.0, dt * 13.0);
      _bikeTilt = diff * 0.32;

      _roadScroll = (_roadScroll + dt * 0.85 * speed) % 1.0;
      _distanceMeters += dt * 26.0 * speed;
      _score = _distanceMeters.round() + (_dodgedCount * 15);

      if (_invulnTimer > 0) _invulnTimer = math.max(0.0, _invulnTimer - dt);
      if (_shakeTimer > 0) _shakeTimer = math.max(0.0, _shakeTimer - dt);
      if (_nitroActiveTimer > 0) {
        _nitroActiveTimer = math.max(0.0, _nitroActiveTimer - dt);
      } else {
        _nitroCharge = math.min(1.0, _nitroCharge + dt * 0.045);
      }

      _spawnTimer -= dt * speed;
      if (_spawnTimer <= 0) {
        _spawnWave();
        _spawnTimer = math.max(0.55, 1.15 - (_distanceMeters / 1600.0)) +
            _rng.nextDouble() * 0.3;
      }

      const playerY = 0.80;
      const playerHalfH = 0.052;

      for (int i = _entities.length - 1; i >= 0; i--) {
        final ent = _entities[i];
        ent.y += dt * 0.56 * speed * ent.speedFactor;

        if (!ent.isCollectible && !ent.countedDodged && ent.y > playerY + 0.09) {
          ent.countedDodged = true;
          _dodgedCount++;
        }

        final sameLane = (_currentLanePos - ent.lane).abs() < 0.42;
        final entHalfH = ent.heightNorm * 0.5;
        final overlapY = (ent.y - playerY).abs() < (playerHalfH + entHalfH * 0.78);

        if (sameLane && overlapY) {
          if (ent.isCollectible) {
            if (ent.type == RoadEntityType.turboOrb) {
              _nitroCharge = math.min(1.0, _nitroCharge + 0.38);
              _dodgedCount += 3;
            } else {
              _hasShield = true;
            }
            _entities.removeAt(i);
            continue;
          } else if (_nitroActiveTimer <= 0 && _invulnTimer <= 0) {
            _entities.removeAt(i);
            if (_hasShield) {
              _hasShield = false;
              _invulnTimer = 1.0;
            } else {
              _lives--;
              _invulnTimer = 1.35;
              _shakeTimer = 0.32;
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
    final obstacleCount = (_distanceMeters > 180 && _rng.nextDouble() < 0.45) ? 2 : 1;

    for (int i = 0; i < obstacleCount; i++) {
      final typeRoll = _rng.nextDouble();
      late RoadEntityType type;
      double speedFactor = 1.0;

      if (typeRoll < 0.34) {
        type = RoadEntityType.car;
        speedFactor = 0.72;
      } else if (typeRoll < 0.52) {
        type = RoadEntityType.truck;
        speedFactor = 0.62;
      } else if (typeRoll < 0.72) {
        type = RoadEntityType.pothole;
        speedFactor = 1.0;
      } else if (typeRoll < 0.88) {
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
    if (_rng.nextDouble() < 0.36) {
      _entities.add(
        RoadEntity(
          id: _nextEntityId++,
          lane: freeLane,
          type: _rng.nextDouble() < 0.25 && !_hasShield
              ? RoadEntityType.shieldOrb
              : RoadEntityType.turboOrb,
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
    final shakeX = _shakeTimer > 0 ? math.sin(_shakeTimer * 55) * 7.0 : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: MotoColors.cardSurface.withOpacity(0.92),
              border: Border.all(
                color: MotoColors.electricBlue.withOpacity(0.45),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PTS $_score',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '${_distanceMeters.round()} m · $_displayKmh km/h',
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
                            painter: _HighwayGamePainter(
                              roadScroll: _roadScroll,
                              currentLanePos: _currentLanePos,
                              bikeTilt: _bikeTilt,
                              entities: _entities,
                              hasShield: _hasShield,
                              nitroActive: _nitroActiveTimer > 0,
                              blinkOff: _invulnTimer > 0 &&
                                  ((_invulnTimer * 16).floor().isOdd),
                            ),
                          ),
                          if (!_isPlaying && !_isGameOver)
                            _GameOverlayCard(
                              title: 'MOTO RUSH 3 CARRILES',
                              subtitle:
                                  'Esquiva carros, camiones, huecos y daños en la carretera con la Agusta Bravo 1000 RR.\n\nDesliza o toca los carriles para cambiar de vía.',
                              buttonLabel: 'ARRANCAR EN PISTA',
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
                              title: 'FIN DEL RECORRIDO',
                              subtitle:
                                  'Puntaje: $_score pts\nDistancia: ${_distanceMeters.round()} m · Obstáculos esquivados: $_dodgedCount',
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
                  label: const Text('IZQ', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _nitroCharge >= 0.5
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
                        ? 'NITRO ON!'
                        : 'NITRO ${(_nitroCharge * 100).round()}%',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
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
                  label: const Text('DER', style: TextStyle(fontWeight: FontWeight.w900)),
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
      color: MotoColors.voidBlack.withOpacity(0.78),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          color: MotoColors.cardSurface,
          border: Border.all(color: MotoColors.electricBlue, width: 1.4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sports_motorsports, color: MotoColors.electricBlue, size: 42),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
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

class _HighwayGamePainter extends CustomPainter {
  final double roadScroll;
  final double currentLanePos;
  final double bikeTilt;
  final List<RoadEntity> entities;
  final bool hasShield;
  final bool nitroActive;
  final bool blinkOff;

  _HighwayGamePainter({
    required this.roadScroll,
    required this.currentLanePos,
    required this.bikeTilt,
    required this.entities,
    required this.hasShield,
    required this.nitroActive,
    required this.blinkOff,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0A091A),
    );

    final roadLeft = size.width * 0.08;
    final roadWidth = size.width * 0.84;
    final roadRight = roadLeft + roadWidth;
    final laneWidth = roadWidth / 3;

    canvas.drawRect(
      Rect.fromLTWH(roadLeft, 0, roadWidth, size.height),
      Paint()..color = const Color(0xFF12132B),
    );

    final borderPaint = Paint()
      ..color = MotoColors.electricBlue
      ..strokeWidth = 3.5;
    canvas.drawLine(Offset(roadLeft, 0), Offset(roadLeft, size.height), borderPaint);
    canvas.drawLine(Offset(roadRight, 0), Offset(roadRight, size.height), borderPaint);

    final dashPaint = Paint()
      ..color = Colors.white.withOpacity(0.45)
      ..strokeWidth = 2.5;
    const dashLen = 28.0;
    const gap = 24.0;
    const period = dashLen + gap;
    final offset = roadScroll * period;

    for (int divider = 1; divider <= 2; divider++) {
      final x = roadLeft + laneWidth * divider;
      for (double y = -period + offset; y < size.height; y += period) {
        canvas.drawLine(Offset(x, y), Offset(x, y + dashLen), dashPaint);
      }
    }

    for (final ent in entities) {
      final cx = roadLeft + (ent.lane + 0.5) * laneWidth;
      final cy = ent.y * size.height;
      _drawEntity(canvas, ent, cx, cy, laneWidth, size.height);
    }

    if (!blinkOff) {
      final px = roadLeft + (currentLanePos + 0.5) * laneWidth;
      final py = size.height * 0.80;
      _drawPlayerBike(canvas, px, py);
    }
  }

  void _drawEntity(
    Canvas canvas,
    RoadEntity ent,
    double cx,
    double cy,
    double laneWidth,
    double height,
  ) {
    final w = laneWidth * 0.58;
    final h = ent.heightNorm * height;

    switch (ent.type) {
      case RoadEntityType.car:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
          const Radius.circular(10),
        );
        canvas.drawRRect(rect, Paint()..color = const Color(0xFF28356E));
        canvas.drawRRect(
          rect,
          Paint()
            ..color = Colors.white38
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: w * 0.72, height: h * 0.45),
            const Radius.circular(6),
          ),
          Paint()..color = const Color(0xFF080616),
        );
        canvas.drawRect(
          Rect.fromLTWH(cx - w * 0.38, cy + h * 0.4, w * 0.22, 4),
          Paint()..color = Colors.redAccent,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx + w * 0.16, cy + h * 0.4, w * 0.22, 4),
          Paint()..color = Colors.redAccent,
        );
        break;

      case RoadEntityType.truck:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 1.08, height: h),
          const Radius.circular(8),
        );
        canvas.drawRRect(rect, Paint()..color = const Color(0xFF334155));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, cy + h * 0.28),
              width: w * 0.9,
              height: h * 0.26,
            ),
            const Radius.circular(5),
          ),
          Paint()..color = const Color(0xFF1E293B),
        );
        canvas.drawRect(
          Rect.fromLTWH(cx - w * 0.42, cy + h * 0.43, w * 0.24, 4),
          Paint()..color = Colors.red,
        );
        canvas.drawRect(
          Rect.fromLTWH(cx + w * 0.18, cy + h * 0.43, w * 0.24, 4),
          Paint()..color = Colors.red,
        );
        break;

      case RoadEntityType.pothole:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.95, height: h * 0.92),
          Paint()..color = const Color(0xFF04030A),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.95, height: h * 0.92),
          Paint()
            ..color = Colors.amberAccent.withOpacity(0.75)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        break;

      case RoadEntityType.coneBarrier:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx, cy), width: w * 0.96, height: h * 0.55),
            const Radius.circular(5),
          ),
          Paint()..color = Colors.deepOrangeAccent,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.65, height: 5),
          Paint()..color = Colors.white,
        );
        break;

      case RoadEntityType.oilSlick:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy), width: w * 0.9, height: h * 0.85),
          Paint()..color = const Color(0xCC000000),
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx - 6, cy - 3), width: w * 0.35, height: h * 0.3),
          Paint()..color = MotoColors.electricBlue.withOpacity(0.45),
        );
        break;

      case RoadEntityType.turboOrb:
        canvas.drawCircle(
          Offset(cx, cy),
          14,
          Paint()..color = MotoColors.electricBlue.withOpacity(0.35),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          8,
          Paint()..color = MotoColors.electricBlue,
        );
        break;

      case RoadEntityType.shieldOrb:
        canvas.drawCircle(
          Offset(cx, cy),
          14,
          Paint()..color = Colors.cyanAccent.withOpacity(0.3),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          8,
          Paint()..color = Colors.cyanAccent,
        );
        break;
    }
  }

  void _drawPlayerBike(Canvas canvas, double px, double py) {
    canvas.save();
    canvas.translate(px, py);
    canvas.rotate(bikeTilt);

    final beam = Path()
      ..moveTo(-5, -24)
      ..lineTo(-24, -85)
      ..lineTo(24, -85)
      ..lineTo(5, -24)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            MotoColors.electricBlue.withOpacity(0.45),
            Colors.transparent,
          ],
        ).createShader(const Rect.fromLTWH(-24, -85, 48, 65)),
    );

    if (nitroActive) {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 32), width: 14, height: 26),
        Paint()..color = Colors.cyanAccent.withOpacity(0.85),
      );
    }

    if (hasShield) {
      canvas.drawCircle(
        Offset.zero,
        34,
        Paint()
          ..color = Colors.cyanAccent.withOpacity(0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, -28, 10, 14),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.black,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, 14, 12, 16),
        const Radius.circular(3),
      ),
      Paint()..color = Colors.black,
    );

    final body = Path()
      ..moveTo(0, -24)
      ..lineTo(12, -8)
      ..lineTo(10, 16)
      ..lineTo(0, 22)
      ..lineTo(-10, 16)
      ..lineTo(-12, -8)
      ..close();
    canvas.drawPath(body, Paint()..color = MotoColors.darkBlue);
    canvas.drawPath(
      body,
      Paint()
        ..color = MotoColors.electricBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    canvas.drawCircle(const Offset(0, 2), 7.5, Paint()..color = Colors.white);
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(0, 2), radius: 7.5),
      -2.3,
      1.5,
      false,
      Paint()
        ..color = MotoColors.electricBlue
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HighwayGamePainter oldDelegate) => true;
}
