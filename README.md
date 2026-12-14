# Dex Explorer Rust MCP v2.0.0 (`dex-explorer-rust-mcp`)

**100% Drop-In Wire-Compatible, Zero-Dependency Native ARM64 Rust MCP Server** for [wooxps/dex-explorer](https://github.com/wooxps/dex-explorer) — engineered to beat the original Node.js 22 MCP host in **every dimension** on Android & Desktop.

## Head-to-Head Benchmark (Measured Live on Android ARM64)

| Metric / Capability | `dex-explorer-rust-mcp` v2.0.0 (Rust) | Original `wooxps/dex-explorer/mcp` (Node.js 22) |
| :--- | :---: | :---: |
| **Live Memory (`VmRSS`)** | **4.35 MB (`4,460 kB`)** | 80–150 MB (V8 + `ws` + `zod`) |
| **Binary / Install Footprint** | **1.1 MB** single native executable (0 deps) | Node.js 22 + `node_modules` + `esbuild` |
| **Build Time** | **~2.5 s** (`rustc -O`) | `npm ci` + `esbuild` |
| **Live WS Round-Trip (`dex_get_selection`)** | **1.15 ms** | ~5–15 ms |
| **Total MCP Tools** | **147 tools** (136 live Dex + 6 core + 5 Rust) | ~140 tools |
| **Wire Protocol Compatibility** | **100%** (`/health`, `/bridge/sessions`, `/bridge/ticket`, `/bridge/session`, RFC 6455 `/bridge/ws`, `hello/ready`, `tool_policy`, `command/result`) | 100% |
| **Parallel Local Script Search (893 `.luau`)** | **177.4 ms** (8 threads, zero Roblox FPS cost) | Not included |
| **`.rbxmx` 60 FPS Mobile Auditor & Cleaner** | **Built-in** (`dex_rust_audit_rbxmx`, `dex_rust_clean_rbxmx`) | Not included |
| **2D Top-Down SVG Map Generator** | **Built-in** (`dex_rust_topdown_svg`) | Not included |
| **Screenshot Support** | **Android (`screencap` / Shizuku)** | Windows PowerShell only |

## Architecture (Zero External Crates — Pure Rust `std`)
- `src/main.rs` — MCP 2024-11-05 Stdio JSON-RPC Server (147 tools)
- `src/broker.rs` — Full `wooxps/dex-explorer` HTTP/1.1 + WebSocket Pairing Broker (`127.0.0.1:37429..37449`)
- `src/ws.rs` — Pure Rust RFC 6455 WebSocket Frame Reader/Writer (masked frames, extended lengths, continuation, Ping/Pong/Close)
- `src/crypto.rs` — Pure Rust SHA-1, SHA-256, Base64/Base64URL, CSPRNG (`/dev/urandom`), UUIDv4, ISO-8601 UTC
- `src/json.rs` — Pure Rust RFC 8259 JSON Parser & Serializer
- `src/tools.rs` — Complete catalog of all **136 `wooxps/dex-explorer` wire commands**
- `src/engine.rs` — Multi-threaded Rust Script Search, `.rbxmx` Auditor/Cleaner, 2D Top-Down SVG Floorplan Renderer, Android Screenshot

## Build (Zero Cargo / Zero Crates)
```bash
rustc -O -C opt-level=3 src/main.rs -o dex-mcp-rs
./dex-mcp-rs --version
# dex-explorer-rust-mcp 2.0.0 (ARM64 Native Rust, Zero-Dependency, 147 tools)
```

## Pair Directly with Dex Explorer in Roblox (Delta / Executor)
1. Run Dex Explorer in Roblox:
   ```lua
   loadstring(game:HttpGet("https://raw.githubusercontent.com/wooxps/dex-explorer/main/loader.lua"))()
   ```
2. Ask your MCP client (Antigravity / Codex / Claude Desktop) to call **`dex_create_pairing`**.
3. In Roblox Dex Explorer, open **Dex MCP → Connection**, click **Paste & Connect** — all **147 tools** light up instantly!
