import 'dart:async';
import 'dart:io';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/db/notes_providers.dart';
import '../../core/export/note_export_data.dart';
import '../../core/media/file_store.dart';
import '../../core/media/image_processor.dart';
import '../../core/media/media_limits.dart';
import '../../core/media/media_permissions.dart';
import '../../core/media/media_providers.dart';
import '../../core/media/note_playback.dart';
import '../../core/media/video_probe.dart';
import '../../core/notes/block_codec.dart';
import '../../core/settings/settings_providers.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/note_fonts.dart';
import '../../core/theme/paper_palette.dart';
import '../../l10n/es.dart';
import '../export/export_entry.dart';
import '../notes/delete_note.dart';
import '../organize/category_sheets.dart';
import 'audio_block.dart';
import 'editor_configuration.dart';
import 'insert_media_node.dart';
import 'insert_note_image.dart';
import 'insert_note_video.dart';
import 'linkify_document.dart';
import 'note_appearance_sheet.dart';
import 'note_editor_toolbar.dart';
import 'recording_banner.dart';
import 'video_block.dart';

class NoteEditorPage extends ConsumerStatefulWidget {
  const NoteEditorPage({super.key, this.noteId});

  final String? noteId;

  @override
  ConsumerState<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends ConsumerState<NoteEditorPage>
    with WidgetsBindingObserver {
  static const _debounce = Duration(milliseconds: 600);

  final _titleController = TextEditingController();
  Timer? _debounceTimer;
  StreamSubscription<EditorTransactionValue>? _transactionSub;
  EditorState? _editorState;
  String? _noteId;
  String _fontFamily = NoteFontKeys.sans;
  String _paperColor = PaperPalette.whiteHex;
  String _categoryId = generalCategoryId;
  int _updatedAt = DateTime.now().toUtc().millisecondsSinceEpoch;
  bool _loading = true;
  bool _missing = false;
  bool _dirty = false;
  bool _exporting = false;
  bool _canPop = false;
  bool _linking = false;
  bool _insertingImage = false;
  bool _insertingVideo = false;
  bool _recording = false;
  bool _stoppingRecording = false;
  Duration _recordElapsed = Duration.zero;
  DateTime? _recordStartedAt;
  String? _recordingNoteId;
  String? _recordingAttachmentId;
  String? _recordingPath;
  int _editGeneration = 0;
  final _uuid = const Uuid();
  final _imagePicker = ImagePicker();
  final _recorder = AudioRecorder();
  final _playback = NotePlayback();
  final _editorViewportKey = GlobalKey();
  Timer? _keepVisibleTimer;
  Timer? _keepVisibleRetryTimer;
  Timer? _recordTicker;
  Timer? _recordLimit;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _noteId = widget.noteId;
    _load();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _keepVisibleTimer?.cancel();
    _keepVisibleRetryTimer?.cancel();
    _recordTicker?.cancel();
    _recordLimit?.cancel();
    unawaited(_playback.stopAll());
    unawaited(_recorder.dispose());
    _editorState?.selectionNotifier.removeListener(_scheduleKeepCaretVisible);
    _transactionSub?.cancel();
    _editorState?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _titleController.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    _scheduleKeepCaretVisible();
    _keepVisibleRetryTimer?.cancel();
    _keepVisibleRetryTimer = Timer(const Duration(milliseconds: 320), () {
      _scheduleKeepCaretVisible();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      unawaited(_playback.stopAll());
      if (_recording) {
        unawaited(_stopRecording());
      } else if (!_exporting) {
        unawaited(_saveNow());
      }
    }
  }

  Future<void> _load() async {
    final id = _noteId;
    if (id == null) {
      final defaultFont = await ref
          .read(settingsStoreProvider)
          .defaultFontFamily();
      if (!mounted) return;
      _fontFamily = NoteFonts.byKey(defaultFont).key;
      _paperColor = PaperPalette.whiteHex;
      _categoryId = generalCategoryId;
      _attachEditor(blankNoteDocument());
      setState(() => _loading = false);
      return;
    }

    final note = await ref.read(notesRepositoryProvider).getNote(id);
    if (!mounted) return;
    if (note == null) {
      setState(() {
        _loading = false;
        _missing = true;
      });
      return;
    }

    _titleController.text = note.title;
    _fontFamily = NoteFonts.byKey(note.fontFamily).key;
    _paperColor = normalizePaperHex(note.paperColor);
    _categoryId = note.categoryId;
    _updatedAt = note.updatedAt;
    _attachEditor(
      hydrateNoteDocument(bodyJson: note.bodyJson, plainText: note.plainText),
    );
    setState(() => _loading = false);
    final linked = await _linkify();
    if (linked) {
      _dirty = true;
      unawaited(_saveNow());
    }
  }

  void _attachEditor(Document document) {
    _transactionSub?.cancel();
    _editorState?.selectionNotifier.removeListener(_scheduleKeepCaretVisible);
    _editorState?.dispose();
    final editorState = EditorState(document: document);
    _transactionSub = editorState.transactionStream.listen((event) {
      if (event.$1 == TransactionTime.after) {
        _onChanged();
      }
    });
    editorState.selectionNotifier.addListener(_scheduleKeepCaretVisible);
    _editorState = editorState;
    unawaited(_ensureTrailingParagraph(editorState));
  }

  void _scheduleKeepCaretVisible() {
    _keepVisibleTimer?.cancel();
    _keepVisibleTimer = Timer(const Duration(milliseconds: 16), () {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_keepCaretVisible());
      });
    });
  }

  Future<void> _keepCaretVisible() async {
    final editorState = _editorState;
    if (!mounted || editorState == null) return;
    if (editorState.selection == null) return;

    final rects = editorState.selectionRects();
    if (rects.isEmpty) return;

    final viewportContext = _editorViewportKey.currentContext;
    final viewportBox = viewportContext?.findRenderObject() as RenderBox?;
    if (viewportBox == null || !viewportBox.hasSize) return;

    final caret = rects.last;
    final viewport = viewportBox.localToGlobal(Offset.zero) & viewportBox.size;
    const pad = 28.0;
    var delta = 0.0;
    if (caret.bottom > viewport.bottom - pad) {
      delta = caret.bottom - (viewport.bottom - pad);
    } else if (caret.top < viewport.top + pad) {
      delta = caret.top - (viewport.top + pad);
    }
    if (delta.abs() < 1) return;

    final position = editorState.scrollableState?.position;
    if (position == null ||
        !position.hasPixels ||
        !position.hasContentDimensions) {
      return;
    }

    final target = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < 1) return;
    await position.animateTo(
      target,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
  }

  Future<void> _ensureTrailingParagraph(EditorState editorState) async {
    if (!documentNeedsTrailingParagraph(editorState.document)) return;
    final last = editorState.document.root.children.lastOrNull;
    final path = last == null ? [0] : last.path.next;
    final transaction = editorState.transaction
      ..insertNode(path, paragraphNode());
    await editorState.apply(
      transaction,
      isRemote: true,
      withUpdateSelection: false,
    );
  }

  void _onChanged() {
    if (_linking) return;
    _dirty = true;
    _editGeneration++;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounce, () {
      unawaited(_saveNow());
    });
  }

  Future<bool> _linkify() async {
    final editorState = _editorState;
    if (editorState == null) return false;
    _linking = true;
    try {
      return await linkifyEditorDocument(editorState);
    } finally {
      _linking = false;
    }
  }

  Future<String> _ensureNoteId() async {
    final existing = _noteId;
    if (existing != null) return existing;
    final editorState = _editorState;
    final repo = ref.read(notesRepositoryProvider);
    final created = await repo.createNote(
      title: _titleController.text,
      bodyJson: editorState == null
          ? blankNoteDocumentJson()
          : encodeNoteDocument(editorState.document),
      fontFamily: _fontFamily,
      paperColor: _paperColor,
      categoryId: _categoryId,
    );
    _noteId = created.id;
    if (mounted) setState(() {});
    return created.id;
  }

  Future<void> _saveNow() async {
    _debounceTimer?.cancel();
    if (_exporting) return;
    final editorState = _editorState;
    if (editorState == null) return;
    if (!_dirty && _noteId != null) return;

    await _linkify();
    if (!mounted) return;

    final generation = _editGeneration;
    final title = _titleController.text;
    final document = editorState.document;
    if (_noteId == null && title.trim().isEmpty && documentIsBlank(document)) {
      _dirty = false;
      return;
    }

    final repo = ref.read(notesRepositoryProvider);
    final bodyJson = encodeNoteDocument(document);
    if (_noteId == null) {
      final created = await repo.createNote(
        title: title,
        bodyJson: bodyJson,
        fontFamily: _fontFamily,
        paperColor: _paperColor,
        categoryId: _categoryId,
      );
      _noteId = created.id;
      _updatedAt = created.updatedAt;
      if (mounted) setState(() {});
    } else {
      final saved = await repo.saveNote(
        id: _noteId!,
        title: title,
        bodyJson: bodyJson,
        fontFamily: _fontFamily,
        paperColor: _paperColor,
        categoryId: _categoryId,
      );
      _updatedAt = saved.updatedAt;
    }
    if (generation == _editGeneration) {
      _dirty = false;
    }
  }

  bool get _captureBusy =>
      _insertingImage || _insertingVideo || _recording || _stoppingRecording;

  Future<void> _chooseImageSource() async {
    if (_captureBusy) return;
    final source = await showInsertImageSheet(context);
    if (source == null || !mounted) return;
    await _insertImage(source);
  }

  Future<void> _insertImage(ImageSource source) async {
    if (_captureBusy) return;
    setState(() => _insertingImage = true);
    try {
      final permission = source == ImageSource.camera
          ? await ensureCameraPermission()
          : await ensureGalleryPermission();
      if (!mounted) return;
      if (permission == MediaPermissionResult.denied) {
        _showMessage(
          source == ImageSource.camera
              ? Es.cameraPermissionDenied
              : Es.galleryPermissionDenied,
        );
        return;
      }

      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 95,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      try {
        processNoteImage(bytes);
      } on ImageTooLargeException {
        if (mounted) _showMessage(Es.imageTooLarge);
        return;
      } on ImageDecodeException {
        if (mounted) _showMessage(Es.imageUnreadable);
        return;
      }

      await _attachImageBytes(bytes);
    } on PlatformException {
      if (!mounted) return;
      _showMessage(
        source == ImageSource.camera
            ? Es.cameraPermissionDenied
            : Es.galleryPermissionDenied,
      );
    } finally {
      _insertingImage = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _attachImageBytes(Uint8List bytes) async {
    final editorState = _editorState;
    if (editorState == null) return;
    final noteId = await _ensureNoteId();
    final attachmentId = _uuid.v4();
    final stored = await ref
        .read(fileStoreProvider)
        .saveNoteImage(
          noteId: noteId,
          attachmentId: attachmentId,
          bytes: bytes,
        );
    await ref
        .read(attachmentsRepositoryProvider)
        .insertImage(
          id: attachmentId,
          noteId: noteId,
          relativePath: stored.relativePath,
          byteSize: stored.byteSize,
          width: stored.width,
          height: stored.height,
        );
    await insertLocalImageNode(
      editorState,
      noteId: noteId,
      attachmentId: attachmentId,
    );
    _dirty = true;
    await _saveNow();
  }

  Future<void> _startRecording() async {
    if (_captureBusy) return;
    await _playback.stopAll();
    final permission = await ensureMicrophonePermission();
    if (!mounted) return;
    if (permission == MediaPermissionResult.denied) {
      _showMessage(Es.microphonePermissionDenied);
      return;
    }
    final allowed = await _recorder.hasPermission();
    if (!mounted) return;
    if (!allowed) {
      _showMessage(Es.microphonePermissionDenied);
      return;
    }

    try {
      final noteId = await _ensureNoteId();
      final attachmentId = _uuid.v4();
      final relative = FileStore.audioRelativePath(noteId, attachmentId);
      final file = await ref
          .read(fileStoreProvider)
          .prepareRelativeFile(relative);
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: file.path,
      );
      if (!mounted) return;
      _recordingNoteId = noteId;
      _recordingAttachmentId = attachmentId;
      _recordingPath = file.path;
      _recordStartedAt = DateTime.now();
      _recordElapsed = Duration.zero;
      _recordTicker?.cancel();
      _recordTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        final started = _recordStartedAt;
        if (!mounted || started == null) return;
        setState(() => _recordElapsed = DateTime.now().difference(started));
      });
      _recordLimit?.cancel();
      _recordLimit = Timer(maxAudioDuration, () {
        unawaited(_stopRecording(reachedLimit: true));
      });
      setState(() => _recording = true);
    } catch (_) {
      if (mounted) _showMessage(Es.audioUnreadable);
    }
  }

  Future<void> _stopRecording({bool reachedLimit = false}) async {
    if (!_recording || _stoppingRecording) return;
    _stoppingRecording = true;
    _recordTicker?.cancel();
    _recordLimit?.cancel();
    final started = _recordStartedAt;
    final noteId = _recordingNoteId;
    final attachmentId = _recordingAttachmentId;
    final path = _recordingPath;
    try {
      final stoppedPath = await _recorder.stop();
      final filePath = stoppedPath ?? path;
      final elapsed = started == null
          ? _recordElapsed
          : DateTime.now().difference(started);
      final durationMs = elapsed.inMilliseconds.clamp(
        0,
        maxAudioDuration.inMilliseconds,
      );
      if (mounted) {
        setState(() {
          _recording = false;
          _recordElapsed = Duration.zero;
        });
      } else {
        _recording = false;
      }
      if (noteId == null || attachmentId == null || filePath == null) {
        return;
      }
      final file = File(filePath);
      if (!file.existsSync() || file.lengthSync() <= 0) {
        if (mounted) _showMessage(Es.audioUnreadable);
        return;
      }
      await ref
          .read(attachmentsRepositoryProvider)
          .insertAudio(
            id: attachmentId,
            noteId: noteId,
            relativePath: FileStore.audioRelativePath(noteId, attachmentId),
            byteSize: file.lengthSync(),
            durationMs: durationMs,
          );
      final editorState = _editorState;
      if (editorState != null) {
        await insertMediaNode(
          editorState,
          localAudioNodeForNote(
            noteId: noteId,
            attachmentId: attachmentId,
            durationMs: durationMs,
          ),
        );
      }
      _dirty = true;
      await _saveNow();
      if (reachedLimit && mounted) {
        _showMessage(Es.audioLimitReached);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _recording = false);
        _showMessage(Es.audioUnreadable);
      }
    } finally {
      _stoppingRecording = false;
      _recordStartedAt = null;
      _recordingNoteId = null;
      _recordingAttachmentId = null;
      _recordingPath = null;
      if (mounted) setState(() {});
    }
  }

  Future<void> _chooseVideoSource() async {
    if (_captureBusy) return;
    final source = await showInsertVideoSheet(context);
    if (source == null || !mounted) return;
    await _insertVideo(source);
  }

  Future<void> _insertVideo(ImageSource source) async {
    if (_captureBusy) return;
    setState(() => _insertingVideo = true);
    try {
      final permission = source == ImageSource.camera
          ? await ensureCameraPermission()
          : await ensureGalleryVideoPermission();
      if (!mounted) return;
      if (permission == MediaPermissionResult.denied) {
        _showMessage(
          source == ImageSource.camera
              ? Es.cameraPermissionDenied
              : Es.galleryPermissionDenied,
        );
        return;
      }

      final picked = await _imagePicker.pickVideo(
        source: source,
        maxDuration: maxVideoDuration,
      );
      if (picked == null || !mounted) return;

      final sourceFile = File(picked.path);
      final byteSize = await sourceFile.length();
      final sizeReject = videoRejectReason(byteSize: byteSize);
      if (sizeReject == VideoRejectReason.tooLarge) {
        _showMessage(Es.videoTooLarge);
        return;
      }

      late final VideoProbe probe;
      try {
        probe = await probeVideoFile(sourceFile);
      } catch (_) {
        if (mounted) _showMessage(Es.videoUnreadable);
        return;
      }
      final durationReject = videoRejectReason(
        byteSize: byteSize,
        durationMs: probe.durationMs,
      );
      if (durationReject == VideoRejectReason.tooLong) {
        if (mounted) _showMessage(Es.videoTooLong);
        return;
      }

      final noteId = await _ensureNoteId();
      final attachmentId = _uuid.v4();
      final extension = videoExtensionOf(picked.path);
      final relative = FileStore.videoRelativePath(
        noteId,
        attachmentId,
        extension: extension,
      );
      final thumbRelative = FileStore.thumbnailRelativePath(
        noteId,
        attachmentId,
      );
      final store = ref.read(fileStoreProvider);
      final dest = await store.prepareRelativeFile(relative);
      final thumbnail = await buildVideoThumbnail(picked.path);
      final storedSize = await store.saveNoteVideo(
        sourcePath: picked.path,
        relativePath: relative,
        thumbnailBytes: thumbnail,
        thumbnailRelativePath: thumbRelative,
      );
      if (!dest.existsSync()) {
        if (mounted) _showMessage(Es.videoUnreadable);
        return;
      }
      await ref
          .read(attachmentsRepositoryProvider)
          .insertVideo(
            id: attachmentId,
            noteId: noteId,
            relativePath: relative,
            mime: videoMimeOf(picked.path),
            byteSize: storedSize,
            durationMs: probe.durationMs,
            width: probe.width,
            height: probe.height,
          );
      final editorState = _editorState;
      if (editorState != null) {
        await insertMediaNode(
          editorState,
          localVideoNodeForNote(
            noteId: noteId,
            attachmentId: attachmentId,
            relativePath: relative,
            durationMs: probe.durationMs,
          ),
        );
      }
      _dirty = true;
      await _saveNow();
    } on PlatformException {
      if (!mounted) return;
      _showMessage(
        source == ImageSource.camera
            ? Es.cameraPermissionDenied
            : Es.galleryPermissionDenied,
      );
    } finally {
      _insertingVideo = false;
      if (mounted) setState(() {});
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _leave() async {
    await _playback.stopAll();
    if (_recording) {
      await _stopRecording();
    }
    await _saveNow();
    if (!mounted) return;
    setState(() => _canPop = true);
    context.pop();
  }

  Future<void> _chooseFont() async {
    final selected = await showNoteFontSheet(
      context: context,
      currentKey: _fontFamily,
    );
    if (selected == null || selected == _fontFamily) return;
    setState(() => _fontFamily = NoteFonts.byKey(selected).key);
    _onChanged();
  }

  Future<void> _choosePaper() async {
    final selected = await showPaperColorSheet(
      context: context,
      currentHex: _paperColor,
    );
    if (selected == null) return;
    final hex = normalizePaperHex(selected);
    if (hex == _paperColor) return;
    setState(() => _paperColor = hex);
    _onChanged();
  }

  Future<void> _chooseCategory() async {
    final selected = await showCategoryPickerSheet(
      context: context,
      currentId: _categoryId,
    );
    if (selected == null || selected == _categoryId) return;
    setState(() => _categoryId = selected);
    _onChanged();
  }

  Future<void> _export() async {
    final editorState = _editorState;
    if (editorState == null || _loading || _missing) return;
    _debounceTimer?.cancel();
    _exporting = true;
    try {
      await exportNote(
        context: context,
        fileStore: ref.read(fileStoreProvider),
        data: NoteExportData(
          noteId: _noteId,
          title: _titleController.text,
          bodyJson: encodeNoteDocument(editorState.document),
          plainText: documentToPlainText(editorState.document),
          fontFamily: _fontFamily,
          paperColor: _paperColor,
          updatedAt: _updatedAt,
        ),
      );
    } finally {
      _exporting = false;
    }
  }

  Future<void> _delete() async {
    final id = _noteId;
    if (id == null) {
      if (mounted) context.pop();
      return;
    }

    final confirmed = await confirmDeleteNote(context);
    if (!confirmed) return;

    _debounceTimer?.cancel();
    _dirty = false;
    await _playback.stopAll();
    if (_recording) {
      _recordTicker?.cancel();
      _recordLimit?.cancel();
      try {
        await _recorder.cancel();
      } catch (_) {}
      _recording = false;
    }
    await deleteNoteWithUndo(ref: ref, noteId: id);
    if (!mounted) return;
    setState(() => _canPop = true);
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final editorState = _editorState;
    final fileStore = ref.watch(fileStoreProvider);
    final paper = parsePaperColor(_paperColor);
    final categories =
        ref.watch(categoriesListProvider).asData?.value ?? const <Category>[];
    final categoryLabel = categoryNameOf(categories, _categoryId);
    final titleStyle = NoteFonts.apply(
      Theme.of(context).textTheme.titleLarge ??
          const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: CuadernoColors.title,
          ),
      _fontFamily,
    );

    return PopScope(
      canPop: _canPop,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _leave();
      },
      child: Scaffold(
        backgroundColor: CuadernoColors.background,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
          title: Text(_noteId == null ? Es.newNoteTitle : Es.noteTitle),
          leading: IconButton(
            tooltip: Es.back,
            onPressed: _leave,
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            if (_noteId != null)
              IconButton(
                tooltip: Es.delete,
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline),
              ),
            PopupMenuButton<String>(
              key: const Key('editor-menu'),
              tooltip: Es.moreActions,
              enabled: !_loading && !_missing,
              onSelected: (value) {
                if (value == 'font') {
                  unawaited(_chooseFont());
                } else if (value == 'paper') {
                  unawaited(_choosePaper());
                } else if (value == 'category') {
                  unawaited(_chooseCategory());
                } else if (value == 'export') {
                  unawaited(_export());
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'font', child: Text(Es.chooseFont)),
                PopupMenuItem(value: 'paper', child: Text(Es.choosePaper)),
                PopupMenuItem(
                  value: 'category',
                  child: Text(Es.chooseCategory),
                ),
                PopupMenuItem(value: 'export', child: Text(Es.exportNote)),
              ],
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _missing
            ? const Center(child: Text(Es.noteMissing))
            : editorState == null
            ? const Center(child: Text(Es.noteMissing))
            : LayoutBuilder(
                builder: (context, constraints) {
                  final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
                  final bottomSafe = MediaQuery.paddingOf(context).bottom;
                  const toolbarContentHeight = 52.0;
                  const recordingBannerHeight = 48.0;
                  final toolbarHeight = toolbarContentHeight + bottomSafe;
                  final reservedBelowPaper =
                      toolbarHeight + (_recording ? recordingBannerHeight : 0);
                  final maxKeyboardPad =
                      (constraints.maxHeight - reservedBelowPaper).clamp(
                        0.0,
                        constraints.maxHeight,
                      );
                  final keyboardPad = keyboardInset.clamp(0.0, maxKeyboardPad);
                  final paperHeight =
                      constraints.maxHeight - keyboardPad - reservedBelowPaper;
                  final showHeader = paperHeight >= 128;

                  return Padding(
                    padding: EdgeInsets.only(bottom: keyboardPad),
                    child: Column(
                      children: [
                        Expanded(
                          child: ColoredBox(
                            key: const Key('note-paper'),
                            color: paper,
                            child: Column(
                              children: [
                                if (showHeader) ...[
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      8,
                                      20,
                                      0,
                                    ),
                                    child: Semantics(
                                      textField: true,
                                      label: Es.titleHint,
                                      child: TextField(
                                        controller: _titleController,
                                        onChanged: (_) => _onChanged(),
                                        textInputAction: TextInputAction.next,
                                        style: titleStyle,
                                        decoration: const InputDecoration(
                                          hintText: Es.titleHint,
                                          border: InputBorder.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        16,
                                        0,
                                        16,
                                        8,
                                      ),
                                      child: ActionChip(
                                        key: const Key('note-category-chip'),
                                        avatar: const Icon(
                                          Icons.folder_outlined,
                                          size: 18,
                                        ),
                                        label: Text(categoryLabel),
                                        onPressed: _chooseCategory,
                                      ),
                                    ),
                                  ),
                                  const Divider(height: 1),
                                ],
                                Expanded(
                                  child: KeyedSubtree(
                                    key: _editorViewportKey,
                                    child: AppFlowyEditor(
                                      editorState: editorState,
                                      disableAutoScroll: true,
                                      editorStyle: cuadernoEditorStyle(
                                        fontKey: _fontFamily,
                                      ),
                                      blockComponentBuilders:
                                          cuadernoBlockComponentBuilders(
                                            fontKey: _fontFamily,
                                            fileStore: fileStore,
                                            playback: _playback,
                                          ),
                                      characterShortcutEvents:
                                          cuadernoCharacterShortcutEvents(),
                                      commandShortcutEvents:
                                          standardCommandShortcutEvents,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_recording)
                          RecordingBanner(
                            elapsed: _recordElapsed,
                            onStop: () => unawaited(_stopRecording()),
                          ),
                        NoteEditorToolbar(
                          editorState: editorState,
                          captureEnabled: !_captureBusy,
                          onInsertImage: _chooseImageSource,
                          onRecordAudio: _startRecording,
                          onInsertVideo: _chooseVideoSource,
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
