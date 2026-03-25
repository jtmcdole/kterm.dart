import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

// import 'package:pty/pty.dart';
import 'package:pty/pty.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() async {
  final handler = webSocketHandler((WebSocketChannel webSocket) {
    _handleConnection(webSocket);
  });

  final server = await shelf_io.serve(handler, 'localhost', 8080);
  // Using stderr for info messages to avoid potential conflicts if stdout is piped
  stderr.writeln(
    'Server listening on ws://${server.address.host}:${server.port}',
  );
}

void _handleConnection(WebSocketChannel webSocket) {
  // Default size, should be updated by client
  // final pty = Pty.start(shell, columns: 80, rows: 24);
  final pty = PseudoTerminal.start(
    Platform.isWindows ? 'pwsh.exe' : 'bash',
    [],
    environment: {
      'TERM': 'xterm-256color',
      // Without this, tools like "vi" produce sequences that are not UTF-8 friendly
      'LANG': 'en_US.UTF-8',
    },
  )..resize(80, 24);

  // Pipe PTY output to WebSocket
  // pty.output.listen(
  pty.out.listen(
    (data) {
      print('out: $data');
      // Send as binary
      webSocket.sink.add(data);
    },
    onDone: () {
      webSocket.sink.close();
    },
  );

  // Pipe WebSocket input back to PTY
  webSocket.stream.listen(
    (message) {
      if (message is List<int>) {
        print('from ws: $message');
        // Raw input from terminal
        pty.write(utf8.decode(Uint8List.fromList(message)));
      } else if (message is String) {
        print('from ws2: $message');

        // Control message (JSON)
        try {
          final data = jsonDecode(message);
          if (data['type'] == 'resize') {
            final cols = data['cols'] as int;
            final rows = data['rows'] as int;
            pty.resize(cols, rows);
          }
        } catch (e) {
          stderr.writeln('Error decoding control message: $e');
        }
      }
    },
    onDone: () {
      pty.kill();
    },
    onError: (e) {
      pty.kill();
    },
  );
}
