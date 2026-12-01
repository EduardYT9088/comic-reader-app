/// Publication status of a comic or manhwa series.
enum ComicStatus {
  ongoing('En emisión'),
  completed('Finalizado'),
  hiatus('En pausa'),
  unknown('Desconocido');

  const ComicStatus(this.label);
  final String label;

  static ComicStatus fromString(String? raw) {
    switch (raw?.toLowerCase().trim()) {
      case 'ongoing':
      case 'en emision':
      case 'en emisión':
        return ComicStatus.ongoing;
      case 'completed':
      case 'finalizado':
        return ComicStatus.completed;
      case 'hiatus':
      case 'en pausa':
        return ComicStatus.hiatus;
      default:
        return ComicStatus.unknown;
    }
  }
}

/// Summary card model returned by catalog and search endpoints.
class ComicTitle {
  const ComicTitle({
    required this.id,
    required this.title,
    required this.providerId,
    this.coverUrl,
    this.author = 'Autor desconocido',
    this.status = ComicStatus.unknown,
    this.genres = const [],
    this.accentColorValue = 0xFF3949AB,
  });

  final String id;
  final String title;
  final String providerId;
  final String? coverUrl;
  final String author;
  final ComicStatus status;
  final List<String> genres;
  final int accentColorValue;

  factory ComicTitle.fromJson(
    Map<String, dynamic> json, {
    required String providerId,
  }) {
    final rawGenres = json['genres'];
    return ComicTitle(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Sin título').toString(),
      providerId: providerId,
      coverUrl: json['coverUrl']?.toString(),
      author: (json['author'] ?? 'Autor desconocido').toString(),
      status: ComicStatus.fromString(json['status']?.toString()),
      genres: rawGenres is List
          ? rawGenres.map((e) => e.toString()).toList()
          : const [],
    );
  }
}

/// Chapter metadata belonging to a [ComicTitle].
class ComicChapter {
  const ComicChapter({
    required this.id,
    required this.titleId,
    required this.number,
    required this.title,
    this.publishedAt,
    this.pageCount,
  });

  final String id;
  final String titleId;
  final double number;
  final String title;
  final DateTime? publishedAt;
  final int? pageCount;

  String get formattedNumber {
    if (number == number.roundToDouble()) {
      return 'Cap. ${number.toInt()}';
    }
    return 'Cap. $number';
  }

  factory ComicChapter.fromJson(
    Map<String, dynamic> json, {
    required String titleId,
  }) {
    final rawNum = json['number'];
    final parsedNum = rawNum is num
        ? rawNum.toDouble()
        : double.tryParse(rawNum?.toString() ?? '') ?? 0;

    return ComicChapter(
      id: (json['id'] ?? '').toString(),
      titleId: titleId,
      number: parsedNum,
      title: (json['title'] ?? 'Capítulo $parsedNum').toString(),
      publishedAt: json['publishedAt'] != null
          ? DateTime.tryParse(json['publishedAt'].toString())
          : null,
      pageCount: json['pageCount'] is int ? json['pageCount'] as int : null,
    );
  }
}

/// Full series details including synopsis and chapter list.
class ComicDetail {
  const ComicDetail({
    required this.titleInfo,
    required this.summary,
    required this.chapters,
  });

  final ComicTitle titleInfo;
  final String summary;
  final List<ComicChapter> chapters;
}

/// Single page inside a chapter, supporting either a remote image URL or a
/// local demo panel for offline testing.
class ChapterPage {
  const ChapterPage({
    required this.index,
    this.imageUrl,
    this.headers = const {},
    this.demoTitle,
    this.demoCaption,
    this.demoColorValue = 0xFF1E293B,
  });

  final int index;
  final String? imageUrl;
  final Map<String, String> headers;
  final String? demoTitle;
  final String? demoCaption;
  final int demoColorValue;

  bool get isRemoteImage => imageUrl != null && imageUrl!.isNotEmpty;
}
