import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'historial_ventas_screen.dart';

class VentasScreen extends StatefulWidget {
  const VentasScreen({super.key});

  @override
  State<VentasScreen> createState() => _VentasScreenState();
}

class _VentasScreenState extends State<VentasScreen> {
  String? _clienteSeleccionado;
  
  // Variables para agregar al carrito
  String _formatoSeleccionado = '';
  final TextEditingController _cantidadController = TextEditingController();
  final TextEditingController _precioController = TextEditingController();
  
  // Variables de Cuentas por Cobrar
  String _estadoPago = 'Pagado'; // 'Pagado' o 'Por Cobrar'
  final TextEditingController _abonoController = TextEditingController();

  // EL CARRITO DE COMPRAS
  List<Map<String, dynamic>> _carrito = [];
  double _totalVenta = 0.0;
  bool _estaGuardando = false;

  final CollectionReference _ventasColl = FirebaseFirestore.instance.collection('ventas');
  final CollectionReference _clientesColl = FirebaseFirestore.instance.collection('clientes');
  final DocumentReference _inventarioDoc = FirebaseFirestore.instance.collection('inventario').doc('unidades_disponibles');

  void _seleccionarFormato(String formato, double precioBase) {
    setState(() {
      _formatoSeleccionado = formato;
      _precioController.text = precioBase.toStringAsFixed(2);
      _cantidadController.text = '1'; // Cantidad por defecto
    });
  }

  void _agregarAlCarrito() {
    if (_formatoSeleccionado.isEmpty || _cantidadController.text.isEmpty || _precioController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona formato, cantidad y precio'), backgroundColor: Colors.red));
      return;
    }

    int cantidad = int.tryParse(_cantidadController.text) ?? 0;
    double precio = double.tryParse(_precioController.text) ?? 0.0;
    double subtotal = cantidad * precio;

    if (cantidad <= 0) return;

    setState(() {
      _carrito.add({
        'formato': _formatoSeleccionado,
        'cantidad': cantidad,
        'precio_unitario': precio,
        'subtotal': subtotal,
      });
      _calcularTotalVenta();
      
      _formatoSeleccionado = '';
      _cantidadController.clear();
      _precioController.clear();
    });
  }

  void _eliminarDelCarrito(int index) {
    setState(() {
      _carrito.removeAt(index);
      _calcularTotalVenta();
    });
  }

  void _calcularTotalVenta() {
    double total = 0;
    for (var item in _carrito) {
      total += item['subtotal'];
    }
    _totalVenta = total;
    if (_estadoPago == 'Pagado') {
      _abonoController.text = _totalVenta.toStringAsFixed(2);
    }
  }

  Future<void> _registrarVentaMultiple() async {
    // Validamos que el nombre no esté vacío
    if (_clienteSeleccionado == null || _clienteSeleccionado!.trim().isEmpty || _carrito.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Falta cliente o productos en el carrito'), backgroundColor: Colors.red));
      return;
    }

    double abono = double.tryParse(_abonoController.text) ?? 0.0;
    double saldo = _totalVenta - abono;

    if (abono > _totalVenta) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('El abono no puede ser mayor al total'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _estaGuardando = true);

    try {
      int restarPequena = 0; int restarMediana = 0; int restarGrande = 0; int restarPaquete = 0;

      for (var item in _carrito) {
        if (item['formato'] == '20g') restarPequena += item['cantidad'] as int;
        else if (item['formato'] == '40g') restarMediana += item['cantidad'] as int;
        else if (item['formato'] == '75g') restarGrande += item['cantidad'] as int;
        else if (item['formato'] == 'Paquete') restarPaquete += item['cantidad'] as int;
      }

      WriteBatch batch = FirebaseFirestore.instance.batch();

      DocumentReference nuevaVentaRef = _ventasColl.doc();
      batch.set(nuevaVentaRef, {
        'cliente_nombre': _clienteSeleccionado!.trim(), // Guardamos el nombre limpio de espacios
        'productos': _carrito, 
        'total': _totalVenta,
        'abono': abono,
        'saldo': saldo,
        'estado_pago': saldo <= 0 ? 'Pagado' : 'Pendiente',
        'fecha': FieldValue.serverTimestamp(),
      });

      batch.update(_inventarioDoc, {
        'pequena': FieldValue.increment(-restarPequena),
        'mediana': FieldValue.increment(-restarMediana),
        'grande': FieldValue.increment(-restarGrande),
        'paquete': FieldValue.increment(-restarPaquete),
        'ultima_actualizacion': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Venta registrada con éxito'), backgroundColor: Colors.green));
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
        title: const Text('Registrar Venta'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_edu),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HistorialVentasScreen())),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. NUEVA SELECCIÓN DE CLIENTE (AUTOCOMPLETAR)
            StreamBuilder<QuerySnapshot>(
              stream: _clientesColl.orderBy('nombre').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                // Extraemos todos los nombres a una lista simple
                List<String> clientesNombres = snapshot.data!.docs.map((doc) => doc['nombre'].toString()).toList();

                return Autocomplete<String>(
                  optionsBuilder: (TextEditingValue textEditingValue) {
                    if (textEditingValue.text.isEmpty) {
                      return const Iterable<String>.empty(); // No muestra sugerencias si está vacío
                    }
                    // Filtra buscando coincidencias en cualquier parte del nombre (ignorando mayúsculas)
                    return clientesNombres.where((String cliente) {
                      return cliente.toLowerCase().contains(textEditingValue.text.toLowerCase());
                    });
                  },
                  onSelected: (String seleccion) {
                    setState(() => _clienteSeleccionado = seleccion);
                    FocusScope.of(context).unfocus(); // Oculta el teclado al seleccionar
                  },
                  fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                    return TextField(
                      controller: textEditingController,
                      focusNode: focusNode,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (valor) {
                        _clienteSeleccionado = valor; // Guarda el texto aunque sea un cliente nuevo no listado
                      },
                      decoration: const InputDecoration(
                        labelText: 'Buscar o Escribir Cliente',
                        hintText: 'Ej. Juan...',
                        prefixIcon: Icon(Icons.person_search),
                        border: OutlineInputBorder(),
                      ),
                    );
                  },
                  // Diseño visual de la caja de sugerencias
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(8)),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: 200, 
                            maxWidth: MediaQuery.of(context).size.width - 32, // Ajusta al ancho de la pantalla
                          ),
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final String option = options.elementAt(index);
                              return InkWell(
                                onTap: () => onSelected(option),
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Text(option, style: const TextStyle(fontSize: 16)),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const Divider(height: 40, thickness: 2),

            // 2. SELECCIÓN DE PRODUCTOS
            const Text('Agregar Producto a la Factura', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: [
                _BotonFormato('20g', 0.20),
                _BotonFormato('40g', 0.40),
                _BotonFormato('75g', 0.75),
                _BotonFormato('Paquete', 1.00),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(child: TextField(controller: _cantidadController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cant.', border: OutlineInputBorder()))),
                const SizedBox(width: 10),
                Expanded(child: TextField(controller: _precioController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Precio (\$)', border: OutlineInputBorder()))),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.add_shopping_cart, size: 35),
                  color: Theme.of(context).colorScheme.primary,
                  onPressed: _agregarAlCarrito,
                )
              ],
            ),
            
            const SizedBox(height: 20),

            // 3. VISUALIZACIÓN DEL CARRITO
            Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(10)),
              height: 150, 
              child: _carrito.isEmpty 
                ? const Center(child: Text('El carrito está vacío', style: TextStyle(color: Colors.grey)))
                : ListView.builder(
                    itemCount: _carrito.length,
                    itemBuilder: (context, index) {
                      var item = _carrito[index];
                      return ListTile(
                        dense: true,
                        title: Text('${item['cantidad']}x ${item['formato']}'),
                        subtitle: Text('A \$${item['precio_unitario'].toStringAsFixed(2)} c/u'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('\$${item['subtotal'].toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(icon: const Icon(Icons.delete, color: Colors.red, size: 20), onPressed: () => _eliminarDelCarrito(index)),
                          ],
                        ),
                      );
                    },
                  ),
            ),
            const Divider(height: 40, thickness: 2),

            // 4. MÉTODOS DE PAGO Y ABONOS
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(border: OutlineInputBorder(), labelText: 'Estado de Pago'),
              value: _estadoPago,
              items: ['Pagado', 'Por Cobrar'].map((String valor) {
                return DropdownMenuItem<String>(value: valor, child: Text(valor, style: TextStyle(color: valor == 'Por Cobrar' ? Colors.red : Colors.black87, fontWeight: FontWeight.bold)));
              }).toList(),
              onChanged: (v) {
                setState(() {
                  _estadoPago = v!;
                  if (_estadoPago == 'Pagado') {
                    _abonoController.text = _totalVenta.toStringAsFixed(2);
                  } else {
                    _abonoController.text = '0.00'; 
                  }
                });
              },
            ),
            const SizedBox(height: 15),

            if (_estadoPago == 'Por Cobrar') ...[
              TextField(
                controller: _abonoController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Abono Inicial (\$)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.money)),
                onChanged: (val) => setState(() {}), 
              ),
              const SizedBox(height: 10),
              Text('Saldo Restante: \$${(_totalVenta - (double.tryParse(_abonoController.text) ?? 0.0)).toStringAsFixed(2)}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16)),
            ],

            const SizedBox(height: 20),

            // TOTAL Y BOTÓN GUARDAR
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total a Facturar:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('\$${_totalVenta.toStringAsFixed(2)}', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)),
                ],
              ),
            ),
            const SizedBox(height: 20),

            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 55)),
              onPressed: _estaGuardando ? null : _registrarVentaMultiple,
              child: _estaGuardando ? const CircularProgressIndicator(color: Colors.white) : const Text('GUARDAR VENTA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _BotonFormato(String etiqueta, double precioBase) {
    bool seleccionado = _formatoSeleccionado == etiqueta;
    return InkWell(
      onTap: () => _seleccionarFormato(etiqueta, precioBase),
      child: Container(
        width: 75,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: seleccionado ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.secondary.withOpacity(0.3),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: seleccionado ? Theme.of(context).colorScheme.primary : Colors.grey.shade400),
        ),
        child: Column(
          children: [
            Text(etiqueta, style: TextStyle(fontWeight: FontWeight.bold, color: seleccionado ? Colors.white : Colors.black87)),
            Text('\$$precioBase', style: TextStyle(fontSize: 10, color: seleccionado ? Colors.white : Colors.black54)),
          ],
        ),
      ),
    );
  }
}