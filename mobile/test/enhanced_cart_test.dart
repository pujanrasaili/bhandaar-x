import 'package:flutter_test/flutter_test.dart';

import 'package:bhandaarx/models/cart.dart';
import 'package:bhandaarx/models/customer.dart';
import 'package:bhandaarx/models/product.dart';
import 'package:bhandaarx/models/sale.dart';

const product = Product(
  id: 'product-1',
  name: 'Test product',
  sku: 'TEST-01',
  unit: 'pcs',
  sellingPrice: 99.99,
  costPrice: 60,
  stockQty: 5,
  lowStockAlert: 2,
  isLowStock: false,
);

const customer = Customer(
  id: 'customer-1',
  name: 'Test customer',
  phone: '9800000000',
);

void main() {
  test('Percentage discount rounds correctly', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setQuantity(product.id, 3);
    cart.setDiscountRateBps(1000);

    expect(cart.totalPaisa, 29997);
    expect(cart.discountPaisa, 3000);
    expect(cart.payablePaisa, 26997);
  });

  test('Percentage automatically recalculates when quantity changes', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setDiscountRateBps(1000);
    cart.setQuantity(product.id, 2);

    expect(cart.discountPaisa, 2000);
    expect(cart.payablePaisa, 17998);
  });

  test('Percentage outside valid range is rejected', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    expect(() => cart.setDiscountRateBps(-1), throwsArgumentError);
    expect(() => cart.setDiscountRateBps(10001), throwsArgumentError);
  });

  test('Switching to fixed discount clears percentage', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setDiscountRateBps(1000);
    cart.setDiscountPaisa(500);

    expect(cart.discountRateBps, isNull);
    expect(cart.discountPaisa, 500);
  });

  test('Payment method change generates a new request ID', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    final first = cart.clientRequestId;

    cart.setPaymentMethod('ESEWA');

    final second = cart.clientRequestId;

    expect(second, isNot(first));
    expect(cart.paymentMethod, 'ESEWA');

    cart.setPaymentMethod('ESEWA');
    expect(cart.clientRequestId, second);

    expect(() => cart.setPaymentMethod('INVALID'), throwsArgumentError);
  });

  test('Clearing a sale resets percentage and payment method', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setDiscountRateBps(1500);
    cart.setPaymentMethod('KHALTI');

    cart.clear();

    expect(cart.isEmpty, isTrue);
    expect(cart.discountRateBps, isNull);
    expect(cart.paymentMethod, isNull);
    expect(cart.discountPaisa, 0);
  });

  test('Discount reduces payable without changing subtotal', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setQuantity(product.id, 3);
    cart.setDiscountPaisa(1000);

    expect(cart.totalPaisa, 29997);
    expect(cart.payablePaisa, 28997);
    expect(cart.itemCount, 3);
    expect(cart.hasValidDiscount, isTrue);
  });

  test('Excessive discount is invalid', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setDiscountPaisa(10000);

    expect(cart.hasValidDiscount, isFalse);
  });

  test('Negative discount is rejected', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    expect(() => cart.setDiscountPaisa(-1), throwsArgumentError);
  });

  test('Customer change generates a new request ID', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);

    final original = cart.clientRequestId;

    cart.setCustomer(customer);

    expect(cart.customer?.id, customer.id);
    expect(cart.clientRequestId, isNot(original));
  });

  test('Discount change generates a new request ID', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);

    final original = cart.clientRequestId;

    cart.setDiscountPaisa(500);

    expect(cart.clientRequestId, isNot(original));
  });

  test('Unchanged sale retains its request ID', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setCustomer(customer);
    cart.setDiscountPaisa(500);

    final original = cart.clientRequestId;

    cart.setCustomer(customer);
    cart.setDiscountPaisa(500);
    cart.setQuantity(product.id, 1);

    expect(cart.clientRequestId, original);
  });

  test('Quantity cannot exceed available stock', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setQuantity(product.id, 50);

    expect(cart.quantityOf(product.id), 5);
    expect(cart.add(product), isFalse);
  });

  test('Reducing quantity can invalidate discount', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setQuantity(product.id, 3);
    cart.setDiscountPaisa(15000);

    expect(cart.hasValidDiscount, isTrue);

    cart.setQuantity(product.id, 1);

    expect(cart.hasValidDiscount, isFalse);
  });

  test('Full discount is valid with zero payable', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setDiscountPaisa(cart.totalPaisa);

    expect(cart.hasValidDiscount, isTrue);
    expect(cart.payablePaisa, 0);
  });

  test('Clearing cart also clears customer and discount', () {
    final cart = Cart();
    addTearDown(cart.dispose);

    cart.add(product);
    cart.setCustomer(customer);
    cart.setDiscountPaisa(500);

    cart.clear();

    expect(cart.isEmpty, isTrue);
    expect(cart.customer, isNull);
    expect(cart.discountPaisa, 0);
    expect(cart.payablePaisa, 0);
  });

  test('Historical sale without new fields still parses', () {
    final sale = Sale.fromJson({
      'id': 'sale-1',
      'customer': 'Old customer',
      'totalAmount': 100,
      'soldBy': 'Admin',
      'createdAt': '2026-12-09T00:00:00Z',
      'items': [],
    });

    expect(sale.customerId, isNull);
    expect(sale.discountAmount, 0);
    expect(sale.subtotalAmount, 100);
  });

  test('New discounted sale parses correctly', () {
    final sale = Sale.fromJson({
      'id': 'sale-2',
      'customer': 'Test customer',
      'customerId': 'customer-1',
      'totalAmount': 90,
      'discountAmount': 10,
      'soldBy': 'Staff',
      'createdAt': '2026-12-09T00:00:00Z',
      'items': [],
    });

    expect(sale.customerId, 'customer-1');
    expect(sale.discountAmount, 10);
    expect(sale.subtotalAmount, 100);
  });
}
