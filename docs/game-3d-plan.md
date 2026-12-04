# Motorcycle Highway 3D

## Entorno y decisión técnica

La app Motozone combina un catálogo Flutter con una pestaña Juego. La pestaña activa ya utilizaba Flame 3D. El prototipo anterior colocaba la cámara detrás de la moto, movía el tráfico a una fracción de la velocidad del jugador y forzaba una velocidad de crucero al soltar el freno. La prueba de navegación también fallaba cuando Flutter GPU estaba deshabilitado.

- La instalación local usa Flutter **3.38.9** y Dart **3.10.8**. El proyecto admite Dart desde 3.9. La compilación Android usa SDK 36, Build Tools 36.1.0 y Gradle Wrapper 9.5.0.
- El proyecto conserva Flutter, Flame **1.35.1** y `flame_3d` **0.1.1+6**. Esta edición de Flame 3D declara Flutter 3.32 como mínimo y usa el Flutter GPU del SDK.
- Flame administra el bucle y la escena. Dart mantiene la conducción y el estado de carrera. Flutter pinta el HUD y recibe la entrada táctil. El manifiesto habilita Flutter GPU y deja que Impeller seleccione el backend disponible. La selección forzada de Vulkan provocaba un cierre durante el arranque en el emulador con SwiftShader.
- Flame 3D es experimental. La edición instalada incluye cámara, materiales y texturas, iluminación ambiental y puntual, carga GLB/glTF y reproducción de animaciones por nombre o índice. No se asume compatibilidad con cualquier extensión de glTF ni con un modelo antes de probar su exportación. La edición instalada tampoco admite Windows, Linux o web como destinos del render 3D.
- Se usa Flame 3D como base del prototipo Android. La elección para distribución depende de validar GPU, estabilidad, memoria y tiempo por fotograma en dispositivos físicos. Si la base gráfica resulta insuficiente, la alternativa es un módulo Godot para Android, con comunicación bidireccional y el catálogo y la interfaz principal en Flutter. Eso añade un entorno de compilación y un ciclo de vida del motor propios.

La decisión se basa en la documentación oficial. [Flame 3D 0.1.1+6](https://pub.dev/packages/flame_3d/versions/0.1.1%2B6) [Impeller en Flutter](https://docs.flutter.dev/perf/impeller) [Godot como biblioteca Android](https://docs.godotengine.org/en/stable/tutorials/platform/android/android_library.html)

## Fase 1 · Prototipo

Desde **Juego**, la carrera de 1 km comienza en marcha. Mantén **Acelerar** o **Frenar**, usa las flechas o desliza sobre la escena para cambiar de carril, y toca **Pausar** para detener la carrera. El cronómetro se detiene al pausar. El trofeo abre el ranking con los diez mejores tiempos guardados en el dispositivo Android. Una carrera que termina por pérdida de vidas no agrega un tiempo.

| Archivo | Responsabilidad |
| --- | --- |
| `lib/game/flame_moto_game.dart` | Coordina la carrera, la carga de los GLB, las colisiones y la reutilización de ocho autos, tres camiones y tres barreras. |
| `lib/game/highway_scene.dart` | Desplaza las marcas, las balizas y las rocas según la distancia. Las montañas lejanas avanzan más despacio para dar profundidad. |
| `lib/game/time_trial.dart` y `lib/game/time_ranking.dart` | Cronómetro de 1 km y acceso al ranking local guardado por Android. |
| `lib/game/rider_view.dart` y `lib/game/rider_model.dart` | Encuadra el manubrio, los espejos y el tanque del modelo `moto.glb` desde el puesto de conducción. La vista de Inicio y la carrera reutilizan la misma carga. |
| `lib/game/rider_motion.dart` | Aceleración, frenado, resistencia e interpolación lateral configurables y comprobables sin GPU. |
| `lib/screens/flame_moto_game_screen.dart` y `lib/main.dart` | HUD, controles táctiles, pausa por navegación y acceso desde la pestaña Juego. |
| `lib/core/graphics_support.dart` y `lib/widgets/flame_model_preview.dart` | Arranque del visor 3D y encuadre orbital, iluminación, zoom y centrado de las piezas. |
| `lib/core/scene_material.dart`, `tooling/shaders/` y `assets/shaders/` | Adaptación del shader de iluminación de Flame 3D. Flutter 3.38 OpenGL ES requiere que el contador de luces sea un uniforme flotante. Se aplica a las mallas de prueba y a los modelos que carga la app. |
| `android/app/src/main/AndroidManifest.xml` | Selección automática del backend gráfico. |
| `test/rider_motion_test.dart` y `test/widget_test.dart` | Regresiones de frenado, dirección dependiente del tiempo y acceso al juego sin GPU. |

Los autos y los camiones usan variantes de `assets/models/cars/traffic.glb`. Las instancias de cada tipo comparten su geometría en memoria. La moto del jugador se carga de `assets/models/motorcycles/moto.glb`, orientada hacia delante según su exportación. Las barreras y el desierto utilizan geometría 3D generada por el juego. Los archivos de respaldo `.blend1` no forman parte del paquete Android.

En una máquina con Flutter y Android configurados:

```powershell
flutter pub get
flutter test
flutter build apk --debug --split-per-abi
flutter run -d <id-android>
```

El shader compilado está incluido en el proyecto. Si se modifica su fuente, recompílalo desde la raíz con `dart tooling/build_scene_shader.dart <ruta-a-impellerc>`. El compilador viene en `bin/cache/artifacts/engine` del SDK de Flutter, bajo la carpeta de la plataforma anfitriona.

### Verificación

- Se compilaron los APK de depuración para `arm64-v8a`, `armeabi-v7a` y `x86_64`.
- Pasaron nueve pruebas automatizadas, incluidas el cronómetro al cruzar la meta y las tarjetas del catálogo a 360 dp y a 320 dp con texto ampliado.
- En el emulador se comprobó el desplazamiento del paisaje, la carga del camión del GLB y la apertura del ranking desde el trofeo. También se probó el giro y el zoom del embrague STM en Repuestos.
- En el emulador Android API 36 con Impeller sobre OpenGL ES se comprobó el acceso desde Inicio, la escena en primera persona, los GLB de tráfico y de la moto, el desierto y las barreras. La prueba inicial también comprobó la aceleración, el cambio de carril, el frenado hasta 0 km/h y la pausa. Queda pendiente medir rendimiento y probar Vulkan en Android físico.

## Integración de recursos

La Fase 2 registrará directorios adicionales en `pubspec.yaml` cuando se incorporen sus archivos. Flutter requiere entradas específicas para los directorios que contienen los recursos.

```text
assets/
  models/
    motorcycles/
    cars/
    trucks/
    buses/
    roads/
    environments/
    cockpit/
    accessories/
  textures/
  animations/
  sounds/
  music/
```

Para cada recurso se registrarán su ruta, escala, orientación, origen, desplazamiento, dimensiones de colisión y, cuando correspondan, referencias a ruedas, ejes, componentes animables y animaciones. Los nombres y pivotes se definirán a partir del archivo de cada modelo. Para glTF con archivos externos se incluirán también los buffers y texturas con las rutas relativas de la exportación. Para carretera, los segmentos tendrán entradas y salidas configurables. Para el garaje y la carrera se reutilizará el mismo recurso de moto si los perfiles de detalle lo permiten.

## Plan por fases

| Fase | Entrega y criterio para avanzar |
| --- | --- |
| 1. Entorno y motor | APK de depuración y prueba de la escena en Android compatible. |
| 2. Escena y recursos | Configuración por modelo, validación de materiales y animaciones, carga reutilizable y una prueba por formato admitido. |
| 3. Motocicleta y cámara | Cockpit proporcionado por el usuario, posición, rotación y campo de visión ajustables. Comprobar encuadre según la relación de aspecto. |
| 4. Física | Ajustar inercia, suspensión, inclinación, agarre y choques. Comparar comportamiento al variar el tiempo entre fotogramas. |
| 5. Carretera y escenarios | Reciclar segmentos rectos, curvas, puentes y túneles. Verificar uniones de carril y uso de memoria en recorridos largos. |
| 6. Tráfico | Perfiles de autos, camiones y buses, separación segura al generar tráfico y reciclaje por distancia. |
| 7. Colisiones y puntos | Puntos por velocidad, distancia, pases cercanos y multiplicadores. Probar colisiones a velocidad alta y resultados de carrera. |
| 8. HUD y entrada | Controles táctiles, inclinación opcional, sensibilidad y HUD adaptable. Validar varios tamaños y el uso de dos dedos. |
| 9. Garaje | Vista orbital, selección, desbloqueos y mejoras. Guardar la selección y el progreso. |
| 10. Audio y misiones | Audio según revoluciones, ambiente, música, recompensas y objetivos de distancia, velocidad y adelantamientos. |
| 11. Optimización | Medir tiempo de fotograma, memoria y compatibilidad con perfiles gráficos en Android físico. Evaluar el objetivo de 60 FPS con los modelos finales. |

Cada fase termina con compilación, pruebas, corrección de errores críticos y actualización de esta documentación.
