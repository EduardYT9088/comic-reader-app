import 'package:flutter/material.dart';

import 'core/providers/provider_registry.dart';
import 'features/catalog/catalog_screen.dart';

void main() {
  runApp(ComicReaderApp());
}

class ComicReaderApp extends StatefulWidget {
  ComicReaderApp({super.key, ProviderRegistry? registry})
      : registry = registry ?? ProviderRegistry();

  final ProviderRegistry registry;

  @override
  State<ComicReaderApp> createState() => _ComicReaderAppState();
}

class _ComicReaderAppState extends State<ComicReaderApp> {
  @override
  void dispose() {
    widget.registry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Comic Reader',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6366F1),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0F172A),
        cardTheme: const CardThemeData(
          color: Color(0xFF1E293B),
          elevation: 0,
        ),
      ),
      home: CatalogScreen(registry: widget.registry),
    );
  }
}
