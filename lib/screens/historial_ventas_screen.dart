import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HistorialVentasScreen extends StatefulWidget {
  const HistorialVentasScreen({super.key});

  @override
  State<HistorialVentasScreen> createState() => _HistorialVentasScreenState();
}

class _HistorialVentasScreenState extends State<HistorialVentasScreen> {
  
  Future<void> _registrarAbono(DocumentSnapshot doc, double montoAbono) async {
    var venta = doc.data() as Map<String, dynamic>;
    double abonoActual = venta['abono'] ?? 0.0;
    double saldoActual = venta['saldo'] ?? 0.0;

    double nuevoAbono = abonoActual + montoAbono;
    double nuevoSaldo = saldoActual - montoAbono;
    
    String nuevoEstado = nuevoSaldo <= 0 ? 'Pagado' : 'Pendiente';

    try {
      await doc.reference.update({
        'abono': nuevoAbono,
        'saldo': nuevoSaldo < 0 ? 0 : nuevoSaldo,
        'estado_pago': nuevoEstado,
      });

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(nuevoEstado == 'Pagado' ? '¡Deuda cancelada por completo!' : 'Abono registrado con éxito'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  Future<void> _anularVentaMultiple(DocumentSnapshot doc) async {
    var venta = doc.data() as Map<String, dynamic>;
    List<dynamic> productos = venta['productos'] ?? [];

    int sumarPequena = 0, sumarMediana = 0, sumarGrande = 0, sumarPaquete = 0;

    for (var item in productos) {
      if (item['formato'] == '20g') sumarPequena += item['cantidad'] as int;
      else if (item['formato'] == '40g') sumarMediana += item['cantidad'] as int;
      else if (item['formato'] == '75g') sumarGrande += item['cantidad'] as int;
      else if (item['formato'] == 'Paquete') sumarPaquete += item['cantidad'] as int;
    }

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();

      DocumentReference inventarioRef = FirebaseFirestore.instance.collection('inventario').doc('unidades_disponibles');
      batch.update(inventarioRef, {
        'pequena': FieldValue.increment(sumarPequena),
        'mediana': FieldValue.increment(sumarMediana),
        'grande': FieldValue.increment(sumarGrande),
        'paquete': FieldValue.increment(sumarPaquete),
        'ultima_actualizacion': FieldValue.serverTimestamp(),
      });

      batch.delete(doc.reference);
      await batch.commit();

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Venta anulada. Los productos volvieron a bodega.'), backgroundColor: Colors.orange));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _mostrarDialogoAbono(DocumentSnapshot doc) {
    var venta = doc.data() as Map<String, dynamic>;
    double saldoActual = venta['saldo'] ?? 0.0;
    TextEditingController abonoController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Registrar Abono', style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cliente: ${venta['cliente_nombre']}'),
            const SizedBox(height: 5),
            Text('Deuda actual: \$${saldoActual.toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            const SizedBox(height: 15),
            TextField(controller: abonoController, keyboardType: const TextInputType.numberWithOptions(decimal: true), autofocus: true, decoration: const InputDecoration(labelText: 'Monto a abonar (\$)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.attach_money))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: Colors.black54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
            onPressed: () {
              double monto = double.tryParse(abonoController.text) ?? 0.0;
              if (monto > 0 && monto <= saldoActual) {
                Navigator.pop(ctx);
                _registrarAbono(doc, monto);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Monto inválido'), backgroundColor: Colors.red));
              }
            },
            child: const Text('Guardar Abono'),
          ),
        ],
      ),
    );
  }

  void _confirmarAnulacion(DocumentSnapshot doc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Anular Factura?'),
        content: const Text('Esta acción borrará el registro financiero y devolverá TODOS los productos de esta factura a tu bodega.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: Colors.black54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              _anularVentaMultiple(doc);
            },
            child: const Text('Sí, Anular'),
          ),
        ],
      ),
    );
  }

  Widget _construirListaVentas(String estadoFiltro) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('ventas').where('estado_pago', isEqualTo: estadoFiltro).orderBy('fecha', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var documentos = snapshot.data!.docs;
        if (documentos.isEmpty) return const Center(child: Text('No hay registros en esta sección', style: TextStyle(color: Colors.black54)));

        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 80, top: 10),
          itemCount: documentos.length,
          itemBuilder: (context, index) {
            var venta = documentos[index].data() as Map<String, dynamic>;
            var docId = documentos[index];
            bool esPendiente = estadoFiltro == 'Pendiente';
            
            String fechaStr = 'Sin fecha';
            if (venta['fecha'] != null) {
              fechaStr = DateFormat('dd/MM/yyyy HH:mm').format((venta['fecha'] as Timestamp).toDate());
            }

            List<dynamic> productos = venta['productos'] ?? [];
            String resumenProductos = productos.map((p) => '${p['cantidad']}x ${p['formato']}').join(', ');

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text(venta['cliente_nombre'] ?? 'Desconocido', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                        Text('\$${(venta['total'] ?? 0.0).toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Theme.of(context).colorScheme.primary)),
                      ],
                    ),
                    const Divider(),
                    Text('Productos: $resumenProductos', style: const TextStyle(color: Colors.black87)),
                    Text('Fecha: $fechaStr', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (esPendiente)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Abonado: \$${(venta['abono'] ?? 0.0).toStringAsFixed(2)}', style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                              Text('Debe: \$${(venta['saldo'] ?? 0.0).toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ],
                          )
                        else
                          const Text('Cancelado al 100%', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),

                        Row(
                          children: [
                            if (esPendiente)
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 10)),
                                icon: const Icon(Icons.payments, size: 18),
                                label: const Text('Abonar'),
                                onPressed: () => _mostrarDialogoAbono(docId),
                              ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => _confirmarAnulacion(docId),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Historial y Cobros'),
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [
              Tab(icon: Icon(Icons.check_circle), text: 'Pagados'),
              Tab(icon: Icon(Icons.warning_amber_rounded), text: 'Por Cobrar'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _construirListaVentas('Pagado'),
            _construirListaVentas('Pendiente'),
          ],
        ),
      ),
    );
  }
}