import 'package:cloud_firestore/cloud_firestore.dart';

// 1. Modelo para Clientes
class Cliente {
  String id;
  String nombre;

  Cliente({required this.id, required this.nombre});

  // Convierte un documento de Firebase a un objeto Cliente
  factory Cliente.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return Cliente(id: doc.id, nombre: data['nombre'] ?? '');
  }
}

// 2. Modelo para Ventas (ACTUALIZADO: Carrito y Cuentas por Cobrar)
class Venta {
  String id;
  String clienteNombre;
  List<dynamic> productos; // Arreglo que contiene el carrito de compras
  double total;
  double abono;            // Dinero que el cliente adelantó
  double saldo;            // Dinero que el cliente aún debe
  String estadoPago;       // 'Pagado' o 'Pendiente'
  DateTime fecha;

  Venta({
    required this.id,
    required this.clienteNombre,
    required this.productos,
    required this.total,
    required this.abono,
    required this.saldo,
    required this.estadoPago,
    required this.fecha,
  });

  // Convierte el objeto a un mapa para enviarlo a Firebase
  Map<String, dynamic> toMap() {
    return {
      'cliente_nombre': clienteNombre,
      'productos': productos,
      'total': total,
      'abono': abono,
      'saldo': saldo,
      'estado_pago': estadoPago,
      'fecha': Timestamp.fromDate(fecha),
    };
  }
}

// 3. Modelo para Inventario (ACTUALIZADO: Paquetes y Sueltas)
class Inventario {
  int pequena;
  int mediana;
  int grande;
  int paquete;       // Paquetes completos de $1
  int sueltas10c;    // Funditas sueltas de 10 ctvs

  Inventario({
    required this.pequena, 
    required this.mediana, 
    required this.grande,
    required this.paquete,
    required this.sueltas10c,
  });

  // Convierte un documento de Firebase a un objeto Inventario
  factory Inventario.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map;
    return Inventario(
      pequena: data['pequena'] ?? 0,
      mediana: data['mediana'] ?? 0,
      grande: data['grande'] ?? 0,
      paquete: data['paquete'] ?? 0,
      sueltas10c: data['sueltas_10c'] ?? 0,
    );
  }
}