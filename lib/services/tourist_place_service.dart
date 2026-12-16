import 'dart:math' as math;

import '../models/gps_metadata.dart';

/// Lugar turístico con coordenadas aproximadas (WGS-84).
class TouristPlace {
  const TouristPlace({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.photoTip,
  });

  final String name;
  final double latitude;
  final double longitude;

  /// Sugerencia de foto que se muestra en el letrero AR.
  final String photoTip;
}

/// Resultado de la regla de negocio: lugar más cercano y qué hacer.
class TouristRecommendation {
  const TouristRecommendation({
    required this.place,
    required this.distanceKm,
    required this.message,
  });

  final TouristPlace place;
  final double distanceKm;
  final String message;

  String get formattedDistance => distanceKm < 1
      ? '${(distanceKm * 1000).round()} m'
      : '${distanceKm.toStringAsFixed(1)} km';
}

/// Regla de negocio propia de PHOTOMANIA: con la ubicación GPS calcula el
/// lugar turístico más cercano (fórmula de Haversine) y lo clasifica por
/// distancia para recomendar una acción al usuario.
class TouristPlaceService {
  const TouristPlaceService();

  /// Coordenadas aproximadas, tomadas de mapas públicos. Se pueden afinar.
  static const List<TouristPlace> places = [
    TouristPlace(
      name: 'El Panecillo',
      latitude: -0.2297,
      longitude: -78.5181,
      photoTip: 'Foto con la Virgen y Quito de fondo',
    ),
    TouristPlace(
      name: 'Estadio Atahualpa',
      latitude: -0.1770,
      longitude: -78.4767,
      photoTip: 'Ponte el sombrero y celebra un gol',
    ),
    TouristPlace(
      name: 'Cascada de Peguche',
      latitude: 0.2437,
      longitude: -78.2461,
      photoTip: 'Encuadra la caída de agua detrás de ti',
    ),
    TouristPlace(
      name: 'Mitad del Mundo',
      latitude: -0.0022,
      longitude: -78.4558,
      photoTip: 'Un pie en cada hemisferio',
    ),
  ];

  /// Umbrales de la clasificación (en kilómetros).
  static const double hereKm = 0.5;
  static const double walkKm = 3.0;
  static const double tripKm = 30.0;

  TouristRecommendation? recommend(GpsMetadata? gps) {
    if (gps == null) return null;
    TouristPlace? best;
    var bestKm = double.infinity;
    for (final place in places) {
      final km = distanceKm(
        gps.latitude,
        gps.longitude,
        place.latitude,
        place.longitude,
      );
      if (km < bestKm) {
        bestKm = km;
        best = place;
      }
    }
    if (best == null) return null;

    final String message;
    if (bestKm <= hereKm) {
      message = '¡Estás aquí! ${best.photoTip}';
    } else if (bestKm <= walkKm) {
      message = 'Muy cerca: puedes ir caminando';
    } else if (bestKm <= tripKm) {
      message = 'A un viaje corto en auto o bus';
    } else {
      message = 'Lejos: planifica tu visita';
    }
    return TouristRecommendation(
      place: best,
      distanceKm: bestKm,
      message: message,
    );
  }

  /// Distancia sobre la superficie terrestre (Haversine), en km.
  static double distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371.0;
    double rad(double deg) => deg * math.pi / 180.0;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}
