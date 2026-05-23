// Stub for non-mobile platforms (Linux, Windows, macOS, Web).
// This file is conditionally imported in import_service.dart.

class ReceiveSharingIntent {
  static final ReceiveSharingIntent instance = ReceiveSharingIntent._();
  ReceiveSharingIntent._();

  Stream<List<SharedMediaFile>> getMediaStream() =>
      const Stream.empty();

  Future<List<SharedMediaFile>> getInitialMedia() async => [];
}

class SharedMediaFile {
  final String path;
  SharedMediaFile(this.path);
}
