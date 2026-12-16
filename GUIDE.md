# Lua IPC Protocol & Usage Guide

This guide explains how to communicate with the **MiniConsole** directly from your in-game Mini World Lua scripts. Because the Mini World Lua environment runs inside a restricted sandbox without direct `io.open` access, this engine uses `TriggerScript.log` as an Inter-Process Communication (IPC) channel via the `@@` command prefix.

---

## 1. Quick Start Workflow

1. **Launch the Engine**: Start `MiniConsole.exe` first. Verify that it successfully detects your `TriggerScript.log` file.
2. **Load the Lua Script**: Copy your scraping or logging script into a Mini World map (Developer Mode -> Script Editing).
3. **Run inside Threadpool**: Always execute heavy loops inside `threadpool:work()` so `threadpool:wait()` can yield execution back to the game engine.
4. **Enter Play Mode**: Start the map. The C# console will automatically intercept `@@` commands, write data to disk, and render the live progress bar.

---

## 2. IPC Command Reference

All engine commands must start with the `@@` prefix and use the pipe character (`|`) as a parameter delimiter.

| Command | Format | Description |
| :--- | :--- | :--- |
| **Open JSON** | `@@OPEN_JSON\|<Key>\|<FullPath>` | Creates a new JSON file and writes the opening `[` bracket. |
| **Write JSON** | `@@JSON_BATCH\|<Key>\|{...}~~{...}` | Appends one or more JSON objects separated by `~~`. |
| **Progress** | `@@PROG\|<Current>\|<Total>\|<Found>` | Updates the console progress bar. |
| **Clear Log** | `@@CLEAR_LOG` | Truncates `TriggerScript.log` to 0 bytes (legacy, may discard unread commands). |
| **Close JSON** | `@@CLOSE_JSON\|<Key>` | Writes the closing `]` bracket and flushes the file to disk. |

---

## 3. Sparse ID exports

Use [Script.lua](MiniConsole/LuaScripts/Script.lua) as the current example. Set
`OUTPUT_PATH`, choose the API pair and set the inclusive range. For 100,000 IDs
starting at 1, set `END_ID = 100000`. The default still scans 1 through 600000.
Keep `REQUIRE_DESC` true to exclude empty descriptions.

The script checks every ID in order. It yields after up to 5,000 lookups or
16 data lines per frame. Each payload targets 900 bytes. A single larger
record is sent alone and may hit the game's log line limit. Lower the budgets
if frames stutter or lines are truncated. Escape tildes as `\u007e` inside
strings so they cannot split a batch. The script leaves the game log intact.
Allow disk space for the log and the JSON file.

Progress supports `@@PROG|scanned|total|found|LIVE|key` and a final
`@@PROG|scanned|total|found|FORCE|key` before closing. Scanned is relative to
the start of the range. Written counts records accepted by the buffered writer.
Wait for the closed-stream message before opening the file. A final count
mismatch triggers a warning. Speed and ETA use elapsed monitor time, including
any log backlog processed since opening the stream.

Run `lua tests/sparse.lua > replay.log` from the repository root with Lua 5.4
to check 100,000 mocked lookups, 2,000 matches, batching and progress.
