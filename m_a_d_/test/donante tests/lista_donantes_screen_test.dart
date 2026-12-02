import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m_a_d_/screens/lista_donantes_screen.dart';

Future<void> _esperarCargaDonantes(WidgetTester tester) async {
  var intentos = 0;
  while (tester.any(find.byType(CircularProgressIndicator)) && intentos < 50) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    intentos++;
  }
}

Future<void> _esperarVisibilidad(
  WidgetTester tester,
  Finder finder, {
  required bool visible,
}) async {
  var intentos = 0;
  while (tester.any(finder) != visible && intentos < 50) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    intentos++;
  }
}

void main() {
  const filePath = 'donantes.json';
  final file = File(filePath);
  String? contenidoOriginal;
  var archivoExistia = false;

  setUp(() async {
    archivoExistia = await file.exists();
    if (archivoExistia) {
      contenidoOriginal = await file.readAsString();
    }
  });

  tearDown(() async {
    if (archivoExistia) {
      await file.writeAsString(contenidoOriginal!);
    } else if (await file.exists()) {
      await file.delete();
    }
  });

  testWidgets('muestra el nombre y el RUT de cada donante', (tester) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {'nombre': 'Ana Pérez', 'rut': '123456785'},
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));

    var intentos = 0;
    while (tester.any(find.byType(CircularProgressIndicator)) &&
        intentos < 50) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      intentos++;
    }

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('RUT: 123456785'), findsOneWidget);
  });

  testWidgets('abre la edición del donante desde el listado', (
    tester,
  ) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {
            'nombre': 'Ana Pérez',
            'rut': '123456785',
            'fechaNacimiento': '2000-01-01',
            'peso': 70.0,
            'tipoSangre': 'O+',
            'telefono': 912345678,
            'elegibilidad': 'Apto',
            'fechaRetorno': null,
          },
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));
    await _esperarCargaDonantes(tester);

    await tester.tap(find.byTooltip('Editar donante'));
    await tester.pumpAndSettle();

    expect(find.text('Editar Donante'), findsOneWidget);
    expect(find.byKey(const Key('campo_editar_nombre')), findsOneWidget);
    await tester.tap(find.byKey(const Key('boton_cancelar_edicion')));
    await tester.pumpAndSettle();
    expect(find.text('Editar Donante'), findsNothing);
    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('RUT: 123456785'), findsOneWidget);
  });

  testWidgets('muestra los datos al seleccionar un donante', (tester) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {
            'nombre': 'Ana Pérez',
            'rut': '123456785',
            'fechaNacimiento': '2000-01-01',
            'peso': 70.0,
            'tipoSangre': 'O+',
            'telefono': 912345678,
            'elegibilidad': 'Apto',
            'fechaRetorno': null,
          },
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));

    var intentos = 0;
    while (tester.any(find.byType(CircularProgressIndicator)) &&
        intentos < 50) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      intentos++;
    }

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('RUT: 123456785'), findsOneWidget);

    await tester.tap(find.text('Ana Pérez'));
    await tester.pumpAndSettle();

    expect(find.text('Fecha de nacimiento'), findsOneWidget);
    expect(find.text('2000-01-01'), findsOneWidget);
    expect(find.text('Peso'), findsOneWidget);
    expect(find.text('70.0 kg'), findsOneWidget);
    expect(find.text('Tipo de sangre'), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);
    expect(find.text('Teléfono'), findsOneWidget);
    expect(find.text('912345678'), findsOneWidget);
    expect(find.text('Elegibilidad'), findsOneWidget);
    expect(find.text('Apto'), findsOneWidget);
  });

  testWidgets('filtra donantes en vivo por RUT ignorando puntos y guion', (
    tester,
  ) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {'nombre': 'Ana Pérez', 'rut': '12.345.678-5'},
          {'nombre': 'Luis Soto', 'rut': '98.765.432-1'},
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));

    var intentos = 0;
    while (tester.any(find.byType(CircularProgressIndicator)) &&
        intentos < 50) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      intentos++;
    }

    await tester.enterText(find.byType(TextField).at(1), '12345678');
    await tester.pump();

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Luis Soto'), findsNothing);
  });

  testWidgets('filtra por nombre usando búsqueda parcial e ignora mayúsculas', (
    tester,
  ) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {'nombre': 'Ana Pérez', 'rut': '12.345.678-5'},
          {'nombre': 'Ana Silva', 'rut': '98.765.432-1'},
          {'nombre': 'Luis Soto', 'rut': '11.111.111-1'},
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));

    await _esperarCargaDonantes(tester);

    await tester.enterText(find.byType(TextField).at(0), 'aNa');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(TextField), findsNWidgets(2));

    await _esperarVisibilidad(tester, find.text('Luis Soto'), visible: false);

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('Luis Soto'), findsNothing);

    await tester.enterText(find.byType(TextField).at(1), '12345678');
    await tester.pump();

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Ana Silva'), findsNothing);

    await tester.tap(find.byTooltip('Limpiar búsqueda').last);
    await tester.pump();
    await tester.tap(find.byTooltip('Limpiar búsqueda').first);
    await tester.pump();

    await _esperarVisibilidad(tester, find.text('Luis Soto'), visible: true);

    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      isEmpty,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      isEmpty,
    );

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('Luis Soto'), findsOneWidget);
  });

  testWidgets('muestra opción de registro cuando el RUT no coincide', (
    tester,
  ) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {'nombre': 'Ana Pérez', 'rut': '123456785'},
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));

    var intentos = 0;
    while (tester.any(find.byType(CircularProgressIndicator)) &&
        intentos < 50) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      intentos++;
    }

    await tester.enterText(find.byType(TextField).at(1), '999999999');
    await tester.pump();

    expect(
      find.text('No se encontraron donantes para ese RUT.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Registrar donante'));
    await tester.pumpAndSettle();

    expect(find.text('Registrar nuevo donante'), findsOneWidget);
  });

  testWidgets('muestra todos los donantes registrados al abrir el listado', (
    tester,
  ) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {'nombre': 'Ana Pérez', 'rut': '123456785'},
          {'nombre': 'Luis Soto', 'rut': '987654321'},
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));
    await _esperarCargaDonantes(tester);

    expect(find.text('Ana Pérez'), findsOneWidget);
    expect(find.text('RUT: 123456785'), findsOneWidget);
    expect(find.text('Luis Soto'), findsOneWidget);
    expect(find.text('RUT: 987654321'), findsOneWidget);
  });

  testWidgets('avisa cuando no hay coincidencias por nombre', (tester) async {
    await tester.runAsync(
      () => file.writeAsString(
        jsonEncode([
          {'nombre': 'Ana Pérez', 'rut': '123456785'},
        ]),
      ),
    );

    await tester.pumpWidget(const MaterialApp(home: ListaDonantesScreen()));
    await _esperarCargaDonantes(tester);

    await tester.enterText(find.byType(TextField).at(0), 'Nombre inexistente');
    await tester.pump(const Duration(milliseconds: 300));
    await _esperarVisibilidad(tester, find.text('Ana Pérez'), visible: false);

    expect(
      find.text('No se encontraron donantes para ese nombre.'),
      findsOneWidget,
    );
    expect(find.text('Registrar donante'), findsOneWidget);
  });
}
