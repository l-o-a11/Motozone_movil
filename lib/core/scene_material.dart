import 'package:flame_3d/model.dart';
import 'package:flame_3d/resources.dart';

SpatialMaterial useCompatibleLighting(SpatialMaterial material) {
  final shader = material.fragmentShader;
  if (shader is! _CompatibleLightingShader) {
    material.fragmentShader = _CompatibleLightingShader(shader);
  }
  return material;
}

void configureModelMaterials(Model model) {
  final configured = <SpatialMaterial>{};
  for (final node in model.nodes.values) {
    final mesh = node.mesh;
    if (mesh == null) continue;
    for (final surface in mesh.surfaces) {
      final material = surface.material;
      if (material is SpatialMaterial && configured.add(material)) {
        useCompatibleLighting(material);
      }
    }
  }
}

/// Flutter 3.38's OpenGL ES backend binds float uniforms only. The fragment
/// shader uses a float count while keeping Flame's lighting and textures.
class _CompatibleLightingShader extends Shader {
  _CompatibleLightingShader(Shader original)
    : super(
        asset: 'assets/shaders/spatial_lighting.shaderbundle',
        name: original.name,
        slots: original.slots,
      );

  @override
  void setUint(String key, int value) {
    if (key == 'LightsInfo.numLights') {
      setFloat(key, value.toDouble());
    } else {
      super.setUint(key, value);
    }
  }
}
