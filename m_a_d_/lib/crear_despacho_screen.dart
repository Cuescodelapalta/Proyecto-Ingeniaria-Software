import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:m_a_d_/despacho_services.dart';

class CrearDespachoScreen extends StatefulWidget {
  const CrearDespachoScreen({super.key});

  @override
  State<CrearDespachoScreen> createState() => _CrearDespachoScreenState();
}

class _CrearDespachoScreenState extends State<CrearDespachoScreen> {
  final _formKey = GlobalKey<FormState>();

  final _controladorSede = TextEditingController();
  final _controladorDestino = TextEditingController();
  final _controladorCantidad = TextEditingController();

  String? _tipoSangreSeleccionado;
  final List<String> _tiposSangre = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  List<Map<String, dynamic>> _unidadesElegibles = [];
  final List<int> _idsSeleccionados = [];

  bool _cargandoUnidades = false;
  bool _stockInsuficiente = false;
  bool _guardando = false;
  String? _errorUnidades;

  @override
  void dispose() {
    _controladorSede.dispose();
    _controladorDestino.dispose();
    _controladorCantidad.dispose();
    super.dispose();
  }

  Future<void> _actualizarSugerenciasFEFO() async {
    final sede = _controladorSede.text.trim();
    final tipo = _tipoSangreSeleccionado;
    int cantidad = 0;
    try {
      cantidad = int.parse(_controladorCantidad.text.trim());
    } catch (_) {
      cantidad = 0;
    }
    if (sede.isEmpty || tipo == null) {
      setState(() {
        _unidadesElegibles = [];
        _idsSeleccionados.clear();
        _stockInsuficiente = false;
        _errorUnidades = null;
      });
      return;
    }
    setState(() => _cargandoUnidades = true);

    final elegibles = await DespachoService.obtenerUnidadesElegibles(
      sede: sede,
      tipoSangre: tipo,
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _cargandoUnidades = false;
      _unidadesElegibles = elegibles;
      _idsSeleccionados.clear();
      _errorUnidades = null;

      if (cantidad > 0 && cantidad > elegibles.length) {
        _stockInsuficiente = true;
      } else {
        _stockInsuficiente = false;
        if (cantidad > 0) {
          for (final u in elegibles.take(cantidad)) {
            _idsSeleccionados.add(u['id'] as int);
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Despachar unidades')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _controladorSede,
              decoration: const InputDecoration(
                labelText: 'Sede de origen',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => _actualizarSugerenciasFEFO(),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingrese la sede de origen';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _controladorDestino,
              decoration: const InputDecoration(
                labelText: 'Centro médico destino',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Ingrese el centro médico destino';
                }
                return null;
              },
            ),
            SizedBox(height: 12,),
            DropdownButtonFormField<String>(
              value: _tipoSangreSeleccionado,
              decoration: const InputDecoration(
                labelText: 'Tipo de sangre',
                border: OutlineInputBorder(),
              ),
              items: _tiposSangre
                  .map(
                    (tipo) => DropdownMenuItem(value: tipo, child: Text(tipo)),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() => _tipoSangreSeleccionado = value);
                _actualizarSugerenciasFEFO();
              },
              validator: (value) {
                if (value == null) {
                  return 'Seleccione un tipo de sangre';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _controladorCantidad,
              decoration: const InputDecoration(
                labelText: 'Cantidad de unidades',
                border: OutlineInputBorder(),
              ),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_)=> _actualizarSugerenciasFEFO(),
              validator: (value){
                int cantidad = 0;
                try {
                  cantidad = int.parse(_controladorCantidad.text.trim());
                } catch (_) {
                  cantidad = 0;
                }
                if(cantidad<=0){
                  return 'Ingrese una cantidad valida mayor a 0';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}
