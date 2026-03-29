# Analysis of Terminal.write and ANSI Escape Sequence Handling

This document provides a detailed analysis of how data written to the `Terminal` is processed, specifically focusing on the parsing of ANSI escape sequences and the handling of data split across multiple `write` calls.

## 1. Data Flow Overview

The process begins in `Terminal.write(String data)` (located in `lib/src/terminal.dart`):

1.  **Terminal.write**: Receives a string and passes it to the internal `_parser.write(data)`.
2.  **EscapeParser.write**: Appends the data to a `ByteConsumer` queue and triggers the processing loop.
3.  **EscapeParser._process**: The core loop that consumes bytes and dispatches them to handlers.
4.  **EscapeHandler**: The `Terminal` class implements this interface, acting as the destination for parsed commands (e.g., `setCursor`, `setForegroundColor`).

## 2. Is it a State Machine?

The `EscapeParser` (in `lib/src/core/escape/parser.dart`) is **not a traditional state machine** in the sense of a formal DFA (Deterministic Finite Automaton) where each byte triggers a state transition. Instead, it uses a **recursive descent parsing approach with a rollback mechanism**.

### Key Characteristics:
*   **Buffered Queue**: It uses `ByteConsumer` to maintain a queue of incoming bytes.
*   **Lookahead & Rollback**: When it encounters an escape character (`ESC`), it attempts to parse the entire sequence. If the sequence is incomplete (i.e., the queue runs out of bytes before the sequence terminator is found), it **rolls back** the queue pointer to the beginning of the sequence and waits for more data.
*   **No-State Goal**: The class documentation explicitly states a design goal of having "No internal state," meaning the parser's behavior depends entirely on the contents of the `ByteConsumer` queue.

## 3. Handling Split ANSI Escape Sequences

Yes, the implementation **correctly handles split writes** where an ANSI escape sequence is broken across two or more `Terminal.write` calls.

### The Rollback Mechanism
The logic in `EscapeParser._process` is the key:

```dart
void _process() {
  while (_queue.isNotEmpty) {
    tokenBegin = _queue.totalConsumed; // Mark the start of a potential sequence
    final char = _queue.consume();

    if (char == Ascii.ESC) {
      final processed = _processEscape();
      if (!processed) {
        // Sequence is incomplete! Roll back to the start of the 'ESC'
        _queue.rollback(tokenEnd - tokenBegin);
        return; // Exit and wait for the next Terminal.write
      }
    } else {
      _processChar(char);
    }
  }
}
```

### Example Scenario:
1.  **Write 1**: `terminal.write("\x1b[3");`
    *   Parser sees `ESC`, calls `_processEscape()`.
    *   `_processEscape()` calls `_escHandleCSI()`, which calls `_consumeCsi()`.
    *   `_consumeCsi()` reaches the end of the current data without finding a terminator (like `m`). It returns `false`.
    *   `_process()` rolls back the queue. The bytes `\x1b[3` remain in the queue.
2.  **Write 2**: `terminal.write("1mHello");`
    *   The new data is appended to the queue. The queue now contains `\x1b[31mHello`.
    *   `_process()` starts again. It sees `ESC`, calls `_processEscape()`.
    *   This time, `_consumeCsi()` finds the `m` terminator. It successfully parses the SGR sequence (red foreground) and calls `handler.setForegroundColor16(...)`.
    *   The parser then continues to process `Hello` as normal characters.

## 4. Edge Cases and Protocols

### Kitty Graphics Protocol
For more complex protocols like Kitty Graphics (which can involve massive amounts of base64 data split across multiple chunks), the `Terminal` class *does* maintain explicit state (`_graphicsTransmissionActive`, `_graphicsChunks`). 

The parser identifies the start of a graphics command and notifies the handler. If the protocol indicates "more chunks follow" (`m=1`), the parser considers that individual chunk sequence "handled" and the `Terminal` handler stores the partial data until the final chunk arrives.

### Byte vs Rune Handling
The `ByteConsumer` converts the `String` input to `runes` (Unicode code points). While ANSI sequences are primarily ASCII-based, this approach ensures that multi-byte UTF-8 characters (if they were somehow part of a sequence, though rare) would be handled correctly, provided the `String` itself is valid.

## Conclusion for Debugging
When debugging issues related to "garbage" text or broken layouts:
1.  **Check for sequence terminators**: If a program sends a sequence that `kterm` doesn't recognize or that never terminates, the parser might roll back indefinitely or until the queue hits a memory limit.
2.  **ByteConsumer Queue**: Ensure that `unrefConsumedBlocks()` is being called appropriately (it is, at the start of `EscapeParser.write`) to prevent memory leaks while still allowing rollbacks for partial sequences.
3.  **Parser Robustness**: The rollback mechanism is robust for standard ANSI/CSI/OSC sequences. Most parsing failures will result in the `ESC` being treated as a normal character if `_processEscape` returns `true` but didn't find a matching handler (which is standard terminal behavior).
