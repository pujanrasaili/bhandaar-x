import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'product.dart';

class CartLine {
  CartLine(this.product, this.quantity);
  final Product product;
  int quantity;

  // Work in paisa (whole numbers) so totals have no rounding errors
  int get unitPaisa => (product.sellingPrice * 100).round();
  int get linePaisa => unitPaisa * quantity;
}

class Cart extends ChangeNotifier {
  static const _uuid = Uuid();
  final Map<String, CartLine> _lines = {};
  String? _requestId;

  List<CartLine> get lines => _lines.values.toList();
  bool get isEmpty => _lines.isEmpty;
  int get itemCount => _lines.values.fold(0, (sum, l) => sum + l.quantity);
  int get totalPaisa => _lines.values.fold(0, (sum, l) => sum + l.linePaisa);
  double get total => totalPaisa / 100;

  /// One id per attempt. Retrying an unchanged cart (for example after a
  /// timeout) reuses it, so the server recognises a repeat and never sells
  /// twice. Any edit to the cart creates a fresh id.
  String get clientRequestId => _requestId ??= _uuid.v4();

  int quantityOf(String productId) => _lines[productId]?.quantity ?? 0;

  /// Returns false when there is no more stock to add.
  bool add(Product product) {
    final current = quantityOf(product.id);
    if (current >= product.stockQty) return false;
    if (current == 0) {
      _lines[product.id] = CartLine(product, 1);
    } else {
      _lines[product.id]!.quantity = current + 1;
    }
    _changed();
    return true;
  }

  void setQuantity(String productId, int quantity) {
    final line = _lines[productId];
    if (line == null) return;
    if (quantity <= 0) {
      _lines.remove(productId);
    } else {
      line.quantity = quantity > line.product.stockQty ? line.product.stockQty : quantity;
    }
    _changed();
  }

  void clear() {
    _lines.clear();
    _changed();
  }

  void _changed() {
    _requestId = null;
    notifyListeners();
  }
}
