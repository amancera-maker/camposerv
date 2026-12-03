import 'package:flutter/material.dart';

import '../models/orden.dart';
import '../services/auth_service.dart';
import '../services/ordenes_service.dart';
import '../utils/errors.dart';
import '../utils/formatters.dart';
import '../widgets/big_button.dart';
import '../widgets/estado_chip.dart';
import 'orden_detalle_screen.dart';

class OrdenesScreen extends StatefulWidget {
  const OrdenesScreen({super.key});

  @override
  State<OrdenesScreen> createState() => _OrdenesScreenState();
}

class _OrdenesScreenState extends State<OrdenesScreen> {
  final _service = OrdenesService();
  final _auth = AuthService();

  List<Orden>? _ordenes;
  String? _error;
  bool _loading = true;
  String? _nombre;

  @override
  void initState() {
    super.initState();
    _cargar();
    _auth.nombreUsuario().then((n) {
      if (mounted) setState(() => _nombre = n);
    });
  }

  Future<void> _cargar() async {
    setState(() {
      _error = null;
      if (_ordenes == null) _loading = true;
    });
    try {
      final data = await _service.listarAbiertas();
      if (!mounted) return;
      setState(() => _ordenes = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _abrir(Orden orden) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OrdenDetalleScreen(orden: orden)),
    );
    if (mounted) _cargar();
  }

  Future<void> _cerrarSesion() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas cerrar tu sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (ok == true) await _auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis órdenes'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            iconSize: 28,
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _cargar,
          ),
          IconButton(
            tooltip: 'Cerrar sesión',
            iconSize: 28,
            icon: const Icon(Icons.logout),
            onPressed: _cerrarSesion,
          ),
        ],
      ),
      body: RefreshIndicator(onRefresh: _cargar, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 200),
          Center(child: CircularProgressIndicator()),
        ],
      );
    }

    if (_error != null && _ordenes == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.cloud_off, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17),
          ),
          const SizedBox(height: 24),
          BigButton(label: 'Reintentar', icon: Icons.refresh, onPressed: _cargar),
        ],
      );
    }

    final ordenes = _ordenes ?? const [];
    if (ordenes.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 80),
          const Icon(Icons.task_alt, size: 64, color: Color(0xFF1B5E20)),
          const SizedBox(height: 16),
          const Text(
            'No tienes órdenes abiertas',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Desliza hacia abajo para actualizar.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey.shade800),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: ordenes.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _nombre != null
                  ? 'Hola, $_nombre · ${ordenes.length} orden(es) abierta(s)'
                  : '${ordenes.length} orden(es) abierta(s)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          );
        }
        return _OrdenCard(orden: ordenes[i - 1], onTap: () => _abrir(ordenes[i - 1]));
      },
    );
  }
}

class _OrdenCard extends StatelessWidget {
  final Orden orden;
  final VoidCallback onTap;
  const _OrdenCard({required this.orden, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = EstadoChip.colorDe(orden.estado);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 88),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              orden.folio,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          EstadoChip(estado: orden.estado),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        orden.planta?.nombre ?? 'Planta',
                        style: const TextStyle(fontSize: 17),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.event, size: 18),
                          const SizedBox(width: 6),
                          Text(
                            formatFechaProgramada(orden.fechaProgramada),
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, size: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
