--!strict
-- Dex Explorer Rust MCP Loader (https://github.com/azcvyhnb-cpu/dex-explorer-rust-mcp)
-- Includes transparent WebSocket HTTP-tunnel shim so Delta Android connects 100% natively!

local HttpService = game:GetService("HttpService")

-- Delta Android HTTP-over-WebSocket Tunnel Shim for 127.0.0.1:37429..37449
do
	local genv = (type(getgenv) == "function" and getgenv()) or _G
	local wsLib = genv.WebSocket or WebSocket or websocket or (syn and syn.websocket)
	local wsConnect = wsLib and (wsLib.connect or wsLib.new)
	local origReq = genv.request or request or http_request or (syn and syn.request) or (http and http.request)

	if type(wsConnect) == "function" and not genv.__DEX_RUST_TUNNEL_INSTALLED then
		genv.__DEX_RUST_TUNNEL_INSTALLED = true
		local function tunneledRequest(opts)
			if type(opts) == "table" and type(opts.Url) == "string" then
				local port, path = opts.Url:match("^http://127%.0%.0%.1:(374%d%d)(/.*)$")
				if port and path then
					local okW, sock = pcall(wsConnect, "ws://127.0.0.1:" .. port .. "/bridge/http-tunnel")
					if okW and sock then
						local done = false
						local respStatus, respBody = 500, ""
						sock.OnMessage:Connect(function(raw)
							local okJ, dec = pcall(function() return HttpService:JSONDecode(raw) end)
							if okJ and type(dec) == "table" then
								respStatus = tonumber(dec.status) or 200
								respBody = tostring(dec.body or "")
							end
							done = true
						end)
						sock.OnClose:Connect(function() done = true end)

						local auth = ""
						if type(opts.Headers) == "table" then
							auth = opts.Headers.Authorization or opts.Headers.authorization or ""
						end
						local payload = HttpService:JSONEncode({
							method = opts.Method or "GET",
							path = path,
							authorization = auth,
							body = type(opts.Body) == "string" and opts.Body or "",
						})
						pcall(function() sock:Send(payload) end)

						local t0 = os.clock()
						while not done and (os.clock() - t0) < 8 do
							task.wait(0.02)
						end
						pcall(function() sock:Close() end)
						return {
							Success = (respStatus >= 200 and respStatus < 300),
							StatusCode = respStatus,
							Status = respStatus,
							Body = respBody,
							Headers = { ["content-type"] = "application/json" },
						}
					end
				end
			end
			if type(origReq) == "function" then
				return origReq(opts)
			end
			return nil
		end

		genv.request = tunneledRequest
		genv.http_request = tunneledRequest
	end
end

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
