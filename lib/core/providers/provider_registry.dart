import 'package:flutter/foundation.dart';

import 'anilist_provider.dart';
import 'comic_provider.dart';
import 'json_api_provider.dart';
import 'mangadex_provider.dart';
import 'mock_demo_provider.dart';

/// Central registry holding all configured [ComicProvider] instances and the
/// currently selected provider for the UI.
class ProviderRegistry extends ChangeNotifier {
  ProviderRegistry({List<ComicProvider>? initialProviders})
      : _providers = List<ComicProvider>.from(
          initialProviders ??
              [
                MangaDexProvider(),
                AniListProvider(),
                MockDemoProvider(),
              ],
        ) {
    assert(_providers.isNotEmpty, 'At least one ComicProvider is required.');
    _activeProviderId = _providers.first.id;
  }

  final List<ComicProvider> _providers;
  late String _activeProviderId;

  List<ComicProvider> get providers => List.unmodifiable(_providers);

  ComicProvider get activeProvider => _providers.firstWhere(
        (provider) => provider.id == _activeProviderId,
        orElse: () => _providers.first,
      );

  void selectProvider(String providerId) {
    if (_activeProviderId == providerId) return;
    final exists = _providers.any((p) => p.id == providerId);
    if (!exists) return;
    _activeProviderId = providerId;
    notifyListeners();
  }

  /// Registers a custom [JsonApiProvider] endpoint for testing an external API.
  void addJsonApiProvider({
    required String name,
    required String baseUrl,
  }) {
    final id = 'json-${DateTime.now().millisecondsSinceEpoch}';
    final provider = JsonApiProvider(
      id: id,
      name: name.trim().isEmpty ? 'API Personalizada' : name.trim(),
      baseUrl: baseUrl,
    );
    _providers.add(provider);
    _activeProviderId = id;
    notifyListeners();
  }
}
