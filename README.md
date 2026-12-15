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

## Importante sobre el icono dinámico
Android no permite "rellenar" el icono del launcher de forma libre en tiempo real como un widget.
Esta app usa dos mecanismos:
1. **Widget (recomendado):** muestra el nivel/llenado y color en tiempo real en la pantalla de inicio.
2. **Icono por niveles:** la app cambia el icono del launcher entre variantes predefinidas (verde lleno, medio, bajo, rojo) según el estado. Algunos launchers cachean iconos y el cambio puede tardar o requerir refresco.

## Requisitos para compilar
- Flutter SDK (3.3+)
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

## Notas
- Los datos se guardan localmente en el dispositivo (SharedPreferences/JSON).
- El widget se actualiza al guardar kilometraje o registrar un servicio.
- Para notificaciones, concede el permiso de notificaciones en Android 13+.

## Generar APK con GitHub (GitHub Actions)

Sí se puede. Ya dejé un workflow en:
- `moto_tracker/.github/workflows/build-apk.yml`

Este workflow:
- instala Flutter/Java en un runner de GitHub,
- crea un scaffold Flutter limpio,
- copia tu código y archivos Android personalizados,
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
