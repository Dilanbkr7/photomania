<div align="center">

# 📸 PHOTOMANIA

### Fotografía turística con realidad aumentada, accesorios y GPS

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14%2B-0175C2?logo=dart&logoColor=white)
![Android](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white)
![Tests](https://img.shields.io/badge/tests-12%20passing-brightgreen)

**Encuadra · Decora · Geolocaliza · Guarda**

</div>

---

## 👤 Integrantes y aportes

| Integrante | Aporte concreto | Evidencia |
|---|---|---|
| Dilan Obando (Dilanbkr7) | Accesorios AR, letrero turístico con GPS, selección táctil, corrección de cámara, pruebas y documentación | `lib/services/tourist_place_service.dart`, `lib/ar/ar_object_painter.dart`, `lib/models/ar_object.dart`, `lib/widgets/ar_interactive_stage.dart`, `test/widget_test.dart` / commits del repositorio |

Proyecto base: [fotos_ar_flutter](https://github.com/jzaldumbide/fotos_ar_flutter) del Ing. Juan Pablo Zaldumbide (cámara, sensores, motor AR, EXIF y almacenamiento).

## 🎯 Problema

Un turista que visita Quito y sus alrededores toma fotos "planas" y no sabe qué lugares turísticos tiene cerca. Las apps de cámara no lo orientan ni guardan el contexto del lugar.

## 💡 Propuesta de valor

PHOTOMANIA convierte la cámara en una guía turística divertida:

- Un **letrero AR en 3D** le dice al usuario cuál es el lugar turístico más cercano, a qué distancia está y qué le conviene hacer.
- **Accesorios** (gafas, barba y bigote, parche pirata, corona, sombrero vaquero) para fotos de recuerdo.
- La foto se guarda con la **ubicación GPS en el EXIF**.

### Alternativas comparadas

| Alternativa | Ventaja | Por qué no |
|---|---|---|
| Lista de lugares en una pantalla aparte | Simple | El usuario deja de mirar la cámara |
| ARCore con anclaje en superficies | AR más realista | Más dependencias, no todos los teléfonos lo soportan |
| **AR por sensores sobre la cámara (elegida)** | Funciona en cualquier Android con cámara y sensores | No ancla objetos a superficies físicas |

## ✨ Innovación (qué se agregó al proyecto base)

| Funcionalidad nueva | Cómo opera | Por qué es útil |
|---|---|---|
| 🪧 Letrero turístico AR | Calcula con Haversine la distancia a cada lugar, elige el más cercano y lo clasifica | Orienta al turista sin salir de la cámara |
| 🕶️ 5 accesorios | Dibujados con vectores (`CustomPainter`), se mueven, escalan y rotan | Fotos de recuerdo personalizadas |
| 👆 Selección por forma | El toque se convierte al sistema rotado del objeto y se compara con su caja | Antes, objetos anchos no se podían tocar por los extremos |
| 📷 Cámara al reanudar | La cámara se reinicia al volver a la app | Antes quedaba apagada tras minimizar o aceptar el permiso del GPS |

### Regla de negocio propia

| Distancia al lugar más cercano | Recomendación |
|---|---|
| ≤ 0,5 km | ¡Estás aquí! + sugerencia de foto |
| ≤ 3 km | Muy cerca: puedes ir caminando |
| ≤ 30 km | A un viaje corto en auto o bus |
| > 30 km | Lejos: planifica tu visita |

Lugares: El Panecillo, Estadio Atahualpa, Cascada de Peguche y Mitad del Mundo (coordenadas aproximadas).

## 🧭 ¿Qué es la realidad aumentada aquí?

La realidad aumentada mezcla objetos digitales con la imagen real de la cámara en tiempo real.

1. **Cámara:** `camera` muestra la vista en vivo.
2. **Sensores:** el acelerómetro da la inclinación (pitch y roll) y el giroscopio el giro horizontal (yaw), con suavizado.
3. **Proyección 3D:** los objetos se rotan y se proyectan en perspectiva (`ar_3d_math.dart`, `Matrix4`), así que giran al mover el teléfono.
4. **Foto final:** la escena se dibuja en una capa PNG transparente y se compone sobre la foto en un isolate.

> Alcance: es AR basada en sensores y superposición. No usa ARCore/ARKit ni detecta superficies, y no hay seguimiento facial: los accesorios se colocan a mano.

## 🏗️ Arquitectura

```mermaid
flowchart TD
    U[Usuario] --> CAM[Pantalla Cámara AR]
    CAM --> ED[Editor]
    ED --> GAL[Galería y Detalle]
    S[Acelerómetro y giroscopio] --> SS[ArSensorService]
    G[GPS] --> LS[LocationService]
    LS --> TP[TouristPlaceService\nregla de negocio]
    SS --> P[ArScenePainter\naccesorios y letrero 3D]
    TP --> P
    P --> CAM
    ED --> R[ArOverlayRenderer\ncapa PNG]
    R --> PP[PhotoProcessorService\nJPEG + EXIF GPS]
    PP --> ST[PhotoStorageService\napp y álbum]
    ST --> GAL
```

| Carpeta | Responsabilidad |
|---|---|
| `models/` | Catálogo de objetos y accesorios, metadatos GPS, foto guardada |
| `ar/` | Matemática 3D y dibujo de cada objeto |
| `services/` | Sensores, GPS, lugares turísticos, renderizado, procesamiento y almacenamiento |
| `screens/` | Cámara AR, Editor, Galería, Detalle |
| `widgets/` | Catálogo, gestos, controles, indicador GPS |

## 🧩 Decisiones técnicas

| Decisión | Alternativas | Elección | Consecuencia |
|---|---|---|---|
| Accesorios | Imágenes PNG o vectores | Vectores con `CustomPainter` | Nítidos a cualquier tamaño, sin assets; dibujarlos lleva más código |
| Selección táctil | Círculo fijo o caja por forma rotada | Caja por forma | Objetos anchos se seleccionan bien; cada tipo define su `hitWidth`/`hitHeight` |
| Lugar cercano | API de lugares o lista local | Lista local + Haversine | Funciona sin internet; hay que mantener la lista a mano |

## 🛠️ Tecnologías

| Paquete / herramienta | Uso |
|---|---|
| Flutter + Dart | Framework y lenguaje |
| `camera` | Vista en vivo y captura |
| `sensors_plus` | Acelerómetro y giroscopio |
| `geolocator` | GPS y permisos |
| `image` | Composición y EXIF |
| `image_picker` | Importar fotos |
| `gal` | Guardar en el álbum |
| `path_provider`, `path`, `intl` | Archivos y fechas |
| `material_ui` | Interfaz Material |
| `flutter_test` | Pruebas automáticas |

## 🚀 Instalación y ejecución (Windows CMD)

```
git clone https://github.com/Dilanbkr7/photomania.git
cd photomania
flutter pub get
flutter analyze
flutter test
flutter run
```

Generar e instalar la APK con el teléfono conectado por USB y la depuración USB activada:

```
flutter build apk --release
flutter install
```

APK: `build\app\outputs\flutter-apk\app-release.apk` <!-- TODO: enlace a GitHub Releases -->

## 📱 Capturas reales

<!-- TODO: capturas del teléfono -->
| Cámara AR con letrero | Accesorios | Editor | Galería |
|---|---|---|---|
| ![](docs/capturas/camara.jpg) | ![](docs/capturas/accesorios.jpg) | ![](docs/capturas/editor.jpg) | ![](docs/capturas/galeria.jpg) |

🎬 Video: <!-- TODO: enlace al video de 3 a 5 minutos -->

## 🧪 Pruebas

### Automáticas

`flutter test`: 12 pruebas pasan (matemática 3D, composición y EXIF, renderizado, catálogo, accesorios, selección rotada y regla de lugares turísticos).

### En dispositivo físico

<!-- TODO: completar con lo observado en el teléfono -->
| # | Tipo | Entrada | Resultado esperado | Resultado observado | Corrección |
|---|---|---|---|---|---|
| 1 | Normal | Colocar sombrero y gafas, mover, escalar, capturar y guardar | Foto con accesorios en la Galería | | |
| 2 | Normal | GPS activo, agregar letrero turístico | Muestra lugar más cercano y distancia | | |
| 3 | Normal | Abrir foto → Metadatos | Coordenadas GPS visibles | | |
| 4 | Error | Negar permiso de ubicación | Letrero "Buscando GPS…", foto sin coordenadas | | |
| 5 | Error | Minimizar la app y volver | La cámara se reactiva | | |

## 🤖 Uso de inteligencia artificial

| Consulta o problema | Evaluación | Decisión | Validación |
|---|---|---|---|
| Auditar el proyecto base | Encontró que la cámara no volvía al reanudar la app | Aceptada: se corrigió `didChangeAppLifecycleState` | Prueba 5 en el teléfono |
| Crear los accesorios | Propuso PNG o vectores | Se descartaron las imágenes PNG y se eligieron vectores, como la Corona del proyecto base | 3 pruebas automáticas de accesorios |
| Agregar funcionalidad AR con GPS | Propuso el letrero turístico con Haversine | Aceptada; coordenadas marcadas como aproximadas | 4 pruebas automáticas + prueba 2 |

## ⚠️ Limitaciones y mejoras futuras

- La AR no ancla objetos a superficies ni detecta caras.
- La vista previa y la capa AR no tienen exactamente la misma proporción; los objetos pueden desplazarse un poco en la foto final.
- Coordenadas de lugares aproximadas y lista fija.
- Futuro: escenarios turísticos (fondos), brújula para señalar la dirección del lugar y más lugares desde una API.

## 📚 Qué aprendí para la prueba

Widgets Stateless y Stateful, `setState`, navegación, `async`/`await`, permisos, sensores, GPS, isolates con `compute`, `CustomPainter`, pruebas con `flutter_test`, Git y generación de APK.
