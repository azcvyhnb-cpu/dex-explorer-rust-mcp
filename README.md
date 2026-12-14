# Dex Explorer Rust MCP (`dex-explorer-rust-mcp`)

Ultra-lightweight **Zero-Dependency Native ARM64 Rust** MCP Server & Toolkit for [wooxps/dex-explorer](https://github.com/wooxps/dex-explorer) on Android & Desktop.

## Why Rust Instead of Node.js 22?
- **RAM Usage**: ~3 MB vs 80–150 MB (Node.js + `ws` + `zod` + `esbuild`)
- **Binary Size**: `699 KB` single static executable (zero `node_modules`)
- **Sub-Millisecond Script Search**: Search across 1,000+ decompiled `.luau` scripts without touching Roblox FPS
- **Built-in `.rbxmx` 60 FPS Auditor**: Instant class breakdown & `CastShadow` mobile budget audit

## Build (Zero Cargo / Zero Crates — 2 Seconds)
```bash
rustc -O -C target-cpu=native src/main.rs -o dex-mcp-rs
./dex-mcp-rs --version
```

## Run Dex Explorer in Roblox (Delta / Executor)
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/wooxps/dex-explorer/main/loader.lua"))()
```

## MCP Tools Included
- `dex_create_pairing`: Generates a one-time `port.dxpair_...` pairing code on `127.0.0.1:37429`
- `dex_list_sessions`: Lists active sessions on the Rust broker
- `dex_search_scripts`: Sub-millisecond Rust full-text search across decompiled `.luau` folders
- `dex_audit_rbxmx`: Instant `.rbxmx` class & `CastShadow` 60 FPS audit
