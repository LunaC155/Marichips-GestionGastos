import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ReempaqueScreen extends StatefulWidget {
  const ReempaqueScreen({super.key});

  @override
  State<ReempaqueScreen> createState() => _ReempaqueScreenState();
}

class _ReempaqueScreenState extends State<ReempaqueScreen> {
  String _formatoOrigen = 'mediana'; // 40g por defecto
  String _formatoDestino = 'pequena'; // 20g por defecto
  
  final TextEditingController _cantidadAbiertasController = TextEditingController();
  final TextEditingController _cantidadGeneradasController = TextEditingController();

  bool _procesando = false;
  final DocumentReference _inventarioDoc = FirebaseFirestore.instance.collection('inventario').doc('unidades_disponibles');

  Future<void> _procesarReempaque() async {
    if (_cantidadAbiertasController.text.isEmpty || _cantidadGeneradasController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Llena ambas cantidades'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _procesando = true);

    try {
      int abiertas = int.parse(_cantidadAbiertasController.text);
      int generadas = int.parse(_cantidadGeneradasController.text);

      // Descontamos las que abrimos (-) y sumamos las nuevas (+)
      await _inventarioDoc.update({
        _formatoOrigen: FieldValue.increment(-abiertas),
        _formatoDestino: FieldValue.increment(generadas),
        'ultima_actualizacion': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Inventario actualizado con éxito'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _procesando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reempacar Producto'), backgroundColor: Colors.teal.shade400, foregroundColor: Colors.white),
      
      // AQUÍ ESTÁ LA MAGIA: Envolvimos todo en un SingleChildScrollView
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('¿Qué formato vas a abrir?', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButtonFormField<String>(
              value: _formatoOrigen,
              items: const [
                DropdownMenuItem(value: 'pequena', child: Text('20g')),
                DropdownMenuItem(value: 'mediana', child: Text('40g')),
                DropdownMenuItem(value: 'grande', child: Text('75g')),
                DropdownMenuItem(value: 'paquete', child: Text('Paquete \$1')),
              ],
              onChanged: (v) => setState(() => _formatoOrigen = v!),
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(controller: _cantidadAbiertasController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cantidad de fundas que abriste', border: OutlineInputBorder())),
            
            const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Icon(Icons.arrow_downward, size: 40, color: Colors.teal)),
            
            const Text('¿En qué formato las convertiste?', style: TextStyle(fontWeight: FontWeight.bold)),
            DropdownButtonFormField<String>(
              value: _formatoDestino,
              items: const [
                DropdownMenuItem(value: 'pequena', child: Text('20g')),
                DropdownMenuItem(value: 'mediana', child: Text('40g')),
                DropdownMenuItem(value: 'grande', child: Text('75g')),
                DropdownMenuItem(value: 'paquete', child: Text('Paquete \$1')),
              ],
              onChanged: (v) => setState(() => _formatoDestino = v!),
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(controller: _cantidadGeneradasController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cantidad de fundas nuevas que salieron', border: OutlineInputBorder())),
            
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal.shade400, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
              onPressed: _procesando ? null : _procesarReempaque,
              child: _procesando ? const CircularProgressIndicator() : const Text('ACTUALIZAR INVENTARIO'),
            ),
          ],
        ),
      ),
    );
  }
}