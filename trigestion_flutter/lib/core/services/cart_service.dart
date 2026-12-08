import 'package:flutter/foundation.dart';

class CartItem {
  final int idProducto;
  final String nombre;
  final double precioUnitario;
  final int? idPresentacion;
  final String? presentacionNombre;
  final int unidadesPorPaca;
  final int stockDisponible;
  int cantidad;

  CartItem({
    required this.idProducto,
    required this.nombre,
    required this.precioUnitario,
    this.idPresentacion,
    this.presentacionNombre,
    this.unidadesPorPaca = 1,
    required this.stockDisponible,
    this.cantidad = 1,
  });

  String get key => '${idProducto}_${idPresentacion ?? 0}';
  double get subtotal => precioUnitario * cantidad;
  int get unidadesTotales => cantidad * unidadesPorPaca;
}

class CartService extends ChangeNotifier {
  final List<CartItem> _items = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get totalItems => _items.fold(0, (sum, i) => sum + i.cantidad);
  double get totalAmount => _items.fold(0.0, (sum, i) => sum + i.subtotal);
  bool get isEmpty => _items.isEmpty;

  void addItem(CartItem item) {
    final idx = _items.indexWhere((i) => i.key == item.key);
    if (idx >= 0) {
      _items[idx].cantidad += item.cantidad;
    } else {
      _items.add(item);
    }
    notifyListeners();
  }

  void updateQuantity(String key, int delta) {
    final idx = _items.indexWhere((i) => i.key == key);
    if (idx < 0) return;
    final next = _items[idx].cantidad + delta;
    if (next <= 0) {
      _items.removeAt(idx);
    } else {
      _items[idx].cantidad = next;
    }
    notifyListeners();
  }

  void removeItem(String key) {
    _items.removeWhere((i) => i.key == key);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
