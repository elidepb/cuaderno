import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/db/app_database.dart';
import '../../core/db/notes_providers.dart';
import '../../core/notes/search_excerpt.dart';
import '../../core/search/fts_query.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/note_fonts.dart';
import '../../core/theme/paper_palette.dart';
import '../../l10n/es.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';
  List<Note> _results = const [];
  bool _searching = false;
  int _generation = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 80), _runSearch);
  }

  Future<void> _runSearch() async {
    final query = _query;
    if (ftsPrefixQuery(query) == null) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }

    final generation = ++_generation;
    setState(() => _searching = true);
    final results = await ref.read(notesRepositoryProvider).searchNotes(query);
    if (!mounted || generation != _generation) return;
    setState(() {
      _results = results;
      _searching = false;
    });
  }

  Future<void> _openNote(String id) async {
    await context.push('/nota/$id');
    if (mounted) await _runSearch();
  }

  @override
  Widget build(BuildContext context) {
    final ready = ftsPrefixQuery(_query) != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text(Es.searchTitle),
        leading: IconButton(
          tooltip: Es.back,
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _onQueryChanged,
              decoration: const InputDecoration(
                hintText: Es.searchFieldHint,
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(child: _buildBody(ready)),
        ],
      ),
    );
  }

  Widget _buildBody(bool ready) {
    if (!ready) {
      return const _SearchMessage(Es.searchHelp);
    }
    if (_searching && _results.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_results.isEmpty) {
      return const _SearchMessage(Es.searchEmpty);
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        return _SearchHitCard(
          note: _results[index],
          query: _query,
          onOpen: _openNote,
        );
      },
    );
  }
}

class _SearchMessage extends StatelessWidget {
  const _SearchMessage(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

class _SearchHitCard extends StatelessWidget {
  const _SearchHitCard({
    required this.note,
    required this.query,
    required this.onOpen,
  });

  final Note note;
  final String query;
  final Future<void> Function(String id) onOpen;

  @override
  Widget build(BuildContext context) {
    final title = highlightedTitle(
      title: note.title,
      plainText: note.plainText,
      query: query,
    );
    final excerpt = searchExcerpt(note.plainText, query);
    final paper = parsePaperColor(note.paperColor);
    final titleStyle = NoteFonts.apply(
      Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18) ??
          const TextStyle(fontSize: 18, color: CuadernoColors.title),
      note.fontFamily,
    );
    final excerptStyle = NoteFonts.apply(
      Theme.of(context).textTheme.bodyMedium ??
          const TextStyle(color: CuadernoColors.secondary),
      note.fontFamily,
    );

    return Material(
      color: paper,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onOpen(note.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _HighlightedText(
                data: title.text.isEmpty
                    ? const HighlightedText(text: Es.untitledNote, ranges: [])
                    : title,
                style: titleStyle,
                maxLines: 1,
              ),
              if (excerpt.text.isNotEmpty) ...[
                const SizedBox(height: 4),
                _HighlightedText(
                  data: excerpt,
                  style: excerptStyle,
                  maxLines: 2,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const _HighlightedText({
    required this.data,
    required this.style,
    required this.maxLines,
  });

  final HighlightedText data;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    if (data.ranges.isEmpty) {
      return Text(
        data.text,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }

    final highlight = style.copyWith(
      fontWeight: FontWeight.w700,
      color: CuadernoColors.emphasis,
      backgroundColor: const Color(0x332B2B2B),
    );
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final range in data.ranges) {
      final start = range.start.clamp(0, data.text.length);
      final end = range.end.clamp(0, data.text.length);
      if (start > cursor) {
        spans.add(TextSpan(text: data.text.substring(cursor, start)));
      }
      if (end > start) {
        spans.add(
          TextSpan(text: data.text.substring(start, end), style: highlight),
        );
      }
      cursor = end;
    }
    if (cursor < data.text.length) {
      spans.add(TextSpan(text: data.text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
