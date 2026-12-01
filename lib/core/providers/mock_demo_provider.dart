import '../models/comic_models.dart';
import 'comic_provider.dart';

/// Built-in offline provider with sample series, chapters, and panels so you
/// can test catalog search, chapter lists, and the vertical reader immediately.
class MockDemoProvider extends ComicProvider {
  @override
  String get id => 'mock-demo';

  @override
  String get name => 'Demo Local (Pruebas)';

  @override
  String get description =>
      'Proveedor integrado con títulos, capítulos y viñetas simuladas para probar la app sin conexión.';

  @override
  String get baseUrl => 'local://demo';

  @override
  bool get isDemo => true;

  static final List<_DemoSeries> _catalog = [
    _DemoSeries(
      title: const ComicTitle(
        id: 'serie-eclipse',
        title: 'Crónicas del Eclipse',
        providerId: 'mock-demo',
        author: 'Studio Demo',
        status: ComicStatus.ongoing,
        genres: ['Acción', 'Fantasía', 'Aventura'],
        accentColorValue: 0xFF4F46E5,
      ),
      summary:
          'Serie de demostración para probar el flujo completo de catálogo, lista de capítulos y lectura vertical continua en formato webtoon.',
      chapterCount: 8,
    ),
    _DemoSeries(
      title: const ComicTitle(
        id: 'serie-neotokio',
        title: 'Protocolo Horizonte',
        providerId: 'mock-demo',
        author: 'K. Rivera',
        status: ComicStatus.ongoing,
        genres: ['Ciencia Ficción', 'Misterio', 'Drama'],
        accentColorValue: 0xFF0F766E,
      ),
      summary:
          'Una mensajera de datos descubre una red oculta bajo la ciudad orbital. Ideal para probar filtros de búsqueda y navegación entre capítulos.',
      chapterCount: 6,
    ),
    _DemoSeries(
      title: const ComicTitle(
        id: 'serie-torre',
        title: 'El Último Alquimista de la Torre',
        providerId: 'mock-demo',
        author: 'M. Solís',
        status: ComicStatus.completed,
        genres: ['Fantasía', 'Magia', 'Histórico'],
        accentColorValue: 0xFFB45309,
      ),
      summary:
          'Historia completa de 5 capítulos diseñada para validar estados "Finalizado" y marcado de lectura.',
      chapterCount: 5,
    ),
    _DemoSeries(
      title: const ComicTitle(
        id: 'serie-cancha',
        title: 'Tiempo Extra',
        providerId: 'mock-demo',
        author: 'A. Méndez',
        status: ComicStatus.hiatus,
        genres: ['Deportes', 'Slice of Life'],
        accentColorValue: 0xFFBE123C,
      ),
      summary:
          'Serie deportiva de prueba para comprobar el estado "En pausa" y etiquetas múltiples en el catálogo.',
      chapterCount: 4,
    ),
  ];

  @override
  Future<List<ComicTitle>> fetchCatalog({int page = 1, String? query}) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (page > 1) return const [];

    final normalized = query?.trim().toLowerCase() ?? '';
    if (normalized.isEmpty) {
      return _catalog.map((s) => s.title).toList();
    }

    return _catalog
        .map((s) => s.title)
        .where(
          (item) =>
              item.title.toLowerCase().contains(normalized) ||
              item.author.toLowerCase().contains(normalized) ||
              item.genres.any((g) => g.toLowerCase().contains(normalized)),
        )
        .toList();
  }

  @override
  Future<ComicDetail> fetchDetail(String titleId) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final series = _catalog.cast<_DemoSeries?>().firstWhere(
          (item) => item?.title.id == titleId,
          orElse: () => null,
        );
    if (series == null) {
      throw ProviderException('No se encontró la serie "$titleId".');
    }

    final chapters = List.generate(series.chapterCount, (i) {
      final num = series.chapterCount - i;
      return ComicChapter(
        id: '${series.title.id}::cap-$num',
        titleId: series.title.id,
        number: num.toDouble(),
        title: num == 1 ? 'El comienzo del viaje' : 'Episodio $num',
        publishedAt: DateTime(2026, 11, 1).subtract(Duration(days: i * 7)),
        pageCount: 6,
      );
    });

    return ComicDetail(
      titleInfo: series.title,
      summary: series.summary,
      chapters: chapters,
    );
  }

  @override
  Future<List<ChapterPage>> fetchChapterPages(String chapterId) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final parts = chapterId.split('::');
    final seriesId = parts.first;
    final chapterSlug = parts.length > 1 ? parts[1] : 'cap-1';

    final series = _catalog.cast<_DemoSeries?>().firstWhere(
          (item) => item?.title.id == seriesId,
          orElse: () => null,
        );
    final baseColor = series?.title.accentColorValue ?? 0xFF334155;
    final seriesName = series?.title.title ?? 'Serie Demo';

    return List.generate(6, (index) {
      final pageNum = index + 1;
      return ChapterPage(
        index: index,
        demoTitle: '$seriesName · ${chapterSlug.toUpperCase()} · Viñeta $pageNum',
        demoCaption: _captionForPage(pageNum),
        demoColorValue: baseColor,
      );
    });
  }

  String _captionForPage(int pageNum) {
    switch (pageNum) {
      case 1:
        return 'Panel de apertura: prueba el desplazamiento vertical continuo tipo webtoon.';
      case 2:
        return 'Toca la pantalla una vez para mostrar u ocultar los controles superior e inferior.';
      case 3:
        return 'Puedes cambiar a modo página a página desde el ícono superior derecho.';
      case 4:
        return 'Cuando conectes una API JSON propia, aquí se renderizarán las imágenes remotas.';
      case 5:
        return 'Usa los botones Anterior / Siguiente abajo para navegar entre capítulos.';
      default:
        return 'Fin del capítulo de demostración.';
    }
  }
}

class _DemoSeries {
  const _DemoSeries({
    required this.title,
    required this.summary,
    required this.chapterCount,
  });

  final ComicTitle title;
  final String summary;
  final int chapterCount;
}
