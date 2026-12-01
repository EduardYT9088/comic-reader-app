import 'package:flutter/material.dart';

import '../../core/providers/comic_provider.dart';
import '../../core/providers/provider_registry.dart';

class ProvidersScreen extends StatefulWidget {
  const ProvidersScreen({super.key, required this.registry});

  final ProviderRegistry registry;

  @override
  State<ProvidersScreen> createState() => _ProvidersScreenState();
}

class _ProvidersScreenState extends State<ProvidersScreen> {
  final Map<String, ProviderHealth> _healthResults = {};
  final Set<String> _testingIds = {};

  Future<void> _testProvider(ComicProvider provider) async {
    setState(() => _testingIds.add(provider.id));
    final result = await provider.checkHealth();
    if (!mounted) return;
    setState(() {
      _testingIds.remove(provider.id);
      _healthResults[provider.id] = result;
    });
  }

  Future<void> _showAddJsonProviderDialog() async {
    final nameController = TextEditingController();
    final urlController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Agregar proveedor JSON'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                hintText: 'Ej. Mi Servidor Local',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL base de la API',
                hintText: 'https://tu-api-autorizada.com/api',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    if (confirmed == true && urlController.text.trim().isNotEmpty) {
      widget.registry.addJsonApiProvider(
        name: nameController.text,
        baseUrl: urlController.text,
      );
      setState(() {});
    }

    nameController.dispose();
    urlController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final providers = widget.registry.providers;
    final activeId = widget.registry.activeProvider.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Proveedores'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddJsonProviderDialog,
        icon: const Icon(Icons.add),
        label: const Text('API JSON'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: providers.length,
        itemBuilder: (context, index) {
          final provider = providers[index];
          final isActive = provider.id == activeId;
          final isTesting = _testingIds.contains(provider.id);
          final health = _healthResults[provider.id];

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: isActive
                  ? BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                      width: 1.5,
                    )
                  : BorderSide.none,
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          provider.name,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                      if (isActive)
                        const Chip(
                          label: Text('Activo'),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    provider.description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    provider.baseUrl,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Colors.white54,
                        ),
                  ),
                  if (health != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      '${health.ok ? "OK" : "ERROR"} (${health.latencyMs} ms): ${health.message}',
                      style: TextStyle(
                        fontSize: 12,
                        color: health.ok ? Colors.greenAccent : Colors.redAccent,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed:
                            isTesting ? null : () => _testProvider(provider),
                        icon: isTesting
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.network_check, size: 18),
                        label: const Text('Probar'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: isActive
                            ? null
                            : () {
                                widget.registry.selectProvider(provider.id);
                                setState(() {});
                              },
                        child: Text(isActive ? 'Seleccionado' : 'Usar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
