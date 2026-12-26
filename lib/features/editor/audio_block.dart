import 'dart:async';
import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';

import '../../core/media/file_store.dart';
import '../../core/media/media_duration.dart';
import '../../core/media/note_playback.dart';
import '../../core/notes/block_codec.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../l10n/es.dart';
import 'missing_media.dart';

Node localAudioNodeForNote({
  required String noteId,
  required String attachmentId,
  required int durationMs,
}) {
  return Node(
    type: audioBlockType,
    attributes: {
      imageAttachmentIdKey: attachmentId,
      'noteId': noteId,
      'relativePath': FileStore.audioRelativePath(noteId, attachmentId),
      mediaDurationMsKey: durationMs,
    },
  );
}

class AudioBlockComponentBuilder extends BlockComponentBuilder {
  AudioBlockComponentBuilder({
    required this.fileStore,
    required this.playback,
    super.configuration,
  });

  final FileStore fileStore;
  final NotePlayback playback;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return AudioBlockWidget(
      key: node.key,
      node: node,
      fileStore: fileStore,
      playback: playback,
      showActions: showActions(node),
      configuration: configuration,
      actionBuilder: (context, state) =>
          actionBuilder(blockComponentContext, state),
      actionTrailingBuilder: (context, state) =>
          actionTrailingBuilder(blockComponentContext, state),
    );
  }

  @override
  BlockComponentValidate get validate =>
      (node) => node.delta == null && node.children.isEmpty;
}

class AudioBlockWidget extends BlockComponentStatefulWidget {
  const AudioBlockWidget({
    super.key,
    required super.node,
    required this.fileStore,
    required this.playback,
    super.showActions,
    super.actionBuilder,
    super.actionTrailingBuilder,
    super.configuration = const BlockComponentConfiguration(),
  });

  final FileStore fileStore;
  final NotePlayback playback;

  @override
  State<AudioBlockWidget> createState() => _AudioBlockWidgetState();
}

class _AudioBlockWidgetState extends State<AudioBlockWidget>
    with SelectableMixin, BlockComponentConfigurable
    implements NotePlayable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final blockKey = GlobalKey();
  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerSub;
  late Future<File?> _fileFuture;
  bool _ready = false;
  bool _playing = false;

  RenderBox? get _renderBox => context.findRenderObject() as RenderBox?;

  EditorState get editorState =>
      Provider.of<EditorState>(context, listen: false);

  int get _durationMs => node.attributes[mediaDurationMsKey] as int? ?? 0;

  @override
  void initState() {
    super.initState();
    _fileFuture = _resolveFile();
  }

  AudioPlayer _ensurePlayer() {
    final existing = _player;
    if (existing != null) return existing;
    final player = AudioPlayer();
    _player = player;
    _playerSub = player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state.playing);
      if (state.processingState == ProcessingState.completed) {
        unawaited(player.seek(Duration.zero));
        unawaited(player.pause());
        widget.playback.release(this);
      }
    });
    return player;
  }

  @override
  void didUpdateWidget(covariant AudioBlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node ||
        oldWidget.fileStore != widget.fileStore) {
      _fileFuture = _resolveFile();
      _ready = false;
    }
  }

  @override
  void dispose() {
    widget.playback.release(this);
    unawaited(_playerSub?.cancel());
    unawaited(_player?.dispose());
    super.dispose();
  }

  @override
  Future<void> pausePlayback() async {
    await _player?.pause();
  }

  @override
  Widget build(BuildContext context) {
    Widget child = FutureBuilder<File?>(
      future: _fileFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 64,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final file = snapshot.data;
        if (file == null) {
          return const MissingMedia(key: Key('missing-audio'));
        }
        return _AudioBar(
          durationLabel: formatMediaDuration(_durationMs),
          playing: _playing,
          onToggle: () => unawaited(_toggle(file)),
        );
      },
    );

    child = Padding(key: blockKey, padding: padding, child: child);

    child = BlockSelectionContainer(
      node: node,
      delegate: this,
      listenable: editorState.selectionNotifier,
      remoteSelection: editorState.remoteSelections,
      blockColor: editorState.editorStyle.selectionColor,
      supportTypes: const [BlockSelectionType.block],
      child: child,
    );

    if (widget.showActions && widget.actionBuilder != null) {
      child = BlockComponentActionWrapper(
        node: node,
        actionBuilder: widget.actionBuilder!,
        actionTrailingBuilder: widget.actionTrailingBuilder,
        child: child,
      );
    }

    return child;
  }

  Future<void> _toggle(File file) async {
    final player = _ensurePlayer();
    if (_playing) {
      await player.pause();
      widget.playback.release(this);
      return;
    }
    await widget.playback.activate(this);
    if (!_ready) {
      await player.setFilePath(file.path);
      _ready = true;
    }
    await player.play();
  }

  Future<File?> _resolveFile() async {
    final relative = node.attributes['relativePath'] as String?;
    if (relative != null && relative.isNotEmpty) {
      final file = await widget.fileStore.resolve(relative);
      if (file.existsSync()) return file;
    }
    final attachmentId = node.attributes[imageAttachmentIdKey] as String?;
    final noteId = node.attributes['noteId'] as String?;
    if (attachmentId != null &&
        attachmentId.isNotEmpty &&
        noteId != null &&
        noteId.isNotEmpty) {
      final file = await widget.fileStore.resolve(
        FileStore.audioRelativePath(noteId, attachmentId),
      );
      if (file.existsSync()) return file;
    }
    return null;
  }

  @override
  Position start() => Position(path: widget.node.path, offset: 0);

  @override
  Position end() => Position(path: widget.node.path, offset: 1);

  @override
  Position getPositionInOffset(Offset start) => end();

  @override
  bool get shouldCursorBlink => false;

  @override
  CursorStyle get cursorStyle => CursorStyle.cover;

  @override
  Rect getBlockRect({bool shiftWithBaseOffset = false}) {
    final box = blockKey.currentContext?.findRenderObject();
    if (box is RenderBox) {
      return Offset.zero & box.size;
    }
    return Rect.zero;
  }

  @override
  Rect? getCursorRectInPosition(
    Position position, {
    bool shiftWithBaseOffset = false,
  }) {
    final box = _renderBox;
    if (box == null) return null;
    return Rect.fromLTWH(0, 0, box.size.width, box.size.height);
  }

  @override
  List<Rect> getRectsInSelection(
    Selection selection, {
    bool shiftWithBaseOffset = false,
  }) {
    return [getBlockRect()];
  }

  @override
  Selection getSelectionInRange(Offset start, Offset end) {
    return Selection.single(
      path: widget.node.path,
      startOffset: 0,
      endOffset: 1,
    );
  }

  @override
  Offset localToGlobal(Offset offset, {bool shiftWithBaseOffset = false}) {
    return _renderBox?.localToGlobal(offset) ?? Offset.zero;
  }
}

class _AudioBar extends StatelessWidget {
  const _AudioBar({
    required this.durationLabel,
    required this.playing,
    required this.onToggle,
  });

  final String durationLabel;
  final bool playing;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('note-audio-block'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: CuadernoColors.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: CuadernoColors.divider),
      ),
      child: Row(
        children: [
          IconButton(
            key: const Key('audio-play'),
            tooltip: playing ? Es.pauseAudio : Es.playAudio,
            onPressed: onToggle,
            icon: Icon(playing ? Icons.pause : Icons.play_arrow),
          ),
          const Icon(Icons.mic_none, color: CuadernoColors.secondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              Es.audioLabel,
              style: const TextStyle(color: CuadernoColors.title),
            ),
          ),
          Text(
            durationLabel,
            style: const TextStyle(color: CuadernoColors.secondary),
          ),
        ],
      ),
    );
  }
}
