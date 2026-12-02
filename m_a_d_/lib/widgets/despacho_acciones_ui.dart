import 'package:flutter/material.dart';
import 'package:m_a_d_/misc/orden_despacho.dart';
import 'package:m_a_d_/repositories/despacho_repository.dart';

/// Abre un modal precargado con destinoActual para editar el destino.
Future<String?> mostrarModalEditarDestino(
  BuildContext context, {
  required String destinoActual,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _ModalEditarDestinoDialog(destinoActual: destinoActual),
  );
}

class _ModalEditarDestinoDialog extends StatefulWidget {
  final String destinoActual;

  const _ModalEditarDestinoDialog({required this.destinoActual});

  @override
  State<_ModalEditarDestinoDialog> createState() =>
      _ModalEditarDestinoDialogState();
}

class _ModalEditarDestinoDialogState extends State<_ModalEditarDestinoDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.destinoActual);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar hospital de destino'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Hospital / Centro médico de destino',
            border: OutlineInputBorder(),
          ),
          validator: (valor) {
            if (valor == null || valor.trim().isEmpty) {
              return 'El destino es obligatorio';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade700,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.of(context).pop(_controller.text.trim());
            }
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

/// Pide confirmación para cancelar la orden idOrden y liberar sus unidades.
Future<bool> mostrarDialogoCancelarOrden(
  BuildContext context, {
  required int idOrden,
}) async {
  final confirmado = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Cancelar orden de despacho'),
      content: Text(
        '¿Confirmas cancelar la orden #$idOrden? Las unidades vinculadas volverán a estado "Disponible".',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Volver'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade700,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Confirmar cancelación'),
        ),
      ],
    ),
  );
  return confirmado ?? false;
}

/// Pide confirmación para marcar la salida de la orden idOrden a "En ruta".
Future<bool> mostrarDialogoMarcarEnRuta(
  BuildContext context, {
  required int idOrden,
}) async {
  final confirmado = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Confirmar salida a ruta'),
      content: Text(
        '¿Confirmas la salida de la orden #$idOrden a "En ruta"? Una vez en ruta no podrá editarse ni cancelarse.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Confirmar salida'),
        ),
      ],
    ),
  );
  return confirmado ?? false;
}

/// Tarjeta con controles de gestión para una OrdenDespacho pendiente.
class TarjetaDespachoInteractiva extends StatefulWidget {
  final OrdenDespacho orden;
  final Future<void> Function(int id, String nuevoDestino)? onGuardarDestino;
  final Future<void> Function(int id)? onCancelarOrden;
  final Future<void> Function(int id)? onMarcarEnRuta;
  final VoidCallback? onOrdenActualizada;

  const TarjetaDespachoInteractiva({
    super.key,
    required this.orden,
    this.onGuardarDestino,
    this.onCancelarOrden,
    this.onMarcarEnRuta,
    this.onOrdenActualizada,
  });

  @override
  State<TarjetaDespachoInteractiva> createState() =>
      _TarjetaDespachoInteractivaState();
}

class _TarjetaDespachoInteractivaState
    extends State<TarjetaDespachoInteractiva> {
  late String _centroMedicoDestino;
  late String _estado;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _centroMedicoDestino = widget.orden.centroMedicoDestino;
    _estado = widget.orden.estado;
  }

  @override
  void didUpdateWidget(covariant TarjetaDespachoInteractiva oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orden.id != widget.orden.id ||
        oldWidget.orden.estado != widget.orden.estado ||
        oldWidget.orden.centroMedicoDestino !=
            widget.orden.centroMedicoDestino) {
      _centroMedicoDestino = widget.orden.centroMedicoDestino;
      _estado = widget.orden.estado;
    }
  }

  void _mostrarNotificacion(String mensaje, {bool esError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: esError ? Colors.red.shade800 : Colors.green.shade700,
      ),
    );
  }

  Future<void> _ejecutarAccion({
    required Future<void> Function() operacion,
    required VoidCallback onExitoLocal,
    required String mensajeExito,
  }) async {
    setState(() => _procesando = true);
    try {
      await operacion();
      if (!mounted) return;
      setState(onExitoLocal);
      _mostrarNotificacion(mensajeExito);
      widget.onOrdenActualizada?.call();
    } on DespachoNoModificableException catch (e) {
      if (!mounted) return;
      setState(() {
        _estado = e.estado;
      });
      _mostrarNotificacion(e.mensaje, esError: true);
      widget.onOrdenActualizada?.call();
    } catch (e) {
      if (!mounted) return;
      _mostrarNotificacion(
        'Error al actualizar el despacho: $e',
        esError: true,
      );
    } finally {
      if (mounted) {
        setState(() => _procesando = false);
      }
    }
  }

  Future<void> _manejarEdicion() async {
    final nuevoDestino = await mostrarModalEditarDestino(
      context,
      destinoActual: _centroMedicoDestino,
    );
    if (nuevoDestino == null) return;

    await _ejecutarAccion(
      operacion: () => widget.onGuardarDestino != null
          ? widget.onGuardarDestino!(widget.orden.id, nuevoDestino)
          : DespachoRepository.actualizarDestino(widget.orden.id, nuevoDestino),
      onExitoLocal: () => _centroMedicoDestino = nuevoDestino,
      mensajeExito: 'Destino del despacho actualizado correctamente.',
    );
  }

  Future<void> _manejarCancelacion() async {
    final confirmado = await mostrarDialogoCancelarOrden(
      context,
      idOrden: widget.orden.id,
    );
    if (!confirmado) return;
    await _ejecutarAccion(
      operacion: () => widget.onCancelarOrden != null
          ? widget.onCancelarOrden!(widget.orden.id)
          : DespachoRepository.cancelarOrden(widget.orden.id),
      onExitoLocal: () => _estado = 'Cancelada',
      mensajeExito: 'Orden cancelada y unidades liberadas al inventario.',
    );
  }

  Future<void> _manejarSalidaEnRuta() async {
    final confirmado = await mostrarDialogoMarcarEnRuta(
      context,
      idOrden: widget.orden.id,
    );
    if (!confirmado) return;

    await _ejecutarAccion(
      operacion: () => widget.onMarcarEnRuta != null
          ? widget.onMarcarEnRuta!(widget.orden.id)
          : DespachoRepository.confirmarSalida(widget.orden.id),
      onExitoLocal: () => _estado = 'En ruta',
      mensajeExito: 'Despacho marcado como "En ruta".',
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool esPendiente = _estado == 'Pendiente';
    final String ruta = '${widget.orden.sedeOrigen} → $_centroMedicoDestino';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    ruta,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(label: Text(_estado)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Orden #${widget.orden.id} • ${widget.orden.unidadesIds.length} unidad(es)',
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
            if (esPendiente) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _procesando ? null : _manejarEdicion,
                    icon: const Icon(Icons.edit),
                    label: const Text('Editar destino'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _procesando ? null : _manejarCancelacion,
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancelar orden'),
                  ),
                  ElevatedButton.icon(
                    onPressed: _procesando ? null : _manejarSalidaEnRuta,
                    icon: const Icon(Icons.local_shipping),
                    label: const Text('En ruta'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
