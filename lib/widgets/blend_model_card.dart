import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/moto_theme.dart';

class BlendModelViewerCard extends StatefulWidget {
  final String modelName;
  final String modelPath;
  final String category;
  final VoidCallback? onTapOpen3D;

  const BlendModelViewerCard({
    super.key,
    required this.modelName,
    required this.modelPath,
    this.category = 'Modelo 3D Blender',
    this.onTapOpen3D,
  });

  @override
  State<BlendModelViewerCard> createState() => _BlendModelViewerCardState();
}

class _BlendModelViewerCardState extends State<BlendModelViewerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  double _rotY = 0.4;
  double _rotX = 0.25;
  bool _wireframe = false;
  bool _autoRotate = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: const Color(0xFF0F172A),
        border: Border.all(
          color: MotoColors.electricBlue.withOpacity(0.6),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: MotoColors.electricBlue.withOpacity(0.2),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: MotoColors.electricBlue,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.view_in_ar, size: 14, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'BLENDER 3D',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.modelName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFE2E8F0),
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: _wireframe ? 'Ver render sólido' : 'Ver malla wireframe',
                  onPressed: () => setState(() => _wireframe = !_wireframe),
                  icon: Icon(
                    _wireframe ? Icons.grid_4x4 : Icons.interests,
                    size: 18,
                    color: _wireframe ? MotoColors.electricBlue : Colors.white60,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: _autoRotate ? 'Pausar rotación' : 'Girar 360°',
                  onPressed: () => setState(() => _autoRotate = !_autoRotate),
                  icon: Icon(
                    _autoRotate ? Icons.sync : Icons.sync_disabled,
                    size: 18,
                    color: _autoRotate ? Colors.greenAccent : Colors.white60,
                  ),
                ),
              ],
            ),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 180,
              width: double.infinity,
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    _autoRotate = false;
                    _rotY += details.delta.dx * 0.015;
                    _rotX = (_rotX + details.delta.dy * 0.015).clamp(-1.2, 1.2);
                  });
                },
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (context, _) {
                    final currentRotY =
                        _autoRotate ? _rotY + _animController.value * math.pi * 2 : _rotY;
                    return CustomPaint(
                      painter: _BlendModel3DPainter(
                        rotY: currentRotY,
                        rotX: _rotX,
                        wireframe: _wireframe,
                        modelName: widget.modelName,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            child: Row(
              children: [
                const Icon(Icons.folder_open, size: 13, color: Color(0xFFA5B4FC)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.modelPath,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontFamily: 'monospace',
                      color: Color(0xFFA5B4FC),
                    ),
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

class _BlendModel3DPainter extends CustomPainter {
  final double rotY;
  final double rotX;
  final bool wireframe;
  final String modelName;

  _BlendModel3DPainter({
    required this.rotY,
    required this.rotX,
    required this.wireframe,
    required this.modelName,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final bgGradient = RadialGradient(
      center: Alignment.center,
      radius: 0.85,
      colors: [
        const Color(0xFF1E293B),
        const Color(0xFF020617),
      ],
    );
    final bgPaint = Paint()..shader = bgGradient.createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    final gridPaint = Paint()
      ..color = MotoColors.electricBlue.withOpacity(0.08)
      ..strokeWidth = 1.0;
    for (double i = -100; i <= 100; i += 20) {
      final p1 = _project(i, -30, -100, size, center);
      final p2 = _project(i, -30, 100, size, center);
      final p3 = _project(-100, -30, i, size, center);
      final p4 = _project(100, -30, i, size, center);
      canvas.drawLine(p1, p2, gridPaint);
      canvas.drawLine(p3, p4, gridPaint);
    }

    final vertices = _generateModelVertices(modelName);
    final faces = _generateModelFaces(modelName, vertices.length);

    final transformed = vertices.map((v) => _rotate3D(v, rotX, rotY)).toList();

    if (wireframe) {
      final linePaint = Paint()
        ..color = MotoColors.electricBlue
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;

      for (final face in faces) {
        final p1 = _projectOffset(transformed[face[0]], size, center);
        final p2 = _projectOffset(transformed[face[1]], size, center);
        final p3 = _projectOffset(transformed[face[2]], size, center);

        final path = Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy)
          ..close();
        canvas.drawPath(path, linePaint);
      }
    } else {
      final sortedFaces = <_FaceDepth>[];
      for (final face in faces) {
        final zAvg = (transformed[face[0]].z +
                transformed[face[1]].z +
                transformed[face[2]].z) /
            3.0;
        sortedFaces.add(_FaceDepth(face: face, z: zAvg));
      }
      sortedFaces.sort((a, b) => a.z.compareTo(b.z));

      final lightDir = _normalize(const _Vector3(0.5, 0.8, -1.0));

      for (final item in sortedFaces) {
        final f = item.face;
        final v0 = transformed[f[0]];
        final v1 = transformed[f[1]];
        final v2 = transformed[f[2]];

        final normal = _calculateNormal(v0, v1, v2);
        final dot = math.max(0.18, _dot(normal, lightDir));

        final p1 = _projectOffset(v0, size, center);
        final p2 = _projectOffset(v1, size, center);
        final p3 = _projectOffset(v2, size, center);

        final path = Path()
          ..moveTo(p1.dx, p1.dy)
          ..lineTo(p2.dx, p2.dy)
          ..lineTo(p3.dx, p3.dy)
          ..close();

        final baseColor = _getModelColor(modelName);
        final shadeColor = Color.lerp(
          Colors.black,
          baseColor,
          0.3 + dot * 0.7,
        )!;

        final facePaint = Paint()
          ..color = shadeColor
          ..style = PaintingStyle.fill;
        canvas.drawPath(path, facePaint);

        final edgePaint = Paint()
          ..color = baseColor.withOpacity(0.3)
          ..strokeWidth = 0.8
          ..style = PaintingStyle.stroke;
        canvas.drawPath(path, edgePaint);
      }
    }

    final textSpan = TextSpan(
      text: '3D BLENDER MESH · DRAG 360°',
      style: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.bold,
        color: Colors.white.withOpacity(0.45),
        letterSpacing: 1.1,
      ),
    );
    final textPainter = TextPainter(
      text: textSpan,
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(size.width - textPainter.width - 12, size.height - 18),
    );
  }

  Offset _project(double x, double y, double z, Size size, Offset center) {
    return _projectOffset(_Vector3(x, y, z), size, center);
  }

  Offset _projectOffset(_Vector3 v, Size size, Offset center) {
    const fov = 260.0;
    final zDistance = v.z + 240.0;
    final scale = fov / (zDistance <= 0 ? 0.001 : zDistance);
    return Offset(
      center.dx + v.x * scale,
      center.dy - v.y * scale,
    );
  }

  _Vector3 _rotate3D(_Vector3 v, double rx, double ry) {
    final cosY = math.cos(ry);
    final sinY = math.sin(ry);
    final x1 = v.x * cosY + v.z * sinY;
    final z1 = -v.x * sinY + v.z * cosY;

    final cosX = math.cos(rx);
    final sinX = math.sin(rx);
    final y2 = v.y * cosX - z1 * sinX;
    final z2 = v.y * sinX + z1 * cosX;

    return _Vector3(x1, y2, z2);
  }

  List<_Vector3> _generateModelVertices(String name) {
    final nameLower = name.toLowerCase();
    if (nameLower.contains('moto')) {
      return _generateMotorcycleVertices();
    } else if (nameLower.contains('embrague') || nameLower.contains('tanque')) {
      return _generateCylinderVertices(r: 32, h: 28, segs: 12);
    } else if (nameLower.contains('amortiguador') || nameLower.contains('horquilla')) {
      return _generateSuspensionVertices();
    } else if (nameLower.contains('faro') || nameLower.contains('stop')) {
      return _generateLightVertices();
    } else if (nameLower.contains('rin') || nameLower.contains('llanta') || nameLower.contains('disco')) {
      return _generateWheelVertices();
    }
    return _generateGenericPartVertices();
  }

  List<List<int>> _generateModelFaces(String name, int vertexCount) {
    final nameLower = name.toLowerCase();
    if (nameLower.contains('moto')) {
      return _generateMotorcycleFaces();
    } else if (nameLower.contains('embrague') || nameLower.contains('tanque')) {
      return _generateCylinderFaces(12);
    } else if (nameLower.contains('amortiguador') || nameLower.contains('horquilla')) {
      return _generateSuspensionFaces();
    } else if (nameLower.contains('rin') || nameLower.contains('llanta')) {
      return _generateWheelFaces();
    }
    return _generateGenericFaces();
  }

  Color _getModelColor(String name) {
    final n = name.toLowerCase();
    if (n.contains('motul') || n.contains('stop') || n.contains('rojo')) {
      return const Color(0xFFEF4444);
    } else if (n.contains('carbono') || n.contains('stealth')) {
      return const Color(0xFF475569);
    } else if (n.contains('oro') || n.contains('cadena')) {
      return const Color(0xFFF59E0B);
    } else if (n.contains('faro') || n.contains('led') || n.contains('azul')) {
      return MotoColors.electricBlue;
    }
    return const Color(0xFF38BDF8);
  }

  List<_Vector3> _generateMotorcycleVertices() {
    return [
      const _Vector3(-45, -15, 10),
      const _Vector3(45, -15, 10),
      const _Vector3(55, 10, -5),
      const _Vector3(-35, 15, -5),
      const _Vector3(15, 28, -8),
      const _Vector3(-15, 25, -8),
      const _Vector3(62, 5, -12),
      const _Vector3(-52, 10, -12),
    ];
  }

  List<List<int>> _generateMotorcycleFaces() {
    return [
      [0, 1, 2], [0, 2, 3],
      [3, 2, 4], [3, 4, 5],
      [1, 6, 2], [0, 3, 7],
    ];
  }

  List<_Vector3> _generateCylinderVertices({required double r, required double h, required int segs}) {
    final verts = <_Vector3>[];
    for (int i = 0; i < segs; i++) {
      final a = (i / segs) * math.pi * 2;
      verts.add(_Vector3(math.cos(a) * r, h / 2, math.sin(a) * r));
      verts.add(_Vector3(math.cos(a) * r, -h / 2, math.sin(a) * r));
    }
    return verts;
  }

  List<List<int>> _generateCylinderFaces(int segs) {
    final faces = <List<int>>[];
    for (int i = 0; i < segs; i++) {
      final top1 = i * 2;
      final bot1 = i * 2 + 1;
      final top2 = ((i + 1) % segs) * 2;
      final bot2 = ((i + 1) % segs) * 2 + 1;
      faces.add([top1, bot1, top2]);
      faces.add([bot1, bot2, top2]);
    }
    return faces;
  }

  List<_Vector3> _generateSuspensionVertices() {
    return [
      const _Vector3(-10, 45, -10), const _Vector3(10, 45, -10),
      const _Vector3(10, 45, 10), const _Vector3(-10, 45, 10),
      const _Vector3(-12, -45, -12), const _Vector3(12, -45, -12),
      const _Vector3(12, -45, 12), const _Vector3(-12, -45, 12),
    ];
  }

  List<List<int>> _generateSuspensionFaces() {
    return [
      [0, 1, 2], [0, 2, 3],
      [4, 5, 6], [4, 6, 7],
      [0, 4, 5], [0, 5, 1],
      [1, 5, 6], [1, 6, 2],
    ];
  }

  List<_Vector3> _generateLightVertices() {
    return [
      const _Vector3(-28, -20, 0), const _Vector3(28, -20, 0),
      const _Vector3(34, 20, 0), const _Vector3(-34, 20, 0),
      const _Vector3(0, 0, -25), const _Vector3(0, 0, 18),
    ];
  }

  List<_Vector3> _generateWheelVertices() {
    return _generateCylinderVertices(r: 38, h: 14, segs: 14);
  }

  List<List<int>> _generateWheelFaces() {
    return _generateCylinderFaces(14);
  }

  List<_Vector3> _generateGenericPartVertices() {
    return [
      const _Vector3(-24, -20, -18), const _Vector3(24, -20, -18),
      const _Vector3(24, 20, -18), const _Vector3(-24, 20, -18),
      const _Vector3(-24, -20, 18), const _Vector3(24, -20, 18),
      const _Vector3(24, 20, 18), const _Vector3(-24, 20, 18),
    ];
  }

  List<List<int>> _generateGenericFaces() {
    return [
      [0, 1, 2], [0, 2, 3],
      [4, 5, 6], [4, 6, 7],
      [0, 4, 5], [0, 5, 1],
      [1, 5, 6], [1, 6, 2],
      [2, 6, 7], [2, 7, 3],
      [3, 7, 4], [3, 4, 0],
    ];
  }

  _Vector3 _calculateNormal(_Vector3 v0, _Vector3 v1, _Vector3 v2) {
    final ax = v1.x - v0.x;
    final ay = v1.y - v0.y;
    final az = v1.z - v0.z;

    final bx = v2.x - v0.x;
    final by = v2.y - v0.y;
    final bz = v2.z - v0.z;

    final nx = ay * bz - az * by;
    final ny = az * bx - ax * bz;
    final nz = ax * by - ay * bx;

    return _normalize(_Vector3(nx, ny, nz));
  }

  _Vector3 _normalize(_Vector3 v) {
    final len = math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z);
    if (len == 0) return const _Vector3(0, 0, 1);
    return _Vector3(v.x / len, v.y / len, v.z / len);
  }

  double _dot(_Vector3 a, _Vector3 b) {
    return a.x * b.x + a.y * b.y + a.z * b.z;
  }
}

class _Vector3 {
  final double x;
  final double y;
  final double z;

  const _Vector3(this.x, this.y, this.z);
}

class _FaceDepth {
  final List<int> face;
  final double z;

  _FaceDepth({required this.face, required this.z});
}
