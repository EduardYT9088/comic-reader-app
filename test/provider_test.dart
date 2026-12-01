import 'dart:convert';

import 'package:comic_reader_app/core/models/comic_models.dart';
import 'package:comic_reader_app/core/providers/anilist_provider.dart';
import 'package:comic_reader_app/core/providers/comic_provider.dart';
import 'package:comic_reader_app/core/providers/json_api_provider.dart';
import 'package:comic_reader_app/core/providers/mangadex_provider.dart';
import 'package:comic_reader_app/core/providers/mock_demo_provider.dart';
import 'package:comic_reader_app/core/providers/provider_registry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('MockDemoProvider', () {
    final provider = MockDemoProvider();

    test('returns demo titles and supports filtering', () async {
      final all = await provider.fetchCatalog();
      expect(all, isNotEmpty);

      final filtered = await provider.fetchCatalog(query: 'Eclipse');
      expect(filtered.length, 1);
      expect(filtered.first.id, 'serie-eclipse');
    });

    test('returns detail and chapter pages', () async {
      final detail = await provider.fetchDetail('serie-eclipse');
      expect(detail.chapters, isNotEmpty);

      final pages = await provider.fetchChapterPages(detail.chapters.first.id);
      expect(pages.length, 6);
      expect(pages.first.isRemoteImage, isFalse);
    });
  });

  group('MangaDexProvider', () {
    test('requests safe content in es/en and parses catalog, detail, and pages',
        () async {
      final mockClient = MockClient((request) async {
        expect(request.headers['User-Agent'], contains('ComicReaderApp'));

        if (request.url.path == '/manga') {
          expect(request.url.queryParametersAll['contentRating[]'], ['safe']);
          expect(
            request.url.queryParametersAll['availableTranslatedLanguage[]'],
            ['es', 'es-la', 'en'],
          );
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 'md-1',
                  'attributes': {
                    'title': {'es': 'Torre Demo', 'en': 'Demo Tower'},
                    'status': 'ongoing',
                    'tags': [
                      {
                        'attributes': {
                          'name': {'en': 'Action'},
                        },
                      },
                    ],
                  },
                  'relationships': [
                    {
                      'type': 'cover_art',
                      'attributes': {'fileName': 'cover.jpg'},
                    },
                    {
                      'type': 'author',
                      'attributes': {'name': 'Autor MD'},
                    },
                  ],
                },
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/manga/md-1') {
          return http.Response(
            jsonEncode({
              'data': {
                'id': 'md-1',
                'attributes': {
                  'title': {'es': 'Torre Demo'},
                  'description': {'es': 'Sinopsis en español.'},
                  'status': 'ongoing',
                },
                'relationships': [],
              },
            }),
            200,
          );
        }

        if (request.url.path == '/manga/md-1/feed') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 'ch-ext',
                  'attributes': {
                    'chapter': '2',
                    'translatedLanguage': 'en',
                    'externalUrl': 'https://example.org',
                    'pages': 0,
                  },
                },
                {
                  'id': 'ch-1',
                  'attributes': {
                    'chapter': '1',
                    'title': 'Inicio',
                    'translatedLanguage': 'es',
                    'pages': 2,
                  },
                },
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/at-home/server/ch-1') {
          return http.Response(
            jsonEncode({
              'baseUrl': 'https://node.mangadex.network',
              'chapter': {
                'hash': 'abc123',
                'data': ['1.jpg', '2.jpg'],
                'dataSaver': ['1s.jpg', '2s.jpg'],
              },
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final provider = MangaDexProvider(client: mockClient);

      final catalog = await provider.fetchCatalog();
      expect(catalog.length, 1);
      expect(catalog.first.title, 'Torre Demo');
      expect(catalog.first.author, 'Autor MD');
      expect(
        catalog.first.coverUrl,
        'https://uploads.mangadex.org/covers/md-1/cover.jpg.256.jpg',
      );

      final detail = await provider.fetchDetail('md-1');
      expect(detail.summary, 'Sinopsis en español.');
      expect(detail.chapters.length, 1);
      expect(detail.chapters.first.id, 'ch-1');
      expect(detail.chapters.first.title, 'Inicio [ES]');

      final pages = await provider.fetchChapterPages('ch-1');
      expect(pages.length, 2);
      expect(
        pages.first.imageUrl,
        'https://node.mangadex.network/data/abc123/1.jpg',
      );
    });
  });

  group('AniListProvider', () {
    test('parses GraphQL catalog and metadata detail cleanly', () async {
      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final query = body['query'].toString();

        if (query.contains('Page(')) {
          return http.Response(
            jsonEncode({
              'data': {
                'Page': {
                  'media': [
                    {
                      'id': 105778,
                      'countryOfOrigin': 'KR',
                      'status': 'FINISHED',
                      'genres': ['Action', 'Fantasy'],
                      'title': {'english': 'Solo Leveling'},
                      'coverImage': {'large': 'https://img.anilist.co/sl.jpg'},
                    },
                  ],
                },
              },
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'data': {
              'Media': {
                'id': 105778,
                'countryOfOrigin': 'KR',
                'status': 'FINISHED',
                'chapters': 200,
                'genres': ['Action'],
                'description': 'Historia.<br><i>Nota</i>',
                'title': {'english': 'Solo Leveling'},
                'coverImage': {'large': 'https://img.anilist.co/sl.jpg'},
              },
            },
          }),
          200,
        );
      });

      final provider = AniListProvider(client: mockClient);

      final catalog = await provider.fetchCatalog();
      expect(catalog.length, 1);
      expect(catalog.first.title, 'Solo Leveling');
      expect(catalog.first.author, 'Manhwa (KR)');
      expect(catalog.first.status, ComicStatus.completed);

      final detail = await provider.fetchDetail('105778');
      expect(detail.summary, contains('Historia.\nNota'));
      expect(detail.summary, contains('200'));
      expect(detail.chapters, isEmpty);

      expect(
        () => provider.fetchChapterPages('any'),
        throwsA(isA<ProviderException>()),
      );
    });
  });

  group('JsonApiProvider', () {
    test('parses catalog, detail, and pages from JSON API', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/catalog') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'demo-1',
                  'title': 'Serie API',
                  'author': 'Autor Test',
                  'status': 'ongoing',
                  'genres': ['Acción'],
                },
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/titles/demo-1') {
          return http.Response(
            jsonEncode({
              'title': {'id': 'demo-1', 'title': 'Serie API'},
              'summary': 'Sinopsis desde API.',
              'chapters': [
                {'id': 'ch-1', 'number': 1, 'title': 'Capítulo Uno'},
              ],
            }),
            200,
          );
        }

        if (request.url.path == '/api/chapters/ch-1/pages') {
          return http.Response(
            jsonEncode({
              'pages': [
                {'index': 0, 'imageUrl': 'https://example.com/1.jpg'},
              ],
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final provider = JsonApiProvider(
        id: 'api-test',
        name: 'API Test',
        baseUrl: 'https://example.com/api',
        client: mockClient,
      );

      final catalog = await provider.fetchCatalog();
      expect(catalog.length, 1);
      expect(catalog.first.title, 'Serie API');

      final detail = await provider.fetchDetail('demo-1');
      expect(detail.summary, 'Sinopsis desde API.');
      expect(detail.chapters.length, 1);

      final pages = await provider.fetchChapterPages('ch-1');
      expect(pages.length, 1);
      expect(pages.first.imageUrl, 'https://example.com/1.jpg');
    });
  });

  group('ProviderRegistry', () {
    test('registers and switches active provider', () {
      final registry = ProviderRegistry();
      expect(registry.activeProvider.id, 'mangadex');
      expect(registry.providers.length, 3);

      registry.addJsonApiProvider(
        name: 'Mi API',
        baseUrl: 'https://example.com/api',
      );
      expect(registry.providers.length, 4);
      expect(registry.activeProvider.name, 'Mi API');

      registry.selectProvider('mock-demo');
      expect(registry.activeProvider.id, 'mock-demo');
    });
  });
}
