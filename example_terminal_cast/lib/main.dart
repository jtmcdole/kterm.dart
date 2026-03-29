import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:kterm/kterm.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// A simple hexdump utility for turning an Iterable<int> to a series of
/// human readable lines.
/// Example:
///     0000  00 01 02 03  04 05 06 07  08 09 0a 0b  0c 0d 0e 0f  |................|
///     0010  10 11 12 13  14 15 16 17  18 19 1a 1b  1c 1d 1e 1f  |................|
///     0020  20 21 22 23  24 25 26 27  28 29 2a 2b  2c 2d 2e 2f  | !"#$%&'()*+,-./|
///     0030  30 31 32 33  34 35 36 37  38 39 3a 3b  3c 3d 3e 3f  |0123456789:;<=>?|
///     0040  40 41 42 43  44 45 46 47  48 49 4a 4b  4c 4d 4e 4f  |@ABCDEFGHIJKLMNO|
///     0050  50 51 52 53  54 55 56 57  58 59 5a 5b  5c 5d 5e 5f  |PQRSTUVWXYZ[\]^_|
///     0060  60 61 62 63  64 65 66 67  68 69 6a 6b  6c 6d 6e 6f  |`abcdefghijklmno|
///     0070  70 71 72 73  74 75 76 77  78 79 7a 7b  7c 7d 7e 7f  |pqrstuvwxyz{|}~.|
///     0080  80 81 82 83  84 85 86 87  88 89 8a 8b  8c 8d 8e 8f  |................|
///     0090  90 91 92 93  94 95 96 97  98 99 9a 9b  9c 9d 9e 9f  |................|
///     00a0  a0 a1 a2 a3  a4 a5 a6 a7  a8 a9 aa ab  ac ad ae af  |................|
///     00b0  b0 b1 b2 b3  b4 b5 b6 b7  b8 b9 ba bb  bc bd be bf  |................|
///     00c0  c0 c1 c2 c3  c4 c5 c6 c7  c8 c9 ca cb  cc cd ce cf  |................|
///     00d0  d0 d1 d2 d3  d4 d5 d6 d7  d8 d9 da db  dc dd de df  |................|
///     00e0  e0 e1 e2 e3  e4 e5 e6 e7  e8 e9 ea eb  ec ed ee ef  |................|
///     00f0  f0 f1 f2 f3  f4 f5 f6 f7  f8 f9 fa fb  fc fd fe ff  |................|

/// Converts the iterable of bytes, interpreted as 8bit values, to a hexdump
/// string for presentation.
String toHex(Iterable<int> bytes) {
  int offset = 0;
  var lines = new StringBuffer();
  var hex = new StringBuffer();
  var ascii = new StringBuffer();

  for (var val in bytes) {
    val &= 0xff;
    hex
      ..write(val.toRadixString(16).padLeft(2, '0'))
      ..write(' ');
    ascii.write(binToString[val]);
    if (++offset % 4 == 0 && offset % 16 != 0) {
      hex.write(' ');
    }
    if (offset % 16 == 0) {
      if (lines.isNotEmpty) lines.writeln();
      lines
        ..write((offset - 16).toRadixString(16).padLeft(4, '0'))
        ..write('  ')
        ..write(hex)
        ..write(' |')
        ..write(ascii)
        ..write('|');
      hex.clear();
      ascii.clear();
    }
  }
  if (hex.isNotEmpty) {
    if (lines.isNotEmpty) lines.writeln();
    offset = offset < 16 ? 0 : offset - (offset % 16);
    lines
      ..write(offset.toRadixString(16).padLeft(4, '0'))
      ..write('  ')
      ..write(hex)
      ..write(' ' * (51 - hex.length))
      ..write(' |')
      ..write(ascii)
      ..write('|');
  }

  return lines.toString();
}

/// A quick lookup array for 8bit bytes.
const binToString = <String>[
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x00 - 0x07
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x08 - 0x0f
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x10 - 0x17
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x18 - 0x1f
  ' ', '!', '"', '#', r'$', '%', '&', "'", // 0x20 - 0x27
  '(', ')', '*', '+', ',', '-', '.', '/', // 0x28 - 0x2f
  '0', '1', '2', '3', '4', '5', '6', '7', // 0x30 - 0x37
  '8', '9', ':', ';', '<', '=', '>', '?', // 0x38 - 0x3f
  '@', 'A', 'B', 'C', 'D', 'E', 'F', 'G', // 0x40 - 0x47
  'H', 'I', 'J', 'K', 'L', 'M', 'N', 'O', // 0x48 - 0x4f
  'P', 'Q', 'R', 'S', 'T', 'U', 'V', 'W', // 0x50 - 0x57
  'X', 'Y', 'Z', '[', r'\', ']', '^', '_', // 0x58 - 0x5f
  '`', 'a', 'b', 'c', 'd', 'e', 'f', 'g', // 0x60 - 0x67
  'h', 'i', 'j', 'k', 'l', 'm', 'n', 'o', // 0x68 - 0x6f
  'p', 'q', 'r', 's', 't', 'u', 'v', 'w', // 0x70 - 0x77
  'x', 'y', 'z', '{', '|', '}', '~', '.', // 0x78 - 0x7f
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x80 - 0x87
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x88 - 0x8f
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x90 - 0x97
  '.', '.', '.', '.', '.', '.', '.', '.', // 0x98 - 0x9f
  ' ', '¡', '¢', '£', '¤', '¥', '¦', '§', // 0xa0 - 0xa7
  '¨', '©', 'ª', '«', '¬', '­', '®', '¯', // 0xa8 - 0xaf
  '°', '±', '²', '³', '´', 'µ', '¶', '·', // 0xb0 - 0xb7
  '¸', '¹', 'º', '»', '¼', '½', '¾', '¿', // 0xb8 - 0xbf
  'À', 'Á', 'Â', 'Ã', 'Ä', 'Å', 'Æ', 'Ç', // 0xc0 - 0xc7
  'È', 'É', 'Ê', 'Ë', 'Ì', 'Í', 'Î', 'Ï', // 0xc8 - 0xcf
  'Ð', 'Ñ', 'Ò', 'Ó', 'Ô', 'Õ', 'Ö', '×', // 0xd0 - 0xd7
  'Ø', 'Ù', 'Ú', 'Û', 'Ü', 'Ý', 'Þ', 'ß', // 0xd8 - 0xdf
  'à', 'á', 'â', 'ã', 'ä', 'å', 'æ', 'ç', // 0xe0 - 0xe7
  'è', 'é', 'ê', 'ë', 'ì', 'í', 'î', 'ï', // 0xe8 - 0xef
  'ð', 'ñ', 'ò', 'ó', 'ô', 'õ', 'ö', '÷', // 0xf0 - 0xf7
  'ø', 'ù', 'ú', 'û', 'ü', 'ý', 'þ', 'ÿ', // 0xf8 - 0xff
];

void main() {
  WidgetsFlutterBinding.ensureInitialized();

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
    terminal = Terminal(
      maxLines: 10000,
      onPrivateOSC: (cmd, args) {
        print('unknown osc ${(cmd: cmd, args: args)}');
      },
    );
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
      // terminal.setKittyMode(true);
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
            print('got bytes: ${toHex(message)}');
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
        print('user input: $data');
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
