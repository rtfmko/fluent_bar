import 'package:fluent_bar/src/internal.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final Map<String, (IconData, IconData)> icons = <String, (IconData, IconData)>{
    'close': (FluentBarIcons.close, Icons.close_rounded),
    'check': (FluentBarIcons.check, Icons.check_circle),
    'success': (FluentBarIcons.success, Icons.check_circle_outline),
    'error': (FluentBarIcons.error, Icons.error_outline),
    'warning': (FluentBarIcons.warning, Icons.warning_amber_rounded),
    'info': (FluentBarIcons.info, Icons.info_outline),
    'cupertinoClose': (FluentBarIcons.cupertinoClose, CupertinoIcons.xmark),
    'cupertinoSuccess': (FluentBarIcons.cupertinoSuccess, CupertinoIcons.check_mark_circled),
    'cupertinoError': (FluentBarIcons.cupertinoError, CupertinoIcons.clear_thick_circled),
    'cupertinoWarning': (FluentBarIcons.cupertinoWarning, CupertinoIcons.exclamationmark_triangle),
    'cupertinoInfo': (FluentBarIcons.cupertinoInfo, CupertinoIcons.info),
  };

  final Map<String, (Color, Color)> colors = <String, (Color, Color)>{
    'transparent': (FluentBarColors.transparent, Colors.transparent),
    'black': (FluentBarColors.black, Colors.black),
    'black87': (FluentBarColors.black87, Colors.black87),
    'black54': (FluentBarColors.black54, Colors.black54),
    'black26': (FluentBarColors.black26, Colors.black26),
    'white': (FluentBarColors.white, Colors.white),
    'white70': (FluentBarColors.white70, Colors.white70),
    'systemGrey': (FluentBarColors.systemGrey, CupertinoColors.systemGrey.color),
    'systemGrey2': (FluentBarColors.systemGrey2, CupertinoColors.systemGrey2.color),
    for (final bool dark in <bool>[false, true]) ...<String, (Color, Color)>{
      'systemGrey6 dark: $dark': (FluentBarColors.systemGrey6(dark: dark), dark ? CupertinoColors.systemGrey6.darkColor : CupertinoColors.systemGrey6.color),
      'activeBlue dark: $dark': (FluentBarColors.activeBlue(dark: dark), dark ? CupertinoColors.activeBlue.darkColor : CupertinoColors.activeBlue.color),
      'label dark: $dark': (FluentBarColors.label(dark: dark), dark ? CupertinoColors.label.darkColor : CupertinoColors.label.color),
      'secondaryLabel dark: $dark': (FluentBarColors.secondaryLabel(dark: dark), dark ? CupertinoColors.secondaryLabel.darkColor : CupertinoColors.secondaryLabel.color),
      'systemBackground dark: $dark': (FluentBarColors.systemBackground(dark: dark), dark ? CupertinoColors.systemBackground.darkColor : CupertinoColors.systemBackground.color),
    },
  };

  for (final MapEntry<String, (Color, Color)> color in colors.entries) {
    test('${color.key} is the color of Material and Cupertino the library used before', () {
      expect(color.value.$1.toARGB32(), color.value.$2.toARGB32());
    });
  }

  for (final MapEntry<String, (IconData, IconData)> icon in icons.entries) {
    test('${icon.key} is the glyph of Material and Cupertino the library used before', () {
      final (IconData own, IconData flutter) = icon.value;
      expect(own.codePoint, flutter.codePoint);
      expect(own.fontFamily, flutter.fontFamily);
      expect(own.fontPackage, flutter.fontPackage);
      expect(own.matchTextDirection, flutter.matchTextDirection);
    });
  }
}
