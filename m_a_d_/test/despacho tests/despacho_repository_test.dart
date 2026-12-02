import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:m_a_d_/misc/orden_despacho.dart';
import 'package:m_a_d_/repositories/despacho_repository.dart';

void main() {
  const testFilePath = 'ordenes_despacho.json';

  setUp(() async {
    final file = File(testFilePath);
    if (await file.exists()) await file.delete();
  });

  tearDown(() async {
    final file = File(testFilePath);
    if (await file.exists()) await file.delete();
  });

  OrdenDespacho crearOrden(
    int id, {
    DateTime? fechaSolicitud,
    String sedeOrigen = 'Sede Central',
    String centroMedicoDestino = 'Hospital Regional',
    List<int> unidadesIds = const [12, 15],
  }) => OrdenDespacho(
    id: id,
    fechaSolicitud: fechaSolicitud ?? DateTime(2026, 11, 24, 16, 30),
    sedeOrigen: sedeOrigen,
    centroMedicoDestino: centroMedicoDestino,
    unidadesIds: unidadesIds,
  );

  group('DespachoRepository', () {
    test('guarda órdenes en JSON y permite consultarlas por ID', () async {
      final orden = crearOrden(1);
      await DespachoRepository.guardarOrden(orden);

      final List<dynamic> datos = jsonDecode(
        await File(testFilePath).readAsString(),
      );
      expect(datos, hasLength(1));
      expect(datos.single['estado'], 'Pendiente');
      expect(
        datos.single['fecha_solicitud'],
        orden.fechaSolicitud.toIso8601String(),
      );
      expect(datos.single['unidades_ids'], [12, 15]);

      final ordenes = await DespachoRepository.obtenerOrdenes();
      expect(ordenes, hasLength(1));
      expect(ordenes.single.toJson(), orden.toJson());
      expect(
        (await DespachoRepository.obtenerOrdenPorId(1))?.toJson(),
        orden.toJson(),
      );
      expect(await DespachoRepository.obtenerOrdenPorId(99), isNull);
    });

    test('mantiene órdenes existentes y rechaza IDs duplicados', () async {
      await DespachoRepository.guardarOrden(crearOrden(1));
      await DespachoRepository.guardarOrden(crearOrden(2));

      expect(
        () => DespachoRepository.guardarOrden(crearOrden(1)),
        throwsStateError,
      );
      expect(
        (await DespachoRepository.obtenerOrdenes()).map((orden) => orden.id),
        [1, 2],
      );
    });

    test('devuelve una lista vacía si el archivo aún no existe', () async {
      expect(await DespachoRepository.obtenerOrdenes(), isEmpty);
    });

    test('recupera múltiples órdenes con todos sus datos íntegros', () async {
      final primeraOrden = crearOrden(
        3,
        fechaSolicitud: DateTime(2026, 11, 20, 9, 15),
        sedeOrigen: 'Sede Norte',
        centroMedicoDestino: 'Hospital A',
        unidadesIds: [8, 4, 17],
      );
      final segundaOrden = crearOrden(
        4,
        fechaSolicitud: DateTime(2026, 11, 21, 14, 45),
        sedeOrigen: 'Sede Sur',
        centroMedicoDestino: 'Hospital B',
        unidadesIds: [21],
      );
      await DespachoRepository.guardarOrden(primeraOrden);
      await DespachoRepository.guardarOrden(segundaOrden);

      final recuperadas = await DespachoRepository.obtenerOrdenes();

      expect(recuperadas, hasLength(2));
      expect(recuperadas.map((orden) => orden.toJson()).toList(), [
        primeraOrden.toJson(),
        segundaOrden.toJson(),
      ]);
    });

    test('rechaza órdenes sin sede, destino o unidades asociadas', () async {
      await DespachoRepository.guardarOrden(crearOrden(1));
      final ordenesIncompletas = [
        crearOrden(2, sedeOrigen: ''),
        crearOrden(3, centroMedicoDestino: '  '),
        crearOrden(4, unidadesIds: const []),
      ];

      for (final orden in ordenesIncompletas) {
        await expectLater(
          DespachoRepository.guardarOrden(orden),
          throwsA(
            isA<ArgumentError>().having(
              (error) => error.message,
              'message',
              contains('incompleta'),
            ),
          ),
        );
      }

      final guardadas = await DespachoRepository.obtenerOrdenes();
      expect(guardadas, hasLength(1));
      expect(guardadas.single.id, 1);
    });
  });
}
