import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m_a_d_/misc/orden_despacho.dart';
import 'package:m_a_d_/screens/ordenes_despacho_screen.dart';
import 'package:m_a_d_/repositories/despacho_repository.dart';

void main() {
  const String ordenesPath = 'ordenes_despacho.json';
  const String unidadesPath = 'unidades.json';

  Future<void> borrarArchivos() async {
    for (final path in [ordenesPath, unidadesPath]) {
      final file = File(path);
      if (await file.exists()) await file.delete();
    }
  }

  setUp(borrarArchivos);
  tearDown(borrarArchivos);

  void usarPantallaGrande(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
  }

  OrdenDespacho crearOrden(
    int id,
    String estado,
    String sede,
    String destino,
    List<int> unidades,
  ) {
    return OrdenDespacho(
      id: id,
      fechaSolicitud: DateTime.now(),
      sedeOrigen: sede,
      centroMedicoDestino: destino,
      estado: estado,
      unidadesIds: unidades,
    );
  }

  Future<void> sembrar(WidgetTester tester, List<OrdenDespacho> ordenes) async {
    await tester.runAsync(() async {
      await File(unidadesPath).writeAsString(
        jsonEncode([
          for (final id in [1, 2, 3])
            {
              'id': id,
              'rut_donante': '123456785',
              'tipo_sangre': 'O+',
              'estado': 'Despachado',
              'fecha_caducidad': '2099-12-31',
              'fecha_extraccion': '2026-11-01',
              'volumen': 450,
              'sede': 'Sede 1',
            },
        ]),
      );
      for (final orden in ordenes) {
        await DespachoRepository.guardarOrden(orden);
      }
    });
  }

  // La carga lee archivos y se avanza de a pasos hasta que desaparece el indicador de progreso.
  Future<void> esperarCarga(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) break;
    }
  }

  Future<void> abrirListado(WidgetTester tester) async {
    // Se desmonta primero para reiniciar la app si ya habia una abierta.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const MaterialApp(home: OrdenesDespachoScreen()));
    await esperarCarga(tester);
  }

  Future<void> abrirDetalle(WidgetTester tester, String ruta) async {
    await tester.tap(find.text(ruta));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await esperarCarga(tester);
  }

  bool estaHabilitado(WidgetTester tester, Type tipo, String texto) {
    final boton = tester.widget<ButtonStyleButton>(
      find.widgetWithText(tipo, texto),
    );
    return boton.onPressed != null;
  }

  group('Órdenes de despacho - Task 6.2', () {
    testWidgets(
      'Test 1: el listado muestra "sede origen → hospital destino" y el estado de cada orden',
      (WidgetTester tester) async {
        usarPantallaGrande(tester);
        await sembrar(tester, [
          crearOrden(1, 'Pendiente', 'Sede 1', 'Hospital 1', [1]),
          crearOrden(2, 'En ruta', 'Sede 2', 'Hospital 2', [2]),
          crearOrden(
            3,
            'Cancelada',
            'Sede 3',
            'Hospital 3',
            [3],
          ),
        ]);

        await abrirListado(tester);

        final esperado = {
          'Sede 1 → Hospital 1': 'Pendiente',
          'Sede 2 → Hospital 2': 'En ruta',
          'Sede 3 → Hospital 3': 'Cancelada',
        };
        esperado.forEach((ruta, estado) {
          final tarjeta = find.ancestor(
            of: find.text(ruta),
            matching: find.byType(Card),
          );
          expect(tarjeta, findsOneWidget);
          expect(
            find.descendant(of: tarjeta, matching: find.text(estado)),
            findsOneWidget,
          );
        });
      },
    );

    testWidgets(
      'Test 2: el detalle de una orden En ruta muestra sus unidades y no permite modificarla',
      (WidgetTester tester) async {
        usarPantallaGrande(tester);
        await sembrar(tester, [
          crearOrden(2, 'En ruta', 'Sede 2', 'Hospital 2', [1, 2]),
        ]);

        await abrirListado(tester);
        await abrirDetalle(tester, 'Sede 2 → Hospital 2');

        // Detalle completo de la orden y sus unidades vinculadas
        expect(find.text('Orden #2'), findsOneWidget);
        expect(find.text('En ruta'), findsOneWidget);
        expect(find.text('Sede 2'), findsOneWidget);
        expect(find.text('Hospital 2'), findsOneWidget);
        expect(find.text('Unidades vinculadas (2)'), findsOneWidget);
        expect(find.text('Unidad #1'), findsOneWidget);
        expect(find.text('Unidad #2'), findsOneWidget);

        // Edición y cancelacion deshabilitadas
        expect(estaHabilitado(tester, OutlinedButton, 'Editar destino'), isFalse);
        expect(estaHabilitado(tester, OutlinedButton, 'Cancelar orden'), isFalse);
        expect(estaHabilitado(tester, FilledButton, 'Confirmar salida'), isFalse);
      },
    );

    testWidgets(
      'Test 3: las acciones de gestion solo están habilitadas para ordenes Pendiente',
      (WidgetTester tester) async {
        usarPantallaGrande(tester);
        await sembrar(tester, [
          crearOrden(1, 'Pendiente', 'Sede 1', 'Hospital 1', [1]),
          crearOrden(2, 'En ruta', 'Sede 2', 'Hospital 2', [2]),
        ]);

        // Orden Pendiente: editar, cancelar y confirmar salida habilitados
        await abrirListado(tester);
        await abrirDetalle(tester, 'Sede 1 → Hospital 1');
        expect(estaHabilitado(tester, OutlinedButton, 'Editar destino'), isTrue);
        expect(estaHabilitado(tester, OutlinedButton, 'Cancelar orden'), isTrue);
        expect(estaHabilitado(tester, FilledButton, 'Confirmar salida'), isTrue);

        // Orden En ruta: las tres acciones deshabilitadas
        await abrirListado(tester);
        await abrirDetalle(tester, 'Sede 2 → Hospital 2');
        expect(estaHabilitado(tester, OutlinedButton, 'Editar destino'), isFalse);
        expect(estaHabilitado(tester, OutlinedButton, 'Cancelar orden'), isFalse);
        expect(estaHabilitado(tester, FilledButton, 'Confirmar salida'), isFalse);
      },
    );
  });
}