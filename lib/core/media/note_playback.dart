/// Un solo reproductor activo: iniciar uno pausa el otro.
abstract class NotePlayable {
  Future<void> pausePlayback();
}

class NotePlayback {
  NotePlayable? _active;

  Future<void> activate(NotePlayable playable) async {
    final current = _active;
    if (current != null && current != playable) {
      await current.pausePlayback();
    }
    _active = playable;
  }

  Future<void> stopAll() async {
    final current = _active;
    _active = null;
    if (current != null) {
      await current.pausePlayback();
    }
  }

  void release(NotePlayable playable) {
    if (_active == playable) _active = null;
  }
}
