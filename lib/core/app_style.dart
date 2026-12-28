import 'package:flutter/material.dart';

abstract final class AppStyle {
  static const gold = Color(0xFFD8BC78);

  static double spacing(BuildContext context) {
    return (MediaQuery.sizeOf(context).height * .02).clamp(12.0, 24.0);
  }
}
