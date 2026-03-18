import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'historial_gastos_screen.dart'; 

class GastosScreen extends StatefulWidget {
  const GastosScreen({super.key});

  @override
  State<GastosScreen> createState() => _GastosScreenState();
}

class _GastosScreenState extends State<GastosScreen> {
  final TextEditingController _descripcionController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  
  bool _estaGuardando = false;

  final CollectionReference _gastosColl = FirebaseFirestore.instance.collection('gastos');

  Future<void> _registrarGasto() async {
    if (_descripcionController.text.isEmpty || _valorController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor llena todos los campos'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() {
      _estaGuardando = true;
    });

    try {
      double monto = double.parse(_valorController.text);

      await _gastosColl.add({
        'descripcion': _descripcionController.text.trim(),
        'monto': monto,
        'fecha': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gasto registrado con éxito'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() {
        _estaGuardando = false;
      });
    }
  }

  @override
  void dispose() {
    _descripcionController.dispose();
    _valorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Añadir Gasto'),
        backgroundColor: Theme.of(context).colorScheme.error.withOpacity(0.7), // Rojo pálido integrado con el tema
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HistorialGastosScreen())),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Detalle del Gasto',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            
            TextField(
              controller: _descripcionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descripción',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit_note),
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _valorController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Valor del gasto (\$)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 40),

            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error.withOpacity(0.7), // Rojo pálido integrado con el tema
                  foregroundColor: Colors.white,
                ),
                icon: _estaGuardando ? const SizedBox.shrink() : const Icon(Icons.save),
                label: _estaGuardando
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('REGISTRAR GASTO', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                onPressed: _estaGuardando ? null : _registrarGasto,
              ),
            ),
          ],
        ),
      ),
    );
  }
}