# kterm.dart API Documentation

This document provides a comprehensive overview of the public API for the `kterm.dart` library, a fast and fully-featured terminal emulator for Flutter.

## Table of Contents
1. [Core API](#core-api)
2. [UI API](#ui-api)
3. [ZModem API](#zmodem-api)
4. [Utilities](#utilities)

---

## Core API

The core API handles terminal state, escape sequence parsing, and buffer management.

### `Terminal`
The primary interface for interacting with command-line applications. It implements `TerminalState` and `EscapeHandler`.

**Properties:**
- `maxLines`: Maximum number of lines in the scrollback buffer.
- `onBell`: Callback when the program requests a bell.
- `onTitleChange`: Callback when the window title changes.
- `onIconChange`: Callback when the window icon changes.
- `onOutput`: Callback when the terminal emits data to the underlying program.
- `onResize`: Callback when terminal dimensions change.
- `buffer`: The currently active buffer (main or alt).
- `mainBuffer`: The primary terminal buffer.
- `altBuffer`: The alternate terminal buffer (used by apps like vim).
- `viewWidth` / `viewHeight`: Dimensions of the terminal in cells.
- `cursor`: Current `CursorStyle`.
- `kittyMode`: Whether Kitty keyboard protocol is enabled.

**Methods:**
- `write(String data)`: Writes data (including escape sequences) to the terminal.
- `keyInput(TerminalKey key, {bool shift, bool alt, bool ctrl})`: Sends a key event to the program.
- `charInput(int charCode, {bool alt, bool ctrl})`: Sends a character input.
- `textInput(String text)`: Sends raw text input.
- `paste(String text)`: Pastes text, handling bracketed paste mode if enabled.
- `mouseInput(TerminalMouseButton button, TerminalMouseButtonState state, CellOffset position)`: Sends mouse events.
- `resize(int width, int height, [int pixelWidth, int pixelHeight])`: Resizes the terminal.

### `Buffer`
Represents the terminal screen and its history.

**Properties:**
- `lines`: An `IndexAwareCircularBuffer<BufferLine>` containing the buffer data.
- `height`: Total number of lines (viewport + scrollback).
- `cursorX` / `cursorY`: Cursor position relative to the viewport.
- `absoluteCursorY`: Cursor position relative to the top of the buffer.
- `scrollBack`: Number of lines available in scrollback history.

**Methods:**
- `getText([BufferRange? range])`: Retrieves plain text from the buffer.
- `getWordBoundary(CellOffset position)`: Finds word boundaries at a specific position.
- `createAnchor(int x, int y)`: Creates a `CellAnchor` that stays stable during mutations.

### `BufferLine`
Represents a single row of cells in the buffer. Uses `Uint32List` for efficient storage.

**Methods:**
- `getCellData(int index, CellData cellData)`: Populates a `CellData` object with data from a specific cell.
- `getText([int? from, int? to])`: Gets the string content of the line.
- `getTrimmedLength([int? cols])`: Gets the index of the last non-empty cell.

### `CellData`
Container for data stored in a single terminal cell.

**Fields:**
- `foreground` / `background`: Color data (encoded with type and value).
- `flags`: Style flags (bold, italic, underline, etc. via `CellAttr`).
- `content`: Character code point and width.
- `underlineStyle`: Extended underline styles (single, double, curly, etc.).
- `underlineColor`: Color for the underline.
- `imageData`: Reference to image placement (Kitty Graphics Protocol).
- `hyperlinkId`: Reference to a URI.

### `CursorStyle`
Defines the current text attributes used for writing to the buffer.

**Methods:**
- `setBold()`, `setItalic()`, `setUnderline()`, etc.
- `setForegroundColorRgb(int r, int g, int b)`
- `setBackgroundColor256(int index)`
- `reset()`: Resets style to defaults.

---

## UI API

The UI API provides Flutter widgets and controllers for rendering and interacting with the terminal.

### `TerminalView`
A Flutter widget that renders a `Terminal` instance.

**Parameters:**
- `terminal`: The `Terminal` instance to render.
- `controller`: `TerminalController` for selection and search.
- `theme`: `TerminalTheme` for colors.
- `textStyle`: `TerminalStyle` for fonts.
- `autoResize`: Whether to notify the terminal when widget size changes.
- `cursorType`: `TerminalCursorType` (block, underline, verticalBar).
- `showSearchBar`: Enables the built-in search UI.
- `simulateScroll`: Sends arrow keys for scroll events in alt buffer (e.g. vim).

### `TerminalController`
Manages UI state like selection, highlights, and search results.

**Methods:**
- `setSelection(CellAnchor base, CellAnchor extent)`
- `clearSelection()`
- `openSearch()` / `closeSearch()`
- `search(String pattern)`
- `searchNext()` / `searchPrevious()`
- `highlight({required CellAnchor p1, required CellAnchor p2, required Color color})`

### `TerminalStyle`
Defines font properties for the terminal.

**Properties:**
- `fontSize`: Defaults to 13.0.
- `fontFamily`: Defaults to 'monospace'.
- `height`: Line height multiplier (default 1.2).

### `TerminalTheme`
Defines the color palette for the terminal, including ANSI colors 0-15 and UI elements like selection and search highlights.

**Predefined Themes:**
- `TerminalThemes.defaultTheme`
- `TerminalThemes.whiteOnBlack`

### `TerminalSearchBar`
A standalone widget providing a search interface for the terminal.

---

## ZModem API

Support for file transfers via the ZModem protocol.

### `ZModemMux`
Multiplexes a raw data stream into terminal input and ZModem file transfer events.

**Properties:**
- `onTerminalInput`: Callback for data that should be rendered.
- `onFileOffer`: Callback when a remote peer offers a file.
- `onFileRequest`: Callback to provide files for sending.

---

## Utilities

### `TerminalDebugger`
A utility to record and inspect terminal escape sequences for debugging.

**Methods:**
- `write(String chunk)`: Parses data and records command explanations.
- `recordCommand(String explanation)`: Manually records a step.

### `TerminalDebuggerView`
A Flutter widget to display the recorded commands from a `TerminalDebugger`.

### `SuggestionPortal`
A widget to show auto-completion or suggestion popups anchored to the terminal cursor position.

### `TerminalKey`
An enum mapping platform-neutral keys to terminal-compatible logical keys.

### `TerminalTargetPlatform`
Enum to toggle OS-specific behaviors (e.g., Mac Option key handling).
