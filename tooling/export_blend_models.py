"""Export the provided Blender models as mobile-friendly GLB source assets.

Run with Blender's bundled Python:
  blender --background --factory-startup --python tooling/export_blend_models.py -- SOURCE_DIR OUTPUT_DIR [--only FILE.blend]
"""

import json
import re
import sys
import unicodedata
from pathlib import Path

import bpy


arguments = sys.argv[sys.argv.index("--") + 1 :]
source_root = Path(arguments[0]).resolve()
output_root = Path(arguments[1]).resolve()
only_name = arguments[3] if len(arguments) > 3 and arguments[2] == "--only" else None


def slug(value):
    value = unicodedata.normalize("NFKD", value)
    value = value.encode("ascii", "ignore").decode("ascii").lower()
    return re.sub(r"[^a-z0-9]+", "_", value).strip("_") or "model"


models = sorted(source_root.glob("*.blend"))
if only_name:
    models = [path for path in models if path.name == only_name]

manifest = []
manifest_path = output_root / "blend_manifest.json"
if only_name and manifest_path.exists():
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))

for source in models:
    folder = "motorcycles" if source.stem.lower() == "moto" else "products"
    if source.stem.lower() == "untitled":
        folder = "products"

    destination_dir = output_root / folder
    destination_dir.mkdir(parents=True, exist_ok=True)
    output_name = "radiador_superbike" if source.stem.lower() == "untitled" else slug(source.stem)
    destination = destination_dir / f"{output_name}.glb"

    bpy.ops.wm.open_mainfile(filepath=str(source))
    meshes = [
        obj
        for obj in bpy.context.view_layer.objects
        if obj.type == "MESH" and obj.visible_get()
    ]
    if not meshes:
        print(f"SKIP no-mesh {source.name}")
        continue

    mesh_count = len(meshes)
    vertex_count = sum(len(obj.data.vertices) for obj in meshes)
    if source.stem.lower() == "moto":
        for image in bpy.data.images:
            width, height = image.size
            longest_side = max(width, height)
            if longest_side > 1536 and image.source == "FILE":
                ratio = 1536 / longest_side
                image.scale(max(1, round(width * ratio)), max(1, round(height * ratio)))
                image.pack()
        for obj in meshes:
            if len(obj.data.vertices) > 100:
                modifier = obj.modifiers.new("MobileExportDecimate", "DECIMATE")
                modifier.ratio = 0.45
                bpy.context.view_layer.objects.active = obj
                bpy.ops.object.modifier_apply(modifier=modifier.name)
        vertex_count = sum(len(obj.data.vertices) for obj in meshes)
        # This Blender file also contains an excluded reference copy of the
        # motorcycle. Export only the active view-layer meshes to avoid
        # stacking that reference model over the assembled bike.
        bpy.ops.object.select_all(action="DESELECT")
        for obj in meshes:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
    result = bpy.ops.export_scene.gltf(
        filepath=str(destination),
        export_format="GLB",
        export_cameras=False,
        export_lights=False,
        export_apply=True,
        use_selection=source.stem.lower() == "moto",
        export_materials="EXPORT",
        export_image_format="AUTO",
    )
    if "FINISHED" not in result or not destination.exists():
        raise RuntimeError(f"GLB export failed for {source}")

    record = {
        "source": source.name,
        "asset": f"assets/models/{folder}/{destination.name}",
        "bytes": destination.stat().st_size,
        "meshes": mesh_count,
        "vertices": vertex_count,
    }
    manifest = [entry for entry in manifest if entry["source"] != source.name]
    manifest.append(record)
    print(
        f"EXPORTED {record['asset']} | {mesh_count} meshes | "
        f"{vertex_count} vertices | {record['bytes']} bytes",
        flush=True,
    )

manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"MANIFEST {manifest_path} ({len(manifest)} models)", flush=True)
