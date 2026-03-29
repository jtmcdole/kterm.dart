# kterm.dart Detailed API Reference

This document provides an exhaustive list of all classes, mixins, enums, and their members (both public and private) within the `kterm.dart` library.

---

## Table of Contents
1. [Base & Infrastructure](#base--infrastructure)
2. [Terminal State & Core](#terminal-state--core)
3. [Buffer Management](#buffer-management)
4. [Escape Sequence Handling](#escape-sequence-handling)
5. [Input & Mouse Handling](#input--mouse-handling)
6. [UI & Rendering Components](#ui--rendering-components)
7. [Utilities & Protocols](#utilities--protocols)

---

## Base & Infrastructure

### `Disposable` (Mixin)
- `final _disposables`: List of registered disposable objects.
- `bool _disposed`: Internal state tracking.
- `bool get disposed`: Public getter for disposal state.
- `final _onDisposed`: Internal `EventEmitter`.
- `Event get onDisposed`: Event fired upon disposal.
- `void register(Disposable disposable)`: Adds a disposable to the internal list.
- `void registerCallback(void Function() callback)`: Adds a cleanup callback.
- `void dispose()`: Disposes all registered resources.

### `Event<T>`, `EventEmitter<T>`, `EventSubscription<T>`
- `EventEmitter<T>`:
    - `_listeners`: List of event listeners.
    - `EventSubscription<T> call(EventListener<T> listener)`: Registers a listener.
    - `void emit(T event)`: Triggers the event.
    - `Event<T> get event`: Returns the public `Event` interface.
- `Event<T>`: Wraps an emitter to provide a read-only interface.
- `EventSubscription<T>`: Implements `Disposable` to handle listener removal.

### `Observable` (Mixin)
- `final listeners`: Set of callbacks.
- `void addListener(void Function() listener)`
- `void removeListener(void Function() listener)`
- `void notifyListeners()`

### `IndexedItem` (Mixin) & `IndexAwareCircularBuffer<T>`
- `IndexedItem`:
    - `IndexAwareCircularBuffer? _owner`: Internal reference.
    - `int? _absoluteIndex`: Stable index across buffer mutations.
    - `int get index`: Relative index in current buffer view.
    - `bool get attached`: Whether the item is currently in a buffer.
- `IndexAwareCircularBuffer<T>`:
    - `List<T?> _array`: Backing array.
    - `int _length`, `int _startIndex`, `int _absoluteStartIndex`.
    - `T operator [](int index)`, `void push(T value)`, `T pop()`.
    - `void clear()`, `void trimStart(int count)`, `void replaceWith(List<T> replacement)`.

---

## Terminal State & Core

### `Terminal` (Class)
Implements `TerminalState` and `EscapeHandler`.
- **State Fields:** `_viewWidth`, `_viewHeight`, `_cursorStyle`, `_insertMode`, `_lineFeedMode`, `_cursorKeysMode`, `_reverseDisplayMode`, `_originMode`, `_autoWrapMode`, `_mouseMode`, `_mouseReportMode`, `_cursorBlinkMode`, `_cursorVisibleMode`, `_appKeypadMode`, `_reportFocusMode`, `_altBufferMouseScrollMode`, `_bracketedPasteMode`, `_kittyMode`.
- **Buffers:** `_mainBuffer`, `_altBuffer`, `_buffer` (active).
- **Managers:** `_parser`, `_emitter`, `_tabStops`, `graphicsManager`, `_kittyEncoder`.
- **Callbacks:** `onBell`, `onTitleChange`, `onIconChange`, `onOutput`, `onResize`, `onPrivateOSC`, `onClipboardRead`, `onClipboardWrite`, `onNotification`.
- **Internal Graphics State:** `_currentGraphicsArgs`, `_graphicsChunks`, `_graphicsTransmissionActive`.
- **Hyperlink State:** `_currentHyperlinkId`, `_hyperlinks` (Map), `_hyperlinkIdCounter`.
- **Methods:**
    - `write(String data)`: Main entry point for processing data.
    - `keyInput(...)`, `charInput(...)`, `textInput(...)`, `paste(...)`, `mouseInput(...)`.
    - `resize(...)`: Resizes both buffers and triggers callbacks.
    - `_placeImage(...)`: Marks cells with image data.
    - `_registerHyperlink(...)`: Manages hyperlink URI registration.

### `TerminalState` (Abstract)
Interface defining the readable state of a terminal (dimensions, cursor style, various modes).

---

## Buffer Management

### `Buffer` (Class)
- `final terminal`: Reference back to `TerminalState`.
- `_cursorX`, `_cursorY`, `_marginTop`, `_marginBottom`, `_savedCursorX`, `_savedCursorY`, `_savedCursorStyle`.
- `final charset`: `Charset` instance for character mapping.
- `IndexAwareCircularBuffer<BufferLine> lines`: The actual content.
- **Methods:**
    - `writeChar(int codePoint)`: Handles character insertion and auto-wrap.
    - `eraseDisplayFromCursor()`, `eraseDisplayToCursor()`, `eraseDisplay()`.
    - `scrollDown(int lines)`, `scrollUp(int lines)`, `index()`, `reverseIndex()`.
    - `setCursor(...)`, `saveCursor()`, `restoreCursor()`.
    - `resize(...)`: Handles height adjustment and optional reflow.
    - `getWordBoundary(CellOffset position)`.
    - `getText([BufferRange? range])`: Exports text from the buffer.

### `BufferLine` (Class)
Optimized storage using `Uint32List` (8 ints per cell).
- `_data`: Backing storage.
- `_length`: Number of columns.
- `_anchors`: List of `CellAnchor` objects tracking positions in this line.
- **Offsets:** `_cellForeground(0)`, `_cellBackground(1)`, `_cellAttributes(2)`, `_cellContent(3)`, `_cellUnderlineStyle(4)`, `_cellUnderlineColor(5)`, `_cellImageData(6)`, `_cellHyperlinkId(7)`.
- **Methods:**
    - `getCellData(int index, CellData cellData)`: Hydrates a data object.
    - `setCell(...)`, `eraseCell(...)`, `removeCells(...)`, `insertCells(...)`.
    - `getTrimmedLength([int? cols])`: Useful for copy-paste.

### `CellData` (Class)
- `foreground`, `background`, `flags`, `content`, `underlineStyle`, `underlineColor`, `imageData`, `hyperlinkId`.
- `int get imageId`, `int get placementId`, `bool get hasImage`.
- `int getHash()`: Used for rendering cache lookups.

### `BufferRange` (Abstract) & Implementations
- `BufferRangeLine`: Standard range spanning multiple lines.
- `BufferRangeBlock`: Rectangular selection (Block mode).
- `BufferSegment`: Represents a continuous chunk of a single line.

---

## Escape Sequence Handling

### `EscapeHandler` (Abstract Interface)
Exhaustive list of methods required to handle SBC (Single Byte Control), ANSI, CSI (Command Sequence Introducer), OSC (Operating System Command), and Kitty-specific sequences.

### `EscapeParser` (Class)
Translates byte streams into calls on an `EscapeHandler`.
- `_queue`: `ByteConsumer` for handling fragmented input.
- `_sbcHandlers`, `_escHandlers`, `_csiHandlers`: `FastLookupTable` for O(1) dispatch.
- `_csi`: Mutable singleton for storing current CSI parameters.
- `_osc`: List of strings for OSC parameters.
- `_consumeCsi()`, `_consumeOsc()`, `_handleKittyMode()`, `_handleKittyGraphics()`.

### `EscapeEmitter` (Class)
Utility to generate response sequences (DA, DSR, etc.).

---

## Input & Mouse Handling

### `TerminalInputHandler` (Abstract) & Implementations
- `CascadeInputHandler`: Chains multiple handlers.
- `KeytabInputHandler`: Uses `.keytab` definitions (supports Konsole format).
- `CtrlInputHandler`, `AltInputHandler`: Fallback logic for simple modifiers.

### `Keytab` & `KeytabParser`
- `KeytabToken`, `KeytabTokenType`: Lexer components.
- `KeytabRecord`: Stores key, modifiers, terminal state requirements, and resulting action.
- `String keytabUnescape(String str)`: Handles `\E`, `\xHH`, etc.

### `TerminalMouseHandler` & `MouseReporter`
- `ClickMouseHandler`, `UpDownMouseHandler`.
- `MouseReporter.report(...)`: Supports `normal`, `utf`, `sgr`, and `urxvt` reporting modes.

---

## UI & Rendering Components

### `TerminalView` (StatefulWidget) & `TerminalViewState`
- `terminal`, `controller`, `theme`, `textStyle`, `cursorType`, etc.
- `_focusNode`, `_shortcutManager`, `_scrollController`, `_showSearchBar`.
- `_handleKeyEvent(...)`: Intercepts events for Kitty protocol or standard shortcuts.
- `_onInsert(...)`, `_onComposing(...)`: Handles IME input.

### `RenderTerminal` (RenderBox)
The core rendering logic.
- `_painter`: `TerminalPainter` instance.
- `_stickToBottom`: Scroll behavior state.
- `getCellOffset(Offset offset)`, `getOffset(CellOffset cellOffset)`.
- `selectWord(...)`, `selectCharacters(...)`.
- `paint(...)`: Orchestrates background, images (above/below), text, cursor, highlights, and selection.

### `TerminalPainter` (Class)
- `_colorPalette`: Precomputed color lookup.
- `_paragraphCache`: LRU cache for `Paragraph` objects to avoid expensive layout calls.
- `paintLine(...)`, `paintCell(...)`, `paintCursor(...)`.
- `renderBelowImages(...)`, `renderAboveImages(...)`: Kitty Graphics Protocol rendering.
- `_drawCurlyUnderline(...)`, `_drawDottedUnderline(...)`, etc.

### `TerminalController` (ChangeNotifier)
- `_selectionBase`, `_selectionExtent`: `CellAnchor` instances.
- `_highlights`: List of `TerminalHighlight`.
- **Search State:** `_searchPattern`, `_searchResults`, `_currentSearchIndex`, `_searchOptions`.
- `search(String pattern)`: Performs regex or literal matching against buffer text.

---

## Utilities & Protocols

### `GraphicsManager` (Class)
Manages the lifecycle of images.
- `maxMemoryBytes`, `maxImageCount`.
- `_images` (Map), `_placements` (Map).
- `_evictIfNeeded(...)`: LRU-based memory management.
- `storeImage(...)`, `storeGif(...)`, `createPlacement(...)`.

### `ZModemMux` (Class)
Multiplexes ZModem file transfer over the terminal's stdin/stdout.
- `_session`: `ZModemCore` state.
- `_receiveSink`: Stream for file data.
- `_fileOffers`: Iterator for outbound files.
- `_detectZModem(Uint8List chunk)`: Sniffs the stream for ZModem headers.

### `TerminalDebugger` (Class)
- `recorded`: Raw byte log.
- `commands`: List of `TerminalCommand` (includes explained escape sequences).
- `recordCommand(String explanation, {bool error})`.

### Internal Helpers
- `_LineBuilder`, `_LineReflow`: Reflow algorithm components.
- `ParagraphCache`: LRU cache for text layouts.
- `ByteConsumer`: Stream-safe byte processing with rollback support.
- `FastLookupTable`: Optimized integer-keyed map.
- `UnicodeV11`: Character width calculations.
