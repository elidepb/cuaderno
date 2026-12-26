/// Filtros combinables de la lista. `null` significa «sin filtrar ese eje».
class NoteListQuery {
  const NoteListQuery({
    this.categoryId,
    this.paperColor,
    this.type,
    this.groupByPaper = false,
  });

  final String? categoryId;
  final String? paperColor;
  final String? type;
  final bool groupByPaper;

  bool get hasActiveFilters =>
      categoryId != null || paperColor != null || type != null;

  NoteListQuery copyWith({
    String? categoryId,
    String? paperColor,
    String? type,
    bool? groupByPaper,
    bool clearCategory = false,
    bool clearPaper = false,
    bool clearType = false,
  }) {
    return NoteListQuery(
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      paperColor: clearPaper ? null : (paperColor ?? this.paperColor),
      type: clearType ? null : (type ?? this.type),
      groupByPaper: groupByPaper ?? this.groupByPaper,
    );
  }

  NoteListQuery cleared() {
    return NoteListQuery(groupByPaper: groupByPaper);
  }
}
