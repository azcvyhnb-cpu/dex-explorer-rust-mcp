--!strict
-- Dex Explorer Rust MCP Loader (https://github.com/azcvyhnb-cpu/dex-explorer-rust-mcp)
-- UI runtime based on wooxps/dex-explorer (MIT License), paired with Native ARM64 Rust MCP v2.0.0

local ref = "b5a1109605d5360dfb90ef397d11e954af95bf0a"
local base = "https://raw.githubusercontent.com/wooxps/dex-explorer/" .. ref .. "/"
local path = "dex-explorer-rust/runtime/" .. ref .. ".lua"
local chunk

if type(readfile) == "function" then
	local ok, data = pcall(readfile, path)
	if ok and type(data) == "string" and #data > 0 then
		local compiled, value = pcall(loadstring, data, "@DexExplorerRust/Bootstrap")
		if compiled and type(value) == "function" then
			chunk = value
		end
	end
end

if not chunk then
	local data = game:HttpGet(base .. "src/Runtime/Bootstrap.luau")
	assert(type(data) == "string" and #data > 0, "Dex Explorer Rust bootstrap download returned no source")
	local problem
	chunk, problem = loadstring(data, "@DexExplorerRust/Bootstrap")
	assert(chunk, "Dex Explorer Rust bootstrap failed: " .. tostring(problem))
	if type(makefolder) == "function" then
		pcall(makefolder, "dex-explorer-rust")
		pcall(makefolder, "dex-explorer-rust/runtime")
	end
	if type(writefile) == "function" then
		pcall(writefile, path, data)
	end
end

return chunk()(base)
