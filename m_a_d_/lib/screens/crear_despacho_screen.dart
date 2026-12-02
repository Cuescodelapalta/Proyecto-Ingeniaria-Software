import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:m_a_d_/misc/despacho_services.dart';

/// Pantalla para crear y confirmar una nueva orden de despacho de unidades de sangre
/// 
/// Permite ingresar sede de origen, centro médico destino, tipo de sangre y la cantidad de
/// unidades de sangre requeridas. Sugiere automáticamente las unidades disponibles bajo 
/// el criterio FEFO y permite ajustar manualmente la selección antes de confirmar la orden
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

  /// Unidades disponibles que coinciden con la sede y el tipo de sangre.
  List<Map<String, dynamic>> _unidadesElegibles = [];

  /// IDs de las unidades actualmente seleccionadas para el despacho. 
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
  
  /// Consulta las unidades elegibles según sede y tipo de sangre, actualiza el estado de stock
  /// y preselecciona las más próximas a vencer. 
  Future<void> _actualizarSugerenciasFEFO() async {
    final sede = _controladorSede.text.trim();
    final tipo = _tipoSangreSeleccionado;
    int cantidad = 0;
    try {
      cantidad = int.parse(_controladorCantidad.text.trim());
    } catch (_) {
      cantidad = 0;
    }
    // Si faltan filtros obligatorios, limpia las sugerencias actuales.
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
          // Preselecciona las primeras unidades según el orden FEFO entregado por el servicio.
          for (final u in elegibles.take(cantidad)) {
            _idsSeleccionados.add(u['id'] as int);
          }
        }
      }
    });
  }

  /// Valida el formulario, el stock disponible y la cantidad de unidades seleccionadas,
  /// y luego persiste la orden de despacho mediante [DespachoService.ejecutarDespacho].
  Future<void> _confirmarOrden() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    int cantidad = 0;
    try {
      cantidad = int.parse(_controladorCantidad.text.trim());
    } catch (_) {
      cantidad = 0;
    }

    if (_stockInsuficiente) {
      setState(() {
        _errorUnidades = 'No hay stock suficiente para completar la orden.';
      });
      return;
    }

    if (_idsSeleccionados.length != cantidad) {
      setState(() {
        _errorUnidades =
            'Debe seleccionar la cantidad de unidades requeridas: $cantidad';
      });
      return;
    }
    setState(() {
      _guardando = true;
      _errorUnidades = null;
    });

    try {
      final orden = await DespachoService.ejecutarDespacho(
        sede: _controladorSede.text.trim(),
        destino: _controladorDestino.text.trim(),
        unidadesIds: List<int>.from(_idsSeleccionados),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Orden ${orden.id} confirmada con éxito'),
          backgroundColor: Colors.green,
        ),
      );

      // Reinicia el formulario y el estado local tras confirmar la orden
      _formKey.currentState!.reset();
      _controladorSede.clear();
      _controladorDestino.clear();
      _controladorCantidad.clear();
      setState(() {
        _tipoSangreSeleccionado = null;
        _unidadesElegibles = [];
        _idsSeleccionados.clear();
        _stockInsuficiente = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al confirmar el despacho: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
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
            SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _tipoSangreSeleccionado,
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
              onChanged: (_) => _actualizarSugerenciasFEFO(),
              validator: (value) {
                int cantidad = 0;
                try {
                  cantidad = int.parse(_controladorCantidad.text.trim());
                } catch (_) {
                  cantidad = 0;
                }
                if (cantidad <= 0) {
                  return 'Ingrese una cantidad valida mayor a 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            if (_cargandoUnidades)
              const Center(child: CircularProgressIndicator()),
            // Alerta visual cuando la cantidad solicitada supera el stock disponible
            if (_stockInsuficiente)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  border: Border.all(color: Colors.red.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Stock insuficiente, solo hay ${_unidadesElegibles.length} unidades disponibles',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            // Lista de unidades con selección manual
            if (!_cargandoUnidades && _unidadesElegibles.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    'Unidades sugeridas',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  for (final unidad in _unidadesElegibles)
                    CheckboxListTile(
                      value: _idsSeleccionados.contains(unidad['id'] as int),
                      title: Text('Unidad ${unidad['id']}'),
                      subtitle: Text(
                        'Vencimiento ${unidad['fecha_caducidad']}',
                      ),
                      onChanged: (checked) {
                        final id = unidad['id'] as int;
                        setState(() {
                          if (checked == true) {
                            _idsSeleccionados.add(id);
                          } else {
                            _idsSeleccionados.remove(id);
                          }
                          _errorUnidades = null;
                        });
                      },
                    ),
                ],
              ),
            // Mensaje de error de validación sobre la selección de unidades
            if (_errorUnidades != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _errorUnidades!,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            const SizedBox(height: 20),
            // Botón de confirmación
            ElevatedButton(
              onPressed: (_guardando || _stockInsuficiente)
                  ? null
                  : _confirmarOrden,
              child: _guardando
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Confirmar orden'),
            ),
          ],
        ),
      ),
    );
  }
}
