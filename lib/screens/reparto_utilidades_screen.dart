import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'historial_repartos_screen.dart';

class RepartoUtilidadesScreen extends StatefulWidget {
  const RepartoUtilidadesScreen({super.key});

  @override
  State<RepartoUtilidadesScreen> createState() => _RepartoUtilidadesScreenState();
}

class _RepartoUtilidadesScreenState extends State<RepartoUtilidadesScreen> {
  
  // NOMBRES FIJOS DE LOS SOCIOS (Regla de negocio)
  final String _nombreSocio1 = 'Nancy Contreras';
  final String _nombreSocio2 = 'Jefferson Luna';

  // Solo necesitamos controladores para los montos de dinero
  final TextEditingController _montoSocio1Controller = TextEditingController();
  final TextEditingController _montoSocio2Controller = TextEditingController();

  double _utilidadDisponible = 0.0;
  bool _calculandoUtilidad = true;
  bool _estaGuardando = false;

  @override
  void initState() {
    super.initState();
    _calcularUtilidadActual();
  }

  // Calculamos cuánto dinero hay realmente en caja
  Future<void> _calcularUtilidadActual() async {
    try {
      double ingresos = 0.0; double gastos = 0.0; double repartosPrevios = 0.0;

      var snapVentas = await FirebaseFirestore.instance.collection('ventas').get();
      for (var doc in snapVentas.docs) { ingresos += (doc.data())['total'] ?? 0.0; }

      var snapGastos = await FirebaseFirestore.instance.collection('gastos').get();
      for (var doc in snapGastos.docs) { gastos += (doc.data())['monto'] ?? 0.0; }

      var snapRepartos = await FirebaseFirestore.instance.collection('repartos').get();
      for (var doc in snapRepartos.docs) { repartosPrevios += (doc.data())['total_retirado'] ?? 0.0; }

      setState(() {
        _utilidadDisponible = ingresos - gastos - repartosPrevios;
        _calculandoUtilidad = false;
      });
    } catch (e) {
      setState(() => _calculandoUtilidad = false);
    }
  }

  Future<void> _guardarReparto() async {
    double montoSocio1 = double.tryParse(_montoSocio1Controller.text) ?? 0.0;
    double montoSocio2 = double.tryParse(_montoSocio2Controller.text) ?? 0.0;
    
    // REGLA DE NEGOCIO ESTRICTA: Ningún socio puede retirar $0 o quedar vacío
    if (montoSocio1 <= 0 || montoSocio2 <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ambos socios (Nancy y Jefferson) deben retirar una cantidad mayor a \$0.00'), backgroundColor: Colors.red));
      return;
    }

    double totalARetirar = montoSocio1 + montoSocio2;

    // Validación de seguridad: No pueden sacar más de lo que hay
    if (totalARetirar > _utilidadDisponible) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No hay suficientes fondos en caja para este retiro'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _estaGuardando = true);

    try {
      await FirebaseFirestore.instance.collection('repartos').add({
        'socio1_nombre': _nombreSocio1,
        'socio1_monto': montoSocio1,
        'socio2_nombre': _nombreSocio2,
        'socio2_monto': montoSocio2,
        'total_retirado': totalARetirar,
        'fecha': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reparto registrado con éxito'), backgroundColor: Colors.green));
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
        title: const Text('Repartir Ganancias'),
        backgroundColor: Colors.purple.shade400,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HistorialRepartosScreen())),
          )
        ],
      ),
      body: _calculandoUtilidad 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // TARJETA DE UTILIDAD DISPONIBLE
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.purple.shade200)),
                  child: Column(
                    children: [
                      const Text('Dinero en Caja Disponible', style: TextStyle(fontSize: 16, color: Colors.black54, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 5),
                      Text('\$${_utilidadDisponible.toStringAsFixed(2)}', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.purple.shade700)),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                // FORMULARIO NANCY
                Text(_nombreSocio1, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.purple)),
                const SizedBox(height: 10),
                TextField(
                  controller: _montoSocio1Controller, 
                  keyboardType: const TextInputType.numberWithOptions(decimal: true), 
                  decoration: const InputDecoration(labelText: 'Monto a retirar (\$)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.attach_money))
                ),
                const SizedBox(height: 25),

                // FORMULARIO JEFFERSON
                Text(_nombreSocio2, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.purple)),
                const SizedBox(height: 10),
                TextField(
                  controller: _montoSocio2Controller, 
                  keyboardType: const TextInputType.numberWithOptions(decimal: true), 
                  decoration: const InputDecoration(labelText: 'Monto a retirar (\$)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.attach_money))
                ),
                
                const SizedBox(height: 40),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple.shade400, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 55)),
                  onPressed: _estaGuardando ? null : _guardarReparto,
                  child: _estaGuardando ? const CircularProgressIndicator(color: Colors.white) : const Text('REGISTRAR REPARTO', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
    );
  }
}