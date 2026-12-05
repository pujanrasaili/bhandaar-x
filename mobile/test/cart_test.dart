import 'package:bhandaarx/models/cart.dart';
import 'package:bhandaarx/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

Product product({String id = 'p1', double price = 25, int stock = 10}) =>
    Product(
      id: id,
      name: 'Item $id',
      sku: null,
      unit: 'pcs',
      sellingPrice: price,
      costPrice: null,
      stockQty: stock,
      lowStockAlert: 5,
      isLowStock: false,
    );

void main() {
  test('cannot add more than the stock', () {
    final cart = Cart();
    final p = product(stock: 2);
    expect(cart.add(p), isTrue);
    expect(cart.add(p), isTrue);
    expect(cart.add(p), isFalse);
    expect(cart.quantityOf('p1'), 2);
  });

  test('total is calculated in whole paisa', () {
    final cart = Cart();
    final p = product(price: 99.99, stock: 5);
    cart.add(p);
    cart.add(p);
    cart.add(p);
    expect(cart.totalPaisa, 29997);
    expect(cart.total, 299.97);
  });

  test('setQuantity caps at stock and removes at zero', () {
    final cart = Cart();
    final p = product(stock: 4);
    cart.add(p);
    cart.setQuantity('p1', 99);
    expect(cart.quantityOf('p1'), 4);
    cart.setQuantity('p1', 0);
    expect(cart.isEmpty, isTrue);
  });

  test('request id is stable until the cart changes', () {
    final cart = Cart();
    final p = product();
    cart.add(p);
    final first = cart.clientRequestId;
    expect(cart.clientRequestId, first);
    cart.add(p);
    expect(cart.clientRequestId, isNot(first));
  });
}
