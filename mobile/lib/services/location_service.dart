import 'package:geolocator/geolocator.dart';

enum PermisoUbicacion { concedido, servicioDesactivado, denegado, denegadoSiempre }

class LocationService {
  /// Verifica el GPS y solicita el permiso de ubicación si hace falta.
  Future<PermisoUbicacion> asegurarPermiso() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return PermisoUbicacion.servicioDesactivado;
    }
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    switch (permiso) {
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        return PermisoUbicacion.denegado;
      case LocationPermission.deniedForever:
        return PermisoUbicacion.denegadoSiempre;
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        return PermisoUbicacion.concedido;
    }
  }

  Future<Position> posicionActual() {
    return Geolocator.getCurrentPosition(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.best,
        timeLimit: const Duration(seconds: 20),
      ),
    );
  }

  Stream<Position> seguirPosicion() {
    return Geolocator.getPositionStream(
      locationSettings: AndroidSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 2,
        intervalDuration: const Duration(seconds: 3),
      ),
    );
  }

  double distanciaMetros(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) => Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
}
