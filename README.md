# Text Ray (`v1.1.0`)

On-device text recognition ray gun for macOS (Apple Vision) — part of the **Arsenal Ray Guns** family.

## Modes & Formats
- **01 · Prose** — Joins paragraphs and undoes line-end hyphens
- **02 · Literal** — Keeps the exact line breaks
- **TXT (`.txt`)**, **MARKDOWN (`.md`)**, **QUOTE > (`.md >`)** — Plain text, Markdown, or a Markdown quote
- **One-click save** — `⌘S` saves the text next to the original image; `⇧⌘S` opens Save As…

## Build & Test
```bash
swift test
./Scripts/build-app.sh
```
