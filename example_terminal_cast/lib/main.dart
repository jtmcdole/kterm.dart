import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:kterm/kterm.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'kterm cast demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const Home(),
    );
  }
}

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  late final Terminal terminal;
  WebSocketChannel? _channel;
  bool _connected = false;

  // Use a controller to bridge binary stream to Utf8Decoder
  late StreamController<List<int>> _inputController;

  @override
  void initState() {
    super.initState();
    terminal = Terminal(maxLines: 10000);
    _initInputController();
    _connect();
  }

  void _initInputController() {
    _inputController = StreamController<List<int>>();
    _inputController.stream
        .transform(const Utf8Decoder(allowMalformed: true))
        .listen(terminal.write);
  }

  void _connect() {
    if (_connected) return;

    setState(() {
      terminal.setKittyMode(true);
      terminal.write('\r\nConnecting to server...\r\n');
    });

    try {
      final channel = WebSocketChannel.connect(
        Uri.parse('ws://localhost:8080'),
      );

      _channel = channel;

      channel.stream.listen(
        (message) {
          if (message is List<int>) {
            // print('got bytes: $message');
            // Add raw bytes to the controller for proper UTF-8 decoding
            _inputController.add(message);
          } else {
            // print('got string: $message');
            terminal.write(message);
          }
        },
        onDone: () {
          if (mounted) {
            setState(() {
              _connected = false;
              terminal.write('\r\nDisconnected from server.\r\n');
            });
          }
        },
        onError: (e) {
          if (mounted) {
            setState(() {
              _connected = false;
              terminal.write('\r\nError: $e\r\n');
            });
          }
        },
      );

      setState(() {
        _connected = true;
        terminal.write('Connected!\r\n');
      });

      // Handle terminal output (user input)
      terminal.onOutput = (data) {
        if (_connected && _channel != null) {
          _channel!.sink.add(utf8.encode(data));
        }
      };

      // Handle resizing
      terminal.onResize = (w, h, pw, ph) {
        if (_connected && _channel != null) {
          _channel!.sink.add(
            jsonEncode({
              'type': 'resize',
              'cols': w,
              'rows': h,
              'pw': pw,
              'ph': ph,
            }),
          );
        }
      };
    } catch (e) {
      setState(() {
        _connected = false;
        terminal.write('\r\nFailed to connect: $e\r\n');
      });
    }
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _inputController.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('kterm cast'),
        actions: [
          IconButton(
            icon: Icon(_connected ? Icons.link : Icons.link_off),
            onPressed: _connected ? null : _connect,
            color: _connected ? Colors.green : Colors.red,
          ),
        ],
      ),
      body: TerminalView(
        terminal,
        autofocus: true,
        textStyle: const TerminalStyle(fontFamily: 'Cascadia Mono'),
      ),
    );
  }
}
