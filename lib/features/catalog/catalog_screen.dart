import 'package:flutter/material.dart';

import '../../core/models/comic_models.dart';
import '../../core/providers/provider_registry.dart';
import '../detail/detail_screen.dart';
import '../providers/providers_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.registry});

  final ProviderRegistry registry;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  Future<List<ComicTitle>>? _catalogFuture;
  String _activeQuery = '';

  @override
  void initState() {
    super.initState();
    widget.registry.addListener(_onRegistryChanged);
    _loadCatalog();
  }

  @override
  void dispose() {
    widget.registry.removeListener(_onRegistryChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onRegistryChanged() {
    if (!mounted) return;
    _loadCatalog();
  }

  void _loadCatalog() {
    setState(() {
      _catalogFuture = widget.registry.activeProvider.fetchCatalog(
        page: 1,
        query: _activeQuery.isEmpty ? null : _activeQuery,
      );
    });
  }

  void _submitSearch(String value) {
    _activeQuery = value.trim();
    _loadCatalog();
  }

  Future<void> _openProviders() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProvidersScreen(registry: widget.registry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = widget.registry.activeProvider;

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onTap: _openProviders,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Catálogo'),
              Text(
                '${provider.name} ▾',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Proveedores',
            onPressed: _openProviders,
            icon: const Icon(Icons.extension_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: _submitSearch,
              decoration: InputDecoration(
                hintText: 'Buscar título, autor o género...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _submitSearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => _loadCatalog(),
              child: FutureBuilder<List<ComicTitle>>(
                future: _catalogFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 80),
                        Icon(
                          Icons.cloud_off_outlined,
                          size: 56,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            'No se pudo cargar el catálogo:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: FilledButton.icon(
                            onPressed: _loadCatalog,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reintentar'),
                          ),
                        ),
                      ],
                    );
                  }

                  final items = snapshot.data ?? const [];
                  if (items.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 100),
                        Icon(Icons.menu_book_outlined, size: 56),
                        SizedBox(height: 12),
                        Center(child: Text('No se encontraron títulos.')),
                      ],
                    );
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 200,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.64,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return _ComicCard(
                        item: item,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DetailScreen(
                                provider: provider,
                                titleSummary: item,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComicCard extends StatelessWidget {
  const _ComicCard({required this.item, required this.onTap});

  final ComicTitle item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Color(item.accentColorValue);

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: item.coverUrl != null && item.coverUrl!.isNotEmpty
                  ? Image.network(
                      item.coverUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _FallbackCover(
                        title: item.title,
                        accent: accent,
                      ),
                    )
                  : _FallbackCover(title: item.title, accent: accent),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.status.label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackCover extends StatelessWidget {
  const _FallbackCover({required this.title, required this.accent});

  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, accent.withAlpha(140)],
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.auto_stories_rounded, size: 32, color: Colors.white70),
          const Spacer(),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
