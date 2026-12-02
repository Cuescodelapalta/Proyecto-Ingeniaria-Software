import 'package:flutter/material.dart';
import 'package:m_a_d_/misc/orden_despacho.dart';
import 'package:m_a_d_/repositories/despacho_repository.dart';
import 'package:m_a_d_/repositories/unidad_repository.dart';
import 'package:m_a_d_/widgets/despacho_acciones_ui.dart';

/// Detalles de una orden de despacho: datos de la orden, unidades vinculadas y
/// controles de gestion los cuales solo estan habilitados mientras la orden esta "Pendiente".
class DetallesOrdenDespachoScreen extends StatefulWidget {
  const DetallesOrdenDespachoScreen({super.key, required this.ordenId});
  final int ordenId;

  @override
  State<DetallesOrdenDespachoScreen> createState() =>
      _DetallesOrdenDespachoScreenState();
}

class _DetallesOrdenDespachoScreenState
    extends State<DetallesOrdenDespachoScreen> {
  OrdenDespacho? _orden;
  List<Map<String, dynamic>> _unidades = [];
  bool _estaCargando = true;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _cargarDetalle();
  }

  Future<void> _cargarDetalle() async {
    OrdenDespacho? orden;
    var unidades = <Map<String, dynamic>>[];
    String? error;
    try {
      // Si la ventana de preparacion expiro, entonmces, la orden ya pasa a "En ruta".
      await DespachoRepository.transicionarOrdenesVencidas();
      orden = await DespachoRepository.obtenerOrdenPorId(widget.ordenId);
      if (orden != null) {
        final ids = orden.unidadesIds;
        final inventario = await UnidadRepository.obtenerUnidades();
        unidades = inventario.where((u) => ids.contains(u['id'])).toList();
      }
    } catch (e) {
      error = 'Error al cargar la orden: $e';
    }

    if (!mounted) return;
    setState(() {
      _orden = orden;
      _unidades = unidades;
      _estaCargando = false;
    });

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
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
    required String mensajeExito,
  }) async {
    setState(() => _procesando = true);
    try {
      await operacion();
      await _cargarDetalle();
      _mostrarNotificacion(mensajeExito);
    } on DespachoNoModificableException catch (e) {
      await _cargarDetalle();
      _mostrarNotificacion(e.mensaje, esError: true);
    } catch (e) {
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

  Future<void> _manejarEditarDestino(OrdenDespacho orden) async {
    final nuevoDestino = await mostrarModalEditarDestino(
      context,
      destinoActual: orden.centroMedicoDestino,
    );
    if (nuevoDestino == null) return;

    await _ejecutarAccion(
      operacion: () =>
          DespachoRepository.actualizarDestino(orden.id, nuevoDestino),
      mensajeExito: 'Destino del despacho actualizado correctamente.',
    );
  }

  Future<void> _manejarCancelarOrden(OrdenDespacho orden) async {
    final confirmado = await mostrarDialogoCancelarOrden(
      context,
      idOrden: orden.id,
    );
    if (!confirmado) return;

    await _ejecutarAccion(
      operacion: () => DespachoRepository.cancelarOrden(orden.id),
      mensajeExito: 'Orden cancelada y unidades liberadas al inventario.',
    );
  }

  Future<void> _manejarConfirmarSalida(OrdenDespacho orden) async {
    final confirmado = await mostrarDialogoMarcarEnRuta(
      context,
      idOrden: orden.id,
    );
    if (!confirmado) return;

    await _ejecutarAccion(
      operacion: () => DespachoRepository.confirmarSalida(orden.id),
      mensajeExito: 'Despacho marcado como "En ruta".',
    );
  }

  @override
  Widget build(BuildContext context) {
    final orden = _orden;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de orden de despacho'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: _estaCargando
          ? const Center(child: CircularProgressIndicator())
          : orden == null
          ? Center(child: Text('No se encontró la orden N°${widget.ordenId}.'))
          : _construirDetalle(orden),
    );
  }

  Widget _construirDetalle(OrdenDespacho orden) {
    final esPendiente = orden.estado == 'Pendiente';
    final puedeModificar = esPendiente && !_procesando;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Orden #${orden.id}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            EstadoOrdenBadge(estado: orden.estado),
          ],
        ),
        const SizedBox(height: 16),
        _construirFila('Sede de origen', orden.sedeOrigen),
        _construirFila('Hospital de destino', orden.centroMedicoDestino),
        _construirFila(
          'Fecha de solicitud',
          _formatearFecha(orden.fechaSolicitud),
        ),
        const SizedBox(height: 16),
        Text(
          'Unidades vinculadas (${_unidades.length})',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        for (final unidad in _unidades) _construirTarjetaUnidad(unidad),
        const SizedBox(height: 16),
        const Text(
          'Gestión de la orden',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: puedeModificar ? () => _manejarEditarDestino(orden) : null,
          child: const Text('Editar destino'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: Colors.red.shade700),
          onPressed: puedeModificar ? () => _manejarCancelarOrden(orden) : null,
          child: const Text('Cancelar orden'),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: puedeModificar
              ? () => _manejarConfirmarSalida(orden)
              : null,
          child: const Text('Confirmar salida'),
        ),
      ],
    );
  }

  Widget _construirFila(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              etiqueta,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _construirTarjetaUnidad(Map<String, dynamic> unidad) {
    return Card(
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.red.shade700,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            '${unidad['tipo_sangre'] ?? ''}',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        title: Text('Unidad #${unidad['id']}'),
        subtitle: Text(
          '${unidad['volumen']} ml · ${unidad['sede'] ?? ''} · '
          'Caduca: ${unidad['fecha_caducidad'] ?? ''}',
        ),
        trailing: Text('${unidad['estado'] ?? ''}'),
      ),
    );
  }

  String _formatearFecha(DateTime fecha) {
    return '${fecha.day.toString().padLeft(2, '0')}/'
        '${fecha.month.toString().padLeft(2, '0')}/'
        '${fecha.year} '
        '${fecha.hour.toString().padLeft(2, '0')}:'
        '${fecha.minute.toString().padLeft(2, '0')}';
  }
}

/// Etiqueta de color con el estado de una orden de despacho
class EstadoOrdenBadge extends StatelessWidget {
  const EstadoOrdenBadge({super.key, required this.estado});

  final String estado;

  Color get _color => switch (estado) {
    'Pendiente' => Colors.orange.shade800,
    'En ruta' => Colors.green.shade700,
    'Cancelada' => Colors.grey.shade600,
    _ => Colors.blueGrey,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        estado,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
