import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m_a_d_/screens/crear_despacho_screen.dart';

void main() {
  final unidadesFile = File('unidades.json');
  final ordenesFile = File('ordenes_despacho.json');

  String? backupUnidades;
  String? backupOrdenes;

  final unidadesIniciales = [
    {
      'id': 1,
      'rut_donante': '111111111',
      'tipo_sangre': 'O+',
      'estado': 'Disponible',
      'fecha_caducidad': '2026-12-20',
      'fecha_extraccion': '2026-11-08',
      'volumen': 450,
      'sede': 'Concepción',
    },
    {
      'id': 2,
      'rut_donante': '222222222',
      'tipo_sangre': 'O+',
      'estado': 'Disponible',
      'fecha_caducidad': '2026-12-05',
      'fecha_extraccion': '2026-10-24',
      'volumen': 450,
      'sede': 'Concepción',
    },
    {
      'id': 3,
      'rut_donante': '333333333',
      'tipo_sangre': 'O+',
      'estado': 'Disponible',
      'fecha_caducidad': '2026-12-12',
      'fecha_extraccion': '2026-10-31',
      'volumen': 450,
      'sede': 'Concepción',
    },
  ];

  Future<void> esperarIO(WidgetTester tester) async {
    for (int i = 0; i < 100; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
        break;
      }
    }
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> llenarFormulario(
    WidgetTester tester, {
    required String sede,
    String? destino,
    required String tipoSangre,
    required String cantidad,
  }) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Sede de origen'),
      sede,
    );
    if (destino != null) {
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Centro médico destino'),
        destino,
      );
    }
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.text(tipoSangre).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await esperarIO(tester);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Cantidad de unidades'),
      cantidad,
    );
    await tester.pump();
    await esperarIO(tester);
  }

  Future<void> escribirSeguro(File file, String contenido) async {
    for (int intento = 0; intento < 6; intento++) {
      try {
        await file.writeAsString(contenido);
        return;
      } on FileSystemException {
        if (intento == 5) rethrow;
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  Future<void> borrarSeguro(File file) async {
    if (!file.existsSync()) return;
    for (int intento = 0; intento < 6; intento++) {
      try {
        await file.delete();
        return;
      } on FileSystemException {
        if (intento == 5) rethrow;
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
  }

  setUp(() async {
    backupUnidades =
        unidadesFile.existsSync() ? unidadesFile.readAsStringSync() : null;
    backupOrdenes =
        ordenesFile.existsSync() ? ordenesFile.readAsStringSync() : null;

    await escribirSeguro(unidadesFile, jsonEncode(unidadesIniciales));
    await escribirSeguro(ordenesFile, '[]');
  });

  tearDown(() async {
    if (backupUnidades != null) {
      await escribirSeguro(unidadesFile, backupUnidades!);
    } else {
      await borrarSeguro(unidadesFile);
    }

    if (backupOrdenes != null) {
      await escribirSeguro(ordenesFile, backupOrdenes!);
    } else {
      await borrarSeguro(ordenesFile);
    }
  });

  testWidgets(
    'Test 1: Crear orden de despacho exitosamente con unidades sugeridas por FEFO',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CrearDespachoScreen()));

      await llenarFormulario(
        tester,
        sede: 'Concepción',
        destino: 'Hospital Regional',
        tipoSangre: 'O+',
        cantidad: '2',
      );

      expect(find.text('Unidad 2'), findsOneWidget);
      expect(find.text('Unidad 3'), findsOneWidget);
      expect(find.text('Unidad 1'), findsOneWidget);

      await tester.tap(find.text('Confirmar orden'));
      await tester.pump();
      await esperarIO(tester);
      await tester.pump();
      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Orden 1 confirmada con éxito'), findsOneWidget);

      expect(ordenesFile.existsSync(), isTrue);
      final ordenes = jsonDecode(ordenesFile.readAsStringSync()) as List;
      expect(ordenes.length, 1);
      expect(ordenes.first['estado'], 'Pendiente');
      expect(ordenes.first['unidades_ids'], [2, 3]);
    },
  );
  testWidgets(
    'Test 2: Ajustar manualmente las unidades sugeridas dentro del stock disponible',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CrearDespachoScreen()));

      await llenarFormulario(
        tester,
        sede: 'Concepción',
        destino: 'Clínica Biobío',
        tipoSangre: 'O+',
        cantidad: '2',
      );

      await tester.tap(find.widgetWithText(CheckboxListTile, 'Unidad 3'));
      await tester.pump();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Unidad 1'));
      await tester.pump();

      await tester.tap(find.text('Confirmar orden'));
      await tester.pump();
      await esperarIO(tester);
      await tester.pump();
      await tester.runAsync(() async {
        await Future.delayed(const Duration(milliseconds: 400));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final ordenes = jsonDecode(ordenesFile.readAsStringSync()) as List;
      expect(ordenes.length, 1);
      expect(ordenes.first['unidades_ids'], [2, 1]);
    },
  );

  testWidgets('Test3: Bloquear confirmación ante stock insuficiente', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CrearDespachoScreen()));

    await llenarFormulario(
      tester,
      sede: 'Concepción',
      destino: 'Hospital Regional',
      tipoSangre: 'O+',
      cantidad: '5',
    );

    expect(
      find.text('Stock insuficiente, solo hay 3 unidades disponibles'),
      findsOneWidget,
    );

    final boton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Confirmar orden'),
    );
    expect(boton.onPressed, isNull);
  });

  testWidgets(
    'Test 4: Bloquear confirmación ante campos obligatorios incompletos',
    (WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: CrearDespachoScreen()));

      await llenarFormulario(
        tester,
        sede: 'Concepción',
        destino: null,
        tipoSangre: 'O+',
        cantidad: '1',
      );

      await tester.tap(find.text('Confirmar orden'));
      await tester.pumpAndSettle();

      expect(find.text('Ingrese el centro médico destino'), findsOneWidget);
      expect(jsonDecode(ordenesFile.readAsStringSync()), isEmpty);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Centro médico destino'),
        'Hospital Regional',
      );

      await tester.tap(find.widgetWithText(CheckboxListTile, 'Unidad 2'));
      await tester.pump();

      await tester.tap(find.text('Confirmar orden'));
      await tester.pumpAndSettle();

      expect(
        find.text('Debe seleccionar la cantidad de unidades requeridas: 1'),
        findsOneWidget,
      );
      expect(jsonDecode(ordenesFile.readAsStringSync()), isEmpty);
    },
  );
}
