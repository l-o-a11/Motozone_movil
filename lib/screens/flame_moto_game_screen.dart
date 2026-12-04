import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../core/graphics_support.dart';
import '../game/flame_moto_game.dart';
import '../game/time_ranking.dart';
import '../game/time_trial.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';

class FlameMotoGameScreen extends StatefulWidget {
  const FlameMotoGameScreen({super.key, this.active = true});

  final bool active;

  @override
  State<FlameMotoGameScreen> createState() => _FlameMotoGameScreenState();
}

class _FlameMotoGameScreenState extends State<FlameMotoGameScreen> {
  late final FlameMotoGame? _game = tryCreate3D(FlameMotoGame.new);
  late final AppLifecycleListener _lifecycle;
  int? _swipePointer;
  double? _swipeStartX;
  final _ranking = TimeRanking();
  Future<List<int>?>? _lastSave;
  bool _resultRecorded = false;

  @override
  void initState() {
    super.initState();
    _game?.hud.addListener(_handleHudChange);
    _lifecycle = AppLifecycleListener(onInactive: _pauseRace);
  }

  @override
  void didUpdateWidget(covariant FlameMotoGameScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (widget.active) {
      _game?.resumeEngine();
    } else {
      _pauseRace();
      _game?.pauseEngine();
    }
  }

  void _pauseRace() {
    _swipePointer = null;
    _swipeStartX = null;
    _game?.pauseRace();
  }

  void _handleHudChange() {
    final current = _game!.hud.value;
    if (!current.gameOver && !current.finished) {
      _resultRecorded = false;
      return;
    }
    if (_resultRecorded) return;
    _resultRecorded = true;
    MotoStoreProvider.of(context).submitGameScore(current.score);
    if (current.finished) _lastSave = _saveTime(current.timeMs);
  }

  Future<List<int>?> _saveTime(int time) async {
    try {
      return await _ranking.record(time);
    } catch (error) {
      debugPrint('No se pudo guardar el tiempo: $error');
      return null;
    }
  }

  Future<void> _showRanking() async {
    _pauseRace();
    final times = _lastSave ?? _ranking.load();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ranking local · 1 km'),
        scrollable: true,
        content: FutureBuilder<List<int>?>(
          future: times,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final ranking = snapshot.data;
            if (snapshot.hasError || ranking == null) {
              return const Text('No se pudo leer o guardar el ranking.');
            }
            if (ranking.isEmpty) {
              return const Text(
                'Completa 1 km para registrar tu primer tiempo.',
              );
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (index, time) in ranking.indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${index + 1}'),
                        Text(formatRaceTime(time)),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
    if (mounted) _lastSave = null;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _game?.hud.removeListener(_handleHudChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) {
      return const _GameStatus('El juego 3D requiere Flutter GPU e Impeller.');
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerDown: (event) {
            if (_swipePointer != null) return;
            _swipePointer = event.pointer;
            _swipeStartX = event.position.dx;
          },
          onPointerUp: (event) {
            if (_swipePointer != event.pointer) return;
            final startX = _swipeStartX;
            _swipePointer = null;
            _swipeStartX = null;
            if (startX == null) return;
            final deltaX = event.position.dx - startX;
            if (deltaX.abs() > 48) game.moveLane(deltaX < 0 ? -1 : 1);
          },
          onPointerCancel: (event) {
            if (_swipePointer != event.pointer) return;
            _swipePointer = null;
            _swipeStartX = null;
          },
          child: GameWidget<FlameMotoGame>(
            game: game,
            loadingBuilder: (_) => const _GameStatus('Cargando la carretera…'),
            errorBuilder: (_, error) =>
                const _GameStatus('No se pudo cargar la escena 3D.'),
          ),
        ),
        ValueListenableBuilder<String?>(
          valueListenable: game.initializationError,
          builder: (context, error, _) => error == null
              ? const SizedBox.shrink()
              : Positioned(
                  top: 111,
                  left: 14,
                  right: 14,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xDD080B18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        error,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        ValueListenableBuilder<MotoHudState>(
          valueListenable: game.hud,
          builder: (context, hud, _) => Stack(
            children: [
              Positioned(
                top: 12,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    _HudPanel(
                      label: 'VELOCIDAD',
                      value: '${hud.speedKmh}',
                      suffix: 'km/h',
                    ),
                    const SizedBox(width: 8),
                    _HudPanel(label: 'PUNTOS', value: '${hud.score}'),
                    const SizedBox(width: 8),
                    Flexible(
                      child: _HudPanel(
                        label: 'DISTANCIA',
                        value: hud.distanceKm.toStringAsFixed(2),
                        suffix: 'km',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Vidas',
                      child: Text(
                        '♥ ${hud.lives}',
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      tooltip: hud.paused ? 'Continuar' : 'Pausar',
                      onPressed: game.togglePause,
                      icon: Icon(hud.paused ? Icons.play_arrow : Icons.pause),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 64,
                left: 14,
                right: 14,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _HudPanel(
                      label: 'META 1 KM',
                      value: formatRaceTime(hud.timeMs),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Ranking de tiempos',
                      onPressed: _showRanking,
                      icon: const Icon(Icons.emoji_events_outlined),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 12,
                child: SafeArea(
                  top: false,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _DriveButton(
                        icon: Icons.chevron_left,
                        label: 'IZQUIERDA',
                        onTap: () => game.moveLane(-1),
                      ),
                      _DriveButton(
                        icon: Icons.speed,
                        label: 'ACELERAR',
                        hold: true,
                        onHoldChanged: game.setThrottle,
                      ),
                      _DriveButton(
                        icon: Icons.stop_circle_outlined,
                        label: 'FRENAR',
                        hold: true,
                        onHoldChanged: game.setBrake,
                      ),
                      _DriveButton(
                        icon: Icons.bolt,
                        label: hud.nitroActive
                            ? 'NITRO'
                            : 'NITRO ${(hud.nitroCharge * 100).round()}%',
                        active: hud.nitroActive || hud.nitroCharge >= 1,
                        progress: hud.nitroCharge,
                        onTap: game.activateNitro,
                      ),
                      _DriveButton(
                        icon: Icons.chevron_right,
                        label: 'DERECHA',
                        onTap: () => game.moveLane(1),
                      ),
                    ],
                  ),
                ),
              ),
              if (hud.paused || hud.gameOver || hud.finished)
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xB8000615),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            hud.finished
                                ? 'META COMPLETADA'
                                : (hud.gameOver ? 'FIN DE CARRERA' : 'PAUSA'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            hud.finished
                                ? formatRaceTime(hud.timeMs)
                                : 'Puntuación ${hud.score} · ${hud.distanceKm.toStringAsFixed(2)} km',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: hud.gameOver || hud.finished
                                ? game.restart
                                : game.togglePause,
                            icon: Icon(
                              hud.gameOver || hud.finished
                                  ? Icons.replay
                                  : Icons.play_arrow,
                            ),
                            label: Text(
                              hud.finished
                                  ? 'NUEVA CARRERA'
                                  : (hud.gameOver ? 'REINTENTAR' : 'SEGUIR'),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _showRanking,
                            icon: const Icon(Icons.emoji_events_outlined),
                            label: const Text('Ranking de tiempos'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GameStatus extends StatelessWidget {
  const _GameStatus(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

class _HudPanel extends StatelessWidget {
  final String label;
  final String value;
  final String? suffix;

  const _HudPanel({required this.label, required this.value, this.suffix});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xDD080B18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: MotoColors.electricBlue.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 8,
              letterSpacing: 0.8,
              color: Colors.white60,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 1),
          Text.rich(
            TextSpan(
              text: value,
              style: const TextStyle(
                fontSize: 15,
                color: Colors.white,
                fontWeight: FontWeight.w900,
              ),
              children: [
                if (suffix != null)
                  TextSpan(
                    text: ' $suffix',
                    style: const TextStyle(fontSize: 8, color: Colors.white70),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DriveButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool hold;
  final ValueChanged<bool>? onHoldChanged;
  final bool active;
  final double? progress;

  const _DriveButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.hold = false,
    this.onHoldChanged,
    this.active = false,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        if (hold) {
          onHoldChanged?.call(true);
        } else {
          onTap?.call();
        }
      },
      onPointerUp: (_) {
        if (hold) onHoldChanged?.call(false);
      },
      onPointerCancel: (_) {
        if (hold) onHoldChanged?.call(false);
      },
      child: Container(
        width: 56,
        height: 68,
        decoration: BoxDecoration(
          color: active ? const Color(0xE0456815) : const Color(0xDD101629),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: MotoColors.electricBlue.withValues(alpha: 0.75),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 26),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 7,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (progress != null) ...[
              const SizedBox(height: 3),
              SizedBox(
                width: 40,
                child: LinearProgressIndicator(
                  value: progress!.clamp(0.0, 1.0).toDouble(),
                  minHeight: 3,
                  backgroundColor: Colors.white24,
                  color: active ? const Color(0xFF9BE15D) : Colors.amber,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
