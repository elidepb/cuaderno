# Cuaderno

App de notas local-first para Android.

## Requisitos

- Flutter 3.44 o superior (Dart 3.12)
- JDK 17 (el Java 25 del sistema no trae `javac`)
- Android SDK con `minSdk 26`
- Un teléfono o emulador Android

## Arranque

```bash
export JAVA_HOME="$HOME/.local/jdk-17"
flutter pub get
dart run build_runner build
flutter run
```

## Tests

```bash
flutter test
flutter analyze
```

## Base local

Al abrir la app se crea `cuaderno.sqlite` en el directorio de documentos de la aplicación.

La búsqueda usa FTS5 con el tokenizer `unicode61` y `remove_diacritics 1`: las tildes no impiden encontrar la nota (`cafe` encuentra `café`). Con menos de 2 caracteres no se consulta el índice.

## Editor

El cuerpo de cada nota se guarda como documento de bloques de AppFlowy Editor (MPL-2.0). Ver `NOTICE`.

Cada nota tiene fuente y color de hoja. Las tipografías vienen de Google Fonts y se empaquetan bajo la SIL Open Font License 1.1. La atribución está en Ajustes y en `NOTICE`.

## Organización

La lista se filtra por categoría, color de hoja y tipo de contenido. Los filtros se combinan. Los tipos viven también en la tabla puente `note_types`. Borrar una categoría mueve sus notas a General.

## Imágenes y enlaces

Desde el editor se inserta una foto de cámara o de galería. El archivo se copia a `media/{noteId}/{attachmentId}.jpg`, se reescala a JPEG con lado largo 2048 y se rechaza si supera 15 MB. Tocar la imagen la abre a pantalla completa. Si falta el archivo, el bloque muestra «archivo no disponible».

Al guardar, los `http://` y `https://` del cuerpo quedan como enlace; tocarlos abre el navegador. Mantener pulsado el enlace permite editarlo. Borrar la nota borra también sus archivos de medios.

## Audio y video

Desde el editor se graba un clip de voz (AAC/M4A, máximo 10 minutos) y se adjunta un video de galería o cámara. El audio se guarda en `media/{noteId}/{attachmentId}.m4a` y el video conserva su extensión, con miniatura `{attachmentId}_thumb.jpg` si se puede extraer. Un clip de audio muestra play/pausa y duración; el video se reproduce en la nota o a pantalla completa. Solo hay un reproductor activo. El micrófono se pide al grabar; si se deniega, aparece el aviso y se puede seguir escribiendo. Un video de más de 80 MB o de más de 3 minutos no se adjunta.

## Exportar

Desde el menú del editor o de la tarjeta se exporta una nota a PNG o PDF. El PDF es A4, con texto seleccionable, tablas e imágenes. El PNG captura la hoja a 1080 px de ancho y se parte si supera unos 8000 px de alto. El archivo sale por la hoja de compartir de Android. Exportar no cambia la nota ni `updatedAt`.

## Cierre de v1

El icono del launcher es una hoja de cuaderno cuadriculada. Al abrir, la app muestra la carga de la base; si no puede abrirla, enseña el error. Borrar una nota pide confirmación y deja un aviso «Nota eliminada» con Deshacer. Si el aviso se cierra sin deshacer, se borran también los archivos de esa nota. Al arrancar se barren medios huérfanos. Ajustes abre Acerca de, con la versión y las licencias (MPL-2.0 del editor y SIL de las fuentes). En debug, si el cuaderno está vacío, se crean tres notas de demostración.
