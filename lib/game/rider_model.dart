import 'package:flame_3d/model.dart';
import 'package:flame_3d/parser.dart';

import '../core/scene_material.dart';

const riderModelAsset = 'models/motorcycles/moto.glb';
Future<Model>? _riderModel;

/// Shares the GLB and its GPU resources between the existing preview and race.
Future<Model> loadRiderModel() => _riderModel ??= _load();

Future<Model> _load() async {
  try {
    final model = await ModelParser.parse(riderModelAsset);
    configureModelMaterials(model);
    return model;
  } catch (_) {
    _riderModel = null;
    rethrow;
  }
}
