import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fotos_ar_flutter/ar/ar_3d_math.dart';
import 'package:fotos_ar_flutter/models/ar_object.dart';
import 'package:fotos_ar_flutter/models/gps_metadata.dart';
import 'package:fotos_ar_flutter/services/ar_overlay_renderer.dart';
import 'package:fotos_ar_flutter/services/photo_processor_service.dart';
import 'package:fotos_ar_flutter/services/tourist_place_service.dart';
import 'package:fotos_ar_flutter/widgets/ar_catalog_bar.dart';
import 'package:fotos_ar_flutter/widgets/ar_interactive_stage.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

Uint8List _createDarkPhoto({int width = 120, int height = 90}) {
  final image = img.Image(width: width, height: height);
  img.fill(image, color: img.ColorRgb8(20, 24, 34));
  return Uint8List.fromList(img.encodeJpg(image, quality: 98));
}

Uint8List _createCenterCyanOverlayPng({int width = 120, int height = 90}) {
  final overlay = img.Image(width: width, height: height, numChannels: 4);
  img.fill(overlay, color: img.ColorRgba8(0, 0, 0, 0));
  img.fillRect(
    overlay,
    x1: 45,
    y1: 30,
    x2: 75,
    y2: 60,
    color: img.ColorRgba8(0, 229, 255, 255),
  );
  return Uint8List.fromList(img.encodePng(overlay));
}

void main() {
  const processor = PhotoProcessorService();
  const renderer = ArOverlayRenderer();

  group('Ar3dMath', () {
    test('preserves vector length under 3D Euler rotations and applies perspective', () {
      const v = Vec3(1.0, 0.5, -0.75);
      final rotated = Ar3dMath.rotateEuler(v, pitch: 0.6, yaw: 1.1, roll: -0.4);
      expect(rotated.length, closeTo(v.length, 1e-6));

      final nearProj = Ar3dMath.projectPerspective(
        const Vec3(1, 0, 1.5),
        origin: Offset.zero,
        scale: 100,
      );
      final farProj = Ar3dMath.projectPerspective(
        const Vec3(1, 0, -1.5),
        origin: Offset.zero,
        scale: 100,
      );
      expect(nearProj.dx, greaterThan(farProj.dx));
    });
  });

  group('PhotoProcessorService AR Compositing & EXIF', () {
    test('composites transparent AR PNG onto JPEG and round-trips GPS + AR EXIF metadata', () {
      final baseJpeg = _createDarkPhoto();
      final overlayPng = _createCenterCyanOverlayPng();
      final gps = GpsMetadata(
        latitude: -0.180653,
        longitude: -78.467834,
        altitude: 2850.5,
        accuracy: 3.8,
        timestampUtc: DateTime.utc(2026, 12, 10, 16, 0, 0),
      );

      final resultBytes = processor.compositeAndEmbedMetadataSync(
        sourceBytes: baseJpeg,
        overlayPngBytes: overlayPng,
        arObjectLabels: const ['Cubo 3D', 'Saturno 3D'],
        gps: gps,
        sensorPitchDeg: 12.4,
        sensorRollDeg: -3.2,
        note: 'Prueba AR Quito',
        capturedAt: DateTime(2026, 12, 10, 11, 0, 0),
      );

      final decoded = img.decodeJpg(resultBytes)!;
      // Center pixel should show composited cyan AR object.
      final center = decoded.getPixel(60, 45);
      expect(center.g, greaterThan(190));
      expect(center.b, greaterThan(210));
      expect(center.r, lessThan(40));

      // Corner pixel should remain untouched dark background.
      final corner = decoded.getPixel(5, 5);
      expect(corner.r, lessThan(45));
      expect(corner.g, lessThan(45));
      expect(corner.b, lessThan(55));

      // EXIF metadata should preserve GPS + AR telemetry.
      final exif = processor.readMetadataFromBytes(resultBytes);
      expect(exif.hasGps, isTrue);
      expect(exif.gps!.latitude, closeTo(-0.180653, 0.00001));
      expect(exif.gps!.longitude, closeTo(-78.467834, 0.00001));
      expect(exif.gps!.altitude, closeTo(2850.5, 0.05));
      expect(exif.arObjects, ['Cubo 3D', 'Saturno 3D']);
      expect(exif.sensorPitchDeg, closeTo(12.4, 0.15));
      expect(exif.sensorRollDeg, closeTo(-3.2, 0.15));
      expect(exif.note, 'Prueba AR Quito');
      expect(exif.software, PhotoProcessorService.appSoftwareName);
    });
  });

  group('ArOverlayRenderer & UI Widgets', () {
    testWidgets(
      'ArOverlayRenderer rasterizes every AR object type (objects 3D + accesorios) to valid PNG bytes',
      (tester) async {
        await tester.runAsync(() async {
          final objects = [
            for (var i = 0; i < ArObjectType.values.length; i++)
              PlacedArObject(
                instanceId: 'obj_$i',
                type: ArObjectType.values[i],
                normalizedX: 0.2 + (i % 4) * 0.2,
                normalizedY: 0.3 + (i ~/ 4) * 0.4,
                scale: 0.85,
                rotationZ: i * math.pi / 12,
              ),
          ];

          final png = await renderer.renderOverlayPng(
            targetWidth: 320,
            targetHeight: 240,
            objects: objects,
            orientation: const ArOrientation(pitch: 0.2, yaw: 0.3, roll: -0.1),
            animationPhase: 0.25,
            gps: const GpsMetadata(latitude: -0.18, longitude: -78.46),
            includePlaneGrid: true,
          );

          expect(png, isNotNull);
          expect(png!.length, greaterThan(500));
          final decoded = img.decodePng(png);
          expect(decoded, isNotNull);
          expect(decoded!.width, 320);
          expect(decoded.height, 240);
        });
      },
    );

    testWidgets('ArCatalogBar triggers adding selected AR object type', (
      tester,
    ) async {
      ArObjectType? added;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArCatalogBar(
              onAddObject: (type) => added = type,
              activeTypes: const {ArObjectType.holoCube},
            ),
          ),
        ),
      );

      expect(find.text('Cubo 3D'), findsOneWidget);
      expect(find.text('Saturno 3D'), findsOneWidget);

      // Saturno quedó más a la derecha: desplazar el catálogo hasta verlo.
      await tester.ensureVisible(find.text('Saturno 3D'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Saturno 3D'));
      await tester.pump();

      expect(added, ArObjectType.saturn);
    });

    testWidgets('ArInteractiveStage renders and selects placed AR objects', (
      tester,
    ) async {
      String? selectedId;
      const obj = PlacedArObject(
        instanceId: 'cube_1',
        type: ArObjectType.holoCube,
        normalizedX: 0.5,
        normalizedY: 0.5,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 300,
              height: 400,
              child: ArInteractiveStage(
                objects: const [obj],
                orientation: const ArOrientation(),
                animationPhase: 0.1,
                selectedInstanceId: selectedId,
                onSelect: (id) => selectedId = id,
                onUpdateObject: (_) {},
                showPlaneGrid: true,
              ),
            ),
          ),
        ),
      );

      await tester.tapAt(const Offset(150, 200));
      await tester.pump();

      expect(selectedId, 'cube_1');
    });
  });

  group('Accesorios PHOTOMANIA', () {
    test('el catálogo incluye los cinco accesorios objetivo', () {
      final accessories = ArObjectType.values.where((t) => t.isAccessory);
      final labels = accessories.map((t) => t.label).toSet();
      expect(
        labels,
        containsAll([
          'Gafas',
          'Barba y bigote',
          'Parche pirata',
          'Corona',
          'Sombrero vaquero',
        ]),
      );
      // Letrero turístico primero y luego los accesorios.
      expect(ArCatalogBar.orderedTypes.first, ArObjectType.touristSign);
      expect(
        ArCatalogBar.orderedTypes
            .skip(1)
            .take(accessories.length)
            .every((t) => t.isAccessory),
        isTrue,
      );
    });

    testWidgets('se puede añadir el sombrero vaquero desde el catálogo', (
      tester,
    ) async {
      ArObjectType? added;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ArCatalogBar(onAddObject: (type) => added = type),
          ),
        ),
      );
      await tester.tap(find.text('Sombrero vaquero'));
      await tester.pump();
      expect(added, ArObjectType.cowboyHat);
    });

    testWidgets(
      'las gafas giradas se seleccionan desde su extremo y no fuera de su forma',
      (tester) async {
        String? selectedId = 'none';
        // Gafas giradas 90°: quedan verticales en pantalla.
        const glasses = PlacedArObject(
          instanceId: 'glasses_1',
          type: ArObjectType.glasses,
          normalizedX: 0.5,
          normalizedY: 0.5,
          scale: 2.0,
          rotationZ: math.pi / 2,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 400,
                child: ArInteractiveStage(
                  objects: const [glasses],
                  orientation: const ArOrientation(),
                  animationPhase: 0,
                  selectedInstanceId: null,
                  onSelect: (id) => selectedId = id,
                  onUpdateObject: (_) {},
                  applyParallax: false,
                ),
              ),
            ),
          ),
        );

        // Tamaño base = 400 * 0.27 * 2.0 = 216 px; zona táctil 1.05 x 0.42.
        // Extremo superior de las gafas verticales (~100 px sobre el centro).
        await tester.tapAt(const Offset(200, 200 - 100));
        await tester.pump();
        expect(selectedId, 'glasses_1');

        // A 90 px a la derecha del centro queda fuera de la forma girada.
        await tester.tapAt(const Offset(200 + 90, 200));
        await tester.pump();
        expect(selectedId, isNull);
      },
    );
  });

  group('Regla de negocio: lugar turístico más cercano', () {
    const service = TouristPlaceService();

    test('sin GPS no hay recomendación (caso de error)', () {
      expect(service.recommend(null), isNull);
    });

    test('junto a El Panecillo dice que ya estás ahí', () {
      final rec = service.recommend(
        const GpsMetadata(latitude: -0.2299, longitude: -78.5180),
      )!;
      expect(rec.place.name, 'El Panecillo');
      expect(rec.distanceKm, lessThan(TouristPlaceService.hereKm));
      expect(rec.message, startsWith('¡Estás aquí!'));
    });

    test('desde el centro norte de Quito el más cercano es el estadio', () {
      final rec = service.recommend(
        const GpsMetadata(latitude: -0.1807, longitude: -78.4678),
      )!;
      expect(rec.place.name, 'Estadio Atahualpa');
      expect(rec.message, 'Muy cerca: puedes ir caminando');
    });

    test('Haversine: Panecillo a Mitad del Mundo ~26 km', () {
      final km = TouristPlaceService.distanceKm(
        -0.2297,
        -78.5181,
        -0.0022,
        -78.4558,
      );
      expect(km, closeTo(26.2, 1.0));
    });
  });
}
