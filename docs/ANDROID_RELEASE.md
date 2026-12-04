# Publicar Motozone en Android

Esta guía configura APKs release firmados, publicación automática por etiquetas Git y un QR fijo. El repositorio debe mantenerse público para descargas sin autenticación.

## Firma existente y firma nueva

Se encontró `android/app/upload-keystore.jks` y `android/key.properties`; ambos se conservaron intactos. La nueva firma va por separado en `android/app/motozone-release.jks` y `android/motozone-release.properties`. Gradle y Actions usan la nueva firma. Android solo permite actualizar una instalación con un APK firmado por el mismo certificado; si ya distribuiste APKs con otra firma, esas instalaciones no podrán actualizarse con esta nueva identidad.

## Crear y respaldar la firma en Windows

Desde la raíz del repositorio, con JDK y `JAVA_HOME` configurados:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\\scripts\\setup-signing.ps1 -CopyBase64ToClipboard
```

El script pide ambas contraseñas mediante entrada segura, las confirma, pide el titular del certificado y genera una clave RSA de 2048 bits, alias `motozone`, válida por 10000 días. Rechaza configuraciones parciales/existentes sin reemplazarlas. Copia Base64 al portapapeles sin mostrarlo. Pégalo en el secreto correspondiente y luego limpia el portapapeles.

Respalda la keystore, las contraseñas y el archivo properties de forma cifrada y fuera del repositorio. El properties contiene contraseñas en texto plano local; sus ACL quedan limitadas al usuario actual. La pérdida de la keystore impide firmar actualizaciones futuras.

## Crear los GitHub Secrets

En **Settings → Secrets and variables → Actions**, crea estos cuatro secretos:

| Nombre | Valor |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64 copiado por el script |
| `ANDROID_STORE_PASSWORD` | Contraseña del almacén |
| `ANDROID_KEY_PASSWORD` | Contraseña de clave |
| `ANDROID_KEY_ALIAS` | `motozone` |

No incluyas comillas ni espacios. GitHub no permite recuperar los valores guardados. Para revisar solo los nombres:

```powershell
gh secret list --repo l-o-a11/Motozone_movil
```

El workflow limita el token a `contents: write`. Mantén público el repositorio para que el enlace de descarga funcione sin autenticación.

## Compilar localmente

Con la firma nueva creada:

```powershell
flutter pub get
flutter build apk --release --build-name 1.0.0 --build-number 1
```

El resultado es `build\\app\\outputs\\flutter-apk\\app-release.apk`. Gradle rechaza compilaciones release si falta la nueva firma. Debug no necesita clave de producción.

## Publicar v1.0.0 y actualizar

Sube el workflow y los cambios a `dev`; luego crea una etiqueta:

```powershell
git status
git add .github/workflows/release-apk.yml android/app/build.gradle.kts .gitignore scripts/setup-signing.ps1 docs/ANDROID_RELEASE.md lib/widgets/download_qr_dialog.dart pubspec.yaml pubspec.lock
git commit -m "Configure signed Android releases"
git push origin dev
git tag v1.0.0
git push origin v1.0.0
```

Actions acepta etiquetas exactas `vMAJOR.MINOR.PATCH`, deriva `versionName` de la etiqueta y usa el número creciente de ejecución como `versionCode`. Para actualizar, usa una etiqueta nueva, por ejemplo:

```powershell
git tag v1.0.1
git push origin v1.0.1
```

Conserva la misma nueva keystore, certificado y secretos. No fuerces ni reutilices etiquetas publicadas.

## QR permanente

El diálogo de la aplicación usa siempre:

`https://github.com/l-o-a11/Motozone_movil/releases/latest/download/app-release.apk`

El QR no cambia por versión. El enlace da 404 hasta publicar un Release con un adjunto llamado exactamente `app-release.apk`.

## Problemas frecuentes

- **Falta un secreto:** revisa los cuatro nombres exactos en Settings → Secrets and variables → Actions.
- **Base64, contraseña o alias inválidos:** vuelve a copiar Base64 de la keystore nueva; no uses la firma antigua.
- **Release existente:** publica una etiqueta nueva; el workflow rechaza reemplazarlo.
- **Error de firma local:** confirma que existen `android/motozone-release.properties` y `android/app/motozone-release.jks`, y que `storeFile=motozone-release.jks`.
- **Descarga 404:** revisa que el Release esté publicado y que el adjunto se llame `app-release.apk`.
- **No se actualiza una instalación anterior:** el certificado es distinto; tendrás que migrarla/reinstalar y mantener una sola keystore nueva.

No se crea una keystore ficticia. La compilación release firmada se valida tras crear la firma nueva o al ejecutar Actions con los cuatro secretos.