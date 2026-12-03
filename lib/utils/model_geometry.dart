import 'package:flame_3d/game.dart';
import 'package:flame_3d/model.dart';

/// Calculates bounds after applying the model's complete node hierarchy.
/// Model.aabb only hulls raw mesh bounds and ignores node transforms.
Aabb3 calculateModelBounds(Model model) {
  final processedNodes = model.processNodes(AnimationState());
  Aabb3? bounds;

  for (final node in processedNodes.values) {
    final mesh = node.node.mesh;
    if (mesh == null) continue;

    final transformedBounds = Aabb3()
      ..setFrom(mesh.aabb)
      ..transform(node.combinedTransform);
    if (bounds == null) {
      bounds = transformedBounds;
    } else {
      bounds.hull(transformedBounds);
    }
  }

  return bounds ?? model.aabb;
}

/// Keeps one vehicle from a GLB that contains a spread of traffic variants.
Model modelSubtree(Model model, String rootName) {
  final root = model.nodes.values.firstWhere(
    (node) => node.name == rootName,
    orElse: () => throw StateError('Model node "$rootName" was not found'),
  );
  final included = <int>{root.nodeIndex};

  var changed = true;
  while (changed) {
    changed = false;
    for (final node in model.nodes.values) {
      final parentNodeIndex = node.parentNodeIndex;
      if (parentNodeIndex != null &&
          included.contains(parentNodeIndex) &&
          included.add(node.nodeIndex)) {
        changed = true;
      }
    }
  }

  int? parentIndex = root.parentNodeIndex;
  while (parentIndex != null) {
    included.add(parentIndex);
    parentIndex = model.nodes[parentIndex]?.parentNodeIndex;
  }

  return Model(
    nodes: {
      for (final entry in model.nodes.entries)
        if (included.contains(entry.key)) entry.key: entry.value,
    },
    animations: model.animations,
  );
}
