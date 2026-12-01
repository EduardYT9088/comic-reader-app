import '../models/comic_models.dart';

/// Diagnostic result returned by [ComicProvider.checkHealth].
class ProviderHealth {
  const ProviderHealth({
    required this.ok,
    required this.message,
    this.latencyMs = 0,
    this.sampleCount = 0,
  });

  final bool ok;
  final String message;
  final int latencyMs;
  final int sampleCount;
}

/// Exception thrown when a provider fails to fetch or parse content.
class ProviderException implements Exception {
  const ProviderException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => statusCode != null
      ? 'ProviderException($statusCode): $message'
      : 'ProviderException: $message';
}

/// Contract that every content source (mock, local archive, or authorized API)
/// must implement to plug into the reader app.
abstract class ComicProvider {
  String get id;
  String get name;
  String get description;
  String get baseUrl;
  bool get isDemo => false;

  /// Fetches a paginated list of titles, optionally filtered by [query].
  Future<List<ComicTitle>> fetchCatalog({int page = 1, String? query});

  /// Fetches full metadata and chapters for [titleId].
  Future<ComicDetail> fetchDetail(String titleId);

  /// Fetches ordered pages for [chapterId].
  Future<List<ChapterPage>> fetchChapterPages(String chapterId);

  /// Runs a lightweight check against [fetchCatalog] to verify connectivity.
  Future<ProviderHealth> checkHealth() async {
    final stopwatch = Stopwatch()..start();
    try {
      final items = await fetchCatalog(page: 1);
      stopwatch.stop();
      return ProviderHealth(
        ok: true,
        message: 'Conexión exitosa (${items.length} títulos encontrados)',
        latencyMs: stopwatch.elapsedMilliseconds,
        sampleCount: items.length,
      );
    } catch (error) {
      stopwatch.stop();
      return ProviderHealth(
        ok: false,
        message: error.toString(),
        latencyMs: stopwatch.elapsedMilliseconds,
      );
    }
  }
}
