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
import '../core/graphics_support.dart';
import '../core/scene_material.dart';
import '../game/rider_model.dart';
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
  final bool inspection;

  const FlameModelPreview({
    super.key,
    required this.assetPath,
    this.height = 190,
    this.backgroundColor = const Color(0xFFD8DEE7),
    this.inspection = false,
  });

  @override
  State<FlameModelPreview> createState() => _FlameModelPreviewState();
}

class _FlameModelPreviewState extends State<FlameModelPreview> {
  FlameModelPreviewGame? _game;

  @override
  void initState() {
    super.initState();
    _game = _createGame();
  }

  FlameModelPreviewGame? _createGame() => tryCreate3D(
    () => FlameModelPreviewGame(
      assetPath: widget.assetPath,
      backgroundColor: widget.backgroundColor,
      autoRotate: !widget.inspection,
    ),
  );

  @override
  void didUpdateWidget(covariant FlameModelPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.assetPath != widget.assetPath ||
        oldWidget.backgroundColor != widget.backgroundColor ||
        oldWidget.inspection != widget.inspection) {
      _game = _createGame();
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    if (game == null) {
      return SizedBox(
        height: widget.height,
        child: const Center(child: Text('Vista 3D no disponible')),
      );
    }
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            GameWidget<FlameModelPreviewGame>(key: ObjectKey(game), game: game),
            ValueListenableBuilder<String?>(
              valueListenable: game.loadError,
              builder: (context, error, child) => error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          error,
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
                valueListenable: game.modelLoaded,
                builder: (context, loaded, _) => loaded
                    ? const SizedBox.shrink()
                    : const Center(
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
              ),
            ),
            if (widget.inspection)
              Positioned(
                bottom: 6,
                right: 6,
                child: ValueListenableBuilder<bool>(
                  valueListenable: game.modelLoaded,
                  builder: (context, loaded, _) => loaded
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton.filledTonal(
                              tooltip: 'Alejar modelo',
                              onPressed: () => game.zoom(1.2),
                              icon: const Icon(Icons.zoom_out),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'Acercar modelo',
                              onPressed: () => game.zoom(1 / 1.2),
                              icon: const Icon(Icons.zoom_in),
                            ),
                            IconButton.filledTonal(
                              tooltip: 'Centrar modelo',
                              onPressed: game.resetView,
                              icon: const Icon(Icons.center_focus_strong),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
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
    required this.autoRotate,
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
  final bool autoRotate;
  final ValueNotifier<bool> modelLoaded = ValueNotifier(false);
  final ValueNotifier<String?> loadError = ValueNotifier(null);
  static final Map<String, Future<Model>> _modelCache = {};
  final _keyLight = LightComponent.point(
    position: Vector3(3, 3, 4),
    intensity: 55,
  );
  final _fillLight = LightComponent.point(intensity: 35);

  double _yaw = 0.45;
  double _pitch = 0.25;
  double _zoom = 1;
  double _aspect = 1;
  bool _dragging = false;
  bool _removed = false;

  @override
  Future<void> onLoad() async {
    try {
      await super.onLoad();
      final model = await _loadModel(
        _flameAssetKey(assetPath),
      ).timeout(const Duration(seconds: 60));
      if (_removed) return;
      final bounds = calculateModelBounds(model);
      final diameter = (bounds.max - bounds.min).length;
      if (!diameter.isFinite || diameter <= 0)
        throw const FormatException('Modelo sin geometría visible');
      final scale = 2.4 / diameter;
      final preview = _PreviewModel(
        model: model,
        scale: Vector3.all(scale),
        position: (bounds.min + bounds.max) * (-0.5 * scale),
      );
      _positionCamera();
      world.addAll([
        LightComponent.ambient(intensity: autoRotate ? 1.5 : 10),
        if (!autoRotate) ...[_keyLight, _fillLight],
        preview,
      ]);
      modelLoaded.value = true;
    } on TimeoutException {
      if (!_removed)
        loadError.value = 'El modelo 3D tardó demasiado en cargar.';
    } catch (error) {
      if (_removed) return;
      debugPrint('No se pudo cargar $assetPath: $error');
      loadError.value = 'No se pudo abrir el modelo 3D.';
    }
  }

  static Future<Model> _loadModel(String key) async {
    if (key == riderModelAsset) return loadRiderModel();
    final request = _modelCache.remove(key) ?? _parseModel(key);
    _modelCache[key] = request;
    if (_modelCache.length > 3) _modelCache.remove(_modelCache.keys.first);
    try {
      return await request;
    } catch (_) {
      if (identical(_modelCache[key], request)) _modelCache.remove(key);
      rethrow;
    }
  }

  static Future<Model> _parseModel(String key) async {
    final model = await ModelParser.parse(key);
    configureModelMaterials(model);
    return model;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    _aspect = size.x / size.y;
    _positionCamera();
  }

  void _positionCamera() {
    final halfVertical = camera.fovY * math.pi / 360;
    final halfHorizontal = math.atan(math.tan(halfVertical) * _aspect);
    final distance =
        1.28 * _zoom / math.sin(math.min(halfVertical, halfHorizontal));
    final horizontal = math.cos(_pitch) * distance;
    camera.position.setValues(
      math.sin(_yaw) * horizontal,
      math.sin(_pitch) * distance,
      math.cos(_yaw) * horizontal,
    );
    _fillLight.position.setValues(math.sin(_yaw) * 3, 2, math.cos(_yaw) * 3);
  }

  void zoom(double factor) {
    _zoom = (_zoom * factor).clamp(0.58, 1.8);
    _positionCamera();
  }

  void resetView() {
    _yaw = 0.45;
    _pitch = 0.25;
    _zoom = 1;
    _positionCamera();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (autoRotate && !_dragging) {
      _yaw = (_yaw + dt * 0.35) % (math.pi * 2);
      _positionCamera();
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    _dragging = true;
    super.onDragStart(event);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    _yaw = (_yaw - event.deviceDelta.x * 0.008) % (math.pi * 2);
    _pitch = (_pitch + event.deviceDelta.y * 0.008).clamp(-1.25, 1.25);
    _positionCamera();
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
    _removed = true;
    modelLoaded.dispose();
    loadError.dispose();
    super.onRemove();
  }
}

class _PreviewModel extends ModelComponent {
  _PreviewModel({
    required super.model,
    required super.scale,
    required super.position,
  });

  @override
  bool shouldCull(CameraComponent3D camera) => true;
}
