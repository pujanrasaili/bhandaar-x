import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import 'customer.dart';
import 'product.dart';
import 'supplier.dart' show paymentMethods;

class CartLine {
  CartLine(this.product, this.quantity);

  final Product product;
  int quantity;

  int get unitPaisa => (product.sellingPrice * 100).round();
  int get linePaisa => unitPaisa * quantity;
}

class Cart extends ChangeNotifier {
  static const _uuid = Uuid();

  final Map<String, CartLine> _lines = {};

  String? _requestId;
  Customer? _customer;
  int _discountPaisa = 0;
  int? _discountRateBps;
  String? _paymentMethod;

  List<CartLine> get lines => _lines.values.toList();

  bool get isEmpty => _lines.isEmpty;

  int get itemCount =>
      _lines.values.fold(0, (sum, line) => sum + line.quantity);

  // Preserve the existing subtotal interface.
  int get totalPaisa =>
      _lines.values.fold(0, (sum, line) => sum + line.linePaisa);

  double get total => totalPaisa / 100;

  Customer? get customer => _customer;

  int? get discountRateBps => _discountRateBps;

  String? get paymentMethod => _paymentMethod;

  int get discountPaisa {
    final rate = _discountRateBps;

    if (rate == null) return _discountPaisa;

    // Calculate and round in integer paisa.
    final whole = (totalPaisa ~/ 10000) * rate;
    final remainder = (totalPaisa % 10000) * rate;

    return whole + (remainder + 5000) ~/ 10000;
  }

  double get discountAmount => discountPaisa / 100;

  int get payablePaisa => totalPaisa - discountPaisa;

  double get payable => payablePaisa / 100;

  bool get hasValidDiscount =>
      totalPaisa <= 9999999999 &&
      discountPaisa >= 0 &&
      discountPaisa <= totalPaisa &&
      discountPaisa <= 9999999999;

  String get clientRequestId => _requestId ??= _uuid.v4();

  int quantityOf(String productId) => _lines[productId]?.quantity ?? 0;

  int _maximum(Product product) =>
      product.stockQty > 1000000 ? 1000000 : product.stockQty;

  bool add(Product product) {
    final current = quantityOf(product.id);

    if (current >= _maximum(product)) return false;

    _lines[product.id] = CartLine(product, current + 1);

    _changed();
    return true;
  }

  void setQuantity(String productId, int quantity) {
    final line = _lines[productId];

    if (line == null) return;

    final maximum = _maximum(line.product);
    final next = quantity > maximum ? maximum : quantity;

    if (next == line.quantity) return;

    if (next <= 0) {
      _lines.remove(productId);
    } else {
      line.quantity = next;
    }

    if (_lines.isEmpty) {
      _customer = null;
      _discountPaisa = 0;
      _discountRateBps = null;
      _paymentMethod = null;
    }

    _changed();
  }

  void setCustomer(Customer? customer) {
    if (_customer?.id == customer?.id && _customer?.name == customer?.name) {
      return;
    }

    _customer = customer;
    _changed();
  }

  void setDiscountPaisa(int amount) {
    if (amount < 0 || amount > 9999999999) {
      throw ArgumentError('Invalid discount');
    }

    if (amount == _discountPaisa && _discountRateBps == null) return;

    _discountRateBps = null;

    _discountPaisa = amount;
    _changed();
  }

  void setDiscountRateBps(int rate) {
    if (rate < 0 || rate > 10000) {
      throw ArgumentError('Invalid discount percentage');
    }

    if (_discountRateBps == rate) return;

    _discountRateBps = rate;
    _discountPaisa = 0;
    _changed();
  }

  void setPaymentMethod(String method) {
    if (!paymentMethods.containsKey(method)) {
      throw ArgumentError('Invalid payment method');
    }

    if (_paymentMethod == method) return;

    _paymentMethod = method;
    _changed();
  }

  void clear() {
    _lines.clear();
    _customer = null;
    _discountPaisa = 0;
    _discountRateBps = null;
    _paymentMethod = null;
    _changed();
  }

  // Any meaningful change represents a new sale request.
  void _changed() {
    _requestId = null;
    notifyListeners();
  }
}
