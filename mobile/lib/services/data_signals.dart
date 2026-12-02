import 'package:flutter/foundation.dart';

/// Tiny app-wide "something changed" signal. After a sale, the Products tab
/// listens to this and reloads, so stock numbers are never stale.
class DataSignals {
  static final productsChanged = ValueNotifier<int>(0);
  static void notifyProductsChanged() => productsChanged.value++;
}
