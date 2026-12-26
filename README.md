# Cuaderno

App de notas con capacidad para formato enriquecido de texto (listas, plegables, tablas, etc.), para adjuntar contenido multimedia (audio, imagenes, videos, enlaces web) y para compartir apuntes en formato png y PDF.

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

## Editor

El editor permite una nota simple asi como una nota con formato enriquecido, se puede agregar diferentes tamaños de titulo, tipos de fuente, colores de pagina, listas, plegables, tablas, imagenes, audios, videos, enlaces web. Para construir el editor se uso la libreria AppFlowy Editor (MPL-2.0) y para las tipografias disponibles se uso Google Fonts, las atribuciones de derechos de autor para cada fuente se puede encontrar en Ajustes.

## Organización

Se permite organizar las notas registradas por color de pagina, categoria, tipo. se permite asi mismo crear categorias propias al usuario y gestionarlas. Si por alguna razon se borra una categoria, las notas que estaban asignadas a esta categoria pasan a la categoria general.

## Imágenes y enlaces

El usuario puede agregar una imagen en las notas mediante el selector de medios del dispositivo o tomando una imagen con la camara, la imagen al insertarse en la nota se reescala a JPEG con 2048 de largo y un maximo de 15 MB. Si la imagen de la nota se tomo con la camara dentro de la nota al borrarse la nota tambien se borrara la imagen del dispositivo.

## Audio y video

El usuario puede grabar un audio dentro de la nota, el audio se adjunta a modo de widget de nota de voz con los botones estandar para su reproduccion y pausa, la primera vez que se grabe un audio la app solicitara permiso para acceder al microfono, el formato con el que se codifica los audios de la app es AAC/M4A y tienen una duracion maxima de 10 minutos. El manejo de videos es el mismo que el manejo de imagenes, se puede seleccionar uno con el selector de medios del dispositivo o grabar en ese momento uno con la camara desde la misma nota, el limite para la grabacion de videos es de 80 MB o 3 minutos, la app intentara agregar una miniatura al video en la nota, el video se podra reproducir como video embebido desde la nota o amplificandolo con el boton respectivo.

## Exportar

Se puede exportar las notas en formato PDF o png, la exportacion se puede iniciar desde el editor de la nota o desde la lista de notas. El PNG captura la hoja a 1080 px de ancho y se parte si supera unos 8000 px de alto. para completar el proceso de compartir la app usara el mecanismo propio del sistema operativo del telefono.


# Miscelanea

La app no esta publicada en ninguna tienda, por tanto no preste atencion a si cumple con las politicas (permisos, comportamiento, metadatos) de google. Cualquiera es libre de hacer un fork de ella, modificarla, mejorarla con total confianza, de hacerlo les agradecere si atribuyen la colaboracion.

---


Notes app with the capacity for rich text format (lists, folds, tables, etc.), to attach multimedia content (audio, images, videos, web links) and to share notes in png and PDF formats.

## Requirements

- Flutter 3.44 or higher (Dart 3.12)
- JDK 17 (the system's Java 25 does not come with `javac`)
- Android SDK with `minSdk 26`
- An Android phone or emulator

## Boot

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

## Editor

The editor allows a simple note as well as a note with a rich format, you can add different title sizes, font types, page colors, lists, foldables, tables, images, audios, videos, web links. To build the editor, the AppFlowy Editor library (MPL-2.0) was used and Google Fonts was used for the available fonts. Copyright attributions for each font can be found in Settings.

## Organization

It is allowed to organize the recorded notes by page color, category, type. It is also allowed to create categories specific to the user and manage them. If for some reason a category is deleted, the notes that were assigned to this category are moved to the general category.

## Images and links

The user can add an image to the notes using the device's media selector or by taking an image with the camera, the image when inserted into the note is rescaled to JPEG with 2048 length and a maximum of 15 MB. If the image of the note was taken with the camera inside the note, deleting the note will also delete the image from the device.

## Audio and video

The user can record an audio within the note, the audio is attached as a voice note widget with the standard buttons for playback and pause, the first time an audio is recorded the app will request permission to access the microphone, The format with which the app's audios are encoded is AAC/M4A and have a maximum duration of 10 minutes. Video management is the same as image management, you can select one with the device's media selector or record one with the camera at that moment from the same note, the limit for video recording is 80 MB or 3 minutes, the app will try to add a thumbnail to the video in the note, the video can be played as an embedded video from the note or by amplifying it with the respective button.

## Export

You can export the notes in PDF or png format, the export can be started from the note editor or from the notes list. The PNG captures the sheet at 1080 px wide and splits if it exceeds about 8000 px high. To complete the process of sharing the app, it will use the mechanism of the phone's operating system.


# Miscellaneous

The app is not published in any store, so do not pay attention to whether it complies with Google policies (permissions, behavior, metadata). Anyone is free to fork it, modify it, improve it with complete confidence, if they do so I will thank them if they attribute the collaboration.
