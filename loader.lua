--!strict
-- Dex Explorer Rust MCP Loader v2.1.0 (https://github.com/azcvyhnb-cpu/dex-explorer-rust-mcp)
-- Bulletproof Dual-Path Delta Android + Desktop Transport:
--   1. Routes 127.0.0.1:37429..37449 /bridge/* HTTP calls over RFC 6455 WebSocket (/bridge/http-tunnel)
--      so Delta Android's HTTP loopback restrictions are bypassed cleanly!
--   2. Falls back transparently to native request() on Desktop/PC executors.
--   3. Injects into getgenv(), getfenv(), syn.request, http.request AND Bootstrap's env table.

local HttpService = game:GetService("HttpService")

local function installRustTunnel()
	local genv = (type(getgenv) == "function" and getgenv()) or _G
	local fenv = (type(getfenv) == "function" and getfenv(0)) or genv

	local wsLib = genv.WebSocket or fenv.WebSocket or WebSocket or websocket or (syn and syn.websocket)
	local wsConnect = wsLib and (wsLib.connect or wsLib.new)

	local origReq = genv.__DEX_RUST_ORIG_REQ
		or genv.request
		or fenv.request
		or request
		or http_request
		or (syn and syn.request)
		or (http and http.request)
	genv.__DEX_RUST_ORIG_REQ = origReq

	local function tunneledRequest(opts)
		if type(opts) == "table" and type(opts.Url) == "string" then
			local port, path = opts.Url:match("^https?://127%.0%.0%.1:(374%d%d)(/.*)$")
			if not port then
				port, path = opts.Url:match("^https?://localhost:(374%d%d)(/.*)$")
			end
			if port and path and type(wsConnect) == "function" then
				local okW, sock = pcall(wsConnect, "ws://127.0.0.1:" .. port .. "/bridge/http-tunnel")
				if okW and sock then
					local done = false
					local gotResp = false
					local respStatus, respBody = 500, ""

					local onMsg = sock.OnMessage
					if onMsg and onMsg.Connect then
						onMsg:Connect(function(raw)
							if type(raw) == "string" then
								local okJ, dec = pcall(function()
									return HttpService:JSONDecode(raw)
								end)
								if okJ and type(dec) == "table" then
									respStatus = tonumber(dec.status) or 200
									respBody = tostring(dec.body or "")
									gotResp = true
								end
							end
							done = true
						end)
					end
					if sock.OnClose and sock.OnClose.Connect then
						sock.OnClose:Connect(function()
							done = true
						end)
					end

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
					local okS = pcall(function()
						sock:Send(payload)
					end)

					if okS then
						local t0 = os.clock()
						while not done and (os.clock() - t0) < 6 do
							task.wait(0.015)
						end
					end
					pcall(function()
						sock:Close()
					end)

					if gotResp then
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
		end

		if type(origReq) == "function" then
			return origReq(opts)
		end
		return nil
	end

	genv.request = tunneledRequest
	genv.http_request = tunneledRequest
	pcall(function()
		fenv.request = tunneledRequest
		fenv.http_request = tunneledRequest
	end)
	if type(syn) == "table" then
		pcall(function()
			syn.request = tunneledRequest
		end)
	end
	if type(http) == "table" then
		pcall(function()
			http.request = tunneledRequest
		end)
	end
	return tunneledRequest
end

local tunneledReq = installRustTunnel()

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

if type(setfenv) == "function" and type(getfenv) == "function" then
	pcall(function()
		local cenv = setmetatable({
			request = tunneledReq,
			http_request = tunneledReq,
		}, { __index = getfenv(chunk) })
		setfenv(chunk, cenv)
	end)
end

return chunk()(base)
