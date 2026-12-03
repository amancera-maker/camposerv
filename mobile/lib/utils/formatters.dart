import 'package:intl/intl.dart';

/// Zona horaria operativa: America/Chihuahua (UTC-6 todo el año desde 2022,
/// sin horario de verano). Los valores se guardan siempre en UTC (ISO 8601) y
/// solo se convierten para mostrarlos.
const Duration kChihuahuaOffset = Duration(hours: 6);

/// Fecha/hora actual en UTC, en formato ISO 8601 con sufijo `Z`, para guardar.
String nowUtcIso() => DateTime.now().toUtc().toIso8601String();

/// Convierte un instante UTC a "hora de pared" de Chihuahua.
DateTime toChihuahua(DateTime instante) =>
    instante.toUtc().subtract(kChihuahuaOffset);

final DateFormat _fechaFmt = DateFormat('dd/MM/yyyy', 'es_MX');
final DateFormat _fechaHoraFmt = DateFormat('dd/MM/yyyy HH:mm', 'es_MX');

/// Formatea `fecha_programada` (date `yyyy-MM-dd` o timestamp) como dd/MM/yyyy.
/// Si el valor incluye hora, también se muestra HH:mm (hora de Chihuahua).
String formatFechaProgramada(String? raw) {
  if (raw == null || raw.isEmpty) return 'Sin fecha';
  final soloFecha = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw);
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  if (soloFecha) return _fechaFmt.format(parsed);
  final local = parsed.isUtc ? toChihuahua(parsed) : parsed;
  return _fechaHoraFmt.format(local);
}

/// Formatea un instante (UTC) en hora de Chihuahua: dd/MM/yyyy HH:mm.
String formatInstante(DateTime? instante) {
  if (instante == null) return '—';
  return _fechaHoraFmt.format(toChihuahua(instante));
}

String formatTemp(double? t) => t == null ? '—' : '${t.round()}°C';

String formatPorcentaje(double? p) {
  if (p == null) return '—';
  // La probabilidad de lluvia se almacena en escala 0-100.
  return '${p.round()}%';
}

String formatDistancia(double metros) {
  if (metros >= 1000) return '${(metros / 1000).toStringAsFixed(2)} km';
  return '${metros.round()} m';
}
