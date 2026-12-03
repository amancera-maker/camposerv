class Evidencia {
  static const String antes = 'Antes';
  static const String despues = 'Despues';

  final String id;
  final String ordenId;
  final String etiqueta;
  final String storagePath;
  final DateTime? createdAt;

  const Evidencia({
    required this.id,
    required this.ordenId,
    required this.etiqueta,
    required this.storagePath,
    this.createdAt,
  });

  factory Evidencia.fromMap(Map<String, dynamic> map) {
    final created = map['created_at'] as String?;
    return Evidencia(
      id: map['id'].toString(),
      ordenId: map['orden_id'].toString(),
      etiqueta: map['etiqueta'] as String,
      storagePath: map['storage_path'] as String,
      createdAt: created == null ? null : DateTime.tryParse(created),
    );
  }
}
