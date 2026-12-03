import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../models/evidencia.dart';
import '../models/orden.dart';
import '../services/location_service.dart';
import '../services/navigation_service.dart';
import '../services/ordenes_service.dart';
import '../services/photo_service.dart';
import '../utils/errors.dart';
import '../utils/formatters.dart';
import '../widgets/big_button.dart';
import '../widgets/estado_chip.dart';
import '../widgets/photo_slot.dart';
import '../widgets/section_card.dart';

class OrdenDetalleScreen extends StatefulWidget {
  final Orden orden;
  const OrdenDetalleScreen({super.key, required this.orden});

  @override
  State<OrdenDetalleScreen> createState() => _OrdenDetalleScreenState();
}

class _OrdenDetalleScreenState extends State<OrdenDetalleScreen> {
  final _ordenes = OrdenesService();
  final _location = LocationService();
  final _photos = PhotoService();
  final _navegacion = NavigationService();
  final _notasCtrl = TextEditingController();

  late Orden _orden;

  // Ubicación / geocerca
  PermisoUbicacion? _permiso;
  Position? _posicion;
  double? _distancia;
  StreamSubscription<Position>? _posSub;
  bool _buscandoUbicacion = false;
  String? _errorUbicacion;

  // Evidencias
  final Map<String, Uint8List> _bytes = {};
  final Map<String, String> _urls = {};
  final Set<String> _evidenciasRemotas = {};
  final Set<String> _subiendo = {};

  bool _haciendoCheckIn = false;
  bool _cerrando = false;
  String? _errorNotas;

  @override
  void initState() {
    super.initState();
    _orden = widget.orden;
    _notasCtrl.text = _orden.notas ?? '';
    _refrescarOrden();
    _cargarEvidencias();
    if (_orden.esAsignada) _iniciarUbicacion();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _notasCtrl.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- datos

  Future<void> _refrescarOrden() async {
    try {
      final nueva = await _ordenes.obtener(_orden.id);
      if (!mounted) return;
      setState(() => _orden = nueva);
      if (!nueva.esAsignada) _detenerUbicacion();
    } catch (_) {
      // Se mantiene la orden recibida desde la lista.
    }
  }

  Future<void> _cargarEvidencias() async {
    try {
      final lista = await _ordenes.listarEvidencias(_orden.id);
      final masReciente = <String, Evidencia>{};
      for (final e in lista) {
        masReciente.putIfAbsent(e.etiqueta, () => e); // ya viene desc por fecha
      }
      final urls = <String, String>{};
      for (final entry in masReciente.entries) {
        final url = await _ordenes.urlFirmada(entry.value.storagePath);
        if (url != null) urls[entry.key] = url;
      }
      if (!mounted) return;
      setState(() {
        _evidenciasRemotas
          ..clear()
          ..addAll(masReciente.keys);
        _urls
          ..clear()
          ..addAll(urls);
      });
    } catch (_) {
      // Sin red: el usuario puede reintentar tomando las fotos.
    }
  }

  // ------------------------------------------------------------ ubicación

  Future<void> _iniciarUbicacion() async {
    if (_buscandoUbicacion) return;
    setState(() {
      _buscandoUbicacion = true;
      _errorUbicacion = null;
    });
    try {
      final permiso = await _location.asegurarPermiso();
      if (!mounted) return;
      setState(() => _permiso = permiso);
      if (permiso != PermisoUbicacion.concedido) return;

      final pos = await _location.posicionActual();
      _actualizarPosicion(pos);

      await _posSub?.cancel();
      _posSub = _location.seguirPosicion().listen(
        _actualizarPosicion,
        onError: (_) {
          if (mounted) {
            setState(() => _errorUbicacion = 'No se pudo leer tu ubicación.');
          }
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorUbicacion =
              'No se pudo obtener tu ubicación. Sal a un área abierta e inténtalo de nuevo.';
        });
      }
    } finally {
      if (mounted) setState(() => _buscandoUbicacion = false);
    }
  }

  void _detenerUbicacion() {
    _posSub?.cancel();
    _posSub = null;
  }

  void _actualizarPosicion(Position pos) {
    if (!mounted) return;
    final planta = _orden.planta;
    double? dist;
    if (planta != null && planta.tieneCoordenadas) {
      dist = _location.distanciaMetros(
        pos.latitude,
        pos.longitude,
        planta.latitud!,
        planta.longitud!,
      );
    }
    setState(() {
      _posicion = pos;
      _distancia = dist;
      _errorUbicacion = null;
    });
  }

  int get _geocerca => _orden.planta?.geocercaMetros ?? 150;

  bool get _dentroGeocerca =>
      _distancia != null && _distancia! <= _geocerca && _posicion?.isMocked != true;

  // -------------------------------------------------------------- acciones

  void _mensaje(String texto, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(texto, style: const TextStyle(fontSize: 16)),
          backgroundColor: error ? const Color(0xFFB71C1C) : const Color(0xFF1B5E20),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _comoLlegar() async {
    final p = _orden.planta;
    if (p == null || !p.tieneCoordenadas) {
      _mensaje('La planta no tiene coordenadas registradas.', error: true);
      return;
    }
    try {
      await _navegacion.abrirNavegacion(
        lat: p.latitud!,
        lng: p.longitud!,
        nombre: p.nombre,
      );
    } catch (e) {
      _mensaje(friendlyError(e), error: true);
    }
  }

  Future<void> _registrarLlegada() async {
    final planta = _orden.planta;
    if (planta == null || !planta.tieneCoordenadas) {
      _mensaje('La planta no tiene coordenadas registradas.', error: true);
      return;
    }
    setState(() => _haciendoCheckIn = true);
    try {
      // Posición fresca para validar la geocerca justo al registrar.
      Position pos;
      try {
        pos = await _location.posicionActual();
      } catch (_) {
        if (_posicion == null) rethrow;
        pos = _posicion!;
      }
      _actualizarPosicion(pos);

      if (pos.isMocked) {
        throw const AppException(
          'Se detectó una ubicación simulada. Desactívala para registrar tu llegada.',
        );
      }
      final dist = _location.distanciaMetros(
        pos.latitude,
        pos.longitude,
        planta.latitud!,
        planta.longitud!,
      );
      if (dist > _geocerca) {
        throw AppException(
          'Estás a ${formatDistancia(dist)} de la planta. Debes estar a $_geocerca m o menos.',
        );
      }

      final nueva = await _ordenes.registrarLlegada(
        ordenId: _orden.id,
        lat: pos.latitude,
        lng: pos.longitude,
      );
      if (!mounted) return;
      _detenerUbicacion();
      setState(() => _orden = nueva);
      _mensaje('Llegada registrada correctamente.');
    } catch (e) {
      _mensaje(friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _haciendoCheckIn = false);
    }
  }

  Future<void> _tomarFoto(String etiqueta) async {
    if (!_orden.esEnSitio) return;
    setState(() => _subiendo.add(etiqueta));
    try {
      final bytes = await _photos.tomarFotoComprimida();
      if (bytes == null) return; // cancelado
      await _ordenes.subirEvidencia(
        ordenId: _orden.id,
        etiqueta: etiqueta,
        bytes: bytes,
      );
      if (!mounted) return;
      setState(() {
        _bytes[etiqueta] = bytes;
        _urls.remove(etiqueta);
        _evidenciasRemotas.add(etiqueta);
      });
      _mensaje(
        'Foto ${etiqueta == Evidencia.antes ? 'Antes' : 'Después'} guardada.',
      );
    } catch (e) {
      _mensaje(friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _subiendo.remove(etiqueta));
    }
  }

  bool _tieneFoto(String etiqueta) =>
      _bytes.containsKey(etiqueta) || _evidenciasRemotas.contains(etiqueta);

  bool get _puedeCerrar =>
      _orden.esEnSitio &&
      _tieneFoto(Evidencia.antes) &&
      _tieneFoto(Evidencia.despues) &&
      _subiendo.isEmpty;

  Future<void> _cerrarOrden() async {
    final notas = _notasCtrl.text.trim();
    if (notas.isEmpty) {
      setState(() => _errorNotas = 'Las notas son obligatorias para cerrar.');
      _mensaje('Escribe las notas del servicio.', error: true);
      return;
    }
    setState(() => _errorNotas = null);

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar orden'),
        content: Text(
          '¿Cerrar la orden ${_orden.folio}? Ya no podrás editarla.',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar orden'),
          ),
        ],
      ),
    );
    if (confirmar != true) return;

    setState(() => _cerrando = true);
    try {
      await _ordenes.cerrarOrden(ordenId: _orden.id, notas: notas);
      if (!mounted) return;
      _mensaje('Orden cerrada correctamente.');
      Navigator.of(context).pop(true);
    } catch (e) {
      _mensaje(friendlyError(e), error: true);
      if (mounted) setState(() => _cerrando = false);
    }
  }

  // -------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final planta = _orden.planta;
    return Scaffold(
      appBar: AppBar(title: Text(_orden.folio)),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([_refrescarOrden(), _cargarEvidencias()]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _orden.folio,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                ),
                EstadoChip(estado: _orden.estado),
              ],
            ),
            const SizedBox(height: 14),
            SectionCard(
              title: 'Planta',
              icon: Icons.factory_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InfoRow(label: 'Planta', value: planta?.nombre ?? '—'),
                  if (planta?.cliente != null && planta!.cliente!.isNotEmpty)
                    InfoRow(label: 'Cliente', value: planta.cliente!),
                  InfoRow(label: 'Dirección', value: planta?.direccion ?? '—'),
                  InfoRow(
                    label: 'Programada',
                    value: formatFechaProgramada(_orden.fechaProgramada),
                  ),
                  InfoRow(
                    label: 'Descripción',
                    value: (_orden.descripcion?.trim().isNotEmpty ?? false)
                        ? _orden.descripcion!
                        : 'Sin descripción',
                  ),
                  const SizedBox(height: 8),
                  BigButton(
                    label: 'Cómo llegar',
                    icon: Icons.navigation,
                    outlined: true,
                    onPressed: (planta?.tieneCoordenadas ?? false) ? _comoLlegar : null,
                  ),
                ],
              ),
            ),
            _buildClima(),
            if (_orden.esAsignada) _buildCheckIn(),
            if (_orden.esEnSitio) ...[
              _buildLlegadaRegistrada(),
              _buildEvidencias(),
              _buildCierre(),
            ],
            if (_orden.esCompletada) _buildCompletada(),
          ],
        ),
      ),
    );
  }

  Widget _buildClima() {
    return SectionCard(
      title: 'Clima del día',
      icon: Icons.wb_sunny_outlined,
      child: !_orden.climaDisponible
          ? const Text('Clima no disponible', style: TextStyle(fontSize: 16))
          : Row(
              children: [
                _ClimaDato(
                  icon: Icons.thermostat,
                  label: 'Máx',
                  valor: formatTemp(_orden.tempMax),
                ),
                _ClimaDato(
                  icon: Icons.ac_unit,
                  label: 'Mín',
                  valor: formatTemp(_orden.tempMin),
                ),
                _ClimaDato(
                  icon: Icons.water_drop_outlined,
                  label: 'Lluvia',
                  valor: formatPorcentaje(_orden.probabilidadLluvia),
                ),
              ],
            ),
    );
  }

  Widget _buildCheckIn() {
    final planta = _orden.planta;
    final sinCoords = planta == null || !planta.tieneCoordenadas;

    Widget estado;
    if (sinCoords) {
      estado = const Text(
        'La planta no tiene coordenadas registradas. Contacta al coordinador.',
        style: TextStyle(fontSize: 16, color: Color(0xFFB71C1C)),
      );
    } else if (_permiso == PermisoUbicacion.servicioDesactivado) {
      estado = _avisoUbicacion(
        'El GPS está desactivado. Actívalo para registrar tu llegada.',
        'Abrir ajustes de ubicación',
        () async {
          await Geolocator.openLocationSettings();
        },
        reintentar: true,
      );
    } else if (_permiso == PermisoUbicacion.denegado) {
      estado = _avisoUbicacion(
        'Necesitamos el permiso de ubicación para validar que estás en la planta.',
        'Dar permiso de ubicación',
        _iniciarUbicacion,
      );
    } else if (_permiso == PermisoUbicacion.denegadoSiempre) {
      estado = _avisoUbicacion(
        'El permiso de ubicación está bloqueado. Actívalo en Ajustes de la app.',
        'Abrir ajustes de la app',
        () => _photos.abrirAjustes(),
        reintentar: true,
      );
    } else if (_distancia == null) {
      estado = Row(
        children: [
          if (_buscandoUbicacion)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorUbicacion ?? 'Obteniendo tu ubicación…',
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      );
    } else {
      final dentro = _dentroGeocerca;
      final color = dentro ? const Color(0xFF1B5E20) : const Color(0xFFB71C1C);
      estado = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              border: Border.all(color: color, width: 2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  'Distancia a la planta',
                  style: TextStyle(fontSize: 14, color: Colors.grey.shade900),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_distancia!.round()} m',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dentro
                      ? 'Dentro de la geocerca ($_geocerca m)'
                      : 'Fuera de la geocerca: acércate a $_geocerca m o menos',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (_posicion != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Precisión GPS: ±${_posicion!.accuracy.round()} m',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                    ),
                  ),
              ],
            ),
          ),
          if (_posicion?.isMocked == true)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Ubicación simulada detectada: desactívala para continuar.',
                style: TextStyle(color: Color(0xFFB71C1C), fontSize: 15),
              ),
            ),
        ],
      );
    }

    return SectionCard(
      title: 'Registrar llegada',
      icon: Icons.pin_drop_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          estado,
          const SizedBox(height: 12),
          BigButton(
            label: 'Actualizar ubicación',
            icon: Icons.my_location,
            outlined: true,
            onPressed: _buscandoUbicacion ? null : _iniciarUbicacion,
          ),
          const SizedBox(height: 10),
          BigButton(
            label: 'Registrar llegada',
            icon: Icons.login,
            loading: _haciendoCheckIn,
            onPressed: (!sinCoords && _dentroGeocerca) ? _registrarLlegada : null,
          ),
        ],
      ),
    );
  }

  Widget _avisoUbicacion(
    String texto,
    String accion,
    Future<void> Function() onAccion, {
    bool reintentar = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(texto, style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 10),
        BigButton(
          label: accion,
          icon: Icons.settings,
          outlined: true,
          onPressed: () async {
            await onAccion();
            if (reintentar && mounted) {
              // Al volver de ajustes el usuario pulsa "Actualizar ubicación".
              _mensaje('Cuando termines, pulsa "Actualizar ubicación".');
            }
          },
        ),
      ],
    );
  }

  Widget _buildLlegadaRegistrada() {
    return SectionCard(
      title: 'Llegada registrada',
      icon: Icons.check_circle_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: 'Hora', value: formatInstante(_orden.horaLlegada)),
          if (_orden.latLlegada != null && _orden.lngLlegada != null)
            InfoRow(
              label: 'Ubicación',
              value:
                  '${_orden.latLlegada!.toStringAsFixed(5)}, ${_orden.lngLlegada!.toStringAsFixed(5)}',
            ),
        ],
      ),
    );
  }

  Widget _buildEvidencias() {
    return SectionCard(
      title: 'Evidencias (fotos)',
      icon: Icons.photo_camera_outlined,
      child: Column(
        children: [
          PhotoSlot(
            titulo: 'Antes',
            bytes: _bytes[Evidencia.antes],
            url: _urls[Evidencia.antes],
            habilitado: _orden.esEnSitio && !_cerrando,
            cargando: _subiendo.contains(Evidencia.antes),
            onTomarFoto: () => _tomarFoto(Evidencia.antes),
          ),
          const SizedBox(height: 20),
          PhotoSlot(
            titulo: 'Después',
            bytes: _bytes[Evidencia.despues],
            url: _urls[Evidencia.despues],
            habilitado: _orden.esEnSitio && !_cerrando,
            cargando: _subiendo.contains(Evidencia.despues),
            onTomarFoto: () => _tomarFoto(Evidencia.despues),
          ),
        ],
      ),
    );
  }

  Widget _buildCierre() {
    return SectionCard(
      title: 'Cierre de orden',
      icon: Icons.assignment_turned_in_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _notasCtrl,
            minLines: 3,
            maxLines: 6,
            enabled: !_cerrando,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            style: const TextStyle(fontSize: 17),
            onChanged: (_) {
              if (_errorNotas != null) setState(() => _errorNotas = null);
            },
            decoration: InputDecoration(
              labelText: 'Notas del servicio *',
              alignLabelWithHint: true,
              errorText: _errorNotas,
            ),
          ),
          const SizedBox(height: 12),
          if (!_puedeCerrar)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Toma las fotos Antes y Después para poder cerrar la orden.',
                style: TextStyle(fontSize: 15, color: Colors.grey.shade900),
              ),
            ),
          BigButton(
            label: 'Cerrar orden',
            icon: Icons.check_circle,
            loading: _cerrando,
            color: const Color(0xFF1B5E20),
            onPressed: _puedeCerrar ? _cerrarOrden : null,
          ),
        ],
      ),
    );
  }

  Widget _buildCompletada() {
    return SectionCard(
      title: 'Orden completada',
      icon: Icons.lock_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InfoRow(label: 'Llegada', value: formatInstante(_orden.horaLlegada)),
          InfoRow(label: 'Cierre', value: formatInstante(_orden.horaCierre)),
          InfoRow(label: 'Notas', value: _orden.notas ?? '—'),
          const SizedBox(height: 4),
          const Text(
            'Esta orden ya no se puede editar.',
            style: TextStyle(fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _ClimaDato extends StatelessWidget {
  final IconData icon;
  final String label;
  final String valor;
  const _ClimaDato({required this.icon, required this.label, required this.valor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 30),
          const SizedBox(height: 4),
          Text(valor, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          Text(label, style: TextStyle(fontSize: 14, color: Colors.grey.shade800)),
        ],
      ),
    );
  }
}
