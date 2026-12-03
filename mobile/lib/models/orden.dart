import 'planta.dart';

class EstadoOrden {
  static const String asignada = 'ASIGNADA';
  static const String enSitio = 'EN_SITIO';
  static const String completada = 'COMPLETADA';
  static const String cancelada = 'CANCELADA';

  /// Estados que se muestran en "Mis órdenes".
  static const List<String> abiertas = [asignada, enSitio];

  static String etiqueta(String estado) {
    switch (estado) {
      case asignada:
        return 'Asignada';
      case enSitio:
        return 'En sitio';
      case completada:
        return 'Completada';
      case cancelada:
        return 'Cancelada';
      default:
        return estado;
    }
  }
}

class Orden {
  final String id;
  final String folio;
  final String plantaId;
  final String? tecnicoId;
  final String? descripcion;

  /// Valor crudo tal como llega de Supabase (puede ser `date` o `timestamptz`).
  final String? fechaProgramada;
  final String estado;
  final double? tempMax;
  final double? tempMin;
  final double? probabilidadLluvia;
  final bool climaDisponible;
  final DateTime? horaLlegada;
  final double? latLlegada;
  final double? lngLlegada;
  final DateTime? horaCierre;
  final String? notas;
  final Planta? planta;

  const Orden({
    required this.id,
    required this.folio,
    required this.plantaId,
    required this.estado,
    this.tecnicoId,
    this.descripcion,
    this.fechaProgramada,
    this.tempMax,
    this.tempMin,
    this.probabilidadLluvia,
    this.climaDisponible = false,
    this.horaLlegada,
    this.latLlegada,
    this.lngLlegada,
    this.horaCierre,
    this.notas,
    this.planta,
  });

  bool get esAsignada => estado == EstadoOrden.asignada;
  bool get esEnSitio => estado == EstadoOrden.enSitio;
  bool get esCompletada => estado == EstadoOrden.completada;

  factory Orden.fromMap(Map<String, dynamic> map) {
    final plantaRaw = map['plantas'] ?? map['planta'];
    Planta? planta;
    if (plantaRaw is Map<String, dynamic>) {
      planta = Planta.fromMap(plantaRaw);
    } else if (plantaRaw is List &&
        plantaRaw.isNotEmpty &&
        plantaRaw.first is Map<String, dynamic>) {
      planta = Planta.fromMap(plantaRaw.first as Map<String, dynamic>);
    }

    DateTime? parseTs(dynamic v) =>
        v == null ? null : DateTime.tryParse(v.toString());

    return Orden(
      id: map['id'].toString(),
      folio: (map['folio'] ?? '').toString(),
      plantaId: map['planta_id'].toString(),
      tecnicoId: map['tecnico_id']?.toString(),
      descripcion: map['descripcion'] as String?,
      fechaProgramada: map['fecha_programada']?.toString(),
      estado: map['estado'] as String,
      tempMax: (map['temp_max'] as num?)?.toDouble(),
      tempMin: (map['temp_min'] as num?)?.toDouble(),
      probabilidadLluvia: (map['probabilidad_lluvia'] as num?)?.toDouble(),
      climaDisponible: (map['clima_disponible'] as bool?) ?? false,
      horaLlegada: parseTs(map['hora_llegada']),
      latLlegada: (map['lat_llegada'] as num?)?.toDouble(),
      lngLlegada: (map['lng_llegada'] as num?)?.toDouble(),
      horaCierre: parseTs(map['hora_cierre']),
      notas: map['notas'] as String?,
      planta: planta,
    );
  }
}
