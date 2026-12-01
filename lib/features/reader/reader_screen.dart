import 'package:flutter/material.dart';

import '../../core/models/comic_models.dart';
import '../../core/providers/comic_provider.dart';

enum ReaderMode { webtoon, paged }

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.provider,
    required this.seriesTitle,
    required this.chapters,
    required this.initialIndex,
  });

  final ComicProvider provider;
  final String seriesTitle;
  final List<ComicChapter> chapters;
  final int initialIndex;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late int _chapterIndex;
  late Future<List<ChapterPage>> _pagesFuture;
  ReaderMode _mode = ReaderMode.webtoon;
  bool _showOverlay = true;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _chapterIndex = widget.initialIndex;
    _loadCurrentChapter();
  }

  ComicChapter get _currentChapter => widget.chapters[_chapterIndex];

  /// Finds neighboring chapters by chapter number regardless of list sort order.
  int? _neighborChapterIndex({required bool next}) {
    final sorted = List<ComicChapter>.from(widget.chapters)
      ..sort((a, b) => a.number.compareTo(b.number));
    final currentPos = sorted.indexWhere((c) => c.id == _currentChapter.id);
    if (currentPos == -1) return null;
    final targetPos = next ? currentPos + 1 : currentPos - 1;
    if (targetPos < 0 || targetPos >= sorted.length) return null;
    final target = sorted[targetPos];
    return widget.chapters.indexWhere((c) => c.id == target.id);
  }

  void _loadCurrentChapter() {
    setState(() {
      _currentPage = 1;
      _pagesFuture = widget.provider.fetchChapterPages(_currentChapter.id);
    });
  }

  void _goToChapter(int targetIndex) {
    _chapterIndex = targetIndex;
    _loadCurrentChapter();
  }

  @override
  Widget build(BuildContext context) {
    final prevIndex = _neighborChapterIndex(next: false);
    final nextIndex = _neighborChapterIndex(next: true);

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _showOverlay = !_showOverlay),
        child: Stack(
          children: [
            FutureBuilder<List<ChapterPage>>(
              future: _pagesFuture,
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
                          Text(
                            'No se pudieron cargar las páginas:\n${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _loadCurrentChapter,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final pages = snapshot.data ?? const [];
                if (pages.isEmpty) {
                  return const Center(
                    child: Text('Este capítulo no tiene páginas.'),
                  );
                }

                if (_mode == ReaderMode.paged) {
                  return PageView.builder(
                    itemCount: pages.length,
                    onPageChanged: (idx) {
                      setState(() => _currentPage = idx + 1);
                    },
                    itemBuilder: (context, idx) => InteractiveViewer(
                      minScale: 1,
                      maxScale: 3,
                      child: Center(child: _PageTile(page: pages[idx])),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 72),
                  itemCount: pages.length,
                  itemBuilder: (context, idx) => _PageTile(page: pages[idx]),
                );
              },
            ),
            if (_showOverlay) ...[
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  color: Colors.black.withAlpha(205),
                  child: SafeArea(
                    bottom: false,
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.seriesTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              Text(
                                '${_currentChapter.formattedNumber} · ${_currentChapter.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: _mode == ReaderMode.webtoon
                              ? 'Cambiar a modo página'
                              : 'Cambiar a modo webtoon',
                          icon: Icon(
                            _mode == ReaderMode.webtoon
                                ? Icons.view_carousel_outlined
                                : Icons.view_day_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _mode = _mode == ReaderMode.webtoon
                                  ? ReaderMode.paged
                                  : ReaderMode.webtoon;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  color: Colors.black.withAlpha(205),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton.icon(
                            onPressed: prevIndex != null
                                ? () => _goToChapter(prevIndex)
                                : null,
                            icon: const Icon(Icons.chevron_left),
                            label: const Text('Anterior'),
                          ),
                          Text(
                            _mode == ReaderMode.paged
                                ? 'Pág. $_currentPage'
                                : 'Modo Webtoon',
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          TextButton.icon(
                            onPressed: nextIndex != null
                                ? () => _goToChapter(nextIndex)
                                : null,
                            icon: const Icon(Icons.chevron_right),
                            label: const Text('Siguiente'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PageTile extends StatelessWidget {
  const _PageTile({required this.page});

  final ChapterPage page;

  @override
  Widget build(BuildContext context) {
    if (page.isRemoteImage) {
      return Image.network(
        page.imageUrl!,
        headers: page.headers,
        fit: BoxFit.fitWidth,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return const SizedBox(
            height: 360,
            child: Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (_, __, ___) => const SizedBox(
          height: 240,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.broken_image_outlined, size: 40),
                SizedBox(height: 8),
                Text('Error al cargar imagen'),
              ],
            ),
          ),
        ),
      );
    }

    final panelColor = Color(page.demoColorValue);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      height: 420,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [panelColor.withAlpha(220), const Color(0xFF0F172A)],
        ),
        border: Border.all(color: Colors.white12),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            page.demoTitle ?? 'Viñeta ${page.index + 1}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 16),
          Text(
            page.demoCaption ?? '',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: Colors.white70,
                ),
          ),
        ],
      ),
    );
  }
}
