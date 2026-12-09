import 'package:flutter/material.dart';

class NavigationAwareFabLocation extends FloatingActionButtonLocation {
  const NavigationAwareFabLocation(this.clearance);

  final double clearance;

  @override
  Offset getOffset(ScaffoldPrelayoutGeometry geometry) {
    final standard = FloatingActionButtonLocation.endFloat.getOffset(geometry);
    final safeY =
        geometry.scaffoldSize.height -
        clearance -
        geometry.floatingActionButtonSize.height -
        16;
    return Offset(standard.dx, standard.dy < safeY ? standard.dy : safeY);
  }
}
