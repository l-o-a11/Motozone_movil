import 'dart:convert';
import 'dart:io';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln('Usage: dart tooling/build_scene_shader.dart <impellerc>');
    exitCode = 64;
    return;
  }

  final bundle = {
    'TextureFragment': {
      'type': 'fragment',
      'file': 'tooling/shaders/spatial_lighting.frag',
    },
  };
  await Directory('assets/shaders').create(recursive: true);
  final result = await Process.run(arguments.single, [
    '--sl=assets/shaders/spatial_lighting.shaderbundle',
    '--shader-bundle=${jsonEncode(bundle)}',
  ]);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  exitCode = result.exitCode;
}
