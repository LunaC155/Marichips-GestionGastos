import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'historial_produccion_screen.dart'; 

class ProduccionScreen extends StatefulWidget {
  const ProduccionScreen({super.key});

  @override
  State<ProduccionScreen> createState() => _ProduccionScreenState();
}

class _ProduccionScreenState extends State<ProduccionScreen> {
  final TextEditingController _quintalesController = TextEditingController();
  final TextEditingController _pequenaController = TextEditingController(); // 20g
  final TextEditingController _medianaController = TextEditingController(); // 40g
  final TextEditingController _grandeController = TextEditingController(); // 75g
  final TextEditingController _paqueteController = TextEditingController(); // Paquetes $1
  final TextEditingController _sueltasController = TextEditingController(); // NUEVO: Sueltas 10c

  bool _estaGuardando = false;

  final CollectionReference _produccionColl = FirebaseFirestore.instance.collection('produccion');
  final DocumentReference _inventarioDoc = FirebaseFirestore.instance.collection('inventario').doc('unidades_disponibles');

  Future<void> _guardarProduccion() async {
    if (_quintalesController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ingresa los quintales'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _estaGuardando = true);

    try {
      double quintales = double.parse(_quintalesController.text);
      int pequena = int.tryParse(_pequenaController.text) ?? 0;
      int mediana = int.tryParse(_medianaController.text) ?? 0;
      int grande = int.tryParse(_grandeController.text) ?? 0;
      int paquetesIngresados = int.tryParse(_paqueteController.text) ?? 0; 
      int nuevasSueltas = int.tryParse(_sueltasController.text) ?? 0;

      // 1. LEER EL INVENTARIO ACTUAL PARA CALCULAR LAS SUELTAS
      DocumentSnapshot inv = await _inventarioDoc.get();
      int sueltasActuales = 0;
      if (inv.exists && inv.data() != null) {
        sueltasActuales = (inv.data() as Map<String, dynamic>)['sueltas_10c'] ?? 0;
      }

      // 2. LÓGICA MATEMÁTICA DE PAQUETES
      int totalSueltas = sueltasActuales + nuevasSueltas;
      int paquetesExtra = totalSueltas ~/ 12; // División entera: Cuántos grupos de 12 se forman
      int sueltasFinales = totalSueltas % 12; // El residuo: Lo que sobra que no llega a 12

      int totalPaquetesAGuardar = paquetesIngresados + paquetesExtra;

      // 3. GUARDAR EL HISTORIAL
      await _produccionColl.add({
        'fecha': FieldValue.serverTimestamp(),
        'quintales_usados': quintales,
        'fundas_generadas': {
          'pequena': pequena,
          'mediana': mediana,
          'grande': grande,
          'paquete': totalPaquetesAGuardar,
          'sueltas_10c': nuevasSueltas,
        },
      });

      // 4. ACTUALIZAR EL INVENTARIO
      await _inventarioDoc.set({
        'pequena': FieldValue.increment(pequena),
        'mediana': FieldValue.increment(mediana),
        'grande': FieldValue.increment(grande),
        'paquete': FieldValue.increment(totalPaquetesAGuardar), 
        'sueltas_10c': sueltasFinales, // Reemplazamos el valor con el residuo final
        'ultima_actualizacion': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        String msjExtra = paquetesExtra > 0 ? '\n¡Se armó $paquetesExtra paquete(s) extra con las sueltas!' : '';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Producción guardada.$msjExtra'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      setState(() => _estaGuardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nueva Producción'), 
        backgroundColor: Colors.blue.shade300, 
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HistorialProduccionScreen())),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: _quintalesController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Quintales procesados (Ej. 1.5)', border: OutlineInputBorder())),
            const SizedBox(height: 20),
            const Text('Fundas Generadas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: _pequenaController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '20g', border: OutlineInputBorder()))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _medianaController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '40g', border: OutlineInputBorder()))),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: TextField(controller: _grandeController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '75g', border: OutlineInputBorder()))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _paqueteController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Paquete completo (\$1)', border: OutlineInputBorder()))),
              ],
            ),
            const SizedBox(height: 10),
            // NUEVO CAMPO DE SUELTAS
            TextField(controller: _sueltasController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Funditas sueltas (10ctvos) que sobraron', border: OutlineInputBorder(), prefixIcon: Icon(Icons.shopping_bag_outlined))),
            const SizedBox(height: 40),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade300, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
              onPressed: _estaGuardando ? null : _guardarProduccion,
              child: _estaGuardando ? const CircularProgressIndicator() : const Text('GUARDAR PRODUCCIÓN'),
            ),
          ],
        ),
      ),
    );
  }
}