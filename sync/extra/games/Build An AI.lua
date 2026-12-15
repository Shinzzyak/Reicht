-- Build an AI (PlaceId 125668991074299) untuk Reicht hub.
--
-- Halaman Roblox: https://www.roblox.com/games/125668991074299/Build-an-AI
-- Script resminya loader Synex (https://synex.lat/loaders/upd-build-an-ai.lua) yang
-- mengambil payload terpisah lalu menjalankannya di VM. Loader itu mengirim telemetri
-- dan laporan error (executor, PlaceId, JobId, nama pemain, UserId) ke synex.lat.
--
-- Tambalan di sini: sebelum dikompilasi, pengirim di loader di-netralkan
--   * __http(url)            -> langsung return false, tidak pernah melakukan request
--   * reportUrl/telemetryUrl -> dikosongkan, tidak ada URL tujuan yang tersisa
-- Hasilnya: hub tetap jalan (payload tetap diunduh lewat jalur normal), tapi tidak ada
-- data yang dikirim balik ke server pembuat script.
--
-- Kalau struktur loader upstream berubah, tambalan TIDAK dipaksa: script memberi tahu
-- dan berhenti, bukan diam-diam menjalankan versi yang masih bertelemetri.

local SOURCE = "https://synex.lat/loaders/upd-build-an-ai.lua"
local TIMEOUTS = { 20, 40, 60 }

local StarterGui = game:GetService("StarterGui")
local function Notify(text, detail)
	warn("[Reicht/BuildAnAI] " .. text, detail or "")
	task.spawn(function()
		for _ = 1, 20 do
			if pcall(StarterGui.SetCore, StarterGui, "SendNotification", {
				Title = "Build an AI", Text = text, Duration = 10,
			}) then return end
			task.wait(0.5)
		end
	end)
end

local function Fetch(url)
	local send = request or http_request or (syn and syn.request) or (http and http.request)
	for _, wait in ipairs(TIMEOUTS) do
		local ok, body
		if send then
			ok, body = pcall(function()
				local r = send({ Url = url, Method = "GET", Timeout = wait })
				if r and (r.StatusCode == nil or r.StatusCode == 200) then return r.Body end
				return nil
			end)
		else
			ok, body = pcall(function() return game:HttpGet(url) end)
		end
		if ok and type(body) == "string" and body ~= "" and not body:find("^%s*<") then
			return body
		end
		task.wait(1)
	end
	return nil, "download gagal (timeout/HTTP) setelah " .. #TIMEOUTS .. " percobaan"
end

local source, why = Fetch(SOURCE)
if not source then
	Notify("Loader tidak bisa diunduh.", why)
	return
end

local patched, n = source:gsub("local function __http%(url%)", "local function __http(url) do return false end", 1)
if n == 1 then
	patched = patched:gsub('local reportUrl="[^"]*"', 'local reportUrl=""', 1)
	patched = patched:gsub('local telemetryUrl="[^"]*"', 'local telemetryUrl=""', 1)
else
	Notify("Struktur loader berubah, tambalan anti-telemetri tidak bisa diterapkan. Script dihentikan.")
	return
end

local chunk, err = loadstring(patched)
if not chunk then
	Notify("Loader gagal dikompilasi di executor ini: " .. tostring(err))
	return
end

local ok, trace = xpcall(chunk, function(e)
	return debug.traceback(tostring(e), 2)
end)
if not ok then
	Notify("Build an AI berhenti dengan error: " .. tostring(trace):match("^[^\n]*"), "\n" .. tostring(trace))
end
