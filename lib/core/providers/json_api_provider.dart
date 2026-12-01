import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/comic_models.dart';
import 'comic_provider.dart';

/// Template REST/JSON provider for connecting to your own backend or any
/// authorized public API that serves catalog, detail, and page JSON payloads.
///
/// Expected endpoints relative to [baseUrl]:
/// - `GET /catalog?page={page}&q={query}` -> `{"items": [...]}` or `[...]`
/// - `GET /titles/{titleId}` -> `{"title": {...}, "summary": "...", "chapters": [...]}`
/// - `GET /chapters/{chapterId}/pages` -> `{"pages": [{"imageUrl": "..."}]}`
class JsonApiProvider extends ComicProvider {
  JsonApiProvider({
    required this.id,
    required this.name,
    required String baseUrl,
    this.description = 'Proveedor REST JSON personalizable para APIs autorizadas.',
    http.Client? client,
  })  : _baseUrl = _normalizeBaseUrl(baseUrl),
        _client = client ?? http.Client();

  @override
  final String id;

  @override
  final String name;

  @override
  final String description;

  final String _baseUrl;
  final http.Client _client;

  @override
  String get baseUrl => _baseUrl;

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Future<dynamic> _getJson(Uri uri) async {
    final response = await _client
        .get(uri, headers: const {'Accept': 'application/json'})
        .timeout(const Duration(seconds: 12));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ProviderException(
        'Error HTTP al consultar $uri',
        statusCode: response.statusCode,
      );
    }

    return jsonDecode(response.body);
  }

  @override
  Future<List<ComicTitle>> fetchCatalog({int page = 1, String? query}) async {
    final params = <String, String>{'page': page.toString()};
    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }

    final uri = Uri.parse('$_baseUrl/catalog').replace(queryParameters: params);
    final decoded = await _getJson(uri);

    final rawList = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic> && decoded['items'] is List)
            ? decoded['items'] as List
            : <dynamic>[];

    return rawList
        .whereType<Map<String, dynamic>>()
        .map((item) => ComicTitle.fromJson(item, providerId: id))
        .toList();
  }

  @override
  Future<ComicDetail> fetchDetail(String titleId) async {
    final uri = Uri.parse('$_baseUrl/titles/${Uri.encodeComponent(titleId)}');
    final decoded = await _getJson(uri);

    if (decoded is! Map<String, dynamic>) {
      throw const ProviderException('Formato inesperado en detalle de serie.');
    }

    final rawTitle = decoded['title'] is Map<String, dynamic>
        ? decoded['title'] as Map<String, dynamic>
        : decoded;
    final rawChapters = decoded['chapters'] is List
        ? decoded['chapters'] as List
        : const <dynamic>[];

    return ComicDetail(
      titleInfo: ComicTitle.fromJson(rawTitle, providerId: id),
      summary: (decoded['summary'] ?? 'Sin sinopsis disponible.').toString(),
      chapters: rawChapters
          .whereType<Map<String, dynamic>>()
          .map((ch) => ComicChapter.fromJson(ch, titleId: titleId))
          .toList(),
    );
  }

  @override
  Future<List<ChapterPage>> fetchChapterPages(String chapterId) async {
    final uri = Uri.parse(
      '$_baseUrl/chapters/${Uri.encodeComponent(chapterId)}/pages',
    );
    final decoded = await _getJson(uri);

    final rawPages = decoded is List
        ? decoded
        : (decoded is Map<String, dynamic> && decoded['pages'] is List)
            ? decoded['pages'] as List
            : <dynamic>[];

    final pages = <ChapterPage>[];
    for (var i = 0; i < rawPages.length; i++) {
      final entry = rawPages[i];
      if (entry is String) {
        pages.add(ChapterPage(index: i, imageUrl: entry));
      } else if (entry is Map<String, dynamic>) {
        pages.add(
          ChapterPage(
            index: entry['index'] is int ? entry['index'] as int : i,
            imageUrl: entry['imageUrl']?.toString(),
          ),
        );
      }
    }
    return pages;
  }
}
