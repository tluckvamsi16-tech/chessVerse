// Selects the native Stockfish implementation where dart:ffi exists
// (Android/iOS) and a stub elsewhere (e.g. web).
export 'stockfish_stub.dart' if (dart.library.ffi) 'stockfish_native.dart';
