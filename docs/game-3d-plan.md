# Plan técnico: Moto Rush 3D

## Estado del proyecto

- El proyecto usa Flutter 3.38.9 y Dart 3.10.8 localmente; el mínimo Dart del proyecto se elevó a 3.9 por las dependencias de Flame.
- La implementación anterior de Moto Rush usaba `Ticker` y `CustomPainter` para una escena 2.5D. La pestaña Juego ahora abre el prototipo Flame 3D.
- Los recursos del usuario incluyen un escenario GLB de Barcelona, tráfico GLB, un Pontiac GTO GLB y una motocicleta en formato Blender. El archivo `.blend` no se puede cargar directamente como modelo en Flutter: hay que exportarlo a GLB desde Blender.

## Motor elegido: Flame

Flame maneja el bucle, los componentes y la entrada del juego; `flame_3d` renderiza la escena 3D con Flutter GPU/Impeller. La versión actual de `flame_3d` pide Flutter 3.47 y Dart 3.11. El SDK local es Flutter 3.38.9 y Dart 3.10.8, así que el proyecto fija `flame_3d 0.1.1+6` y eleva el mínimo del proyecto a Dart 3.9, según el lockfile resuelto. La API 3D sigue siendo experimental; se debe actualizar el SDK antes de adoptar una versión nueva del paquete.

## Prototipo integrado

- El menú Juego muestra ahora una escena `FlameGame3D` con carretera, marcadores de carril, cámara en perspectiva, tráfico GLB, colisiones y HUD.
- La moto mantiene una velocidad de crucero de 38 km/h; el acelerador aumenta la velocidad, el freno puede detenerla y los obstáculos avanzan hacia el jugador.
- El nitro se recarga mientras se conduce, muestra su progreso en el botón y da aceleración temporal al activarlo.
- El inicio y las fichas de producto muestran modelos GLB reales, con giro automático y giro por arrastre. La moto del inicio ya usa el modelo completo convertido desde `moto.blend`.
- Blender 5.3 exportó los modelos de usuario a GLB. Se omitieron los respaldos `.blend1`; el archivo `Untitled.blend` se identificó como un radiador por sus objetos internos y se añadió como producto.
- Los productos de llanta y escape ya no apuntan a modelos incorrectos de rin y carenado. Se añadió el producto de bujías, y el radiador.
- La exportación de la moto conserva materiales y texturas y excluye la copia de referencia oculta que provocaba dos motos superpuestas. La malla tiene 140.127 vértices y ocupa unos 21,6 MB; el conjunto de GLB ocupa ahora cerca de 60 MB.
- Se integró `asphalt_8_generic_traffic_cars.glb` como recurso de tráfico. Cada coche comparte el modelo cargado y recibe posición/escala en la escena.
- El manifiesto Android habilita Flutter GPU y solicita Vulkan para el renderer Impeller en modo debug; el emulador conectado anuncia soporte Vulkan.

## Estructura de integración propuesta

```text
assets/
  models/
    motorcycles/
    cars/
    roads/
    environments/
lib/
  game/
    motorcycle_game.dart
    game_world.dart
    game_camera.dart
  player/
    motorcycle_config.dart
    motorcycle_controller.dart
  traffic/
    traffic_manager.dart
  systems/
    collision_system.dart
    scoring_system.dart
    mission_system.dart
  ui/
    game_hud.dart
```

Cada recurso tendrá configuración propia para escala, orientación, origen, ruedas y colisiones. Los modelos de escenario y vehículos se reutilizarán mediante pooling; la escena conservará el paso de tiempo independiente de FPS.

## Fases

1. Compilar y ejecutar el prototipo en Android físico y emulador compatible con Impeller.
2. Ajustar orientación, escala, ruedas y colisiones de la moto GLB dentro del juego.
3. Integrar la carretera Barcelona y el Pontiac GTO después de revisar geometría y rendimiento.
4. Añadir misiones, garaje, audio y mejoras de conducción.
5. Medir FPS, memoria y compatibilidad en distintos dispositivos Android.

El análisis Dart de los archivos nuevos no encontró problemas. La compilación y ejecución Android siguen pendientes: Flutter CLI no terminó el análisis en el entorno local.
