import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';

/// Permite arrastar listas com o rato (Edge/Chrome); por defeito só o toque arrasta.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };
}
