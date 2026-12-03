import 'package:flutter/material.dart';

import '../models/orden.dart';

class EstadoChip extends StatelessWidget {
  final String estado;
  const EstadoChip({super.key, required this.estado});

  static Color colorDe(String estado) {
    switch (estado) {
      case EstadoOrden.asignada:
        return const Color(0xFF0D47A1); // azul
      case EstadoOrden.enSitio:
        return const Color(0xFFE65100); // naranja
      case EstadoOrden.completada:
        return const Color(0xFF1B5E20); // verde
      case EstadoOrden.cancelada:
      default:
        return const Color(0xFF424242);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colorDe(estado),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        EstadoOrden.etiqueta(estado).toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 13,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
