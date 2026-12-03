import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flame/events.dart';
import 'package:flame_3d/camera.dart';
import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';
import 'package:flame_3d/model.dart';
import 'package:flame_3d/parser.dart';
import 'package:flutter/material.dart';
import '../utils/model_geometry.dart';

String _flameAssetKey(String path) {
  var key = path.replaceAll('\\', '/');
  while (key.startsWith('assets/')) {
    key = key.substring('assets/'.length);
  }
  return key;
}

class FlameModelPreview extends StatefulWidget {
  final String assetPath;
  final double height;
  final Color backgroundColor;

  const FlameModelPreview({
    super.key,
    required this.assetPath,
    this.height = 190,
    this.backgroundColor = const Color(0xFFD8DEE7),
  });

  @override
  State<FlameModelPreview> createState() => _FlameModelPreviewState();
}

class _FlameModelPreviewState extends State<FlameModelPreview> {
  late FlameModelPreviewGame _game;

  @override
  void initState() {
    super.initState();
    _game = _createGame();
  }

  FlameModelPreviewGame _createGame() => FlameModelPreviewGame(
        assetPath: widget.assetPath,
        backgroundColor: widget.backgroundColor,
      );

  @override
  void didUpdateWidget(covariant FlameModelPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath ||
        oldWidget.backgroundColor != widget.backgroundColor) {
      _game = _createGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget<FlameModelPreviewGame>(game: _game),
            ValueListenableBuilder<String?>(
              valueListenable: _game.loadError,
              builder: (context, error, child) => error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'No se pudo cargar el modelo 3D\n$error',
                          textAlign: TextAlign.center,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 11,
                          ),
                        ),
                      ),
                    )
                  : child ?? const SizedBox.shrink(),
              child: ValueListenableBuilder<bool>(
                valueListenable: _game.modelLoaded,
                builder: (context, loaded, _) => loaded
                    ? const SizedBox.shrink()
                    : const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FlameModelPreviewGame extends FlameGame3D<World3D, CameraComponent3D>
    with DragCallbacks {
  FlameModelPreviewGame({
    required this.assetPath,
    required Color backgroundColor,
  }) : super(
         world: World3D(clearColor: backgroundColor),
         camera: CameraComponent3D(
           position: Vector3(0, 0.9, 3.8),
           target: Vector3.zero(),
           fovY: 42,
           projection: CameraProjection.perspective,
         ),
       );

  final String assetPath;
  final ValueNotifier<bool> modelLoaded = ValueNotifier(false);
  final ValueNotifier<String?> loadError = ValueNotifier(null);
  ModelComponent? _model;
  double _rotation = 0.35;
  bool _dragging = false;

  @override
  Future<void> onLoad() async {
    try {
      await super.onLoad();
      final model = await ModelParser.parse(_flameAssetKey(assetPath))
          .timeout(const Duration(seconds: 60));
      final bounds = calculateModelBounds(model);
      final size = Vector3(
        bounds.max.x - bounds.min.x,
        bounds.max.y - bounds.min.y,
        bounds.max.z - bounds.min.z,
      );
      final longestSide = math.max(size.x, math.max(size.y, size.z));
      final scale = 2.4 / math.max(longestSide, 0.001);
      _model = ModelComponent(
        model: model,
        scale: Vector3.all(scale),
        position: Vector3(
          -(bounds.min.x + bounds.max.x) * 0.5 * scale,
          -(bounds.min.y + bounds.max.y) * 0.5 * scale,
          -(bounds.min.z + bounds.max.z) * 0.5 * scale,
        ),
      );
      world.addAll([LightComponent.ambient(intensity: 1.5), _model!]);
      modelLoaded.value = true;
    } on TimeoutException {
      loadError.value = 'La carga superó 60 segundos. Comprueba el tamaño del archivo y la compatibilidad gráfica del dispositivo.';
    } catch (error) {
      loadError.value = error.toString();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_dragging) {
      final model = _model;
      if (model != null) {
        _rotation = (_rotation + dt * 0.35) % (math.pi * 2);
        model.rotation.setAxisAngle(Vector3(0, 1, 0), _rotation);
      }
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    _dragging = true;
    super.onDragStart(event);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    _rotation = (_rotation + event.deviceDelta.x * 0.008) % (math.pi * 2);
    _model?.rotation.setAxisAngle(Vector3(0, 1, 0), _rotation);
    super.onDragUpdate(event);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    _dragging = false;
    super.onDragEnd(event);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    _dragging = false;
    super.onDragCancel(event);
  }

  @override
  void onRemove() {
    modelLoaded.dispose();
    loadError.dispose();
    super.onRemove();
  }
}
