import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/comic_models.dart';
import 'comic_provider.dart';

/// Official MangaDex REST API provider filtered by default to Spanish/English
/// translations and safe content ratings (`contentRating[]=safe`).
class MangaDexProvider extends ComicProvider {
  MangaDexProvider({
    http.Client? client,
    this.languages = const ['es', 'es-la', 'en'],
    this.contentRatings = const ['safe'],
  }) : _client = client ?? http.Client();

  static const String _apiHost = 'https://api.mangadex.org';
  static const String _uploadsHost = 'https://uploads.mangadex.org';
  static const String _userAgent =
      'ComicReaderApp/0.1 (Flutter; non-commercial)';

  final http.Client _client;
  final List<String> languages;
  final List<String> contentRatings;

  @override
  String get id => 'mangadex';

  @override
  String get name => 'MangaDex (ES / EN)';

  @override
  String get description =>
      'Catálogo público oficial de MangaDex filtrado a español/inglés y contenido seguro.';

  @override
  String get baseUrl => _apiHost;

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final response = await _client
        .get(
          uri,
          headers: const {
            'Accept': 'application/json',
            'User-Agent': _userAgent,
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode == 429) {
      throw const ProviderException(
        'Límite de peticiones alcanzado en MangaDex. Intenta en unos segundos.',
        statusCode: 429,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ProviderException(
        'Error HTTP al consultar MangaDex',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const ProviderException('Respuesta JSON inválida de MangaDex.');
    }
    return decoded;
  }

  @override
  Future<List<ComicTitle>> fetchCatalog({int page = 1, String? query}) async {
    const limit = 20;
    final offset = (page - 1) * limit;

    final params = <String, dynamic>{
      'limit': limit.toString(),
      'offset': offset.toString(),
      'includes[]': ['cover_art', 'author'],
      'contentRating[]': contentRatings,
      'availableTranslatedLanguage[]': languages,
      'hasAvailableChapters': 'true',
    };

    final trimmed = query?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      params['title'] = trimmed;
      params['order[relevance]'] = 'desc';
    } else {
      params['order[followedCount]'] = 'desc';
    }

    final uri = Uri.parse('$_apiHost/manga').replace(queryParameters: params);
    final payload = await _getJson(uri);
    final data = payload['data'];
    if (data is! List) return const [];

    return data
        .whereType<Map<String, dynamic>>()
        .map(_parseMangaTitle)
        .toList();
  }

  @override
  Future<ComicDetail> fetchDetail(String titleId) async {
    final detailUri = Uri.parse('$_apiHost/manga/${Uri.encodeComponent(titleId)}')
        .replace(
      queryParameters: const <String, dynamic>{
        'includes[]': ['cover_art', 'author'],
      },
    );

    final feedUri =
        Uri.parse('$_apiHost/manga/${Uri.encodeComponent(titleId)}/feed')
            .replace(
      queryParameters: <String, dynamic>{
        'limit': '100',
        'translatedLanguage[]': languages,
        'contentRating[]': contentRatings,
        'order[chapter]': 'desc',
      },
    );

    final results = await Future.wait([
      _getJson(detailUri),
      _getJson(feedUri),
    ]);

    final mangaData = results[0]['data'];
    if (mangaData is! Map<String, dynamic>) {
      throw const ProviderException('No se encontró el título en MangaDex.');
    }

    final attributes = mangaData['attributes'] is Map<String, dynamic>
        ? mangaData['attributes'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final titleInfo = _parseMangaTitle(mangaData);
    final summary = _pickLocalizedText(
      attributes['description'],
      fallback: 'Sin sinopsis disponible.',
    );

    final feedData = results[1]['data'];
    final chapters = <ComicChapter>[];

    if (feedData is List) {
      for (final raw in feedData.whereType<Map<String, dynamic>>()) {
        final chAttrs = raw['attributes'];
        if (chAttrs is! Map<String, dynamic>) continue;

        // Skip external-only chapters with 0 hosted pages.
        final externalUrl = chAttrs['externalUrl'];
        final pages = chAttrs['pages'];
        if (externalUrl != null && (pages is! int || pages == 0)) {
          continue;
        }

        final chNumStr = chAttrs['chapter']?.toString() ?? '';
        final chNum = double.tryParse(chNumStr) ?? 0;
        final lang = (chAttrs['translatedLanguage'] ?? '').toString().toUpperCase();
        final rawTitle = (chAttrs['title'] ?? '').toString().trim();
        final displayTitle = rawTitle.isEmpty
            ? '[$lang]'
            : '$rawTitle [$lang]';

        chapters.add(
          ComicChapter(
            id: (raw['id'] ?? '').toString(),
            titleId: titleId,
            number: chNum,
            title: displayTitle,
            publishedAt: chAttrs['publishAt'] != null
                ? DateTime.tryParse(chAttrs['publishAt'].toString())
                : null,
            pageCount: pages is int ? pages : null,
          ),
        );
      }
    }

    return ComicDetail(
      titleInfo: titleInfo,
      summary: summary,
      chapters: chapters,
    );
  }

  @override
  Future<List<ChapterPage>> fetchChapterPages(String chapterId) async {
    final uri = Uri.parse(
      '$_apiHost/at-home/server/${Uri.encodeComponent(chapterId)}',
    );
    final payload = await _getJson(uri);

    final nodeBaseUrl = payload['baseUrl']?.toString() ?? '';
    final chapter = payload['chapter'];
    if (nodeBaseUrl.isEmpty || chapter is! Map<String, dynamic>) {
      throw const ProviderException(
        'No se pudieron obtener las páginas del capítulo.',
      );
    }

    final hash = chapter['hash']?.toString() ?? '';
    final dataFiles = chapter['data'];
    final saverFiles = chapter['dataSaver'];

    final useSaver = dataFiles is! List || dataFiles.isEmpty;
    final files = useSaver
        ? (saverFiles is List ? saverFiles : const <dynamic>[])
        : dataFiles;
    final qualityPath = useSaver ? 'data-saver' : 'data';

    final pages = <ChapterPage>[];
    for (var i = 0; i < files.length; i++) {
      final fileName = files[i].toString();
      pages.add(
        ChapterPage(
          index: i,
          imageUrl: '$nodeBaseUrl/$qualityPath/$hash/$fileName',
          headers: const {'User-Agent': _userAgent},
        ),
      );
    }
    return pages;
  }

  ComicTitle _parseMangaTitle(Map<String, dynamic> item) {
    final mangaId = (item['id'] ?? '').toString();
    final attributes = item['attributes'] is Map<String, dynamic>
        ? item['attributes'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final title = _pickLocalizedText(
      attributes['title'],
      fallback: 'Sin título',
    );

    String? coverFileName;
    String authorName = 'Autor desconocido';
    final relationships = item['relationships'];
    if (relationships is List) {
      for (final rel in relationships.whereType<Map<String, dynamic>>()) {
        final type = rel['type']?.toString();
        final relAttrs = rel['attributes'];
        if (relAttrs is! Map<String, dynamic>) continue;

        if (type == 'cover_art' && coverFileName == null) {
          coverFileName = relAttrs['fileName']?.toString();
        } else if (type == 'author' && authorName == 'Autor desconocido') {
          final name = relAttrs['name']?.toString().trim();
          if (name != null && name.isNotEmpty) {
            authorName = name;
          }
        }
      }
    }

    final genres = <String>[];
    final tags = attributes['tags'];
    if (tags is List) {
      for (final tag in tags.whereType<Map<String, dynamic>>()) {
        final tagAttrs = tag['attributes'];
        if (tagAttrs is Map<String, dynamic>) {
          final label = _pickLocalizedText(tagAttrs['name']);
          if (label.isNotEmpty) genres.add(label);
        }
      }
    }

    final coverUrl = (coverFileName != null && coverFileName.isNotEmpty)
        ? '$_uploadsHost/covers/$mangaId/$coverFileName.256.jpg'
        : null;

    return ComicTitle(
      id: mangaId,
      title: title,
      providerId: id,
      coverUrl: coverUrl,
      author: authorName,
      status: ComicStatus.fromString(attributes['status']?.toString()),
      genres: genres.take(6).toList(),
    );
  }

  String _pickLocalizedText(dynamic rawMap, {String fallback = ''}) {
    if (rawMap is! Map) return fallback;
    const priority = ['es', 'es-la', 'en', 'ja-ro', 'ko-ro'];
    for (final lang in priority) {
      final value = rawMap[lang]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    for (final value in rawMap.values) {
      final text = value?.toString().trim();
      if (text != null && text.isNotEmpty) return text;
    }
    return fallback;
  }
}
