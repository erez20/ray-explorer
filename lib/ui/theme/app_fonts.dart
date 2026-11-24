import 'package:flutter/material.dart';

abstract final class AppFonts {
  static const nauticalFamily = 'CormorantGaramond';
  static const instrumentCardinal = TextStyle(
    fontSize: 24,
    height: 1,
    fontWeight: FontWeight.w800,
  );
  static const instrumentLabel = TextStyle(
    fontSize: 14,
    height: 1.1,
    fontWeight: FontWeight.w700,
  );
  static const instrumentReading = TextStyle(
    fontSize: 18,
    height: 1.1,
    fontWeight: FontWeight.w600,
  );
  static const instrumentHeading = TextStyle(
    fontFamily: nauticalFamily,
    fontSize: 16,
    height: 1,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );
  static const instrumentValue = TextStyle(
    fontFamily: nauticalFamily,
    fontSize: 18,
    height: 1.05,
    fontWeight: FontWeight.w700,
  );
  static const instrumentCaption = TextStyle(
    fontSize: 10,
    height: 1.15,
    fontWeight: FontWeight.w500,
  );
  static const attribution = TextStyle(
    fontSize: 12,
    height: 1.2,
    fontWeight: FontWeight.w500,
  );
}
