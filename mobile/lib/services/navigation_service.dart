import 'package:url_launcher/url_launcher.dart';

import '../utils/errors.dart';

class NavigationService {
  /// Abre Google Maps / navegación del teléfono hacia la planta (HU-19).
  Future<void> abrirNavegacion({
    required double lat,
    required double lng,
    String? nombre,
  }) async {
    final destino = '$lat,$lng';

    final candidatos = <Uri>[
      // Navegación giro a giro de Google Maps (Android).
      Uri.parse('google.navigation:q=$destino&mode=d'),
      // Cualquier app de mapas.
      Uri.parse(
        'geo:$destino?q=$destino(${Uri.encodeComponent(nombre ?? 'Planta')})',
      ),
      // Respaldo web.
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        'destination': destino,
        'travelmode': 'driving',
      }),
    ];

    for (final uri in candidatos) {
      try {
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (ok) return;
      } catch (_) {
        // Probar el siguiente esquema.
      }
    }
    throw const AppException(
      'No se encontró una app de mapas para abrir la navegación.',
    );
  }
}
