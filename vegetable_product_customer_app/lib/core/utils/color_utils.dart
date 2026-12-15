import 'package:flutter/material.dart';

Color? parseHexColor(String? colorCode) {
  if (colorCode == null || colorCode.trim().isEmpty) return null;
  var hex = colorCode.trim().replaceAll('#', '');
  if (hex.length == 3) {
    hex = hex.split('').map((digit) => '$digit$digit').join();
  }
  if (hex.length == 6) hex = 'FF$hex';
  if (hex.length != 8) return null;
  final value = int.tryParse(hex, radix: 16);
  return value == null ? null : Color(value);
}
