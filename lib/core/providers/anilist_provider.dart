import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/comic_models.dart';
import 'comic_provider.dart';

/// Public AniList GraphQL API provider for manga and manhwa metadata
/// (titles, covers, synopses, genres, and status; no hosted chapter pages).
class AniListProvider extends ComicProvider {
  AniListProvider({http.Client? client}) : _client = client ?? http.Client();

  static const String _endpoint = 'https://graphql.anilist.co';
  final http.Client _client;

  @override
  String get id => 'anilist';

  @override
  String get name => 'AniList (Catálogo Info)';

  @override
  String get description =>
      'API pública GraphQL de AniList para explorar manga y manhwa (solo metadatos, sin páginas de lectura).';

  @override
  String get baseUrl => _endpoint;

  Future<Map<String, dynamic>> _postGraphQl(
    String query,
    Map<String, dynamic> variables,
  ) async {
    final response = await _client
        .post(
          Uri.parse(_endpoint),
          headers: const {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode({
            'query': query,
            'variables': variables,
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ProviderException(
        'Error HTTP al consultar AniList',
        statusCode: response.statusCode,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['data'] is! Map) {
      throw const ProviderException('Respuesta GraphQL inesperada de AniList.');
    }
    return decoded['data'] as Map<String, dynamic>;
  }

  @override
  Future<List<ComicTitle>> fetchCatalog({int page = 1, String? query}) async {
    const gql = r'''
      query ($page: Int, $perPage: Int, $search: String, $sort: [MediaSort]) {
        Page(page: $page, perPage: $perPage) {
          media(type: MANGA, isAdult: false, search: $search, sort: $sort) {
            id
            countryOfOrigin
            status
            genres
            title {
              english
              romaji
              native
            }
            coverImage {
              large
            }
          }
        }
      }
    ''';

    final trimmed = query?.trim() ?? '';
    final variables = <String, dynamic>{
      'page': page,
      'perPage': 20,
      'sort': trimmed.isEmpty ? ['TRENDING_DESC'] : ['SEARCH_MATCH'],
    };
    if (trimmed.isNotEmpty) {
      variables['search'] = trimmed;
    }

    final data = await _postGraphQl(gql, variables);
    final pageObj = data['Page'];
    if (pageObj is! Map<String, dynamic> || pageObj['media'] is! List) {
      return const [];
    }

    return (pageObj['media'] as List)
        .whereType<Map<String, dynamic>>()
        .map(_parseMediaTitle)
        .toList();
  }

  @override
  Future<ComicDetail> fetchDetail(String titleId) async {
    final numericId = int.tryParse(titleId);
    if (numericId == null) {
      throw ProviderException('ID inválido de AniList: $titleId');
    }

    const gql = r'''
      query ($id: Int) {
        Media(id: $id, type: MANGA, isAdult: false) {
          id
          countryOfOrigin
          status
          chapters
          genres
          description(asHtml: false)
          title {
            english
            romaji
            native
          }
          coverImage {
            large
          }
        }
      }
    ''';

    final data = await _postGraphQl(gql, {'id': numericId});
    final media = data['Media'];
    if (media is! Map<String, dynamic>) {
      throw const ProviderException('No se encontró la ficha en AniList.');
    }

    final rawDesc = (media['description'] ?? '').toString();
    final cleanDesc = _stripHtml(rawDesc);
    final chaptersCount = media['chapters'];
    final chapterNote = chaptersCount is int
        ? '\n\nCapítulos registrados en AniList: $chaptersCount (proveedor solo de metadatos).'
        : '\n\nProveedor solo de metadatos (AniList no aloja páginas de capítulos).';

    return ComicDetail(
      titleInfo: _parseMediaTitle(media),
      summary: (cleanDesc.isEmpty ? 'Sin sinopsis disponible.' : cleanDesc) +
          chapterNote,
      chapters: const [],
    );
  }

  @override
  Future<List<ChapterPage>> fetchChapterPages(String chapterId) async {
    throw const ProviderException(
      'AniList solo ofrece metadatos de catálogo y no aloja páginas de lectura.',
    );
  }

  ComicTitle _parseMediaTitle(Map<String, dynamic> media) {
    final titleObj = media['title'] is Map<String, dynamic>
        ? media['title'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final displayTitle = (titleObj['english'] ??
            titleObj['romaji'] ??
            titleObj['native'] ??
            'Sin título')
        .toString()
        .trim();

    final coverObj = media['coverImage'] is Map<String, dynamic>
        ? media['coverImage'] as Map<String, dynamic>
        : const <String, dynamic>{};

    final origin = (media['countryOfOrigin'] ?? '').toString().toUpperCase();
    final originLabel = switch (origin) {
      'KR' => 'Manhwa (KR)',
      'JP' => 'Manga (JP)',
      'CN' || 'TW' => 'Manhua ($origin)',
      _ => 'AniList',
    };

    final rawGenres = media['genres'];
    return ComicTitle(
      id: (media['id'] ?? '').toString(),
      title: displayTitle,
      providerId: id,
      coverUrl: coverObj['large']?.toString(),
      author: originLabel,
      status: _mapAniListStatus(media['status']?.toString()),
      genres: rawGenres is List
          ? rawGenres.map((e) => e.toString()).take(6).toList()
          : const [],
    );
  }

  ComicStatus _mapAniListStatus(String? raw) {
    switch (raw?.toUpperCase()) {
      case 'RELEASING':
        return ComicStatus.ongoing;
      case 'FINISHED':
        return ComicStatus.completed;
      case 'HIATUS':
        return ComicStatus.hiatus;
      default:
        return ComicStatus.unknown;
    }
  }

  String _stripHtml(String input) {
    return input
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .trim();
  }
}
