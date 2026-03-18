import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final TextEditingController _nombreController = TextEditingController();
  final CollectionReference _clientesColl = FirebaseFirestore.instance.collection('clientes');

  Future<void> _agregarCliente() async {
    if (_nombreController.text.isNotEmpty) {
      await _clientesColl.add({
        'nombre': _nombreController.text,
        'fecha_registro': FieldValue.serverTimestamp(),
      });
      _nombreController.clear();
      if (mounted) Navigator.pop(context); 
    }
  }

  // NUEVA FUNCIÓN: Cuadro de confirmación antes de borrar
  void _confirmarEliminacion(DocumentReference docRef, String nombreCliente) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Eliminar Cliente?'),
        content: Text('¿Estás seguro de que deseas eliminar a "$nombreCliente" de tu directorio?\n\nNota: Sus ventas y deudas pasadas no se borrarán del historial.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx), 
            child: const Text('Cancelar', style: TextStyle(color: Colors.black54))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () {
              docRef.delete(); // Borramos al cliente
              Navigator.pop(ctx); // Cerramos el cuadro de diálogo
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cliente eliminado del directorio'), backgroundColor: Colors.orange)
              );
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
      appBar: AppBar(
        title: const Text('Mis Clientes'), 
        backgroundColor: Colors.orange.shade400, // Naranja integrado con tu tema
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder(
        stream: _clientesColl.orderBy('nombre').snapshots(),
        builder: (context, AsyncSnapshot<QuerySnapshot> snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          if (snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No tienes clientes registrados aún', style: TextStyle(color: Colors.black54)));
          }

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var cliente = snapshot.data!.docs[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange.shade100,
                    child: Icon(Icons.person, color: Colors.orange.shade800),
                  ),
                  title: Text(cliente['nombre'], style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    // Cambiamos el borrado directo por la función de confirmación
                    onPressed: () => _confirmarEliminacion(cliente.reference, cliente['nombre']), 
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange.shade400,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
        onPressed: () => _mostrarDialogoNuevoCliente(),
      ),
    );
  }

  void _mostrarDialogoNuevoCliente() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nuevo Cliente'),
        content: TextField(
          controller: _nombreController,
          textCapitalization: TextCapitalization.words, // Para que la primera letra siempre sea mayúscula
          decoration: const InputDecoration(
            hintText: "Nombre del cliente",
            prefixIcon: Icon(Icons.person_add),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () {
              _nombreController.clear();
              Navigator.pop(context);
            }, 
            child: const Text('Cancelar', style: TextStyle(color: Colors.black54))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade400, foregroundColor: Colors.white), 
            onPressed: _agregarCliente, 
            child: const Text('Guardar')
          ),
        ],
      ),
    );
  }
}