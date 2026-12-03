import 'package:flutter_test/flutter_test.dart';

import 'package:camposerv_mobile/models/orden.dart';
import 'package:camposerv_mobile/utils/formatters.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es_MX');
  });

  test('formatea fecha date como dd/MM/yyyy', () {
    expect(formatFechaProgramada('2026-12-01'), '01/12/2026');
  });

  test('convierte UTC a hora de Chihuahua (UTC-6)', () {
    expect(
      formatFechaProgramada('2026-12-01T03:00:00Z'),
      '30/11/2026 21:00',
    );
  });

  test('Orden.fromMap parsea planta anidada', () {
    final o = Orden.fromMap({
      'id': '1',
      'folio': 'OS-001',
      'planta_id': 'p1',
      'estado': 'ASIGNADA',
      'plantas': {
        'id': 'p1',
        'nombre': 'Planta Norte',
        'latitud': 28.6,
        'longitud': -106.1,
      },
    });
    expect(o.planta?.nombre, 'Planta Norte');
    expect(o.planta?.geocercaMetros, 150);
    expect(o.esAsignada, isTrue);
  });
}
