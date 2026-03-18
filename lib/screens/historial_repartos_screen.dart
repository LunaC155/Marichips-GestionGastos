import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HistorialRepartosScreen extends StatefulWidget {
  const HistorialRepartosScreen({super.key});

  @override
  State<HistorialRepartosScreen> createState() => _HistorialRepartosScreenState();
}

class _HistorialRepartosScreenState extends State<HistorialRepartosScreen> {

  void _confirmarEliminacion(DocumentReference docRef) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Anular Reparto?'),
        content: const Text('¿Estás seguro de anular este reparto de ganancias? El dinero volverá a reflejarse en tu Efectivo en Caja.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: Colors.black54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              docRef.delete();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reparto anulado con éxito'), backgroundColor: Colors.orange));
            },
            child: const Text('Sí, Anular'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial de Repartos'), backgroundColor: Colors.purple.shade400, foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('repartos').orderBy('fecha', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var documentos = snapshot.data!.docs;
          if (documentos.isEmpty) return const Center(child: Text('Aún no se han repartido ganancias', style: TextStyle(color: Colors.black54)));

          return ListView.builder(
            itemCount: documentos.length,
            itemBuilder: (context, index) {
              var reparto = documentos[index].data() as Map<String, dynamic>;
              String fechaStr = 'Sin fecha';
              if (reparto['fecha'] != null) {
                fechaStr = DateFormat('dd/MM/yyyy HH:mm').format((reparto['fecha'] as Timestamp).toDate());
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet, color: Colors.purple),
                  title: Text('Retiro Total: \$${(reparto['total_retirado'] ?? 0.0).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Text(
                    '${reparto['socio1_nombre']}: \$${(reparto['socio1_monto'] ?? 0.0).toStringAsFixed(2)}\n'
                    '${reparto['socio2_nombre']}: \$${(reparto['socio2_monto'] ?? 0.0).toStringAsFixed(2)}\n'
                    'Fecha: $fechaStr',
                    style: const TextStyle(color: Colors.black87),
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmarEliminacion(documentos[index].reference),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}