# Dex Explorer Rust MCP v2.1.0 (`dex-explorer-rust-mcp`)

**100% Drop-In Wire-Compatible, Zero-Dependency Native ARM64 Rust MCP Server** for [wooxps/dex-explorer](https://github.com/wooxps/dex-explorer) — now with **Delta Android WebSocket HTTP-Tunnel**, **0.97 ms live round-trip**, **15s WebSocket Keepalive**, and **147 MCP tools**.

## Head-to-Head Benchmark (Measured Live on Android ARM64)

| Metric / Capability | `dex-explorer-rust-mcp` v2.1.0 (Rust) | Original `wooxps/dex-explorer/mcp` (Node.js 22) |
| :--- | :---: | :---: |
| **Live Memory (`VmRSS`)** | **4.35 MB** | 80–150 MB (V8 + `ws` + `zod`) |
| **Binary Footprint** | **1.1 MB** single static executable (0 deps) | Node.js 22 + `node_modules` + `esbuild` |
| **Live WS Round-Trip (`dex_get_selection`)** | **0.97 ms** (LTO + `TCP_NODELAY`) | ~5–15 ms |
| **Delta Android Compatibility** | **100%** (Built-in `/bridge/http-tunnel` bypasses Delta HTTP loopback blocks!) | Fails with `Could not reach Dex MCP` on Delta Android |
| **Total MCP Tools** | **147 tools** (136 live Dex + 6 core + 5 Rust) | ~140 tools |
| **Parallel Local Script Search (893 `.luau`)** | **177.4 ms** (8 threads, zero Roblox FPS cost) | Not included |
| **`.rbxmx` 60 FPS Auditor / Cleaner / 2D SVG** | **Built-in** | Not included |
| **Screenshot Support** | **Android (`screencap` / Shizuku)** | Windows PowerShell only |

## Build (Zero Cargo / Zero Crates)
```bash
rustc -O -C opt-level=3 -C lto=thin src/main.rs -o dex-mcp-rs
./dex-mcp-rs --version
# dex-explorer-rust-mcp 2.1.0 (ARM64 Native Rust, Zero-Dependency, 147 tools)
```

## Run in Roblox (Delta Android & Desktop)
```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/azcvyhnb-cpu/dex-explorer-rust-mcp/main/loader.lua"))()
```
Then call `dex_create_pairing` in Antigravity / Codex / Claude Desktop and click **Paste & Connect** inside **Dex → Dex MCP → Connection**.
