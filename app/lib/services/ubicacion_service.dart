import 'package:geolocator/geolocator.dart';

/// Resultado de pedir la ubicación del usuario.
class Ubicacion {
  final double lat;
  final double lng;

  /// true si no se pudo obtener la ubicación real y se usa una por defecto.
  final bool aproximada;

  /// Por qué es aproximada (para mostrarlo en pantalla).
  final String? motivo;

  const Ubicacion(this.lat, this.lng, {this.aproximada = false, this.motivo});
}

class UbicacionService {
  /// Ubicación por defecto si el usuario no da permiso: centro de Culiacán.
  static const _defecto = (lat: 24.8091, lng: -107.3940, nombre: 'Culiacán');
  static String get ciudadPorDefecto => _defecto.nombre;

  static Ubicacion _porDefecto(String motivo) =>
      Ubicacion(_defecto.lat, _defecto.lng, aproximada: true, motivo: motivo);

  /// Pide permiso y obtiene la ubicación actual.
  /// Nunca lanza error: si algo falla regresa la ubicación por defecto.
  Future<Ubicacion> obtener() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return _porDefecto('La ubicación del dispositivo está apagada');
      }
      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        return _porDefecto('No se dio permiso de ubicación');
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return Ubicacion(pos.latitude, pos.longitude);
    } catch (_) {
      return _porDefecto('No se pudo obtener la ubicación');
    }
  }

  /// Distancia en km entre dos puntos.
  static double distanciaKm(double lat1, double lng1, double lat2, double lng2) =>
      Geolocator.distanceBetween(lat1, lng1, lat2, lng2) / 1000;
}
