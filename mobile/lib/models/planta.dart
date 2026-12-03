import '../config.dart';

class Planta {
  final String id;
  final String nombre;
  final String? cliente;
  final String? correoContacto;
  final String? direccion;
  final double? latitud;
  final double? longitud;
  final int geocercaMetros;

  const Planta({
    required this.id,
    required this.nombre,
    this.cliente,
    this.correoContacto,
    this.direccion,
    this.latitud,
    this.longitud,
    this.geocercaMetros = AppConfig.geocercaDefaultMetros,
  });

  bool get tieneCoordenadas => latitud != null && longitud != null;

  factory Planta.fromMap(Map<String, dynamic> map) {
    return Planta(
      id: map['id'].toString(),
      nombre: (map['nombre'] as String?) ?? 'Planta sin nombre',
      cliente: map['cliente'] as String?,
      correoContacto: map['correo_contacto'] as String?,
      direccion: map['direccion'] as String?,
      latitud: (map['latitud'] as num?)?.toDouble(),
      longitud: (map['longitud'] as num?)?.toDouble(),
      geocercaMetros:
          (map['geocerca_metros'] as num?)?.toInt() ??
          AppConfig.geocercaDefaultMetros,
    );
  }
}
