import 'dart:async';
import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/media/file_store.dart';
import '../../core/media/media_duration.dart';
import '../../core/media/note_playback.dart';
import '../../core/notes/block_codec.dart';
import '../../l10n/es.dart';
import 'missing_media.dart';

Node localVideoNodeForNote({
  required String noteId,
  required String attachmentId,
  required String relativePath,
  required int durationMs,
}) {
  return Node(
    type: videoBlockType,
    attributes: {
      imageAttachmentIdKey: attachmentId,
      'noteId': noteId,
      'relativePath': relativePath,
      mediaDurationMsKey: durationMs,
    },
  );
}

class VideoBlockComponentBuilder extends BlockComponentBuilder {
  VideoBlockComponentBuilder({
    required this.fileStore,
    required this.playback,
    super.configuration,
  });

  final FileStore fileStore;
  final NotePlayback playback;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return VideoBlockWidget(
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

class VideoBlockWidget extends BlockComponentStatefulWidget {
  const VideoBlockWidget({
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
  State<VideoBlockWidget> createState() => _VideoBlockWidgetState();
}

class _VideoBlockWidgetState extends State<VideoBlockWidget>
    with SelectableMixin, BlockComponentConfigurable
    implements NotePlayable {
  @override
  BlockComponentConfiguration get configuration => widget.configuration;

  @override
  Node get node => widget.node;

  final blockKey = GlobalKey();
  late Future<_VideoFiles> _filesFuture;
  VideoPlayerController? _controller;
  bool _opening = false;

  RenderBox? get _renderBox => context.findRenderObject() as RenderBox?;

  EditorState get editorState =>
      Provider.of<EditorState>(context, listen: false);

  int get _durationMs => node.attributes[mediaDurationMsKey] as int? ?? 0;

  @override
  void initState() {
    super.initState();
    _filesFuture = _resolveFiles();
  }

  @override
  void didUpdateWidget(covariant VideoBlockWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.node != widget.node ||
        oldWidget.fileStore != widget.fileStore) {
      _filesFuture = _resolveFiles();
    }
  }

  @override
  void dispose() {
    widget.playback.release(this);
    final controller = _controller;
    _controller = null;
    unawaited(controller?.dispose());
    super.dispose();
  }

  @override
  Future<void> pausePlayback() async {
    await _controller?.pause();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    Widget child = FutureBuilder<_VideoFiles>(
      future: _filesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 160,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final files = snapshot.data;
        if (files?.video == null) {
          return const MissingMedia(key: Key('missing-video'));
        }
        return _VideoSurface(
          files: files!,
          durationMs: _durationMs,
          controller: _controller,
          opening: _opening,
          onPlay: () => unawaited(_play(files.video!)),
          onPause: () => unawaited(_pause()),
          onFullscreen: () => unawaited(_openFullscreen(files.video!)),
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

  Future<void> _play(File file) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      await widget.playback.activate(this);
      var controller = _controller;
      if (controller == null) {
        controller = VideoPlayerController.file(file);
        _controller = controller;
        await controller.initialize();
        controller.addListener(_onTick);
      }
      await controller.play();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text(Es.videoUnreadable)));
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _pause() async {
    await _controller?.pause();
    widget.playback.release(this);
    if (mounted) setState(() {});
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    if (controller.value.position >= controller.value.duration &&
        controller.value.duration > Duration.zero) {
      widget.playback.release(this);
    }
    setState(() {});
  }

  Future<void> _openFullscreen(File file) async {
    await _controller?.pause();
    await widget.playback.activate(this);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _VideoViewerPage(
          file: file,
          playback: widget.playback,
          owner: this,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<_VideoFiles> _resolveFiles() async {
    final video = await _resolveVideo();
    File? thumb;
    final attachmentId = node.attributes[imageAttachmentIdKey] as String?;
    final noteId = node.attributes['noteId'] as String?;
    if (attachmentId != null &&
        attachmentId.isNotEmpty &&
        noteId != null &&
        noteId.isNotEmpty) {
      final file = await widget.fileStore.resolve(
        FileStore.thumbnailRelativePath(noteId, attachmentId),
      );
      if (file.existsSync()) thumb = file;
    }
    return _VideoFiles(video: video, thumbnail: thumb);
  }

  Future<File?> _resolveVideo() async {
    final relative = node.attributes['relativePath'] as String?;
    if (relative != null && relative.isNotEmpty) {
      final file = await widget.fileStore.resolve(relative);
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

class _VideoFiles {
  const _VideoFiles({this.video, this.thumbnail});

  final File? video;
  final File? thumbnail;
}

class _VideoSurface extends StatelessWidget {
  const _VideoSurface({
    required this.files,
    required this.durationMs,
    required this.controller,
    required this.opening,
    required this.onPlay,
    required this.onPause,
    required this.onFullscreen,
  });

  final _VideoFiles files;
  final int durationMs;
  final VideoPlayerController? controller;
  final bool opening;
  final VoidCallback onPlay;
  final VoidCallback onPause;
  final VoidCallback onFullscreen;

  @override
  Widget build(BuildContext context) {
    final ready = controller?.value.isInitialized ?? false;
    final playing = controller?.value.isPlaying ?? false;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        key: const Key('note-video-block'),
        color: Colors.black,
        child: AspectRatio(
          aspectRatio: ready && controller!.value.aspectRatio > 0
              ? controller!.value.aspectRatio
              : 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ready)
                VideoPlayer(controller!)
              else if (files.thumbnail != null)
                Image.file(files.thumbnail!, fit: BoxFit.cover)
              else
                const Center(
                  child: Icon(Icons.videocam, color: Colors.white70, size: 48),
                ),
              if (opening) const Center(child: CircularProgressIndicator()),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  color: const Color.fromARGB(140, 0, 0, 0),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      IconButton(
                        key: const Key('video-play'),
                        tooltip: playing ? Es.pauseVideo : Es.playVideo,
                        onPressed: playing ? onPause : onPlay,
                        icon: Icon(
                          playing ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        formatMediaDuration(
                          ready
                              ? controller!.value.duration.inMilliseconds
                              : durationMs,
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: Es.videoFullscreen,
                        onPressed: onFullscreen,
                        icon: const Icon(Icons.fullscreen, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoViewerPage extends StatefulWidget {
  const _VideoViewerPage({
    required this.file,
    required this.playback,
    required this.owner,
  });

  final File file;
  final NotePlayback playback;
  final NotePlayable owner;

  @override
  State<_VideoViewerPage> createState() => _VideoViewerPageState();
}

class _VideoViewerPageState extends State<_VideoViewerPage> {
  late final VideoPlayerController _controller;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.file);
    unawaited(_open());
  }

  Future<void> _open() async {
    await widget.playback.activate(widget.owner);
    await _controller.initialize();
    await _controller.play();
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(Es.videoViewerTitle),
      ),
      body: Center(
        child: _ready
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio == 0
                    ? 16 / 9
                    : _controller.value.aspectRatio,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    VideoPlayer(_controller),
                    VideoProgressIndicator(_controller, allowScrubbing: true),
                    IconButton(
                      onPressed: () {
                        if (_controller.value.isPlaying) {
                          unawaited(_controller.pause());
                        } else {
                          unawaited(_controller.play());
                        }
                        setState(() {});
                      },
                      icon: Icon(
                        _controller.value.isPlaying
                            ? Icons.pause_circle
                            : Icons.play_circle,
                        color: Colors.white,
                        size: 48,
                      ),
                    ),
                  ],
                ),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
