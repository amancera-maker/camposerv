import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import '../models/evidencia.dart';
import '../models/orden.dart';
import '../utils/errors.dart';
import '../utils/formatters.dart';

class OrdenesService {
  SupabaseClient get _client => Supabase.instance.client;

  static const String _selectOrden = '*, plantas(*)';

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const AppException('Tu sesión expiró. Inicia sesión de nuevo.');
    }
    return id;
  }

  /// Órdenes abiertas (ASIGNADA, EN_SITIO) del técnico, por fecha programada.
  Future<List<Orden>> listarAbiertas() async {
    final data = await _client
        .from('ordenes')
        .select(_selectOrden)
        .eq('tecnico_id', _uid)
        .inFilter('estado', EstadoOrden.abiertas)
        .order('fecha_programada', ascending: true);
    return (data as List)
        .map((e) => Orden.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<Orden> obtener(String ordenId) async {
    final data = await _client
        .from('ordenes')
        .select(_selectOrden)
        .eq('id', ordenId)
        .eq('tecnico_id', _uid)
        .maybeSingle();
    if (data == null) {
      throw const AppException('No se encontró la orden.');
    }
    return Orden.fromMap(data);
  }

  /// Check-in (HU-08): ASIGNADA -> EN_SITIO con coordenadas y hora UTC.
  Future<Orden> registrarLlegada({
    required String ordenId,
    required double lat,
    required double lng,
  }) async {
    final rows = await _client
        .from('ordenes')
        .update({
          'estado': EstadoOrden.enSitio,
          'hora_llegada': nowUtcIso(),
          'lat_llegada': lat,
          'lng_llegada': lng,
        })
        .eq('id', ordenId)
        .eq('tecnico_id', _uid)
        .eq('estado', EstadoOrden.asignada)
        .select(_selectOrden);
    if ((rows as List).isEmpty) {
      throw const AppException(
        'No se pudo registrar la llegada. La orden ya cambió de estado; actualiza la lista.',
      );
    }
    return Orden.fromMap(rows.first);
  }

  Future<List<Evidencia>> listarEvidencias(String ordenId) async {
    final data = await _client
        .from('evidencias')
        .select()
        .eq('orden_id', ordenId)
        .order('created_at', ascending: false);
    return (data as List)
        .map((e) => Evidencia.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  /// Sube la foto a Storage e inserta la fila en `evidencias`.
  /// Si ya existía una foto con la misma etiqueta, se reemplaza (best-effort).
  Future<Evidencia> subirEvidencia({
    required String ordenId,
    required String etiqueta,
    required Uint8List bytes,
  }) async {
    final storage = _client.storage.from(AppConfig.evidenciasBucket);
    final previas = (await listarEvidencias(
      ordenId,
    )).where((e) => e.etiqueta == etiqueta).toList();

    final path =
        '$ordenId/${etiqueta.toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await storage.uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false),
    );

    Evidencia nueva;
    try {
      final row = await _client
          .from('evidencias')
          .insert({
            'orden_id': ordenId,
            'etiqueta': etiqueta,
            'storage_path': path,
          })
          .select()
          .single();
      nueva = Evidencia.fromMap(row);
    } catch (e) {
      // No dejar archivos huérfanos si falla el registro en la tabla.
      try {
        await storage.remove([path]);
      } catch (_) {}
      rethrow;
    }

    // Limpieza de fotos reemplazadas (puede fallar por RLS; no es crítico).
    for (final vieja in previas) {
      try {
        await _client.from('evidencias').delete().eq('id', vieja.id);
        await storage.remove([vieja.storagePath]);
      } catch (_) {}
    }
    return nueva;
  }

  Future<String?> urlFirmada(String storagePath) async {
    try {
      return await _client.storage
          .from(AppConfig.evidenciasBucket)
          .createSignedUrl(storagePath, 3600);
    } catch (_) {
      return null;
    }
  }

  /// Cierre (HU-09): EN_SITIO -> COMPLETADA con notas y hora UTC.
  Future<Orden> cerrarOrden({
    required String ordenId,
    required String notas,
  }) async {
    final texto = notas.trim();
    if (texto.isEmpty) {
      throw const AppException('Escribe las notas del servicio para cerrar.');
    }

    final evidencias = await listarEvidencias(ordenId);
    final etiquetas = evidencias.map((e) => e.etiqueta).toSet();
    if (!etiquetas.contains(Evidencia.antes) ||
        !etiquetas.contains(Evidencia.despues)) {
      throw const AppException(
        'Debes subir la foto Antes y la foto Después para cerrar.',
      );
    }

    final rows = await _client
        .from('ordenes')
        .update({
          'estado': EstadoOrden.completada,
          'hora_cierre': nowUtcIso(),
          'notas': texto,
        })
        .eq('id', ordenId)
        .eq('tecnico_id', _uid)
        .eq('estado', EstadoOrden.enSitio)
        .select(_selectOrden);
    if ((rows as List).isEmpty) {
      throw const AppException(
        'No se pudo cerrar la orden. Verifica que siga En sitio.',
      );
    }
    return Orden.fromMap(rows.first);
  }
}

