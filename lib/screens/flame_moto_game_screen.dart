import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import '../game/flame_moto_game.dart';
import '../state/moto_store.dart';
import '../theme/moto_theme.dart';

class FlameMotoGameScreen extends StatefulWidget {
  const FlameMotoGameScreen({super.key});

  @override
  State<FlameMotoGameScreen> createState() => _FlameMotoGameScreenState();
}

class _FlameMotoGameScreenState extends State<FlameMotoGameScreen> {
  late final FlameMotoGame _game;
  double? _swipeStartX;

  @override
  void initState() {
    super.initState();
    _game = FlameMotoGame();
    _game.hud.addListener(_handleHudChange);
  }

  void _handleHudChange() {
    final current = _game.hud.value;
    if (!current.gameOver) return;
    MotoStoreProvider.of(context).submitGameScore(current.score);
  }

  @override
  void dispose() {
    _game.hud.removeListener(_handleHudChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Listener(
          onPointerDown: (event) => _swipeStartX = event.position.dx,
          onPointerUp: (event) {
            final startX = _swipeStartX;
            _swipeStartX = null;
            if (startX == null) return;
            final deltaX = event.position.dx - startX;
            if (deltaX.abs() > 48) _game.moveLane(deltaX < 0 ? -1 : 1);
          },
          onPointerCancel: (_) => _swipeStartX = null,
          child: GameWidget<FlameMotoGame>(game: _game),
        ),
        ValueListenableBuilder<String?>(
          valueListenable: _game.initializationError,
          builder: (context, error, _) => error == null
              ? const SizedBox.shrink()
              : Positioned(
                  top: 68,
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
          valueListenable: _game.hud,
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
                    _HudPanel(
                      label: 'VIDAS',
                      value: '♥ ${hud.lives}',
                      valueColor: Colors.redAccent,
                    ),
                    const Spacer(),
                    IconButton.filledTonal(
                      tooltip: hud.paused ? 'Continuar' : 'Pausar',
                      onPressed: _game.togglePause,
                      icon: Icon(hud.paused ? Icons.play_arrow : Icons.pause),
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
                        onTap: () => _game.moveLane(-1),
                      ),
                      _DriveButton(
                        icon: Icons.speed,
                        label: 'ACELERAR',
                        hold: true,
                        onHoldChanged: _game.setThrottle,
                      ),
                      _DriveButton(
                        icon: Icons.stop_circle_outlined,
                        label: 'FRENAR',
                        hold: true,
                        onHoldChanged: _game.setBrake,
                      ),
                      _DriveButton(
                        icon: Icons.bolt,
                        label: hud.nitroActive
                            ? 'NITRO'
                            : 'NITRO ${(hud.nitroCharge * 100).round()}%',
                        active: hud.nitroActive || hud.nitroCharge >= 1,
                        progress: hud.nitroCharge,
                        onTap: _game.activateNitro,
                      ),
                      _DriveButton(
                        icon: Icons.chevron_right,
                        label: 'DERECHA',
                        onTap: () => _game.moveLane(1),
                      ),
                    ],
                  ),
                ),
              ),
              if (hud.paused || hud.gameOver)
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xB8000615),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            hud.gameOver ? 'FIN DE CARRERA' : 'PAUSA',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Puntuación ${hud.score} · ${hud.distanceKm.toStringAsFixed(2)} km',
                            style: const TextStyle(color: Colors.white70),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: hud.gameOver
                                ? _game.restart
                                : _game.togglePause,
                            icon: Icon(
                              hud.gameOver ? Icons.replay : Icons.play_arrow,
                            ),
                            label: Text(hud.gameOver ? 'REINTENTAR' : 'SEGUIR'),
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

class _HudPanel extends StatelessWidget {
  final String label;
  final String value;
  final String? suffix;
  final Color? valueColor;

  const _HudPanel({
    required this.label,
    required this.value,
    this.suffix,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xDD080B18),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: MotoColors.electricBlue.withValues(alpha: 0.4)),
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
              style: TextStyle(
                fontSize: 15,
                color: valueColor ?? Colors.white,
                fontWeight: FontWeight.w900,
              ),
              children: [
                if (suffix != null)
                  TextSpan(
                    text: ' $suffix',
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.white70,
                    ),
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: hold ? null : onTap,
      onTapDown: hold ? (_) => onHoldChanged?.call(true) : null,
      onTapUp: hold ? (_) => onHoldChanged?.call(false) : null,
      onTapCancel: hold ? () => onHoldChanged?.call(false) : null,
      child: Container(
        width: 56,
        height: 68,
        decoration: BoxDecoration(
          color: active ? const Color(0xE0456815) : const Color(0xDD101629),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: MotoColors.electricBlue.withValues(alpha: 0.75)),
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
