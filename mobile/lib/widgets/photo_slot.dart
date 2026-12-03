import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'big_button.dart';

/// Espacio para una foto de evidencia (Antes / Después).
class PhotoSlot extends StatelessWidget {
  final String titulo;
  final Uint8List? bytes;
  final String? url;
  final bool habilitado;
  final bool cargando;
  final VoidCallback? onTomarFoto;

  const PhotoSlot({
    super.key,
    required this.titulo,
    required this.habilitado,
    required this.onTomarFoto,
    this.bytes,
    this.url,
    this.cargando = false,
  });

  bool get _tieneFoto => bytes != null || url != null;

  @override
  Widget build(BuildContext context) {
    Widget preview;
    if (bytes != null) {
      preview = Image.memory(bytes!, fit: BoxFit.cover);
    } else if (url != null) {
      preview = Image.network(
        url!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Center(
          child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
        ),
        loadingBuilder: (_, child, progress) => progress == null
            ? child
            : const Center(child: CircularProgressIndicator()),
      );
    } else {
      preview = Center(
        child: Icon(Icons.photo_camera_outlined, size: 48, color: Colors.grey.shade600),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              titulo,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(width: 8),
            if (_tieneFoto)
              const Icon(Icons.check_circle, color: Color(0xFF1B5E20))
            else
              Text(
                'Pendiente',
                style: TextStyle(color: Colors.grey.shade800, fontSize: 14),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 180,
            color: Colors.grey.shade200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                preview,
                if (cargando)
                  Container(
                    color: Colors.black45,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        BigButton(
          label: _tieneFoto ? 'Volver a tomar foto $titulo' : 'Tomar foto $titulo',
          icon: Icons.photo_camera,
          outlined: true,
          onPressed: habilitado && !cargando ? onTomarFoto : null,
        ),
      ],
    );
  }
}
