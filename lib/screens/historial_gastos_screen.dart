import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HistorialGastosScreen extends StatefulWidget {
  const HistorialGastosScreen({super.key});

  @override
  State<HistorialGastosScreen> createState() => _HistorialGastosScreenState();
}

class _HistorialGastosScreenState extends State<HistorialGastosScreen> {
  
  void _confirmarEliminacion(DocumentReference docRef) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar Gasto?'),
        content: const Text('¿Estás seguro de que deseas anular este gasto? El dinero volverá a sumarse a tu Efectivo en Caja automáticamente.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: Colors.black54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              docRef.delete(); // Borra el gasto
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Gasto eliminado con éxito'), backgroundColor: Colors.orange));
            },
            child: const Text('Sí, Eliminar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Historial de Gastos'), backgroundColor: Colors.red.shade400, foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('gastos').orderBy('fecha', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var documentos = snapshot.data!.docs;
          if (documentos.isEmpty) return const Center(child: Text('No hay gastos registrados', style: TextStyle(color: Colors.black54)));

          return ListView.builder(
            itemCount: documentos.length,
            itemBuilder: (context, index) {
              var gasto = documentos[index].data() as Map<String, dynamic>;
              String fechaStr = 'Sin fecha';
              if (gasto['fecha'] != null) {
                fechaStr = DateFormat('dd/MM/yyyy HH:mm').format((gasto['fecha'] as Timestamp).toDate());
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: const Icon(Icons.money_off, color: Colors.red),
                  title: Text(gasto['descripcion'] ?? 'Gasto', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Fecha: $fechaStr'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('\$${(gasto['monto'] ?? 0.0).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red)),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _confirmarEliminacion(documentos[index].reference),
                      ),
                    ],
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