import 'dart:convert';

import 'package:comic_reader_app/core/providers/json_api_provider.dart';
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
      expect(registry.activeProvider.id, 'mock-demo');

      registry.addJsonApiProvider(
        name: 'Mi API',
        baseUrl: 'https://example.com/api',
      );
      expect(registry.providers.length, 2);
      expect(registry.activeProvider.name, 'Mi API');

      registry.selectProvider('mock-demo');
      expect(registry.activeProvider.id, 'mock-demo');
    });
  });
}
