/// Serializa escrituras por nota para que un guardado viejo no pise uno nuevo.
class NoteWriteQueue {
  final Map<String, Future<void>> _tails = {};

  Future<T> enqueue<T>(String noteId, Future<T> Function() action) {
    final previous = _tails[noteId] ?? Future<void>.value();
    final current = previous.catchError((_) {}).then((_) => action());
    _tails[noteId] = current.then((_) {}, onError: (_) {});
    return current;
  }
}
