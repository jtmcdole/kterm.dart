# Objective
Update the backend server (`example_terminal_cast/bin/server.dart`) to use the pure Dart `pty` package instead of the Flutter-dependent `flutter_pty` plugin. This allows the server to be executed natively using the Dart VM (`dart run bin/server.dart`).

# Changes

1.  **Modify `example_terminal_cast/bin/server.dart`**:
    *   Change the import from `package:flutter_pty/flutter_pty.dart` to `package:pty/pty.dart`.
    *   The API for `Pty.start` remains largely identical, so the core logic for starting the PTY and routing its inputs/outputs over WebSocket remains the same.
    *   This removes the dependency on the Flutter build system and the `flutter_pty.dll` native binding that the standalone Dart VM cannot load.

# Verification
1.  Run the server: `cd example_terminal_cast` and `dart bin/server.dart`.
2.  Verify it outputs "Server listening on ws://localhost:8080" without any dynamic library load errors.
3.  Run the client: `flutter run -d chrome` (or `windows`).
4.  Verify the terminal client successfully connects and interacts with the server-side PTY.