import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HistorialProduccionScreen extends StatefulWidget {
  const HistorialProduccionScreen({super.key});

  @override
  State<HistorialProduccionScreen> createState() => _HistorialProduccionScreenState();
}

class _HistorialProduccionScreenState extends State<HistorialProduccionScreen> {

  Future<void> _anularProduccion(DocumentSnapshot doc) async {
    var data = doc.data() as Map<String, dynamic>;
    var fundas = data['fundas_generadas'] as Map<String, dynamic>? ?? {};
    
    int peq = fundas['pequena'] ?? 0;
    int med = fundas['mediana'] ?? 0;
    int gra = fundas['grande'] ?? 0;
    int paq = fundas['paquete'] ?? 0;
    int sue = fundas['sueltas_10c'] ?? 0;

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      DocumentReference invRef = FirebaseFirestore.instance.collection('inventario').doc('unidades_disponibles');
      
      // Lógica avanzada para restar las sueltas correctamente
      DocumentSnapshot invSnap = await invRef.get();
      int sueltasActuales = (invSnap.data() as Map<String, dynamic>)['sueltas_10c'] ?? 0;
      
      int nuevasSueltas = sueltasActuales - sue;
      int paquetesARestarExtra = 0;
      
      // Si al restar sueltas quedamos en negativo, prestamos 1 paquete (12 sueltas)
      if (nuevasSueltas < 0) {
        nuevasSueltas += 12;
        paquetesARestarExtra = 1;
      }

      batch.update(invRef, {
        'pequena': FieldValue.increment(-peq),
        'mediana': FieldValue.increment(-med),
        'grande': FieldValue.increment(-gra),
        'paquete': FieldValue.increment(-(paq + paquetesARestarExtra)),
        'sueltas_10c': nuevasSueltas,
        'ultima_actualizacion': FieldValue.serverTimestamp(),
      });

      batch.delete(doc.reference); // Borra el historial
      await batch.commit();

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Producción anulada. Productos descontados de bodega.'), backgroundColor: Colors.orange));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  void _confirmarAnulacion(DocumentSnapshot doc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Anular Producción?'),
        content: const Text('Al anular esta producción, se restarán automáticamente de tu bodega TODAS las fundas que se generaron en este lote. ¿Deseas continuar?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar', style: TextStyle(color: Colors.black54))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              Navigator.pop(ctx);
              _anularProduccion(doc);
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
      appBar: AppBar(title: const Text('Historial Producción'), backgroundColor: Colors.blue.shade400, foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('produccion').orderBy('fecha', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var documentos = snapshot.data!.docs;
          if (documentos.isEmpty) return const Center(child: Text('No hay producciones', style: TextStyle(color: Colors.black54)));

          return ListView.builder(
            itemCount: documentos.length,
            itemBuilder: (context, index) {
              var prod = documentos[index].data() as Map<String, dynamic>;
              var fundas = prod['fundas_generadas'] as Map<String, dynamic>? ?? {};
              String fechaStr = 'Sin fecha';
              if (prod['fecha'] != null) {
                fechaStr = DateFormat('dd/MM/yyyy HH:mm').format((prod['fecha'] as Timestamp).toDate());
              }

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: const Icon(Icons.factory, color: Colors.blue),
                  title: Text('Procesado: ${prod['quintales_usados']} qq', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '20g: ${fundas['pequena'] ?? 0} | 40g: ${fundas['mediana'] ?? 0}\n'
                    '75g: ${fundas['grande'] ?? 0} | Pqtes: ${fundas['paquete'] ?? 0}\n'
                    'Sueltas: ${fundas['sueltas_10c'] ?? 0} | Fecha: $fechaStr',
                    style: const TextStyle(color: Colors.black87),
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmarAnulacion(documentos[index]),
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