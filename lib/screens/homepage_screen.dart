import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'clientes_screen.dart';
import 'produccion_screen.dart';
import 'ventas_screen.dart';
import 'gastos_screen.dart';
import 'login_screen.dart';
import 'reempaque_screen.dart';
import 'reparto_utilidades_screen.dart'; // NUEVA IMPORTACIÓN

class HomePageScreen extends StatelessWidget {
  const HomePageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Marichips - Panel Control', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
              }
            },
          )
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _construirResumenFinanciero(context),
                  const SizedBox(height: 25),
                  const Text("Bodega", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 10),
                  _construirInventario(),
                  const SizedBox(height: 25),
                  const Text("Operaciones", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
          
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              children: [
                MenuButton(title: "Producción", icon: Icons.add_business, color: Colors.blue, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProduccionScreen()))),
                MenuButton(title: "Ventas", icon: Icons.point_of_sale, color: Theme.of(context).colorScheme.primary, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const VentasScreen()))),
                MenuButton(title: "Gastos", icon: Icons.trending_down, color: Theme.of(context).colorScheme.error, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const GastosScreen()))),
                MenuButton(title: "Clientes", icon: Icons.people, color: Colors.orange, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ClientesScreen()))),
                MenuButton(title: "Reempaque", icon: Icons.sync_alt, color: Colors.teal, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ReempaqueScreen()))),
                // NUEVO BOTÓN
                MenuButton(title: "Reparto", icon: Icons.account_balance_wallet, color: Colors.purple.shade400, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RepartoUtilidadesScreen()))),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }

  Widget _construirResumenFinanciero(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('ventas').snapshots(),
      builder: (context, snapshotVentas) {
        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('gastos').snapshots(),
          builder: (context, snapshotGastos) {
            // AÑADIMOS EL TERCER STREAM PARA LOS REPARTOS
            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('repartos').snapshots(),
              builder: (context, snapshotRepartos) {
                double ingresosTotales = 0.0;
                double gastosTotales = 0.0;
                double repartosTotales = 0.0; // Lo que ya se llevaron

                if (snapshotVentas.hasData) {
                  for (var doc in snapshotVentas.data!.docs) {
                    ingresosTotales += (doc.data() as Map<String, dynamic>)['total'] ?? 0.0;
                  }
                }

                if (snapshotGastos.hasData) {
                  for (var doc in snapshotGastos.data!.docs) {
                    gastosTotales += (doc.data() as Map<String, dynamic>)['monto'] ?? 0.0;
                  }
                }

                if (snapshotRepartos.hasData) {
                  for (var doc in snapshotRepartos.data!.docs) {
                    repartosTotales += (doc.data() as Map<String, dynamic>)['total_retirado'] ?? 0.0;
                  }
                }

                // NUEVA FÓRMULA MATEMÁTICA
                double utilidadNeta = ingresosTotales - gastosTotales - repartosTotales;

                return Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
                      ),
                      child: Column(
                        children: [
                          Text('Efectivo en Caja', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary.withOpacity(0.9), fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 5),
                          Text('\$${utilidadNeta.toStringAsFixed(2)}', style: TextStyle(color: Theme.of(context).colorScheme.onPrimary, fontSize: 36, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(child: MiniCardFinanzas(titulo: 'Ingresos', valor: '\$${ingresosTotales.toStringAsFixed(2)}', color: Theme.of(context).colorScheme.primary)),
                        const SizedBox(width: 15),
                        Expanded(child: MiniCardFinanzas(titulo: 'Gastos', valor: '\$${gastosTotales.toStringAsFixed(2)}', color: Theme.of(context).colorScheme.error)),
                      ],
                    ),
                  ],
                );
              }
            );
          },
        );
      },
    );
  }

  Widget _construirInventario() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('inventario').doc('unidades_disponibles').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        var data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
        
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              InventarioItem(etiqueta: '20g', cantidad: data['pequena'] ?? 0),
              const SizedBox(width: 10),
              InventarioItem(etiqueta: '40g', cantidad: data['mediana'] ?? 0),
              const SizedBox(width: 10),
              InventarioItem(etiqueta: '75g', cantidad: data['grande'] ?? 0),
              const SizedBox(width: 10),
              InventarioItem(etiqueta: 'Pqte', cantidad: data['paquete'] ?? 0, esPaquete: true),
              const SizedBox(width: 10),
              InventarioItem(etiqueta: 'Sueltas', cantidad: data['sueltas_10c'] ?? 0),
            ],
          ),
        );
      },
    );
  }
}

// (Los Widgets MiniCardFinanzas, InventarioItem y MenuButton se mantienen exactamente iguales)
class MiniCardFinanzas extends StatelessWidget {
  final String titulo; final String valor; final Color color;
  const MiniCardFinanzas({super.key, required this.titulo, required this.valor, required this.color});
  @override Widget build(BuildContext context) { return Container(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.shade200)), child: Column(children: [Text(titulo, style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600)), const SizedBox(height: 5), Text(valor, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.bold))],)); }
}

class InventarioItem extends StatelessWidget {
  final String etiqueta; final int cantidad; final bool esPaquete;
  const InventarioItem({super.key, required this.etiqueta, required this.cantidad, this.esPaquete = false});
  @override Widget build(BuildContext context) {
    Color colorFondo = cantidad < 10 ? Colors.red.shade50 : (esPaquete ? Colors.purple.shade50 : Theme.of(context).colorScheme.primary.withOpacity(0.1));
    Color colorTexto = cantidad < 10 ? Colors.red : (esPaquete ? Colors.purple : Theme.of(context).colorScheme.primary);
    return Container(width: 75, padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: colorFondo, borderRadius: BorderRadius.circular(12), border: Border.all(color: colorTexto.withOpacity(0.3))), child: Column(children: [Text(etiqueta, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 14)), const SizedBox(height: 8), Text(cantidad.toString(), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colorTexto))],));
  }
}

class MenuButton extends StatelessWidget {
  final String title; final IconData icon; final Color color; final VoidCallback onTap;
  const MenuButton({super.key, required this.title, required this.icon, required this.color, required this.onTap});
  @override Widget build(BuildContext context) { return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(25), child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(25), boxShadow: [BoxShadow(color: color.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))], border: Border.all(color: color.withOpacity(0.2), width: 1.5)), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle), child: Icon(icon, size: 35, color: color)), const SizedBox(height: 12), Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87))],))); }
}