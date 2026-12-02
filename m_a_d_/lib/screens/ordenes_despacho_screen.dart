import 'package:flutter/material.dart';
import 'package:m_a_d_/screens/detalles_orden_despacho_screen.dart';
import 'package:m_a_d_/misc/orden_despacho.dart';
import 'package:m_a_d_/repositories/despacho_repository.dart';

/// Lista las órdenes de despacho con su ruta ("sede origen → hospital destino")
/// y su estado actual. Al tocar una orden se abre su detalle.
class OrdenesDespachoScreen extends StatefulWidget {
  const OrdenesDespachoScreen({super.key});

  @override
  State<OrdenesDespachoScreen> createState() => _OrdenesDespachoScreenState();
}

class _OrdenesDespachoScreenState extends State<OrdenesDespachoScreen> {
  List<OrdenDespacho> _ordenes = [];
  bool _estaCargando = true;

  @override
  void initState() {
    super.initState();
    _cargarOrdenes();
  }

  Future<void> _cargarOrdenes() async {
    setState(() => _estaCargando = true);

    List<OrdenDespacho> ordenes = [];
    String? error;
    try {
      // Las órdenes cuya ventana de preparación expiró pasan a "En ruta"
      // antes de mostrarlas, para no ofrecer acciones que ya no aplican.
      await DespachoRepository.transicionarOrdenesVencidas();
      ordenes = await DespachoRepository.obtenerOrdenes();
      // Las más recientes primero.
      ordenes.sort((a, b) => b.fechaSolicitud.compareTo(a.fechaSolicitud));
    } catch (e) {
      error = 'Error al cargar las órdenes de despacho: $e';
    }

    if (!mounted) return;
    setState(() {
      _ordenes = ordenes;
      _estaCargando = false;
    });

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _abrirDetalle(OrdenDespacho orden) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetallesOrdenDespachoScreen(ordenId: orden.id),
      ),
    );
    // Al volver, el estado de la orden pudo haber cambiado en el detalle.
    if (mounted) _cargarOrdenes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Órdenes de despacho'),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
      ),
      body: _estaCargando
          ? const Center(child: CircularProgressIndicator())
          : _ordenes.isEmpty
          ? _construirPantallaVacia()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _ordenes.length,
              itemBuilder: (context, index) =>
                  _construirTarjeta(_ordenes[index]),
            ),
    );
  }

  Widget _construirTarjeta(OrdenDespacho orden) {
    final cantidad = orden.unidadesIds.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: () => _abrirDetalle(orden),
        leading: Icon(Icons.local_shipping_outlined, color: Colors.red.shade700),
        title: Text(
          '${orden.sedeOrigen} → ${orden.centroMedicoDestino}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Orden #${orden.id} · $cantidad ${cantidad == 1 ? 'unidad' : 'unidades'}',
        ),
        trailing: EstadoOrdenBadge(estado: orden.estado),
      ),
    );
  }

  Widget _construirPantallaVacia() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.local_shipping_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No hay órdenes de despacho registradas.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
          ),
        ],
      ),
    );
  }
}