import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final themeProvider = StateProvider((ref) => ThemeMode.system);

const success = Color(0xFF22C55E);
const accent = Color(0xFF6366F1);

ThemeData storeTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: brightness,
  ).copyWith(
    primary: light ? accent : null,
    secondary: const Color(0xFF14B8A6),
    surface: light ? Colors.white : null,
    onSurface: light ? const Color(0xFF0F172A) : null,
    onSurfaceVariant: light ? const Color(0xFF64748B) : null,
    error: const Color(0xFFEF4444),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: light ? const Color(0xFFF8FAFC) : scheme.surface,
  );
}
