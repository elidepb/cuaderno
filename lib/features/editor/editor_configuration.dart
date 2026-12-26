import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../../core/media/file_store.dart';
import '../../core/notes/block_codec.dart';
import '../../core/theme/cuaderno_colors.dart';
import '../../core/theme/note_fonts.dart';
import '../../l10n/es.dart';
import '../../core/media/note_playback.dart';
import 'audio_block.dart';
import 'local_image_block.dart';
import 'note_link_span.dart';
import 'toggle_list_block.dart';
import 'video_block.dart';

EditorStyle cuadernoEditorStyle({String fontKey = NoteFontKeys.sans}) {
  final family = NoteFonts.familyOf(fontKey);
  return EditorStyle.mobile(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
    cursorColor: CuadernoColors.emphasis,
    dragHandleColor: CuadernoColors.emphasis,
    selectionColor: const Color.fromARGB(40, 26, 26, 26),
    textStyleConfiguration: TextStyleConfiguration(
      text: TextStyle(
        fontFamily: family,
        fontSize: 16,
        height: 1.4,
        color: CuadernoColors.title,
      ),
    ),
    textSpanDecorator: cuadernoTextSpanDecoratorForAttribute,
  );
}

Map<String, BlockComponentBuilder> cuadernoBlockComponentBuilders({
  String fontKey = NoteFontKeys.sans,
  required FileStore fileStore,
  required NotePlayback playback,
}) {
  const configuration = BlockComponentConfiguration(
    placeholderText: _placeholderText,
  );
  final family = NoteFonts.familyOf(fontKey);

  return {
    ...standardBlockComponentBuilderMap,
    ParagraphBlockKeys.type: ParagraphBlockComponentBuilder(
      configuration: configuration,
    ),
    HeadingBlockKeys.type: HeadingBlockComponentBuilder(
      configuration: configuration,
      textStyleBuilder: (level) {
        final size = switch (level) {
          1 => 26.0,
          2 => 22.0,
          _ => 18.0,
        };
        return TextStyle(
          fontFamily: family,
          fontSize: size,
          fontWeight: FontWeight.w600,
          color: CuadernoColors.title,
          height: 1.3,
        );
      },
    ),
    TodoListBlockKeys.type: TodoListBlockComponentBuilder(
      configuration: configuration.copyWith(
        placeholderText: (_) => Es.todoPlaceholder,
      ),
      iconBuilder: (context, node, onCheck) {
        final checked = node.attributes[TodoListBlockKeys.checked] == true;
        return SizedBox(
          width: 32,
          height: 32,
          child: IconButton(
            padding: EdgeInsets.zero,
            tooltip: checked ? Es.todoChecked : Es.todoUnchecked,
            onPressed: onCheck,
            icon: Icon(
              checked ? Icons.check_box : Icons.check_box_outline_blank,
              size: 22,
              color: CuadernoColors.title,
            ),
          ),
        );
      },
    ),
    TableBlockKeys.type: TableBlockComponentBuilder(
      tableStyle: const TableStyle(
        colWidth: 140,
        borderColor: CuadernoColors.divider,
        borderHoverColor: CuadernoColors.emphasis,
      ),
    ),
    toggleListType: ToggleListBlockComponentBuilder(
      configuration: configuration.copyWith(
        placeholderText: (_) => Es.togglePlaceholder,
      ),
    ),
    ImageBlockKeys.type: LocalImageBlockComponentBuilder(
      fileStore: fileStore,
      configuration: configuration,
    ),
    audioBlockType: AudioBlockComponentBuilder(
      fileStore: fileStore,
      playback: playback,
      configuration: configuration,
    ),
    videoBlockType: VideoBlockComponentBuilder(
      fileStore: fileStore,
      playback: playback,
      configuration: configuration,
    ),
  };
}

List<CharacterShortcutEvent> cuadernoCharacterShortcutEvents() {
  return [insertNewLineAfterToggleList, ...standardCharacterShortcutEvents];
}

String _placeholderText(Node node) {
  if (node.type == HeadingBlockKeys.type) {
    final level = node.attributes[HeadingBlockKeys.level] ?? 1;
    return 'Título $level';
  }
  return Es.bodyHint;
}
