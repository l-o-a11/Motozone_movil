import 'package:flame_3d/camera.dart';
import 'package:flame_3d/components.dart';
import 'package:flame_3d/game.dart';
import 'package:flame_3d/resources.dart';
import 'package:flutter/painting.dart';

import '../core/scene_material.dart';

class HighwayScene {
  HighwayScene(this.world);

  final World3D world;
  final _moving = <(MeshComponent, double, double, double, double)>[];
  double _distance = 0;
  static const laneWidth = 2.8;
  static const laneCount = 3;
  static const _roadWidth = laneWidth * laneCount + 1.2;
  static const _markerCount = 18;
  static const _markerSpacing = 6.0;
  static const _rockSpacing = 27.0;
  static const _rockRows = 6;

  static double laneCenter(int lane) =>
      (lane - (laneCount - 1) / 2) * laneWidth;

  void mount() {
    world.addAll([
      LightComponent.ambient(intensity: 6),
      _plane(
        Vector3(0, -0.035, -52),
        Vector2(320, 260),
        const Color(0xFFD89254),
      ),
      _plane(
        Vector3(0, 0, -52),
        Vector2(_roadWidth, 130),
        const Color(0xFF535961),
      ),
      for (final side in const [-1, 1]) ...[
        _plane(
          Vector3(side * (_roadWidth / 2 - 0.32), 0.01, -52),
          Vector2(0.09, 130),
          const Color(0xFFFFE9C5),
        ),
        solid(
          Vector3(side * (_roadWidth / 2 + 0.25), 0.24, -52),
          Vector3(0.15, 0.48, 130),
          const Color(0xFFB58167),
        ),
      ],
    ]);

    final stripes = _laneMarks();
    for (var row = 0; row < _markerCount; row++) {
      final marker = MeshComponent(
        position: Vector3(0, 0.022, 4 - row * _markerSpacing),
        mesh: stripes,
      );
      _recycle(marker, travel: 1, span: _markerCount * _markerSpacing);
    }
    _mountDesert();
  }

  void _mountDesert() {
    final sandstone = _mesa(const Color(0xFFB76342), const Color(0xFFD88A60));
    final distantRock = _mesa(const Color(0xFF925D65), const Color(0xFFB38284));
    final post = CuboidMesh(
      size: Vector3(0.15, 0.95, 0.17),
      material: _material(const Color(0xFFFFD598)),
    );
    for (final side in const [-1, 1]) {
      _recycle(
        MeshComponent(
          mesh: distantRock,
          position: Vector3(side * 25, 0, -125),
          scale: Vector3(20, 16, 15),
        ),
        travel: 0.46,
        span: 260,
        behind: 28,
      );
      _recycle(
        MeshComponent(
          mesh: distantRock,
          position: Vector3(side * 41, 0, -208 + side * 15),
          scale: Vector3(29, 22, 19),
        ),
        travel: 0.46,
        span: 260,
        behind: 28,
      );

      for (var row = 0; row < 9; row++) {
        _recycle(
          MeshComponent(
            mesh: post,
            position: Vector3(side * 5.4, 0.475, 4 - row * 12.0),
          ),
          travel: 1,
          span: 108,
        );
      }

      for (var row = 0; row < _rockRows; row++) {
        final rock = MeshComponent(
          mesh: sandstone,
          position: Vector3(
            side * (9 + (row % 3) * 3.0),
            0,
            -14 - row * _rockSpacing + side * 4,
          ),
          scale: Vector3(
            2 + row % 3 * 2.0,
            2.5 + row % 3 * 1.5,
            3 + row % 2 * 2.0,
          ),
        );
        _recycle(
          rock,
          travel: 1,
          span: _rockRows * _rockSpacing + 8,
          behind: 12,
        );
      }
    }
  }

  // Ring dimensions shape the eroded skirt, vertical face and flat crown.
  Mesh _mesa(Color skirt, Color wall) {
    const outline = [
      (1.0, 0.3),
      (0.35, 1.0),
      (-0.7, 0.86),
      (-1.0, -0.28),
      (-0.32, -1.0),
      (0.66, -0.87),
    ];
    final mesh = Mesh();
    for (final (bottom, top, bottomWidth, topWidth, color) in [
      (0.0, 0.36, 1.0, 0.64, skirt),
      (0.36, 1.0, 0.64, 0.49, wall),
    ]) {
      final vertices = <Vertex>[];
      final indices = <int>[];
      void vertex(double x, double y, double z) {
        vertices.add(
          Vertex(position: Vector3(x, y, z), texCoord: Vector2.zero()),
        );
      }

      for (var i = 0; i < outline.length; i++) {
        final (x, z) = outline[i];
        final (nextX, nextZ) = outline[(i + 1) % outline.length];
        final first = vertices.length;
        vertex(x * bottomWidth, bottom, z * bottomWidth);
        vertex(nextX * bottomWidth, bottom, nextZ * bottomWidth);
        vertex(nextX * topWidth, top, nextZ * topWidth);
        vertex(x * topWidth, top, z * topWidth);
        indices.addAll([
          first,
          first + 2,
          first + 1,
          first,
          first + 3,
          first + 2,
        ]);
        if (top == 1) {
          vertex(0, top, 0);
          indices.addAll([first + 2, first + 3, first + 4]);
        }
      }
      mesh.addSurface(
        Surface(
          vertices: vertices,
          indices: indices,
          material: _material(color),
        ),
      );
    }
    return mesh;
  }

  Mesh _laneMarks() {
    final vertices = <Vertex>[];
    final indices = <int>[];
    final normal = Vector3(0, 1, 0);
    final uv = Vector2.zero();
    for (var lane = 1; lane < laneCount; lane++) {
      final x = laneCenter(lane) - laneWidth / 2;
      final first = vertices.length;
      vertices.addAll([
        Vertex(
          position: Vector3(x - 0.05, 0, -1.4),
          normal: normal,
          texCoord: uv,
        ),
        Vertex(
          position: Vector3(x + 0.05, 0, -1.4),
          normal: normal,
          texCoord: uv,
        ),
        Vertex(
          position: Vector3(x + 0.05, 0, 1.4),
          normal: normal,
          texCoord: uv,
        ),
        Vertex(
          position: Vector3(x - 0.05, 0, 1.4),
          normal: normal,
          texCoord: uv,
        ),
      ]);
      indices.addAll([
        first,
        first + 1,
        first + 2,
        first + 2,
        first + 3,
        first,
      ]);
    }
    return Mesh()..addSurface(
      Surface(
        vertices: vertices,
        indices: indices,
        material: _material(const Color(0xFFE7EBEE)),
      ),
    );
  }

  void update(double distance) {
    _distance += distance;
    for (final (component, originZ, travel, span, behind) in _moving) {
      component.z = behind - (behind - originZ - _distance * travel) % span;
    }
  }

  void reset() {
    _distance = 0;
    update(0);
  }

  void _recycle(
    MeshComponent component, {
    required double travel,
    required double span,
    double behind = 8,
  }) {
    _moving.add((component, component.z, travel, span, behind));
    world.add(component);
  }

  static MeshComponent _plane(Vector3 center, Vector2 size, Color color) =>
      MeshComponent(
        position: center,
        mesh: PlaneMesh(size: size, material: _material(color)),
      );
}

MeshComponent solid(Vector3 center, Vector3 size, Color color) => MeshComponent(
  position: center,
  mesh: CuboidMesh(size: size, material: _material(color)),
);

SpatialMaterial _material(Color color) =>
    useCompatibleLighting(SpatialMaterial(albedoColor: color));
