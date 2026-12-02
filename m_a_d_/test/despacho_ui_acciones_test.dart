import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m_a_d_/misc/orden_despacho.dart';
import 'package:m_a_d_/repositories/despacho_repository.dart';
import 'package:m_a_d_/widgets/despacho_acciones_ui.dart';

void main() {
  OrdenDespacho crearOrdenPrueba({
    int id = 101,
    String destino = 'Hospital Regional',
    String estado = 'Pendiente',
  }) {
    return OrdenDespacho(
      id: id,
      fechaSolicitud: DateTime.now(),
      sedeOrigen: 'Banco Concepción',
      centroMedicoDestino: destino,
      estado: estado,
      unidadesIds: const [1, 2],
    );
  }

  group('Task 6.3 - Implementar modal de edición de destino y flujo de cancelación/salida en UI', () {
    testWidgets(
      'Test 1: Edita hospital de destino y refleja el cambio en la ruta',
      (WidgetTester tester) async {
        String? destinoGuardado;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TarjetaDespachoInteractiva(
                orden: crearOrdenPrueba(id: 101, destino: 'Hospital Regional'),
                onGuardarDestino: (id, nuevoDestino) async {
                  destinoGuardado = nuevoDestino;
                },
              ),
            ),
          ),
        );

        expect(
          find.text('Banco Concepción → Hospital Regional'),
          findsOneWidget,
        );

        await tester.tap(find.text('Editar destino'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField), 'Clínica Biobío');
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();

        expect(destinoGuardado, 'Clínica Biobío');
        expect(find.text('Banco Concepción → Clínica Biobío'), findsOneWidget);
        expect(
          find.text('Destino del despacho actualizado correctamente.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Test 2: Rechaza edición de destino con campo vacío y mantiene el modal',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TarjetaDespachoInteractiva(
                orden: crearOrdenPrueba(id: 102, destino: 'Hospital Higueras'),
                onGuardarDestino: (_, _) async {},
              ),
            ),
          ),
        );

        await tester.tap(find.text('Editar destino'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField), '   ');
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();

        expect(find.text('El destino es obligatorio'), findsOneWidget);
        expect(find.text('Editar hospital de destino'), findsOneWidget);
      },
    );
    testWidgets(
      'Test 3: Cancela orden pendiente desde el diálogo y oculta botones',
      (WidgetTester tester) async {
        int? idCancelado;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TarjetaDespachoInteractiva(
                orden: crearOrdenPrueba(id: 103),
                onCancelarOrden: (id) async {
                  idCancelado = id;
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Cancelar orden'));
        await tester.pumpAndSettle();

        expect(find.text('Cancelar orden de despacho'), findsOneWidget);

        await tester.tap(find.text('Confirmar cancelación'));
        await tester.pumpAndSettle();

        expect(idCancelado, 103);
        expect(find.text('Cancelada'), findsOneWidget);
        expect(find.text('Pendiente'), findsNothing);
        expect(find.text('Editar destino'), findsNothing);
        expect(find.text('Cancelar orden'), findsNothing);
        expect(
          find.text('Orden cancelada y unidades liberadas al inventario.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Test 4: Confirma salida a ruta y bloquea ediciones posteriores',
      (WidgetTester tester) async {
        int? idEnRuta;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TarjetaDespachoInteractiva(
                orden: crearOrdenPrueba(
                  id: 104,
                  destino: 'Hospital Traumatológico',
                ),
                onMarcarEnRuta: (id) async {
                  idEnRuta = id;
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('En ruta'));
        await tester.pumpAndSettle();

        expect(find.text('Confirmar salida a ruta'), findsOneWidget);

        await tester.tap(find.text('Confirmar salida'));
        await tester.pumpAndSettle();

        expect(idEnRuta, 104);
        expect(find.text('En ruta'), findsOneWidget);
        expect(find.text('Pendiente'), findsNothing);
        expect(find.text('Editar destino'), findsNothing);
        expect(find.text('Cancelar orden'), findsNothing);
        expect(find.text('Despacho marcado como "En ruta".'), findsOneWidget);
      },
    );

    testWidgets(
      'Test 5: Muestra error y bloquea botones si la orden expiró a En ruta',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: TarjetaDespachoInteractiva(
                orden: crearOrdenPrueba(id: 105),
                onGuardarDestino: (_, _) async {
                  throw DespachoNoModificableException('En ruta');
                },
              ),
            ),
          ),
        );

        await tester.tap(find.text('Editar destino'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField), 'Nuevo Hospital');
        await tester.tap(find.text('Guardar'));
        await tester.pumpAndSettle();

        expect(
          find.text('No se puede modificar un despacho en ruta.'),
          findsOneWidget,
        );
        expect(find.text('En ruta'), findsOneWidget);
        expect(find.text('Editar destino'), findsNothing);
      },
    );
  });
}
