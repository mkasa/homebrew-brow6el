# homebrew-brow6el

A [Homebrew](https://brew.sh) tap for **brow6el** — a terminal web browser that
renders pages with Sixel/Kitty graphics using Chromium (CEF).

## Install

```sh
brew install mkasa/brow6el/brow6el
```

This builds from source: it downloads the matching macOS CEF binary distribution
(~120 MB), builds the CEF wrapper and the `brow6el.app` bundle, and installs a
`brow6el` launcher on your `PATH`. Apple Silicon and Intel are both supported.
Because it builds locally, no code-signing/notarization is involved and Gatekeeper
does not block it.

## Requirements

brow6el draws web pages as terminal graphics, so it needs a **Sixel- or
Kitty-capable terminal**: iTerm2, WezTerm, kitty, or Ghostty.

## Usage

```sh
brow6el https://example.com
```

See the [brow6el repository](https://github.com/mkasa/brow6el) for full
documentation and keybindings.

## Updating the CEF version

The CEF binary distribution is declared as a per-architecture `resource` in
`Formula/brow6el.rb` (arm64 + x86_64). To bump it, update both URLs and their
`sha256` values. Find matching macOS builds (same Chromium version as the Linux
build) in `https://cef-builds.spotifycdn.com/index.json`.
