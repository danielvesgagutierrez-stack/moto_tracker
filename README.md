# Moto Tracker (Android / Flutter)

App para llevar el registro de mantenimiento de tu moto.

## Qué incluye
- Registro de kilometraje actual de la moto.
- Partes/mantenimientos personalizables (aceite, pastillas, llantas, cadena, etc.).
- Activar o desactivar cada parte.
- Intervalo de cambio por **kilómetros** y/o por **tiempo** (días).
- Aviso configurable (cuántos km o días antes notificar).
- Indicador visual por pieza: barra/porcentaje y color (verde/amarillo/rojo) según vida útil restante.
- Historial de servicios con **precio**, fecha, km y nota (para comparar si subió o bajó).
- Widget de pantalla de inicio con el estado general / de la pieza seleccionada.
- Cambio de icono del launcher por niveles (100/75/50/25/0) según el estado (Android, mediante activity-alias).
- **Catálogo de motos** con búsqueda por marca/modelo/cilindrada.
- Ficha de moto con foto remota, selector de color y datos básicos.
- Importación de **CSV propio** para cargar el catálogo completo que tú definas (incluyendo motos del mercado en Colombia).
- **Modo oscuro/claro** y animaciones de estado (gauge/barras).

## Importante sobre el icono dinámico
Android no permite "rellenar" el icono del launcher de forma libre en tiempo real como un widget.
Esta app usa dos mecanismos:
1. **Widget (recomendado):** muestra el nivel/llenado y color en tiempo real en la pantalla de inicio.
2. **Icono por niveles:** la app cambia el icono del launcher entre variantes predefinidas (verde lleno, medio, bajo, rojo) según el estado. Algunos launchers cachean iconos y el cambio puede tardar o requerir refresco.

## Requisitos para compilar
- Flutter SDK 3.29.0 (versión fijada en GitHub Actions para evitar cambios incompatibles del scaffold)
- Android SDK / Android Studio
- Un dispositivo o emulador Android

## Cómo ejecutar
```bash
cd moto_tracker
flutter pub get
flutter run
```

## Estructura
- `lib/models/` modelos de datos
- `lib/services/` almacenamiento, notificaciones, widget/icono
- `lib/screens/` pantallas
- `lib/widgets/` componentes UI
- `android/` configuración nativa (widget, icon aliases)

## Catálogo de motos (CSV)

La app incluye un catálogo de ejemplo en `assets/motos_colombia.csv`. Para cargar “todas las motos actuales del mercado en Colombia” usa tu propio CSV (puedes exportarlo desde Excel/Google Sheets).

### Columnas esperadas
Una fila por **variante de color**:

```csv
marca,modelo,ano,cilindrada,precio_cop,imagen,color,color_hex,color_imagen
Yamaha,MT-03,2026,321cc,23990000,https://.../mt03.png,Azul,#1565C0,https://.../mt03-azul.png
Yamaha,MT-03,2026,321cc,23990000,https://.../mt03.png,Negro,#212121,https://.../mt03-negra.png
```

- `imagen`: foto general del modelo (remota, `https://...`).
- `color_imagen`: foto del modelo en ese color (remota). Si la dejas vacía, se usa `imagen`.
- Puedes importar el CSV desde la app: **Catálogo → ícono de subir archivo → pegar CSV**.

> Nota: la app no puede garantizar por sí sola “todas” las motos del mercado sin una fuente oficial; el CSV te da control total para mantener el listado actualizado.

## Notas
- Los datos se guardan localmente en el dispositivo (SharedPreferences/JSON).
- El widget se actualiza al guardar kilometraje o registrar un servicio.
- Para notificaciones, concede el permiso de notificaciones en Android 13+.
- Las fotos remotas requieren internet (la app usa `INTERNET` para cargarlas).

## Generar APK con GitHub (GitHub Actions)

Sí se puede. Ya dejé un workflow en:
- `moto_tracker/.github/workflows/build-apk.yml`

Este workflow:
- instala Flutter/Java en un runner de GitHub,
- crea un scaffold Flutter limpio,
- copia tu código y archivos Android personalizados,
- ejecuta `flutter test` (unit/widget),
- compila `app-debug.apk`,
- lo publica como **artifact** descargable.

### Pasos para usarlo
1. Crea un repositorio en GitHub y sube el contenido de la carpeta `moto_tracker/` (incluyendo la carpeta `.github/workflows/`).
2. En GitHub, ve a **Actions** > **Build Android APK** > **Run workflow** (o haz push a `main/master`).
3. Cuando termine, entra al run y descarga el artifact **`moto-tracker-debug-apk`** (contiene `app-debug.apk`).

### Notas importantes
- El APK generado por ese workflow es **debug** (sirve para instalar y probar). Para una APK/AAB de **release** firmada (Play Store o distribución formal) hay que configurar un keystore y secretos en GitHub (`KEYSTORE_BASE64`, passwords, `key.properties`).
- Android puede pedir habilitar "instalar apps de origen desconocido" para instalar el APK debug.
- El workflow recompone el proyecto Flutter en CI porque en esta carpeta guardé el código fuente, no todo el scaffold generado por Flutter. Si prefieres, también puedo dejar una versión "release" del workflow (firmada) lista para cuando tengas el keystore.
## Cómo subir a GitHub correctamente (evita el error "no encuentra pubspec.yaml")

Cuando subiste los archivos desde la web de GitHub, es fácil que queden anidados así:

```text
repo/
  moto_tracker/
    lib/
      pubspec.yaml      <-- mal (dentro de lib)
      lib/
      android/
    .github/
```

Lo correcto es que la raíz del repo quede así:

```text
repo/
  pubspec.yaml
  lib/
    main.dart
    models/
    screens/
    services/
    utils/
  android/
    app/
      build.gradle
      src/main/AndroidManifest.xml
      src/main/kotlin/...
      src/main/res/...
  assets/
  .github/
    workflows/
      build-apk.yml
```

El workflow ya detecta automáticamente tres ubicaciones:
1. Raíz del repo (`pubspec.yaml` + `lib/`)
2. `moto_tracker/` (`moto_tracker/pubspec.yaml` + `moto_tracker/lib/`)
3. `moto_tracker/lib/` (por si subiste los archivos anidados desde la web)

Pero si el `pubspec.yaml` quedó dentro de otra carpeta distinta, el paso **"Detect app directory"** fallará con exit code 1. Revisa el log de ese paso: imprime el árbol de archivos del repo para que veas dónde quedaron.

### Error `Unexpected character: '\ufeff'` / BOM
Si subiste archivos desde la web de GitHub, algunos pueden quedar con BOM UTF-8 al inicio. Groovy no acepta un BOM en `build.gradle`. El workflow ya elimina automáticamente el BOM de `.dart`, `.gradle`, `.kts`, `.kt`, `.xml`, `.yaml` y `.properties` antes de compilar.

### Solución rápida
1. Entra al repo en GitHub.
2. Verifica que `pubspec.yaml` esté en la raíz o en `moto_tracker/`.
3. Si está mal anidado, muévelo/editualo desde GitHub web o vuelve a subir los archivos con la estructura correcta.
4. Vuelve a correr **Actions → Build Android APK → Run workflow**.

### Advertencias de Node.js
Los mensajes de `Node.js 20 is deprecated` son solo advertencias; **no causan** el exit code 1. Ya actualicé el workflow a `actions/checkout@v5`, `actions/setup-java@v5`, `subosito/flutter-action@v2.24.0` y `actions/upload-artifact@v6` para reducirlas. Además, el workflow fija Flutter **3.29.0** porque las versiones más nuevas cambian el scaffold de Android y pueden romper la configuración Gradle/Kotlin de este proyecto.

### Cómo saber el error real
En GitHub Actions, haz clic en el workflow fallido → abre el paso con la **X roja** (por ejemplo "Detect app directory", "Get dependencies" o "Build debug APK"). Ahí está el mensaje exacto. Copia ese mensaje y lo corrijo puntualmente.

Cuando el fallo ocurre en **Build debug APK**, el workflow también publica un artifact llamado **`build-log`** con la salida completa de Gradle/Dart, incluso aunque la compilación falle. Además, las últimas líneas aparecen como anotaciones de error en el run para poder diagnostrarlas sin descargar el artifact.
