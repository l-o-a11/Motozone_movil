import 'package:flutter/foundation.dart';

/// Flame 3D requests the Flutter GPU context when its world is constructed.
T? tryCreate3D<T>(T Function() create) {
  try {
    return create();
  } on Exception catch (error) {
    debugPrint('No se pudo iniciar Flutter GPU: $error');
    return null;
  }
}
