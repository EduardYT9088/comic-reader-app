import 'package:flutter/material.dart';

import '../../core/models/comic_models.dart';
import '../../core/providers/comic_provider.dart';
import '../reader/reader_screen.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({
    super.key,
    required this.provider,
    required this.titleSummary,
  });

  final ComicProvider provider;
  final ComicTitle titleSummary;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Future<ComicDetail> _detailFuture;
  bool _descending = true;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  void _loadDetail() {
    setState(() {
      _detailFuture = widget.provider.fetchDetail(widget.titleSummary.id);
    });
  }

  void _openChapter(List<ComicChapter> orderedChapters, int index) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReaderScreen(
          provider: widget.provider,
          seriesTitle: widget.titleSummary.title,
          chapters: orderedChapters,
          initialIndex: index,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.titleSummary.title),
      ),
      body: FutureBuilder<ComicDetail>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 12),
                    Text('Error al cargar detalles:\n${snapshot.error}'),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _loadDetail,
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            );
          }

          final detail = snapshot.data!;
          final chapters = List<ComicChapter>.from(detail.chapters)
            ..sort(
              (a, b) => _descending
                  ? b.number.compareTo(a.number)
                  : a.number.compareTo(b.number),
            );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _HeaderSection(detail: detail),
              const SizedBox(height: 16),
              Text(
                'Sinopsis',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                detail.summary,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                      height: 1.45,
                    ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Capítulos (${chapters.length})',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      setState(() => _descending = !_descending);
                    },
                    icon: Icon(
                      _descending ? Icons.arrow_downward : Icons.arrow_upward,
                      size: 18,
                    ),
                    label: Text(_descending ? 'Recientes' : 'Desde Cap. 1'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (chapters.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No hay capítulos disponibles en este proveedor.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...List.generate(chapters.length, (index) {
                  final chapter = chapters[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text('${chapter.formattedNumber} · ${chapter.title}'),
                      subtitle: chapter.pageCount != null
                          ? Text('${chapter.pageCount} páginas')
                          : null,
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openChapter(chapters, index),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  const _HeaderSection({required this.detail});

  final ComicDetail detail;

  @override
  Widget build(BuildContext context) {
    final info = detail.titleInfo;
    final accent = Color(info.accentColorValue);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 110,
            height: 155,
            child: info.coverUrl != null && info.coverUrl!.isNotEmpty
                ? Image.network(info.coverUrl!, fit: BoxFit.cover)
                : Container(
                    color: accent,
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      size: 40,
                      color: Colors.white70,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                info.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Autor: ${info.author}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                'Estado: ${info.status.label}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: info.genres
                    .map(
                      (genre) => Chip(
                        label: Text(genre),
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
