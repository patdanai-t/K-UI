local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local CoreGui      = game:GetService("CoreGui")

-- autoexec can run before LocalPlayer/camera exist
if not game:IsLoaded() then game.Loaded:Wait() end
local player = Players.LocalPlayer
while not player do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	player = Players.LocalPlayer
end
local camera = workspace.CurrentCamera
while not camera do
	workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	camera = workspace.CurrentCamera
end

local HttpService = game:GetService("HttpService")

local PACK_URL = "https://raw.githubusercontent.com/Snipez-Dev/Vantix/refs/heads/main/ui-assets/pack.json"
local CACHE = "VantixUI/assets1"
local canCustom = typeof(getcustomasset) == "function" and typeof(writefile) == "function"
	and typeof(readfile) == "function" and typeof(isfile) == "function"
	and typeof(isfolder) == "function" and typeof(makefolder) == "function"

local b64decode = (crypt and (crypt.base64decode or crypt.base64_decode)) or base64_decode
if typeof(b64decode) ~= "function" then
	local map = {}
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do map[chars:byte(i)] = i - 1 end
	b64decode = function(s)
		local out, n, bits, count = {}, 0, 0, 0
		for i = 1, #s do
			local v = map[s:byte(i)]
			if v then
				bits = bits * 64 + v
				count += 6
				if count >= 8 then
					count -= 8
					n += 1
					out[n] = string.char(math.floor(bits / 2 ^ count) % 256)
					bits = bits % 2 ^ count
				end
			end
		end
		return table.concat(out)
	end
end

local packData
local function packEntry(key)
	if packData == nil then
		packData = false
		local ok, raw = pcall(readfile, CACHE .. "/pack.json")
		if ok and type(raw) == "string" then
			local ok2, t = pcall(HttpService.JSONDecode, HttpService, raw)
			if ok2 and type(t) == "table" then packData = t end
		end
	end
	return packData and packData[key]
end

local imgCache = {}
local function customImage(key)
	local hit = imgCache[key]
	if hit ~= nil then return hit or nil end
	imgCache[key] = false
	if not key:match("^[%w_%-]+$") then return nil end
	local path = CACHE .. "/" .. key .. ".png"
	if not isfile(path) then
		local b64 = packEntry(key)
		if type(b64) ~= "string" then return nil end
		if not pcall(writefile, path, b64decode(b64)) then return nil end
	end
	local ok, asset = pcall(getcustomasset, path)
	if ok and type(asset) == "string" and asset ~= "" then
		imgCache[key] = asset
		return asset
	end
	return nil
end

local lucide, iconIndex = false, nil
if canCustom then
	pcall(function()
		if not isfolder("VantixUI") then makefolder("VantixUI") end
		if not isfolder(CACHE) then makefolder(CACHE) end
		local f = CACHE .. "/pack.json"
		if not isfile(f) then
			local body = game:HttpGet(PACK_URL)
			if type(body) == "string" and body:sub(1, 1) == "{" and #body > 10000 then writefile(f, body) end
		end
		lucide = isfile(f) and customImage("search") ~= nil
	end)
end
if not lucide then
	pcall(function()
		iconIndex = loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua"))()
	end)
	if type(iconIndex) ~= "table" then iconIndex = nil end
	lucide = iconIndex ~= nil
end

local function getLucide(iconName, size)
	if not lucide or type(iconName) ~= "string" then return "" end
	if iconIndex then return iconIndex[iconName] or "" end
	return customImage(iconName) or ""
end

local function isMobile()
	local vp = camera.ViewportSize
	return UIS.TouchEnabled and not UIS.MouseEnabled or vp.X < 600
end

local LOGO_ASSET = "110034487018208"
local function assetImage(id)
	id = tostring(id)
	if id == LOGO_ASSET and canCustom then
		local a = customImage("_logo")
		if a then return a end
	end
	return "rbxassetid://"..id
end

local CORNER = 10
local RISKY  = Color3.fromRGB(235, 80, 80)
local BETA   = Color3.fromRGB(235, 190, 60)
local ROW_PAD = 14

local THEMES = {
	Vantix = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(18,  18,  18 ),
		surface  = Color3.fromRGB(24,  24,  24 ),
		raised   = Color3.fromRGB(30,  30,  30 ),
		border   = Color3.fromRGB(48,  48,  48 ),
		borderHi = Color3.fromRGB(60,  60,  60 ),
		muted    = Color3.fromRGB(120, 120, 120),
		sub      = Color3.fromRGB(160, 160, 160),
		text     = Color3.fromRGB(250, 250, 250),
		white    = Color3.fromRGB(255, 255, 255),
		logoTop  = Color3.fromRGB(210, 210, 210),
		logoMid  = Color3.fromRGB(155, 155, 155),
		logoBot  = Color3.fromRGB(90,  90,  90 ),
	},

	DeepVantix = {
		black    = Color3.fromRGB(0,   5,   15 ),
		bg       = Color3.fromRGB(8,   18,  38 ),
		surface  = Color3.fromRGB(12,  26,  52 ),
		raised   = Color3.fromRGB(18,  38,  72 ),
		border   = Color3.fromRGB(30,  60,  110),
		borderHi = Color3.fromRGB(50,  90,  150),
		muted    = Color3.fromRGB(80,  130, 180),
		sub      = Color3.fromRGB(120, 170, 220),
		text     = Color3.fromRGB(220, 240, 255),
		white    = Color3.fromRGB(150, 210, 255),
		logoTop  = Color3.fromRGB(100, 200, 255),
		logoMid  = Color3.fromRGB(60,  140, 220),
		logoBot  = Color3.fromRGB(20,  70,  150),
	},

	Christmas = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(10,  30,  14 ),
		surface  = Color3.fromRGB(15,  40,  18 ),
		raised   = Color3.fromRGB(100, 20,  20 ),
		border   = Color3.fromRGB(160, 30,  30 ),
		borderHi = Color3.fromRGB(200, 50,  50 ),
		muted    = Color3.fromRGB(170, 130, 100),
		sub      = Color3.fromRGB(210, 170, 130),
		text     = Color3.fromRGB(255, 240, 220),
		white    = Color3.fromRGB(255, 215, 0  ),  -- gold accent
		logoTop  = Color3.fromRGB(255, 60,  60 ),
		logoMid  = Color3.fromRGB(30,  160, 60 ),
		logoBot  = Color3.fromRGB(10,  80,  30 ),
	},

	Easter = {
		black    = Color3.fromRGB(40,  0,   60 ),
		bg       = Color3.fromRGB(42,  18,  60 ),
		surface  = Color3.fromRGB(55,  28,  78 ),
		raised   = Color3.fromRGB(80,  50,  110),
		border   = Color3.fromRGB(160, 100, 200),
		borderHi = Color3.fromRGB(200, 140, 240),
		muted    = Color3.fromRGB(190, 160, 210),
		sub      = Color3.fromRGB(220, 190, 240),
		text     = Color3.fromRGB(255, 245, 255),
		white    = Color3.fromRGB(255, 240, 100),  -- pastel yellow accent
		logoTop  = Color3.fromRGB(255, 180, 200),
		logoMid  = Color3.fromRGB(180, 120, 240),
		logoBot  = Color3.fromRGB(100, 50,  160),
	},

	Blood = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(14,  4,   4  ),
		surface  = Color3.fromRGB(22,  6,   6  ),
		raised   = Color3.fromRGB(50,  8,   8  ),
		border   = Color3.fromRGB(100, 10,  10 ),
		borderHi = Color3.fromRGB(160, 20,  20 ),
		muted    = Color3.fromRGB(160, 80,  80 ),
		sub      = Color3.fromRGB(200, 110, 110),
		text     = Color3.fromRGB(255, 220, 220),
		white    = Color3.fromRGB(230, 30,  30 ),  -- blood-red accent
		logoTop  = Color3.fromRGB(220, 20,  20 ),
		logoMid  = Color3.fromRGB(140, 10,  10 ),
		logoBot  = Color3.fromRGB(60,  0,   0  ),
	},

	Camo = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(26,  30,  16 ),
		surface  = Color3.fromRGB(36,  42,  22 ),
		raised   = Color3.fromRGB(52,  62,  30 ),
		border   = Color3.fromRGB(80,  95,  45 ),
		borderHi = Color3.fromRGB(110, 130, 60 ),
		muted    = Color3.fromRGB(140, 160, 90 ),
		sub      = Color3.fromRGB(170, 190, 110),
		text     = Color3.fromRGB(230, 230, 200),
		white    = Color3.fromRGB(200, 220, 140),  -- khaki accent
		logoTop  = Color3.fromRGB(160, 200, 80 ),
		logoMid  = Color3.fromRGB(100, 130, 50 ),
		logoBot  = Color3.fromRGB(50,  70,  20 ),
	},

	VantixBlue = {
		black    = Color3.fromRGB(0,   10,  20 ),
		bg       = Color3.fromRGB(10,  30,  50 ),
		surface  = Color3.fromRGB(14,  40,  65 ),
		raised   = Color3.fromRGB(20,  60,  90 ),
		border   = Color3.fromRGB(30,  90,  130),
		borderHi = Color3.fromRGB(50,  120, 170),
		muted    = Color3.fromRGB(80,  160, 190),
		sub      = Color3.fromRGB(120, 190, 220),
		text     = Color3.fromRGB(220, 245, 255),
		white    = Color3.fromRGB(0,   210, 200),  -- teal accent
		logoTop  = Color3.fromRGB(0,   220, 210),
		logoMid  = Color3.fromRGB(0,   160, 180),
		logoBot  = Color3.fromRGB(0,   80,  120),
	},

	Neon = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(8,   6,   18 ),
		surface  = Color3.fromRGB(12,  10,  28 ),
		raised   = Color3.fromRGB(22,  16,  46 ),
		border   = Color3.fromRGB(80,  0,   160),
		borderHi = Color3.fromRGB(140, 0,   255),
		muted    = Color3.fromRGB(160, 80,  200),
		sub      = Color3.fromRGB(200, 120, 240),
		text     = Color3.fromRGB(240, 220, 255),
		white    = Color3.fromRGB(255, 0,   200),  -- hot-pink accent
		logoTop  = Color3.fromRGB(200, 0,   255),
		logoMid  = Color3.fromRGB(120, 0,   200),
		logoBot  = Color3.fromRGB(60,  0,   120),
	},

	Midnight = {
		black    = Color3.fromRGB(0,   0,   8  ),
		bg       = Color3.fromRGB(6,   6,   20 ),
		surface  = Color3.fromRGB(10,  10,  30 ),
		raised   = Color3.fromRGB(16,  16,  48 ),
		border   = Color3.fromRGB(40,  40,  100),
		borderHi = Color3.fromRGB(60,  60,  140),
		muted    = Color3.fromRGB(100, 100, 180),
		sub      = Color3.fromRGB(140, 140, 210),
		text     = Color3.fromRGB(220, 220, 255),
		white    = Color3.fromRGB(180, 180, 255),
		logoTop  = Color3.fromRGB(160, 160, 255),
		logoMid  = Color3.fromRGB(100, 100, 200),
		logoBot  = Color3.fromRGB(40,  40,  120),
	},

	RoseGold = {
		black    = Color3.fromRGB(20,  8,   12 ),
		bg       = Color3.fromRGB(32,  16,  20 ),
		surface  = Color3.fromRGB(44,  22,  28 ),
		raised   = Color3.fromRGB(70,  38,  46 ),
		border   = Color3.fromRGB(160, 90,  100),
		borderHi = Color3.fromRGB(200, 120, 130),
		muted    = Color3.fromRGB(200, 150, 155),
		sub      = Color3.fromRGB(230, 180, 185),
		text     = Color3.fromRGB(255, 235, 238),
		white    = Color3.fromRGB(255, 185, 140),  -- rose-gold accent
		logoTop  = Color3.fromRGB(255, 180, 130),
		logoMid  = Color3.fromRGB(200, 110, 100),
		logoBot  = Color3.fromRGB(120, 50,  60 ),
	},

	Light = {
		black    = Color3.fromRGB(220, 220, 220),
		bg       = Color3.fromRGB(245, 245, 248),
		surface  = Color3.fromRGB(235, 235, 240),
		raised   = Color3.fromRGB(210, 212, 220),
		border   = Color3.fromRGB(180, 182, 192),
		borderHi = Color3.fromRGB(140, 142, 155),
		muted    = Color3.fromRGB(110, 112, 125),
		sub      = Color3.fromRGB(70,  72,  85 ),
		text     = Color3.fromRGB(20,  20,  30 ),
		white    = Color3.fromRGB(50,  100, 220),  -- blue accent
		logoTop  = Color3.fromRGB(60,  80,  200),
		logoMid  = Color3.fromRGB(100, 120, 210),
		logoBot  = Color3.fromRGB(160, 175, 230),
	},

	MattVantix = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(10,  10,  10 ),
		surface  = Color3.fromRGB(14,  14,  14 ),
		raised   = Color3.fromRGB(20,  20,  20 ),
		border   = Color3.fromRGB(32,  32,  32 ),
		borderHi = Color3.fromRGB(42,  42,  42 ),
		muted    = Color3.fromRGB(115, 115, 115),
		sub      = Color3.fromRGB(145, 145, 145),
		text     = Color3.fromRGB(205, 205, 205),
		white    = Color3.fromRGB(175, 175, 175),  -- soft grey, no shine
		logoTop  = Color3.fromRGB(150, 150, 150),
		logoMid  = Color3.fromRGB(110, 110, 110),
		logoBot  = Color3.fromRGB(70,  70,  70 ),
	},

	Halloween = {
		black    = Color3.fromRGB(10,  4,   0  ),
		bg       = Color3.fromRGB(16,  10,  20 ),
		surface  = Color3.fromRGB(24,  14,  30 ),
		raised   = Color3.fromRGB(40,  22,  48 ),
		border   = Color3.fromRGB(80,  40,  90 ),
		borderHi = Color3.fromRGB(120, 60,  130),
		muted    = Color3.fromRGB(150, 120, 160),
		sub      = Color3.fromRGB(190, 160, 195),
		text     = Color3.fromRGB(255, 240, 225),
		white    = Color3.fromRGB(255, 130, 20 ),  -- pumpkin orange
		logoTop  = Color3.fromRGB(255, 170, 40 ),
		logoMid  = Color3.fromRGB(240, 100, 10 ),
		logoBot  = Color3.fromRGB(110, 40,  130),
	},

	Valentine = {
		black    = Color3.fromRGB(30,  0,   10 ),
		bg       = Color3.fromRGB(30,  10,  18 ),
		surface  = Color3.fromRGB(42,  14,  26 ),
		raised   = Color3.fromRGB(66,  22,  40 ),
		border   = Color3.fromRGB(130, 40,  75 ),
		borderHi = Color3.fromRGB(180, 60,  105),
		muted    = Color3.fromRGB(200, 140, 165),
		sub      = Color3.fromRGB(235, 175, 200),
		text     = Color3.fromRGB(255, 235, 242),
		white    = Color3.fromRGB(255, 80,  140),  -- pink red
		logoTop  = Color3.fromRGB(255, 150, 190),
		logoMid  = Color3.fromRGB(240, 60,  120),
		logoBot  = Color3.fromRGB(140, 20,  60 ),
	},

	Winter = {
		black    = Color3.fromRGB(5,   15,  30 ),
		bg       = Color3.fromRGB(14,  22,  34 ),
		surface  = Color3.fromRGB(20,  30,  46 ),
		raised   = Color3.fromRGB(32,  46,  66 ),
		border   = Color3.fromRGB(70,  95,  125),
		borderHi = Color3.fromRGB(110, 140, 175),
		muted    = Color3.fromRGB(140, 165, 190),
		sub      = Color3.fromRGB(185, 205, 225),
		text     = Color3.fromRGB(240, 248, 255),
		white    = Color3.fromRGB(190, 230, 255),  -- ice blue
		logoTop  = Color3.fromRGB(255, 255, 255),
		logoMid  = Color3.fromRGB(170, 215, 245),
		logoBot  = Color3.fromRGB(80,  130, 185),
	},

	["New Year"] = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(12,  12,  14 ),
		surface  = Color3.fromRGB(20,  20,  22 ),
		raised   = Color3.fromRGB(34,  32,  28 ),
		border   = Color3.fromRGB(80,  70,  45 ),
		borderHi = Color3.fromRGB(130, 110, 60 ),
		muted    = Color3.fromRGB(160, 150, 125),
		sub      = Color3.fromRGB(200, 190, 165),
		text     = Color3.fromRGB(255, 250, 235),
		white    = Color3.fromRGB(240, 200, 90 ),  -- champagne gold
		logoTop  = Color3.fromRGB(255, 235, 150),
		logoMid  = Color3.fromRGB(225, 180, 70 ),
		logoBot  = Color3.fromRGB(130, 95,  30 ),
	},

	["St Patrick"] = {
		black    = Color3.fromRGB(0,   15,  5  ),
		bg       = Color3.fromRGB(10,  24,  14 ),
		surface  = Color3.fromRGB(14,  34,  20 ),
		raised   = Color3.fromRGB(22,  54,  32 ),
		border   = Color3.fromRGB(45,  105, 60 ),
		borderHi = Color3.fromRGB(70,  150, 85 ),
		muted    = Color3.fromRGB(130, 175, 135),
		sub      = Color3.fromRGB(170, 215, 175),
		text     = Color3.fromRGB(235, 255, 235),
		white    = Color3.fromRGB(60,  220, 100),  -- clover green
		logoTop  = Color3.fromRGB(255, 215, 80 ),
		logoMid  = Color3.fromRGB(60,  200, 90 ),
		logoBot  = Color3.fromRGB(15,  100, 40 ),
	},

	Summer = {
		black    = Color3.fromRGB(0,   20,  30 ),
		bg       = Color3.fromRGB(10,  26,  34 ),
		surface  = Color3.fromRGB(14,  36,  46 ),
		raised   = Color3.fromRGB(22,  56,  68 ),
		border   = Color3.fromRGB(40,  110, 125),
		borderHi = Color3.fromRGB(60,  155, 170),
		muted    = Color3.fromRGB(130, 185, 190),
		sub      = Color3.fromRGB(175, 220, 222),
		text     = Color3.fromRGB(240, 255, 252),
		white    = Color3.fromRGB(255, 200, 60 ),  -- sun yellow
		logoTop  = Color3.fromRGB(255, 220, 90 ),
		logoMid  = Color3.fromRGB(255, 140, 70 ),
		logoBot  = Color3.fromRGB(20,  150, 170),
	},

	Autumn = {
		black    = Color3.fromRGB(20,  8,   0  ),
		bg       = Color3.fromRGB(26,  16,  10 ),
		surface  = Color3.fromRGB(36,  22,  14 ),
		raised   = Color3.fromRGB(58,  34,  20 ),
		border   = Color3.fromRGB(110, 65,  35 ),
		borderHi = Color3.fromRGB(155, 95,  50 ),
		muted    = Color3.fromRGB(180, 145, 115),
		sub      = Color3.fromRGB(215, 180, 145),
		text     = Color3.fromRGB(255, 242, 225),
		white    = Color3.fromRGB(225, 110, 40 ),  -- maple orange
		logoTop  = Color3.fromRGB(240, 180, 60 ),
		logoMid  = Color3.fromRGB(210, 90,  30 ),
		logoBot  = Color3.fromRGB(120, 40,  20 ),
	},
}

local activeThemeName = "Vantix"
local K = {}
for k, v in pairs(THEMES.Vantix) do
	K[k] = v
end

local themeUpdaters = {}
local updatersSincePrune = 0
-- notifications and dropdown rebuilds add updaters all the time, drop the dead ones now and then
local function pruneThemeUpdaters()
	local alive = {}
	for _, item in ipairs(themeUpdaters) do
		if not item.target or item.target.Parent then alive[#alive + 1] = item end
	end
	themeUpdaters = alive
end
local function registerThemeUpdater(callback, targetInstance, skipInitial)
	table.insert(themeUpdaters, {cb = callback, target = targetInstance})
	updatersSincePrune = updatersSincePrune + 1
	if updatersSincePrune >= 300 then
		updatersSincePrune = 0
		pruneThemeUpdaters()
	end
	if not skipInitial then pcall(callback) end
end

local function refreshThemeUpdaters()
	local activeUpdaters = {}
	for _, item in ipairs(themeUpdaters) do
		local keep = true
		if item.target then
			if not item.target.Parent then
				keep = false
			end
		end
		if keep then
			table.insert(activeUpdaters, item)
			pcall(item.cb)
		end
	end
	themeUpdaters = activeUpdaters
end

-- several theme/accent changes in one frame (dragging the accent picker) only repaint once
local refreshQueued = false
local function queueThemeRefresh()
	if refreshQueued then return end
	refreshQueued = true
	task.defer(function()
		refreshQueued = false
		refreshThemeUpdaters()
	end)
end

local function setTheme(themeName)
	if not THEMES[themeName] then return end
	activeThemeName = themeName
	local theme = THEMES[themeName]
	for k, v in pairs(theme) do
		K[k] = v
	end
	queueThemeRefresh()
end

local function shade(color, factor)
	local h, s, v = color:ToHSV()
	v = math.clamp(v * factor, 0, 1)
	if factor < 1 then s = math.clamp(s * 1.05, 0, 1) end
	return Color3.fromHSV(h, s, v)
end

local function setAccentColor(color)
	if typeof(color) ~= "Color3" then return end
	if K.white == color and K.logoMid == color then return end
	K.white   = color
	K.logoTop = shade(color, 1.35)
	K.logoMid = color
	K.logoBot = shade(color, 0.55)
	queueThemeRefresh()
end

-- random letters for ScreenGui names, so there is no fixed name to look for
local function randomName()
	local chars = {}
	for i = 1, math.random(10, 16) do
		local r = math.random(1, 52)
		chars[i] = string.char(r <= 26 and 64 + r or 70 + r)
	end
	return table.concat(chars)
end

local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k,v in pairs(props or {}) do o[k]=v end
	if parent then o.Parent=parent end
	return o
end

local tweenInfos = {}
local function tw(obj, goals, t, style, dir)
	style = style or Enum.EasingStyle.Quint
	dir = dir or Enum.EasingDirection.Out
	local byStyle = tweenInfos[style]
	if not byStyle then byStyle = {}; tweenInfos[style] = byStyle end
	local byDir = byStyle[dir]
	if not byDir then byDir = {}; byStyle[dir] = byDir end
	local info = byDir[t]
	if not info then info = TweenInfo.new(t, style, dir); byDir[t] = info end
	return TweenService:Create(obj, info, goals)
end

local MOUSE1 = Enum.UserInputType.MouseButton1
local MOUSE_MOVE = Enum.UserInputType.MouseMovement
local TOUCH = Enum.UserInputType.Touch

-- global move/end listeners only exist while something is being dragged
local function trackDrag(onMove, onEnd)
	local moveConn, endConn
	local function stop()
		if not moveConn then return end
		moveConn:Disconnect()
		endConn:Disconnect()
		moveConn, endConn = nil, nil
		if onEnd then onEnd() end
	end
	moveConn = UIS.InputChanged:Connect(function(inp)
		local t = inp.UserInputType
		if t == MOUSE_MOVE or t == TOUCH then onMove(inp) end
	end)
	endConn = UIS.InputEnded:Connect(function(inp)
		local t = inp.UserInputType
		if t == MOUSE1 or t == TOUCH then stop() end
	end)
	return stop
end

local function rnd(p, r)
	return inst("UICorner",{CornerRadius=UDim.new(0,r or CORNER)},p)
end

local function pad(p,l,r,t,b)
	return inst("UIPadding",{
		PaddingLeft=UDim.new(0,l or 0), PaddingRight=UDim.new(0,r or 0),
		PaddingTop=UDim.new(0,t or 0),  PaddingBottom=UDim.new(0,b or 0),
	},p)
end

local function brd(p, col, thick)
	local colorKey = "border"
	local color = col
	if typeof(col) == "string" then
		colorKey = col
		color = nil
	end
	local stroke = inst("UIStroke",{
		Color=color or K[colorKey] or K.border, Thickness=thick or 1,
		ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
	},p)
	if not color then
		registerThemeUpdater(function()
			stroke.Color = K[colorKey]
		end, stroke, true)
	end
	return stroke
end

local function frame(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	if not color and not colorKey and p.trans ~= 1 then
		colorKey = "surface"
	end
	local f = inst(p.class or "Frame",{
		BackgroundColor3       = color or (colorKey and K[colorKey]) or K.surface,
		BackgroundTransparency = p.trans  or 0,
		BorderSizePixel        = 0,
		Size                   = p.size   or UDim2.fromScale(1,1),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Frame",
		ZIndex                 = p.z      or 1,
		ClipsDescendants       = p.clip   or false,
	}, parent)
	if colorKey then
		registerThemeUpdater(function()
			f.BackgroundColor3 = K[colorKey]
		end, f, true)
	end
	return f
end

local function lbl(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	if not color and not colorKey then
		colorKey = "text"
	end
	local l = inst("TextLabel",{
		BackgroundTransparency = 1,
		AutoLocalize           = false,
		Font                   = p.font   or Enum.Font.BuilderSansMedium,
		Text                   = p.text   or "",
		TextColor3             = color or K[colorKey] or K.text,
		TextSize               = p.size   or 14,
		TextXAlignment         = p.xa     or Enum.TextXAlignment.Left,
		TextYAlignment         = p.ya     or Enum.TextYAlignment.Center,
		TextTransparency       = p.trans  or 0,
		TextWrapped            = p.wrap   or false,
		Size                   = p.sz     or UDim2.fromScale(1,1),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Lbl",
		ZIndex                 = p.z      or 2,
	}, parent)
	if colorKey then
		registerThemeUpdater(function()
			l.TextColor3 = K[colorKey]
		end, l, true)
	end
	return l
end

local function btn(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	local tcKey = p.tcKey
	local tc = p.tc
	if typeof(tc) == "string" then
		tcKey = tc
		tc = nil
	end
	if not color and not colorKey then
		colorKey = "raised"
	end
	if not tc and not tcKey then
		tcKey = "text"
	end
	local b = inst("TextButton",{
		BackgroundColor3       = color or K[colorKey] or K.raised,
		BackgroundTransparency = p.trans  or 0,
		BorderSizePixel        = 0,
		AutoLocalize           = false,
		Font                   = p.font   or Enum.Font.BuilderSansMedium,
		Text                   = p.text   or "",
		TextColor3             = tc or K[tcKey] or K.text,
		TextSize               = p.size   or 14,
		TextXAlignment         = p.xa     or Enum.TextXAlignment.Center,
		AutoButtonColor        = false,
		Size                   = p.sz     or UDim2.new(0,80,0,34),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Btn",
		ZIndex                 = p.z      or 3,
	}, parent)
	registerThemeUpdater(function()
		local activeColorKey = b:GetAttribute("colorKey") or colorKey
		local activeTcKey = b:GetAttribute("tcKey") or tcKey
		if not b:GetAttribute("Hovered") then
			b.BackgroundColor3 = K[activeColorKey]
			b.TextColor3 = K[activeTcKey]
		end
	end, b, true)
	return b
end

local function img(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	if not color and not colorKey then
		colorKey = "text"
	end
	local i = inst("ImageLabel",{
		BackgroundTransparency = 1,
		Image                  = p.img    or "",
		ImageColor3            = color or K[colorKey] or K.text,
		Size                   = p.sz     or UDim2.fromScale(1,1),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Img",
		ZIndex                 = p.z      or 2,
		ScaleType              = Enum.ScaleType.Fit,
	}, parent)
	if colorKey then
		registerThemeUpdater(function()
			i.ImageColor3 = K[colorKey]
		end, i, true)
	end
	return i
end

local function makeToggle(parent, initialState, guard)
	local state = initialState or false
	local TRACK_W, TRACK_H = 44, 24
	local KNOB   = 18

	local track = frame(parent,{
		name="Track", color=K.raised,
		size=UDim2.new(0,TRACK_W,0,TRACK_H),
		z=5,
	})
	rnd(track, 99)
	brd(track, "border", 1)

	local knob = frame(track,{
		name="Knob", color=K.white,
		size=UDim2.new(0,KNOB,0,KNOB),
		pos=UDim2.new(0,3,0.5,0), anchor=Vector2.new(0,0.5),
		z=6,
	})
	rnd(knob,99)

	local changedEvent = Instance.new("BindableEvent")

	local function update(s, animate)
		state=s
		local tx = s and TRACK_W-KNOB-3 or 3
		local tc = s and K.white or K.raised
		local kc = s and K.black or K.white
		if animate then
			tw(knob,{Position=UDim2.new(0,tx,0.5,0)},0.18):Play()
			tw(track,{BackgroundColor3=tc},0.18):Play()
			tw(knob,{BackgroundColor3=kc},0.18):Play()
		else
			knob.Position=UDim2.new(0,tx,0.5,0)
			track.BackgroundColor3=tc
			knob.BackgroundColor3=kc
		end
	end

	registerThemeUpdater(function()
		update(state, false)
	end, track)

	local tb = inst("TextButton",{
		BackgroundTransparency=1, Text="",
		Size=UDim2.fromScale(1,1), ZIndex=7, AutoButtonColor=false,
	}, track)
	local function request(newState)
		if newState and guard then
			guard(function()
				update(true, true)
				changedEvent:Fire(true)
			end)
		else
			update(newState, true)
			changedEvent:Fire(newState)
		end
	end
	tb.MouseButton1Click:Connect(function() request(not state) end)

	return { frame=track, set=update, changed=changedEvent.Event, getState=function() return state end, request=request }
end


local function makeSlider(parent, minV, maxV, defaultV)
	local val = defaultV or minV
	local TRACK_H = 5
	local KNOB_S  = 16

	local changedEvent = Instance.new("BindableEvent")

	local wrap = frame(parent,{
		name="SliderWrap", color=K.surface, trans=1,
		size=UDim2.new(1,0,0,KNOB_S+10), z=5,
	})

	local track = frame(wrap,{
		name="Track", colorKey="border",
		size=UDim2.new(1,-KNOB_S,0,TRACK_H),
		pos=UDim2.new(0,KNOB_S/2,0.5,0), anchor=Vector2.new(0,0.5), z=5,
	})
	rnd(track,99)

	local fill = frame(track,{
		name="Fill", colorKey="white",
		size=UDim2.new(0,0,1,0), clip=false, z=6,
	})
	rnd(fill,99)

	local knobF = frame(track,{
		name="Knob", colorKey="white",
		size=UDim2.new(0,KNOB_S,0,KNOB_S),
		pos=UDim2.new(0,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=7,
	})
	rnd(knobF,99)

	local function setValue(v, silent, fromDrag)
		local nv = math.clamp(v, minV, maxV)
		-- dragging fires on every mouse move, skip when the value did not change
		if fromDrag and nv == val then return end
		val = nv
		local pct = (val-minV)/(maxV-minV)
		fill.Size = UDim2.new(pct,0,1,0)
		knobF.Position = UDim2.new(pct, 0, 0.5, 0)
		if not silent then
			changedEvent:Fire(val)
		end
	end

	local dragging = false
	local dragConns = {}
	local ib = inst("TextButton",{
		BackgroundTransparency=1, Text="",
		Size=UDim2.fromScale(1,1), ZIndex=8, AutoButtonColor=false,
	}, wrap)

	local function onInput(input)
		if not dragging then return end
		local abs = track.AbsolutePosition.X
		local sz  = track.AbsoluteSize.X
		local pct = math.clamp((input.Position.X - abs) / sz, 0, 1)
		setValue(minV + pct*(maxV-minV), false, true)
	end

	local function knobScale(s) tw(knobF,{Size=UDim2.new(0,s,0,s)},0.12):Play() end
	ib.MouseEnter:Connect(function() if not dragging then knobScale(KNOB_S+3) end end)
	ib.MouseLeave:Connect(function() if not dragging then knobScale(KNOB_S) end end)

	local function stopDrag()
		dragging = false
		for _, c in ipairs(dragConns) do c:Disconnect() end
		table.clear(dragConns)
	end

	-- only listen to global input while dragging
	ib.InputBegan:Connect(function(inp)
		if inp.UserInputType==Enum.UserInputType.MouseButton1
		or inp.UserInputType==Enum.UserInputType.Touch then
			stopDrag()
			dragging=true; knobScale(KNOB_S+5); onInput(inp)
			dragConns[1] = UIS.InputChanged:Connect(function(i)
				if i.UserInputType==Enum.UserInputType.MouseMovement
				or i.UserInputType==Enum.UserInputType.Touch then
					onInput(i)
				end
			end)
			dragConns[2] = UIS.InputEnded:Connect(function(i)
				if i.UserInputType==Enum.UserInputType.MouseButton1
				or i.UserInputType==Enum.UserInputType.Touch then
					stopDrag(); knobScale(KNOB_S)
				end
			end)
		end
	end)
	wrap.Destroying:Connect(stopDrag)

	setValue(defaultV or minV, true)

	return { frame=wrap, setValue=setValue, getValue=function() return val end, changed=changedEvent.Event }
end

local function sameList(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do
		if a[i] ~= b[i] then return false end
	end
	return true
end

local function makeDropdown(parent, options, defaultIdx, onOpenStart)
	local lastOpts = table.clone(options)
	local selected = ""
	if type(defaultIdx) == "string" then
		for _, opt in ipairs(options) do
			if opt == defaultIdx then
				selected = opt
				break
			end
		end
		if selected == "" then
			selected = options[1] or ""
		end
	else
		selected = options[defaultIdx or 1] or options[1] or ""
	end
	local open = false
	local changedEvent = Instance.new("BindableEvent")

	local DROP_H = 32
	local LIST_W = 140

	local function calcWidth(optsText)
		local maxW = 140
		local ts = game:GetService("TextService")
		pcall(function()
			for _, txt in ipairs(optsText) do
				local b = ts:GetTextSize(txt, 13, Enum.Font.BuilderSansMedium, Vector2.new(1000, 30))
				if b.X + 44 > maxW then maxW = b.X + 44 end
			end
			local b2 = ts:GetTextSize(selected, 13, Enum.Font.BuilderSansMedium, Vector2.new(1000, 30))
			if b2.X + 44 > maxW then maxW = b2.X + 44 end
		end)
		return maxW
	end
	LIST_W = calcWidth(options)

	local wrap = frame(parent,{
		name="DropdownWrap", colorKey="bg", trans=1,
		size=UDim2.new(0,LIST_W,0,DROP_H), z=10,
	})

	local header = btn(wrap,{
		name="DHead", text=selected, font=Enum.Font.BuilderSansMedium, size=13,
		colorKey="bg", tcKey="text",
		sz=UDim2.new(1,0,0,DROP_H), z=11,
	})
	header.TextTruncate = Enum.TextTruncate.AtEnd
	rnd(header,6)
	brd(header,"border",1)

	local arrow
	if lucide then
		arrow = img(header,{
			name="Arr", img=getLucide("chevron-down", 16),
			colorKey="sub", sz=UDim2.new(0,16,0,16), pos=UDim2.new(1,-24,0.5,0), anchor=Vector2.new(0,0.5), z=12,
		})
	else
		arrow = lbl(header,{
			text="v", font=Enum.Font.BuilderSansBold, size=12, colorKey="sub",
			sz=UDim2.new(0,20,1,0), pos=UDim2.new(1,-20,0,0), z=12,
			xa=Enum.TextXAlignment.Center,
		})
	end

	local listZ = 150
	local listFrame = inst("ScrollingFrame",{
		Name="DList", BackgroundColor3=K.raised, BorderSizePixel=0,
		Size=UDim2.new(0,LIST_W,0,0), Position=UDim2.new(0,0,0,DROP_H+2),
		ClipsDescendants=true, ZIndex=listZ,
		ScrollBarThickness=4, ScrollBarImageColor3=K.border,
		ScrollingDirection=Enum.ScrollingDirection.Y,
		CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y
	}, wrap)
	registerThemeUpdater(function()
		listFrame.BackgroundColor3 = K.raised
		listFrame.ScrollBarImageColor3 = K.border
	end, listFrame)
	
	local function setScrollPadding(extra)
		local scroll = parent:FindFirstAncestorOfClass("ScrollingFrame")
		if scroll then
			local padObj = scroll:FindFirstChildOfClass("UIPadding")
			if padObj then
				padObj.PaddingBottom = UDim.new(0, 18 + (extra or 0))
			end
		end
	end

	wrap.AncestryChanged:Connect(function(_, newParent)
		if not newParent then
			listFrame:Destroy()
		end
	end)

	rnd(listFrame,8)
	local listStroke = brd(listFrame,"border",1)
	listFrame.Visible = false

	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Vertical,
		SortOrder=Enum.SortOrder.LayoutOrder,
		Padding=UDim.new(0,0),
	}, listFrame)

	local function closeList()
		open = false
		parent.ZIndex = 7
		if parent.Parent and parent.Parent:IsA("GuiObject") then parent.Parent.ZIndex = 7 end
		setScrollPadding(0)
		tw(arrow,{Rotation=0},0.15,Enum.EasingStyle.Back):Play()
		tw(listStroke,{Transparency=1},0.13):Play()
		local t = tw(listFrame,{Size=UDim2.new(0,LIST_W,0,0),BackgroundTransparency=1},0.13)
		t.Completed:Connect(function() if not open then listFrame.Visible = false end end)
		t:Play()
	end

	-- option buttons are only built while the list is open, player lists change on every join/leave
	local dirty = true
	local function populateOptions()
		for _, c in ipairs(listFrame:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for i, opt in ipairs(options) do
			local isSel = (opt == selected)
			local ob = btn(listFrame,{
				name="Opt_"..opt, text=opt, font=Enum.Font.BuilderSansMedium, size=13,
				colorKey="raised", tcKey=isSel and "white" or "sub",
				sz=UDim2.new(1,0,0,30), z=listZ+1,
				xa=Enum.TextXAlignment.Left,
			})
			ob:SetAttribute("tcKey", isSel and "white" or "sub")
			pad(ob,10,0,0,0)
			ob.LayoutOrder = i

			local check = lbl(ob, {
				name = "Check", text = "✓", font = Enum.Font.BuilderSansBold, size = 12, colorKey = "white",
				sz = UDim2.new(0, 20, 1, 0), pos = UDim2.new(1, -24, 0, 0), z = listZ + 2,
				xa = Enum.TextXAlignment.Right,
			})
			check.Visible = isSel

			ob.MouseEnter:Connect(function()
				ob:SetAttribute("Hovered", true)
				tw(ob,{BackgroundColor3=K.border,TextColor3=K.white},0.08):Play()
			end)
			ob.MouseLeave:Connect(function()
				ob:SetAttribute("Hovered", false)
				local tc = ob:GetAttribute("tcKey")
				tw(ob,{BackgroundColor3=K.raised,TextColor3=K[tc]},0.08):Play()
			end)
			ob.MouseButton1Click:Connect(function()
				selected = opt
				header.Text = opt
				closeList()
				changedEvent:Fire(selected)
				dirty = true
			end)
		end
	end
	
	local function refreshList()
		if open then populateOptions(); dirty = false else dirty = true end
	end

	header.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		open = not open
		if open then
			if dirty then populateOptions(); dirty = false end
			parent.ZIndex = 110
			if parent.Parent and parent.Parent:IsA("GuiObject") then parent.Parent.ZIndex = 110 end
			listFrame.Visible = true
			listFrame.BackgroundTransparency = 1
			listStroke.Transparency = 1
			local targetH = math.min(210, #options * 30)
			setScrollPadding(targetH)
			tw(listFrame,{Size=UDim2.new(0,LIST_W,0,targetH),BackgroundTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
			tw(listStroke,{Transparency=0},0.16):Play()
			tw(arrow,{Rotation=180},0.18,Enum.EasingStyle.Back):Play()
		else
			closeList()
		end
	end)

	return {
		frame = wrap,
		getValue = function() return selected end,
		setValue = function(opt)
			if type(opt) == "number" then
				selected = options[opt] or selected
			elseif type(opt) == "string" then
				selected = opt
			end
			header.Text = selected
			refreshList()
			changedEvent:Fire(selected)
		end,
		setOptions = function(newOpts)
			-- scripts refresh player lists on a timer, most of the time nothing changed
			if sameList(lastOpts, newOpts) then options = newOpts return end
			lastOpts = table.clone(newOpts)
			options = newOpts
			local found = false
			for _, opt in ipairs(options) do
				if opt == selected then
					found = true
					break
				end
			end
			if not found then
				selected = options[1] or ""
				header.Text = selected
				changedEvent:Fire(selected)
			end
			LIST_W = calcWidth(options)
			wrap.Size = UDim2.new(0, LIST_W, 0, DROP_H)
			refreshList()
			if open then
				local targetH = math.min(210, #options * 30)
				tw(listFrame,{Size=UDim2.new(0,LIST_W,0,targetH)},0.18):Play()
			end
		end,
		changed = changedEvent.Event,
		close = closeList,
	}
end


local function makeMultiDropdown(parent, options, defaultSelected, onOpenStart)
	local lastOpts = table.clone(options)
	local selected = {}
	if type(defaultSelected) == "table" then
		for k, v in pairs(defaultSelected) do
			if type(k) == "number" then
				selected[v] = true
			else
				selected[k] = v
			end
		end
	elseif type(defaultSelected) == "string" then
		selected[defaultSelected] = true
	end

	local open = false
	local changedEvent = Instance.new("BindableEvent")

	local DROP_H = 32
	local LIST_W = 140

	local function getHeaderText()
		local tbl = {}
		for _, opt in ipairs(options) do
			if selected[opt] then
				table.insert(tbl, opt)
			end
		end
		if #tbl == 0 then
			return "None"
		else
			return table.concat(tbl, ", ")
		end
	end

	local function calcWidth(optsText)
		local maxW = 140
		local ts = game:GetService("TextService")
		pcall(function()
			for _, txt in ipairs(optsText) do
				local b = ts:GetTextSize(txt, 13, Enum.Font.BuilderSansMedium, Vector2.new(1000, 30))
				if b.X + 60 > maxW then maxW = b.X + 60 end
			end
			local b2 = ts:GetTextSize(getHeaderText(), 13, Enum.Font.BuilderSansMedium, Vector2.new(1000, 30))
			if b2.X + 60 > maxW then maxW = b2.X + 60 end
		end)
		return maxW
	end
	LIST_W = calcWidth(options)

	local wrap = frame(parent,{
		name="DropdownWrap", colorKey="bg", trans=1,
		size=UDim2.new(0,LIST_W,0,DROP_H), z=10,
	})

	local header = btn(wrap,{
		name="DHead", text=getHeaderText(), font=Enum.Font.BuilderSansMedium, size=13,
		colorKey="bg", tcKey="text",
		sz=UDim2.new(1,0,0,DROP_H), z=11,
	})
	header.TextTruncate = Enum.TextTruncate.AtEnd
	rnd(header,6)
	brd(header,"border",1)

	local arrow
	if lucide then
		arrow = img(header,{
			name="Arr", img=getLucide("chevron-down", 16),
			colorKey="sub", sz=UDim2.new(0,16,0,16), pos=UDim2.new(1,-24,0.5,0), anchor=Vector2.new(0,0.5), z=12,
		})
	else
		arrow = lbl(header,{
			text="v", font=Enum.Font.BuilderSansBold, size=12, colorKey="sub",
			sz=UDim2.new(0,20,1,0), pos=UDim2.new(1,-20,0,0), z=12,
			xa=Enum.TextXAlignment.Center,
		})
	end

	local listZ = 150
	local listFrame = inst("ScrollingFrame",{
		Name="DList", BackgroundColor3=K.raised, BorderSizePixel=0,
		Size=UDim2.new(0,LIST_W,0,0), Position=UDim2.new(0,0,0,DROP_H+2),
		ClipsDescendants=true, ZIndex=listZ,
		ScrollBarThickness=4, ScrollBarImageColor3=K.border,
		ScrollingDirection=Enum.ScrollingDirection.Y,
		CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y
	}, wrap)
	registerThemeUpdater(function()
		listFrame.BackgroundColor3 = K.raised
		listFrame.ScrollBarImageColor3 = K.border
	end, listFrame)
	
	local function setScrollPadding(extra)
		local scroll = parent:FindFirstAncestorOfClass("ScrollingFrame")
		if scroll then
			local padObj = scroll:FindFirstChildOfClass("UIPadding")
			if padObj then
				padObj.PaddingBottom = UDim.new(0, 18 + (extra or 0))
			end
		end
	end

	wrap.AncestryChanged:Connect(function(_, newParent)
		if not newParent then
			listFrame:Destroy()
		end
	end)

	rnd(listFrame,8)
	local listStroke = brd(listFrame,"border",1)
	listFrame.Visible = false

	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Vertical,
		SortOrder=Enum.SortOrder.LayoutOrder,
		Padding=UDim.new(0,0),
	}, listFrame)

	local function closeList()
		open = false
		parent.ZIndex = 7
		if parent.Parent and parent.Parent:IsA("GuiObject") then parent.Parent.ZIndex = 7 end
		setScrollPadding(0)
		tw(arrow,{Rotation=0},0.15,Enum.EasingStyle.Back):Play()
		tw(listStroke,{Transparency=1},0.13):Play()
		local t = tw(listFrame,{Size=UDim2.new(0,LIST_W,0,0),BackgroundTransparency=1},0.13)
		t.Completed:Connect(function() if not open then listFrame.Visible = false end end)
		t:Play()
	end

	-- option buttons are only built while the list is open, player lists change on every join/leave
	local dirty = true
	local function populateOptions()
		for _, c in ipairs(listFrame:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for i, opt in ipairs(options) do
			local isSel = not not selected[opt]
			local ob = btn(listFrame,{
				name="Opt_"..opt, text=opt, font=Enum.Font.BuilderSansMedium, size=13,
				colorKey="raised", tcKey=isSel and "white" or "sub",
				sz=UDim2.new(1,0,0,30), z=listZ+1,
				xa=Enum.TextXAlignment.Left,
			})
			ob:SetAttribute("tcKey", isSel and "white" or "sub")
			pad(ob,10,0,0,0)
			ob.LayoutOrder = i

			local check = lbl(ob, {
				name = "Check", text = "✓", font = Enum.Font.BuilderSansBold, size = 12, colorKey = "white",
				sz = UDim2.new(0, 20, 1, 0), pos = UDim2.new(1, -24, 0, 0), z = listZ + 2,
				xa = Enum.TextXAlignment.Right,
			})
			check.Visible = isSel

			ob.MouseEnter:Connect(function()
				ob:SetAttribute("Hovered", true)
				tw(ob,{BackgroundColor3=K.border},0.08):Play()
			end)
			ob.MouseLeave:Connect(function()
				ob:SetAttribute("Hovered", false)
				tw(ob,{BackgroundColor3=K.raised},0.08):Play()
			end)
			ob.MouseButton1Click:Connect(function()
				selected[opt] = not selected[opt]
				check.Visible = not not selected[opt]
				ob:SetAttribute("tcKey", selected[opt] and "white" or "sub")
				ob.TextColor3 = selected[opt] and K.white or K.sub
				header.Text = getHeaderText()
				changedEvent:Fire(selected)
			end)
		end
	end
	
	local function refreshList()
		if open then populateOptions(); dirty = false else dirty = true end
	end

	header.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		open = not open
		if open then
			if dirty then populateOptions(); dirty = false end
			parent.ZIndex = 110
			if parent.Parent and parent.Parent:IsA("GuiObject") then parent.Parent.ZIndex = 110 end
			listFrame.Visible = true
			listFrame.BackgroundTransparency = 1
			listStroke.Transparency = 1
			local targetH = math.min(210, #options * 30)
			setScrollPadding(targetH)
			tw(listFrame,{Size=UDim2.new(0,LIST_W,0,targetH),BackgroundTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
			tw(listStroke,{Transparency=0},0.16):Play()
			tw(arrow,{Rotation=180},0.18,Enum.EasingStyle.Back):Play()
		else
			closeList()
		end
	end)

	return {
		frame = wrap,
		getValue = function() return selected end,
		setValue = function(newSelected)
			selected = {}
			if type(newSelected) == "table" then
				for k, v in pairs(newSelected) do
					if type(k) == "number" then
						selected[v] = true
					else
						selected[k] = v
					end
				end
			elseif type(newSelected) == "string" then
				selected[newSelected] = true
			end
			header.Text = getHeaderText()
			refreshList()
			changedEvent:Fire(selected)
		end,
		setOptions = function(newOpts)
			if sameList(lastOpts, newOpts) then options = newOpts return end
			lastOpts = table.clone(newOpts)
			options = newOpts
			local newSelected = {}
			local validOpts = {}
			for _, opt in ipairs(options) do
				validOpts[opt] = true
			end
			for opt, val in pairs(selected) do
				if validOpts[opt] then
					newSelected[opt] = val
				end
			end
			selected = newSelected
			header.Text = getHeaderText()
			LIST_W = calcWidth(options)
			wrap.Size = UDim2.new(0, LIST_W, 0, DROP_H)
			refreshList()
			if open then
				local targetH = math.min(210, #options * 30)
				tw(listFrame,{Size=UDim2.new(0,LIST_W,0,targetH)},0.18):Play()
			end
			changedEvent:Fire(selected)
		end,
		changed = changedEvent.Event,
		close = closeList,
	}
end


local function makeTextBox(parent, placeholder, defaultText)
	local changedEvent = Instance.new("BindableEvent")

	local box = inst("TextBox",{
		Name = "InputBox",
		AutoLocalize = false,
		BackgroundColor3 = K.bg,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Font = Enum.Font.BuilderSansMedium,
		Text = defaultText or "",
		PlaceholderText = placeholder or "Type here...",
		PlaceholderColor3 = K.muted,
		TextColor3 = K.text,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(0,160,0,32),
		ZIndex = 10,
	}, parent)
	rnd(box,6)
	brd(box,"border",1)
	pad(box,8,8,0,0)

	box.Focused:Connect(function()
		tw(box,{BackgroundColor3=K.border},0.1):Play()
	end)
	box.FocusLost:Connect(function(enterPressed)
		tw(box,{BackgroundColor3=K.bg},0.1):Play()
		changedEvent:Fire(box.Text, enterPressed)
	end)

	registerThemeUpdater(function()
		box.BackgroundColor3 = K.bg
		box.PlaceholderColor3 = K.muted
		box.TextColor3 = K.text
	end, box)

	return {
		frame = box,
		getText = function() return box.Text end,
		setText = function(t)
			box.Text = t
			changedEvent:Fire(box.Text, false)
		end,
		changed = changedEvent.Event,
	}
end

local function makeColorPicker(parent, defaultColor, onOpenStart)
	local col = defaultColor or Color3.new(1,1,1)
	local h, s, v = col:ToHSV()
	local changedEvent = Instance.new("BindableEvent")
	local open = false

	local PICKER_H = 34
	local wrap = frame(parent, {
		name="CPWrap", colorKey="bg", trans=1,
		size=UDim2.new(0, 60, 0, PICKER_H), z=10,
	})

	local preview = btn(wrap, {
		name="Preview", text="", color=col,
		sz=UDim2.new(1,0,0,26), pos=UDim2.new(0,0,0.5,0), anchor=Vector2.new(0,0.5), z=11,
	})
	rnd(preview, 6)
	brd(preview, "border", 1)

	local PANEL_W, PANEL_H = 200, 170
	local panel = inst("CanvasGroup", {
		Name="Panel", BackgroundColor3=K.raised, GroupTransparency=1,
		ClipsDescendants=true,
		Size=UDim2.new(0, PANEL_W, 0, PANEL_H), Position=UDim2.new(0, -130, 0, PICKER_H + 2), ZIndex=150,
	}, wrap)
	registerThemeUpdater(function() panel.BackgroundColor3 = K.raised end, panel)
	local panelScale = inst("UIScale", { Scale = 0.92 }, panel)

	local function setScrollPadding(extra)
		local scroll = parent:FindFirstAncestorOfClass("ScrollingFrame")
		if scroll then
			local padObj = scroll:FindFirstChildOfClass("UIPadding")
			if padObj then
				padObj.PaddingBottom = UDim.new(0, 18 + (extra or 0))
			end
		end
	end

	wrap.AncestryChanged:Connect(function(_, newParent)
		if not newParent then
			panel:Destroy()
		end
	end)

	rnd(panel, 8)
	brd(panel, "border", 1)
	panel.Visible = false

	local svMap = inst("TextButton", {
		Name="SVMap", BackgroundColor3=Color3.fromHSV(h,1,1), Text="",
		Size=UDim2.new(1, -16, 0, 100), Position=UDim2.new(0, 8, 0, 8), ZIndex=101, AutoButtonColor=false,
	}, panel)
	rnd(svMap, 6)

	local wg = frame(svMap, { name="WhiteGrad", size=UDim2.fromScale(1,1), color=Color3.new(1,1,1), z=102 })
	rnd(wg, 6)
	inst("UIGradient", { Color=ColorSequence.new(Color3.new(1,1,1)), Transparency=NumberSequence.new{ NumberSequenceKeypoint.new(0,0), NumberSequenceKeypoint.new(1,1) } }, wg)

	local bg = frame(svMap, { name="BlackGrad", size=UDim2.fromScale(1,1), color=Color3.new(0,0,0), z=103 })
	rnd(bg, 6)
	inst("UIGradient", { Color=ColorSequence.new(Color3.new(0,0,0)), Rotation=90, Transparency=NumberSequence.new{ NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(1,0) } }, bg)

	local svCursor = frame(bg, {
		size=UDim2.new(0,12,0,12), trans=1, anchor=Vector2.new(0.5,0.5), pos=UDim2.new(s,0,1-v,0), z=105
	})
	rnd(svCursor, 99)
	brd(svCursor, Color3.new(1,1,1), 2)

	local hueTrack = inst("TextButton", {
		Name="HueTrack", BackgroundColor3=Color3.new(1,1,1), Text="",
		Size=UDim2.new(1, -16, 0, 14), Position=UDim2.new(0, 8, 0, 116), ZIndex=101, AutoButtonColor=false,
	}, panel)
	rnd(hueTrack, 7)

	local rainbow = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255,0,0)), ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255,255,0)),
		ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0,255,0)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0,255,255)),
		ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0,0,255)), ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255,0,255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255,0,0))
	}
	inst("UIGradient", {Color=rainbow}, hueTrack)

	local hCursor = frame(hueTrack, {
		size=UDim2.new(0,5,1,4), pos=UDim2.new(h,0,0.5,0), anchor=Vector2.new(0.5,0.5), color=Color3.new(1,1,1), z=105
	})
	rnd(hCursor, 2)
	brd(hCursor, Color3.new(0,0,0), 1)

	local hexSwatch = inst("Frame", {
		Name="HexSwatch", BackgroundColor3=col, BorderSizePixel=0,
		Size=UDim2.new(0,20,0,20), Position=UDim2.new(0,8,0,134), ZIndex=101,
	}, panel)
	rnd(hexSwatch, 6)
	brd(hexSwatch, "border", 1)

	local function updateColor(silence)
		col = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = col
		hexSwatch.BackgroundColor3 = col
		svMap.BackgroundColor3 = Color3.fromHSV(h,1,1)
		svCursor.Position = UDim2.new(math.clamp(s,0,1), 0, math.clamp(1-v,0,1), 0)
		hCursor.Position = UDim2.new(math.clamp(h,0,1), 0, 0.5, 0)
		if not silence then changedEvent:Fire(col) end
	end
	
	local dragSV, dragH = false, false
	
	local function updateSV(inp)
		local posX = math.clamp(inp.Position.X - svMap.AbsolutePosition.X, 0, svMap.AbsoluteSize.X)
		local posY = math.clamp(inp.Position.Y - svMap.AbsolutePosition.Y, 0, svMap.AbsoluteSize.Y)
		local ns = posX / svMap.AbsoluteSize.X
		local nv = 1 - (posY / svMap.AbsoluteSize.Y)
		if ns == s and nv == v then return end
		s, v = ns, nv
		updateColor()
	end

	local function updateH(inp)
		local posX = math.clamp(inp.Position.X - hueTrack.AbsolutePosition.X, 0, hueTrack.AbsoluteSize.X)
		local nh = posX / hueTrack.AbsoluteSize.X
		if nh == h then return end
		h = nh
		updateColor()
	end
	
	-- only listen to global input while dragging
	local dragConns = {}
	local function stopDrag()
		dragSV = false; dragH = false
		for _, c in ipairs(dragConns) do c:Disconnect() end
		table.clear(dragConns)
	end
	local function startDrag()
		if #dragConns > 0 then return end
		dragConns[1] = UIS.InputChanged:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
				if dragSV then updateSV(inp) end
				if dragH then updateH(inp) end
			end
		end)
		dragConns[2] = UIS.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
				stopDrag()
			end
		end)
	end

	svMap.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then dragSV = true; updateSV(inp); startDrag() end
	end)
	hueTrack.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then dragH = true; updateH(inp); startDrag() end
	end)
	wrap.Destroying:Connect(stopDrag)
	
	local function closeCP()
		open = false
		parent.ZIndex = 7
		if parent.Parent and parent.Parent:IsA("GuiObject") then parent.Parent.ZIndex = 7 end
		setScrollPadding(0)
		tw(panel,{GroupTransparency=1},0.12):Play()
		local st = tw(panelScale,{Scale=0.92},0.12)
		st.Completed:Connect(function() if not open then panel.Visible = false end end)
		st:Play()
	end

	preview.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		open = not open
		if open then
			parent.ZIndex = 110
			if parent.Parent and parent.Parent:IsA("GuiObject") then parent.Parent.ZIndex = 110 end
			panel.Visible = true
			panel.GroupTransparency = 1
			panelScale.Scale = 0.92
			setScrollPadding(PANEL_H)
			tw(panel,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
			tw(panelScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
		else
			closeCP()
		end
	end)

	local hexBox = inst("TextBox", {
		BackgroundColor3 = K.bg, BorderSizePixel=0, TextColor3=K.text,
		Font = Enum.Font.Code, TextSize=11, Size=UDim2.new(1,-46,0,20),
		Position=UDim2.new(0,34,0,134), ZIndex=101, ClearTextOnFocus=false
	}, panel)
	rnd(hexBox, 6)
	brd(hexBox, "border", 1)
	registerThemeUpdater(function()
		hexBox.BackgroundColor3 = K.bg
		hexBox.TextColor3 = K.text
	end, hexBox)
	
	local function updateHex()
		hexBox.Text = string.format("#%02X%02X%02X", math.floor(col.R*255+0.5), math.floor(col.G*255+0.5), math.floor(col.B*255+0.5))
	end
	changedEvent.Event:Connect(updateHex)
	updateHex()
	updateColor(true)

	return {
		frame = wrap,
		getValue = function() return col end,
		setValue = function(nc)
			col = nc
			h,s,v = col:ToHSV()
			updateColor(false); updateHex()
		end,
		changed = changedEvent.Event,
		close = closeCP
	}
end


local VantixUI = {}
VantixUI.Debug = false

local function safeCall(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and VantixUI.Debug then warn("[VantixUI] callback error: " .. tostring(err)) end
end

local function guarded(fn)
	return function(...) safeCall(fn, ...) end
end
VantixUI.Themes = THEMES

-- panels close together with the main window
local VantixPanels = {}
local function closeVantixPanels()
	for _, p in ipairs(VantixPanels) do pcall(function() p:Destroy() end) end
	table.clear(VantixPanels)
end

function VantixUI:SetTheme(name)
	setTheme(name)
end

function VantixUI:GetTheme()
	return activeThemeName
end

function VantixUI:SetAccentColor(color)
	setAccentColor(color)
end

function VantixUI:GetAccentColor()
	return K.white
end

function VantixUI:CreateWindow(config)
	config = config or {}
	if config.Theme and THEMES[config.Theme] then
		setTheme(config.Theme)
	end
	if config.AccentColor then
		setAccentColor(config.AccentColor)
	end
	local allDropdownClosers = {}
	local allToggles = {}
	local function disableAllToggles()
		for _, t in ipairs(allToggles) do
			pcall(function()
				if t:Get() then
					t:Set(false)
				end
			end)
		end
	end
	local MOBILE = isMobile()
	local vp = camera.ViewportSize
	local WIN_W, WIN_H
	if MOBILE then
		WIN_W = math.min(vp.X - 20, 680)
		WIN_H = math.min(vp.Y - 40, 420)
	else
		WIN_W  = config.Size and math.clamp(config.Size[1], 200, vp.X - 20) or math.min(vp.X - 20, 680)
		WIN_H  = config.Size and math.clamp(config.Size[2], 200, vp.Y - 40) or math.min(vp.Y - 40, 420)
	end
	local SIDE_W = math.clamp(math.floor(WIN_W * 0.25), 90, 170)
	local TITLE  = config.Title or "Vantix"
	local LOGO   = (config.Logo or config.LogoID) and tostring(config.Logo or config.LogoID) or LOGO_ASSET

	-- gethui -> cloneref(CoreGui) -> CoreGui
	local guiParent = CoreGui
	pcall(function()
		if typeof(gethui) == "function" then
			guiParent = gethui()
		elseif typeof(cloneref) == "function" then
			guiParent = cloneref(CoreGui)
		end
	end)

	-- the window has a random name, the old one is found through getgenv (or the old fixed name)
	local existing = getgenv().VantixUIGui
	if typeof(existing) ~= "Instance" or not existing.Parent then existing = nil end
	existing = existing or guiParent:FindFirstChild("VantixUI") or CoreGui:FindFirstChild("VantixUI")
	if existing then existing:Destroy() end
	closeVantixPanels()


	local sg = inst("ScreenGui",{
		Name=randomName(), ResetOnSpawn=false,
		IgnoreGuiInset=true, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
		DisplayOrder=999,
	}, guiParent)
	getgenv().VantixUIGui = sg

	local liveConns = {}
	local function bind(signal, fn)
		local c = signal:Connect(fn)
		table.insert(liveConns, c)
		return c
	end

	local activeDrags = {}
	local function windowDrag(onMove, onEnd)
		local stop
		stop = trackDrag(onMove, function()
			activeDrags[stop] = nil
			if onEnd then onEnd() end
		end)
		activeDrags[stop] = true
	end

	-- X button, Destroy, re-exec: turn everything off
	local tornDown = false
	local function teardown()
		if tornDown then return end
		tornDown = true
		disableAllToggles()
		closeVantixPanels()
		for _, c in ipairs(liveConns) do pcall(function() c:Disconnect() end) end
		table.clear(liveConns)
		for stop in pairs(activeDrags) do pcall(stop) end
	end
	sg.Destroying:Connect(teardown)

	
	local cursorSink = inst("TextButton",{
		Name="CursorSink", Modal=true, Text="", AutoButtonColor=false,
		BackgroundTransparency=1, Size=UDim2.fromOffset(1,1),
		Position=UDim2.fromOffset(-10,-10), Visible=false,
	}, sg)

	
	pcall(function() RunService:UnbindFromRenderStep("VantixUICursorFree") end)
	-- only bound while the window is open, first person locks the mouse every frame
	local cursorBound = false
	local cursorStepName = "VantixUICursorFree" .. sg.Name
	local function setCursorStep(on)
		if on == cursorBound then return end
		cursorBound = on
		if on then
			RunService:BindToRenderStep(cursorStepName, Enum.RenderPriority.Camera.Value + 1, function()
				local cam = workspace.CurrentCamera
				if cam and (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1 then
					UIS.MouseBehavior = Enum.MouseBehavior.Default
					UIS.MouseIconEnabled = true
				end
			end)
		else
			pcall(function() RunService:UnbindFromRenderStep(cursorStepName) end)
		end
	end
	cursorSink:GetPropertyChangedSignal("Visible"):Connect(function()
		setCursorStep(cursorSink.Visible)
	end)
	sg.Destroying:Connect(function() setCursorStep(false) end)

	local win = frame(sg,{
		name="Win", colorKey="bg",
		size=UDim2.new(0,WIN_W,0,0),
		pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5),
		z=2,
	})
	brd(win, "border", 1)
	rnd(win, 10)

	local outerGlow = frame(win,{
		name="OuterGlow", colorKey="white", trans=0.93,
		size=UDim2.new(1,10,1,10), pos=UDim2.new(0,-5,0,-5),
		z=1,
	})
	rnd(outerGlow, 14)

	local minWinW, minWinH = WIN_W, WIN_H
	local maxWinW, maxWinH = 900, 700
	-- keep user resize during the intro
	local userResized, introTween = false, nil

	local resizeHandle = frame(win,{
		name="ResizeHandle", colorKey="white", trans=1,
		size=UDim2.new(0,26,0,26),
		pos=UDim2.new(1, -5, 1, -5), anchor=Vector2.new(0,0),
		z=20, clip=true,
	})
	local resizeCurve = frame(resizeHandle,{
		name="Curve", colorKey="bg", trans=1,
		size=UDim2.new(0,36,0,36), pos=UDim2.new(0,-18,0,-18), z=20,
	})
	rnd(resizeCurve, 99)
	local resizeStrk = inst("UIStroke", {Color=K.white, Thickness=3, Transparency=0.62}, resizeCurve)
	registerThemeUpdater(function()
		resizeStrk.Color = K.white
	end, resizeStrk)

	-- drag handle under the window
	local grabLine = frame(win,{
		name="GrabLine", colorKey="white", trans=0.62,
		size=UDim2.new(0.4, 0, 0, 3),
		pos=UDim2.new(0.5, 0, 1, 10), anchor=Vector2.new(0.5, 0), z=20,
	})
	rnd(grabLine, 99)

	local grabHandle = inst("TextButton",{
		Name="GrabHandle", BackgroundTransparency=1, Text="", AutoButtonColor=false,
		Size=UDim2.new(0.4, 24, 0, 22), Position=UDim2.new(0.5, 0, 1, 2), AnchorPoint=Vector2.new(0.5, 0), ZIndex=21,
	}, win)
	do
		local gDrag, gds, gws
		grabHandle.MouseEnter:Connect(function() tw(grabLine,{BackgroundTransparency=0.25},0.12):Play() end)
		grabHandle.MouseLeave:Connect(function() if not gDrag then tw(grabLine,{BackgroundTransparency=0.62},0.12):Play() end end)
		grabHandle.InputBegan:Connect(function(inp)
			if (inp.UserInputType==MOUSE1 or inp.UserInputType==TOUCH) and not gDrag then
				gDrag=true; gds=inp.Position; gws=win.Position
				windowDrag(function(m)
					local d=m.Position-gds
					win.Position=UDim2.new(gws.X.Scale,gws.X.Offset+d.X,gws.Y.Scale,gws.Y.Offset+d.Y)
				end, function()
					gDrag=false; tw(grabLine,{BackgroundTransparency=0.62},0.12):Play()
				end)
			end
		end)
	end

	local resizeBtn = inst("TextButton",{
		BackgroundTransparency=1, Text="",
		Size=UDim2.new(0,44,0,44),
		Position=UDim2.new(1, 10, 1, 10), AnchorPoint=Vector2.new(0.5,0.5),
		ZIndex=25, AutoButtonColor=false,
	}, win)

	do
		local rDragging   = false
		local rStartInput = Vector2.zero
		local rStartSize  = Vector2.zero

		local function onResize(inp)
			local dx = inp.Position.X - rStartInput.X
			local dy = inp.Position.Y - rStartInput.Y
			local nw = math.clamp(rStartSize.X + dx, minWinW, maxWinW)
			local nh = math.clamp(rStartSize.Y + dy, minWinH, maxWinH)
			userResized = true
			if introTween then pcall(function() introTween:Cancel() end); introTween = nil end
			win.Size = UDim2.new(0, nw, 0, nh)
		end

		resizeBtn.InputBegan:Connect(function(inp)
			if (inp.UserInputType == MOUSE1 or inp.UserInputType == TOUCH) and not rDragging then
				rDragging   = true
				rStartInput = Vector2.new(inp.Position.X, inp.Position.Y)
				rStartSize  = Vector2.new(win.AbsoluteSize.X, win.AbsoluteSize.Y)
				windowDrag(onResize, function() rDragging = false end)
			end
		end)

		resizeBtn.MouseEnter:Connect(function()
			tw(resizeStrk, {Transparency=0.2}, 0.1):Play()
		end)
		resizeBtn.MouseLeave:Connect(function()
			tw(resizeStrk, {Transparency=0.62}, 0.1):Play()
		end)
	end

	local loadLayer = frame(win,{name="Load", colorKey="bg", z=30, clip=true})
	rnd(loadLayer, 10)

	local logoWrap = frame(loadLayer,{
		name="LW", colorKey="bg", trans=1,
		size=UDim2.new(0,140,0,105),
		pos=UDim2.new(0.5,0,0.5,-12), anchor=Vector2.new(0.5,0.5), z=31,
	})

	local logoImg = inst("ImageLabel",{
		Name="LogoMark", BackgroundTransparency=1,
		Image=assetImage(LOGO), ImageTransparency=1,
		ImageColor3=K.logoTop, ScaleType=Enum.ScaleType.Fit,
		Size=UDim2.fromScale(0.8,0.8),
		Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
		ZIndex=32,
	}, logoWrap)
	local logoScale = inst("UIScale", {Scale=0.72}, logoImg)
	local logoGrad = inst("UIGradient",{Rotation=90,Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,   K.logoTop),
		ColorSequenceKeypoint.new(0.45,K.logoMid),
		ColorSequenceKeypoint.new(1,   K.logoBot),
	})}, logoImg)
	registerThemeUpdater(function()
		logoGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0,   K.logoTop),
			ColorSequenceKeypoint.new(0.45,K.logoMid),
			ColorSequenceKeypoint.new(1,   K.logoBot),
		})
	end, logoGrad)

	local loadSub=lbl(loadLayer,{
		text=string.upper(TITLE),font=Enum.Font.BuilderSans,
		size=12,colorKey="muted",trans=1,
		sz=UDim2.new(0,260,0,18),pos=UDim2.new(0.5,0,0.5,36),anchor=Vector2.new(0.5,0),
		xa=Enum.TextXAlignment.Center,z=32,
	})

	local shimF=frame(loadLayer,{name="Shim",colorKey="white",trans=1,z=35})
	local shimG=inst("UIGradient",{
		Rotation=45,
		Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.42,1),
			NumberSequenceKeypoint.new(0.5,0.82),NumberSequenceKeypoint.new(0.58,1),
			NumberSequenceKeypoint.new(1,1),
		}),
	},shimF)

	local body

	local titlebar = frame(win,{
		name="Titlebar", colorKey="bg",
		size=UDim2.new(1,0,0,38), z=5,
	})
	rnd(titlebar, 10)
	titlebar.Visible = false

	frame(titlebar,{
		name="Div", colorKey="border",
		size=UDim2.new(1,0,0,1), pos=UDim2.new(0,0,1,-1), z=6,
	})

	local titleLbl = lbl(titlebar,{
		text=TITLE, font=Enum.Font.BuilderSansBold, size=16, colorKey="white",
		sz=UDim2.new(0,200,1,0), pos=UDim2.new(0,16,0,0), z=6,
	})
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local tagContainer = frame(titlebar,{
		name="TagContainer", colorKey="bg", trans=1,
		size=UDim2.new(0,300,1,0),
		pos=UDim2.new(0, SIDE_W + 16, 0, 0), z=6,
	})
	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Horizontal,
		SortOrder=Enum.SortOrder.LayoutOrder,
		VerticalAlignment=Enum.VerticalAlignment.Center,
		Padding=UDim.new(0,8),
	},tagContainer)

	local ctrlFrame = frame(titlebar,{
		name="Controls", colorKey="bg", trans=1,
		size=UDim2.new(0,80,0,32),
		pos=UDim2.new(1,-10,0.5,0), anchor=Vector2.new(1,0.5), z=6,
	})
	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Horizontal,
		SortOrder=Enum.SortOrder.LayoutOrder,
		HorizontalAlignment=Enum.HorizontalAlignment.Right,
		VerticalAlignment=Enum.VerticalAlignment.Center,
		Padding=UDim.new(0,6),
	},ctrlFrame)

	local function makeCtrlBtn(iconName, name, isClose)
		local b = btn(ctrlFrame, {
			name=name, colorKey="raised", trans=1,
			sz=UDim2.new(0,30,0,30), z=7,
		})
		rnd(b, 6)
		b:SetAttribute("colorKey", "raised")
		b:SetAttribute("tcKey", "text")
		local ic = img(b,{
			name="Icon", img=getLucide(iconName, 18),
			colorKey="sub", sz=UDim2.new(0,19,0,19), pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=8
		})
		b.MouseEnter:Connect(function()
			b:SetAttribute("Hovered", true)
			tw(b,{BackgroundTransparency=0, BackgroundColor3=isClose and Color3.fromRGB(220,60,60) or K.border},0.1):Play()
			tw(ic,{ImageColor3=K.white},0.1):Play()
		end)
		b.MouseLeave:Connect(function()
			b:SetAttribute("Hovered", false)
			tw(b,{BackgroundTransparency=1, BackgroundColor3=K.raised},0.1):Play()
			tw(ic,{ImageColor3=K.sub},0.1):Play()
		end)
		return b
	end

	local closeBtn = makeCtrlBtn("x","Close", true)
	local minBtn   = makeCtrlBtn("minus","Minimize", false)
	minBtn.LayoutOrder   = 1
	closeBtn.LayoutOrder = 2

	closeBtn.MouseButton1Click:Connect(function()
		if win:GetAttribute("Closing") then return end
		win:SetAttribute("Closing", true)
		teardown()

		local winScale = Instance.new("UIScale")
		winScale.Scale = 1
		winScale.Parent = win

		local t = tw(winScale, {Scale = 0}, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t:Play()

		pcall(function()
			tw(outerGlow, {BackgroundTransparency = 1}, 0.15):Play()
		end)

		task.delay(0.25, function()
			sg:Destroy()
		end)
	end)

	local pillText = "Open " .. TITLE
	local pillTextX = lucide and 33 or 10
	local pillTextPad = 14
	local pillW = 156
	pcall(function()
		local w = game:GetService("TextService"):GetTextSize(pillText, 12, Enum.Font.BuilderSansMedium, Vector2.new(1000, 30)).X
		pillW = math.max(140, w + 41 + pillTextX + pillTextPad)
	end)

	local minOverlay = frame(sg, {
		name="MinOverlay", colorKey="bg",
		size=UDim2.new(0, pillW, 0, 38),
		pos=UDim2.new(0.5, 0, 0.05, 0), anchor=Vector2.new(0.5, 0.5), z=100
	})
	rnd(minOverlay, 14)
	brd(minOverlay, "borderHi", 1)
	minOverlay.Visible = false

	local minGlow = frame(minOverlay,{
		name="OuterGlow", colorKey="white", trans=0.93,
		size=UDim2.new(1,10,1,10), pos=UDim2.new(0,-5,0,-5),
		z=99,
	})
	rnd(minGlow, 18)

	local dragArea = inst("TextButton", {
		Name="DragArea", BackgroundTransparency=1, Text="",
		Size=UDim2.new(0, 40, 1, 0), Position=UDim2.new(0,0,0,0), ZIndex=102, AutoButtonColor=false
	}, minOverlay)

	local dragIcon, dragIconProp
	if lucide then
		dragIcon = img(dragArea, {
			img=getLucide("move", 16), colorKey="sub",
			sz=UDim2.new(0,16,0,16), pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=103
		})
		dragIconProp = "ImageColor3"
	else
		dragIcon = lbl(dragArea,{text="+",font=Enum.Font.BuilderSansMedium,size=16,colorKey="sub",sz=UDim2.fromScale(1,1),xa=Enum.TextXAlignment.Center,ya=Enum.TextYAlignment.Center,z=103})
		dragIconProp = "TextColor3"
	end
	dragArea.MouseEnter:Connect(function() tw(dragIcon,{[dragIconProp]=K.white},0.1):Play() end)
	dragArea.MouseLeave:Connect(function() tw(dragIcon,{[dragIconProp]=K.sub},0.1):Play() end)

	frame(minOverlay,{name="Sep", colorKey="border", size=UDim2.new(0,1,0,18), pos=UDim2.new(0,40,0.5,0), anchor=Vector2.new(0,0.5), z=102})

	local clickArea = inst("TextButton", {
		Name="ClickArea", BackgroundTransparency=1, Text="",
		Size=UDim2.new(1, -41, 1, 0), Position=UDim2.new(0,41,0,0), ZIndex=102, AutoButtonColor=false
	}, minOverlay)

	if lucide then
		img(clickArea, {
			img=getLucide("layout-dashboard", 16), colorKey="white",
			sz=UDim2.new(0,16,0,16), pos=UDim2.new(0,10,0.5,0), anchor=Vector2.new(0,0.5), z=103
		})
	end

	lbl(clickArea, {
		text=pillText, font=Enum.Font.BuilderSansMedium, size=12, colorKey="white",
		sz=UDim2.new(1,-(pillTextX + pillTextPad),1,0), pos=UDim2.new(0, pillTextX,0,0), xa=Enum.TextXAlignment.Left, z=103
	})

	clickArea.MouseEnter:Connect(function() tw(minOverlay,{BackgroundColor3=K.raised},0.12):Play() end)
	clickArea.MouseLeave:Connect(function() tw(minOverlay,{BackgroundColor3=K.bg},0.12):Play() end)

	-- stay below the topbar inset
	local topInset = 36
	pcall(function() topInset = game:GetService("GuiService"):GetGuiInset().Y end)
	local savedMinPos = UDim2.new(0.5, 0, 0, topInset + 70)
	do
		local d_dragging = false
		local ds, ws
		dragArea.InputBegan:Connect(function(inp)
			if (inp.UserInputType==MOUSE1 or inp.UserInputType==TOUCH) and not d_dragging then
				d_dragging=true; ds=inp.Position; ws=minOverlay.Position
				windowDrag(function(m)
					local d = m.Position - ds
					minOverlay.Position = UDim2.new(ws.X.Scale, ws.X.Offset + d.X, ws.Y.Scale, ws.Y.Offset + d.Y)
					savedMinPos = minOverlay.Position
				end, function() d_dragging=false end)
			end
		end)
	end
	local minimized = false
	local animating = false
	local requireOpenButton = false
	local showOpenButton = false
	local openButtonListeners = {}
	local winRestorePos = win.Position

	local function setShowOpenButton(enabled)
	showOpenButton = false
	minOverlay.Visible = false
	for _, listener in ipairs(openButtonListeners) do
		pcall(listener, false)
	end
end

	local function doMinimize()
		if minimized or animating then return end
		animating = true
		minimized = true
		cursorSink.Visible = false
		for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
		resizeBtn.Visible = false
		resizeHandle.Visible = false
		win.ClipsDescendants = true
		tw(outerGlow, {BackgroundTransparency=1}, 0.1):Play()
		local curSize = win.Size
		win:SetAttribute("RestoreSizeX", curSize.X.Offset)
		win:SetAttribute("RestoreSizeY", curSize.Y.Offset)
		winRestorePos = win.Position

		if showOpenButton then
			minOverlay.Visible = true
			minOverlay.ZIndex = 1000
			minOverlay.BackgroundTransparency = 0
			minOverlay.Position = UDim2.new(savedMinPos.X.Scale, savedMinPos.X.Offset, savedMinPos.Y.Scale, savedMinPos.Y.Offset - 40)
			tw(minOverlay, {Position = savedMinPos}, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out):Play()
		else
			minOverlay.Visible = false
		end

		-- shrink towards the pill (or collapse in place when the pill is hidden)
		local t = tw(win, {
			Size = UDim2.new(0, showOpenButton and pillW or curSize.X.Offset, 0, 0),
			Position = showOpenButton and savedMinPos or winRestorePos,
			BackgroundTransparency = 1,
		}, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		t.Completed:Connect(function()
			win.Visible = false
			win.ClipsDescendants = false
			win.Position = winRestorePos
			if not showOpenButton then minOverlay.Visible = false end
			animating = false
		end)
		t:Play()
	end

	local function restoreWin()
		minOverlay.Visible = false
		win.Visible = true
		cursorSink.Visible = true
		resizeBtn.Visible = true
		resizeHandle.Visible = true
		win.ClipsDescendants = true
		local rW = win:GetAttribute("RestoreSizeX") or WIN_W
		local rH = win:GetAttribute("RestoreSizeY") or WIN_H
		if config.Size and not MOBILE then
			rW = win:GetAttribute("RestoreSizeX") or math.clamp(config.Size[1], 200, vp.X - 20)
			rH = win:GetAttribute("RestoreSizeY") or math.clamp(config.Size[2], 200, vp.Y - 40)
		end
		-- grow back out of the pill (or restore in place when the pill is hidden)
		if showOpenButton then
			win.Size = UDim2.new(0, pillW, 0, 0)
			win.Position = savedMinPos
		else
			win.Size = UDim2.new(0, rW, 0, 0)
			win.Position = winRestorePos
		end
		win.BackgroundTransparency = 1
		local tr = tw(win,{
			Size = UDim2.new(0, rW, 0, rH),
			Position = winRestorePos,
			BackgroundTransparency = 0,
		}, 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		tr.Completed:Connect(function()
			win.ClipsDescendants = false
			tw(outerGlow, {BackgroundTransparency=0.93}, 0.15):Play()
			minimized = false
			animating = false
		end)
		tr:Play()
	end

	local function doRestore()
		if not minimized or animating then return end
		animating = true

		if minOverlay.Visible then
			local tp = tw(minOverlay, {Position = UDim2.new(savedMinPos.X.Scale, savedMinPos.X.Offset, savedMinPos.Y.Scale, savedMinPos.Y.Offset - 40)}, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			tp.Completed:Connect(restoreWin)
			tp:Play()
		else
			restoreWin()
		end
	end

	minBtn.MouseButton1Click:Connect(doMinimize)
	clickArea.MouseButton1Click:Connect(doRestore)


	local toggleKey = Enum.KeyCode.RightShift
	local function setToggleKey(key)
		toggleKey = key
	end
	local capturing = false

	if getgenv().VantixUIToggleConn then
		pcall(function() getgenv().VantixUIToggleConn:Disconnect() end)
	end
	getgenv().VantixUIToggleConn = bind(UIS.InputBegan, function(inp)
		if toggleKey and inp.KeyCode == toggleKey and not capturing and not UIS:GetFocusedTextBox() then
			if minimized then doRestore() else doMinimize() end
		end
	end)

	-- Drag
	local dragging,ds,ws
	titlebar.InputBegan:Connect(function(inp)
		if (inp.UserInputType==MOUSE1 or inp.UserInputType==TOUCH) and not dragging then
			dragging=true; ds=inp.Position; ws=win.Position
			windowDrag(function(m)
				local d=m.Position-ds
				win.Position=UDim2.new(ws.X.Scale,ws.X.Offset+d.X,ws.Y.Scale,ws.Y.Offset+d.Y)
			end, function() dragging=false end)
		end
	end)

	local followBar = frame(win,{
		name="FollowBar", colorKey="white", trans=0.6,
		size=UDim2.new(0,50,0,4),
		pos=UDim2.new(0.5,0,1,10), anchor=Vector2.new(0.5,0),
		z=3,
	})
	rnd(followBar, 99)
	followBar.Visible = false

	body = frame(win,{
		name="Body", colorKey="bg", trans=1,
		size=UDim2.new(1,0,1,-38), pos=UDim2.new(0,0,0,38),
		z=4, clip=true,
	})
	rnd(body, 10)
	body.Visible=false

	local sidebar
	local sidebarScroll
	local navBtns = {}
	local tabs = {}
	local activePage = nil
	allDropdownClosers = {}

	local function setNav(page)
		activePage = page
		for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
		for name, nb in pairs(navBtns) do
			local active = (name == page)
			tw(nb.accent,{BackgroundTransparency=active and 0 or 1},0.15):Play()
			nb.lbl.Font = active and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
			nb.lbl:SetAttribute("tcKey", active and "white" or "sub")
			tw(nb.lbl,{TextColor3=active and K.white or K.sub},0.15):Play()
			if nb.icon then
				nb.icon:SetAttribute("tcKey", active and "white" or "sub")
				tw(nb.icon,{ImageColor3=active and K.white or K.sub},0.15):Play()
			end
			if nb.bg then
				tw(nb.bg,{BackgroundTransparency=active and 0.94 or 1},0.15):Play()
			end
		end
		for name, tab in pairs(tabs) do
			tab.content.Visible = (name == page)
		end
	end

	local searchQuery = ""
	local function applySearch()
		local q = string.lower(searchQuery)
		local searching = q ~= ""
		for name, tab in pairs(tabs) do
			local hits = 0
			for _, c in ipairs(tab.scroll:GetChildren()) do
				if c:IsA("GuiObject") then c.Visible = not searching end
			end
			for _, it in ipairs(tab.items) do
				local hit = not searching or string.find(it.text, q, 1, true) ~= nil
				it.inst.Visible = hit
				if hit and searching then
					hits += 1
					if it.group then it.group.Visible = true end
				end
			end
			local nb = navBtns[name]
			if nb then
				local fade = (searching and hits == 0) and 0.6 or 0
				nb.lbl.TextTransparency = fade
				if nb.icon then nb.icon.ImageTransparency = fade end
			end
		end
	end

	local searchBtn = makeCtrlBtn("search", "Search", false)
	searchBtn.LayoutOrder = 0
	ctrlFrame.Size = UDim2.new(0, 116, 0, 32)
	local searchIc = searchBtn:FindFirstChild("Icon")
	if searchIc then searchIc.Size = UDim2.new(0,16,0,16) end

	local searchBox = inst("TextBox",{
		Name="SearchBox", AutoLocalize=false,
		BackgroundColor3=K.bg, BorderSizePixel=0,
		Font=Enum.Font.BuilderSansMedium, Text="", PlaceholderText="Search",
		PlaceholderColor3=K.muted, TextColor3=K.text, TextSize=13,
		TextXAlignment=Enum.TextXAlignment.Left, ClearTextOnFocus=false,
		TextTruncate=Enum.TextTruncate.AtEnd, ClipsDescendants=true,
		Size=UDim2.new(0,0,0,28), Position=UDim2.new(1,-132,0.5,0), AnchorPoint=Vector2.new(1,0.5),
		ZIndex=7, Visible=false, TextEditable=false,
	}, titlebar)
	rnd(searchBox, 6)
	local searchStroke = brd(searchBox, "border", 1)
	pad(searchBox, 10, 10, 0, 0)
	registerThemeUpdater(function()
		searchBox.BackgroundColor3 = K.bg
		searchBox.PlaceholderColor3 = K.muted
		searchBox.TextColor3 = K.text
	end, searchBox)

	local searchOpen = false
	local function paintSearchBtn()
		if searchOpen then
			tw(searchBtn,{BackgroundTransparency=0, BackgroundColor3=K.border},0.1):Play()
			if searchIc then tw(searchIc,{ImageColor3=K.white},0.1):Play() end
		else
			tw(searchBtn,{BackgroundTransparency=1},0.1):Play()
			if searchIc then tw(searchIc,{ImageColor3=K.sub},0.1):Play() end
		end
	end
	searchBtn.MouseLeave:Connect(function() task.defer(paintSearchBtn) end)

	local tagLayout = tagContainer:FindFirstChildOfClass("UIListLayout")
	local function searchFit()
		local right = titlebar.AbsoluteSize.X - 132
		local tagsRight = tagContainer.AbsolutePosition.X - titlebar.AbsolutePosition.X + (tagLayout and tagLayout.AbsoluteContentSize.X or 0)
		local w = right - tagsRight - 10
		if w >= 100 then return math.min(190, w), true end
		return 190, false
	end
	titlebar:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not searchOpen then return end
		local w, fits = searchFit()
		searchBox.Size = UDim2.new(0, w, 0, 28)
		tagContainer.Visible = fits
	end)

	local function setSearchOpen(on)
		if on == searchOpen then return end
		searchOpen = on
		paintSearchBtn()
		if on then
			local w, fits = searchFit()
			searchBox.TextEditable = true
			searchBox.Visible = true
			tagContainer.Visible = fits
			tw(searchBox,{Size=UDim2.new(0,w,0,28)},0.2):Play()
			searchBox:CaptureFocus()
		else
			searchBox:ReleaseFocus()
			searchBox.TextEditable = false
			searchBox.Text = ""
			local t = tw(searchBox,{Size=UDim2.new(0,0,0,28)},0.15)
			t.Completed:Connect(function()
				if not searchOpen then searchBox.Visible = false; tagContainer.Visible = true end
			end)
			t:Play()
		end
	end
	searchBtn.MouseButton1Click:Connect(function() setSearchOpen(not searchOpen) end)
	searchBox.Focused:Connect(function()
		if not searchOpen then searchBox:ReleaseFocus() return end
		searchStroke.Color = K.borderHi
	end)
	searchBox.FocusLost:Connect(function()
		searchStroke.Color = K.border
		task.delay(0.15, function()
			if searchOpen and searchBox.Text == "" and not searchBox:IsFocused() then setSearchOpen(false) end
		end)
	end)
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		searchQuery = searchBox.Text
		applySearch()
	end)

	local function keyName(k)
		if not k or k == Enum.KeyCode.Unknown then return "None" end
		if k == Enum.UserInputType.MouseButton3 then return "Mouse3" end
		return k.Name
	end

	local popTarget
	local boundToggles = {}

	local popBackdrop = inst("TextButton",{
		Name="KeyPopBackdrop", BackgroundTransparency=1, Text="", AutoButtonColor=false,
		Size=UDim2.fromScale(1,1), ZIndex=400, Visible=false,
	}, sg)

	local pop = frame(sg,{name="KeyPop", colorKey="raised", size=UDim2.new(0,200,0,0), z=401})
	pop.AutomaticSize = Enum.AutomaticSize.Y
	pop.Visible = false
	rnd(pop, 8)
	brd(pop, "border", 1)
	pad(pop, 10, 10, 8, 10)
	inst("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,6)}, pop)

	local popTitle = lbl(pop,{text="Keybind", font=Enum.Font.BuilderSansBold, size=13, colorKey="white", sz=UDim2.new(1,0,0,18), z=402})
	popTitle.TextTruncate = Enum.TextTruncate.AtEnd
	popTitle.LayoutOrder = 1

	local keyRow = frame(pop,{name="KeyRow", trans=1, size=UDim2.new(1,0,0,26), z=402})
	keyRow.LayoutOrder = 2
	lbl(keyRow,{text="Key", size=12, colorKey="sub", sz=UDim2.new(0,60,1,0), z=403})
	local popKeyBtn = btn(keyRow,{
		name="Key", text="None", size=12, colorKey="bg", tcKey="text",
		sz=UDim2.new(0,110,0,26), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(1,0.5), z=403,
	})
	rnd(popKeyBtn, 6)
	brd(popKeyBtn, "border", 1)

	local modeRow = frame(pop,{name="ModeRow", trans=1, size=UDim2.new(1,0,0,26), z=402})
	modeRow.LayoutOrder = 3
	lbl(modeRow,{text="Mode", size=12, colorKey="sub", sz=UDim2.new(0,60,1,0), z=403})
	local seg = frame(modeRow,{name="Seg", colorKey="bg", size=UDim2.new(0,110,0,26), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(1,0.5), z=403})
	rnd(seg, 6)
	brd(seg, "border", 1)
	local modeBtns = {}
	for i, m in ipairs({"Toggle", "Hold"}) do
		local b = btn(seg,{
			name=m, text=m, size=12, colorKey="bg", tcKey="sub",
			sz=UDim2.new(0.5,-3,1,-6), pos=UDim2.new(i==1 and 0 or 0.5, i==1 and 3 or 0, 0, 3), z=404,
		})
		rnd(b, 4)
		modeBtns[m] = b
	end

	local popHint = lbl(pop,{text="Esc removes the key", size=11, colorKey="muted", sz=UDim2.new(1,0,0,14), z=402})
	popHint.LayoutOrder = 4

	local function paintPop()
		if not popTarget then return end
		popKeyBtn.Text = capturing and "..." or keyName(popTarget.getKey())
		for m, b in pairs(modeBtns) do
			local on = popTarget.getMode() == m
			b:SetAttribute("colorKey", on and "white" or "bg")
			b:SetAttribute("tcKey", on and "black" or "sub")
			b.BackgroundColor3 = on and K.white or K.bg
			b.TextColor3 = on and K.black or K.sub
		end
	end

	local popFollow
	local function closeKeyPop()
		capturing = false
		popTarget = nil
		if popFollow then popFollow:Disconnect(); popFollow = nil end
		pop.Visible = false
		popBackdrop.Visible = false
	end
	table.insert(allDropdownClosers, closeKeyPop)

	local function placePop(anchor, scroller)
		local ap, as = anchor.AbsolutePosition, anchor.AbsoluteSize
		if scroller then
			local sp, ss = scroller.AbsolutePosition, scroller.AbsoluteSize
			local cy = ap.Y + as.Y/2
			if cy < sp.Y or cy > sp.Y + ss.Y then
				pop.Visible = false
				return
			end
		end
		local vp = camera.ViewportSize
		local x = math.clamp(ap.X + as.X - 200, 4, vp.X - 204)
		local y = ap.Y + as.Y + 4
		if y + 124 > vp.Y then y = ap.Y - 128 end
		pop.Position = UDim2.fromOffset(x, y)
		pop.Visible = true
	end

	local function openKeyPop(target, anchor)
		for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
		popTarget = target
		popTitle.Text = target.title
		paintPop()
		local scroller = anchor:FindFirstAncestorWhichIsA("ScrollingFrame")
		placePop(anchor, scroller)
		popBackdrop.Visible = true
		popFollow = anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			placePop(anchor, scroller)
		end)
	end

	popBackdrop.MouseButton1Click:Connect(closeKeyPop)
	popKeyBtn.MouseButton1Click:Connect(function()
		capturing = true
		paintPop()
	end)
	for m, b in pairs(modeBtns) do
		b.MouseButton1Click:Connect(function()
			if popTarget then popTarget.setMode(m); paintPop() end
		end)
	end

	local function keyMatches(key, inp)
		if not key or key == Enum.KeyCode.Unknown then return false end
		if key == Enum.UserInputType.MouseButton3 then return inp.UserInputType == key end
		return inp.KeyCode == key
	end

	bind(UIS.InputBegan, function(inp)
		if capturing then
			if not popTarget then capturing = false return end
			local middle = inp.UserInputType == Enum.UserInputType.MouseButton3
			if inp.KeyCode == Enum.KeyCode.Unknown and not middle then return end
			local k
			if middle then
				k = Enum.UserInputType.MouseButton3
			elseif inp.KeyCode ~= Enum.KeyCode.Escape then
				k = inp.KeyCode
			end
			popTarget.setKey(k)
			task.defer(function()
				capturing = false
				paintPop()
			end)
			return
		end
		local focused = UIS:GetFocusedTextBox()
		if focused and not (focused == searchBox and not searchOpen) then return end
		for _, t in ipairs(boundToggles) do
			if keyMatches(t.getKey(), inp) then t.press(true) end
		end
	end)
	bind(UIS.InputEnded, function(inp)
		for _, t in ipairs(boundToggles) do
			if t.getMode() == "Hold" and keyMatches(t.getKey(), inp) then t.press(false) end
		end
	end)
	local keyboardless = UIS.TouchEnabled and not UIS.KeyboardEnabled

	if true then
		sidebar = frame(body,{
			name="Sidebar", colorKey="bg", trans=1,
			size=UDim2.new(0,SIDE_W,1,0), z=5,
		})
		rnd(sidebar, 10)
		frame(win,{
			name="SidebarSep",colorKey="border",
			size=UDim2.new(0,1,1,0),pos=UDim2.new(0,SIDE_W-1,0,0),z=15,
		})
		
		local profileH = 68

		sidebarScroll = inst("ScrollingFrame", {
			Name="SidebarScroll", Size=UDim2.new(1,0,1,-profileH), Position=UDim2.new(0,0,0,0),
			BackgroundTransparency=1, BorderSizePixel=0,
			ScrollBarThickness=0,
			ScrollingDirection=Enum.ScrollingDirection.Y,
			CanvasSize=UDim2.new(0,0,0,0),
			AutomaticCanvasSize=Enum.AutomaticSize.Y,
			ZIndex=6,
		}, sidebar)
		inst("UIListLayout", {
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,4),
		}, sidebarScroll)
		pad(sidebarScroll, 6, 6, 8, 8)

		local profileSection = frame(sidebar,{
			name="Profile", colorKey="bg", trans=1,
			size=UDim2.new(1,-1,0,profileH),
			pos=UDim2.new(0,0,1,0), anchor=Vector2.new(0,1),
			z=6,
		})

		frame(profileSection,{
			name="PSep", colorKey="border",
			size=UDim2.new(1,-16,0,1), pos=UDim2.new(0,8,0,0), z=7,
		})

		local AVA = 46
		local avatarHolder = frame(profileSection,{
			name="Avatar", colorKey="raised",
			size=UDim2.new(0,AVA,0,AVA),
			pos=UDim2.new(0,8,0.5,0), anchor=Vector2.new(0,0.5),
			z=7,
		})
		rnd(avatarHolder,99)
		brd(avatarHolder,"border",1)

		local avatarImg = inst("ImageLabel",{
			BackgroundTransparency=1, Image="",
			Size=UDim2.fromScale(1,1), ZIndex=8,
			ScaleType=Enum.ScaleType.Crop,
		}, avatarHolder)
		rnd(avatarImg,99)

		local txtX = AVA + 16
		local nameLbl = lbl(profileSection,{
			text=player.DisplayName,
			font=Enum.Font.BuilderSansBold, size=15, colorKey="text",
			sz=UDim2.new(1,-txtX-4,0,18),
			pos=UDim2.new(0,txtX,0.5,-15), z=7,
		})
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local execLbl = lbl(profileSection,{
			text="",
			font=Enum.Font.BuilderSansMedium, size=13, colorKey="muted",
			sz=UDim2.new(1,-txtX-4,0,15),
			pos=UDim2.new(0,txtX,0.5,5), z=7,
		})
		execLbl.TextTruncate = Enum.TextTruncate.AtEnd

		task.spawn(function()
			local ok, thumb = pcall(function()
				return Players:GetUserThumbnailAsync(
					player.UserId,
					Enum.ThumbnailType.AvatarBust,
					Enum.ThumbnailSize.Size100x100
				)
			end)
			if ok and type(thumb) == "string" then avatarImg.Image = thumb end

			local execName = "Unknown"
			pcall(function()
				if identifyexecutor then
					execName = identifyexecutor()
				elseif getexecutorname then
					execName = getexecutorname()
				end
			end)
			execLbl.Text = execName
		end)
	end

	local contentX = SIDE_W
	local contentArea = frame(body,{
		name="ContentArea", colorKey="surface", trans=1,
		size=UDim2.new(1,-contentX,1,0), pos=UDim2.new(0,contentX,0,0),
		clip=true, z=5,
	})
	rnd(contentArea, 10)

	do
		local BG_H = MOBILE and 150 or 220
		local BG_W = MOBILE and 470 or 680
		local bgGrad = ColorSequence.new({
			ColorSequenceKeypoint.new(0,   K.logoTop),
			ColorSequenceKeypoint.new(0.45,K.logoMid),
			ColorSequenceKeypoint.new(1,   K.logoBot),
		})
		-- background logo
		local bgWrap = frame(contentArea,{
			name="BgLogo", colorKey="bg", trans=1,
			size=UDim2.new(0,BG_W,0,BG_H),
			pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=1,
		})
		local bgImg = inst("ImageLabel",{
			Name="BgMark", BackgroundTransparency=1,
			Image=assetImage(LOGO), ImageColor3=K.white, ImageTransparency=0.88,
			ScaleType=Enum.ScaleType.Fit,
			Size=UDim2.fromScale(1,1), Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=1,
		}, bgWrap)
		local grad = inst("UIGradient",{Rotation=90,Color=bgGrad},bgImg)
		registerThemeUpdater(function()
			bgImg.ImageColor3 = K.white
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0,   K.logoTop),
				ColorSequenceKeypoint.new(0.45,K.logoMid),
				ColorSequenceKeypoint.new(1,   K.logoBot),
			})
		end, bgImg)

		local bgScale = inst("UIScale",{Scale=1}, bgWrap)
		local _baseContentW = WIN_W - contentX
		contentArea:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			bgScale.Scale = math.max(1, contentArea.AbsoluteSize.X / _baseContentW)
		end)
	end

	local Window = { Gui = sg }
	local tabCount = 0
	local tagCount = 0

	local tooltipBg = frame(sg, {
		name="TooltipBg", colorKey="raised", z=179,
		size=UDim2.new(0,0,0,26),
	})
	tooltipBg.Visible = false
	tooltipBg.AutomaticSize = Enum.AutomaticSize.X
	rnd(tooltipBg, 5)
	brd(tooltipBg, "borderHi", 1)

	local tooltipLbl = lbl(tooltipBg, {
		name="Tooltip", text="", font=Enum.Font.BuilderSansMedium, size=12,
		colorKey="text", sz=UDim2.new(1,0,1,0),
		wrap=false, xa=Enum.TextXAlignment.Left, ya=Enum.TextYAlignment.Center,
		z=180,
	})
	pad(tooltipLbl, 8, 8, 0, 0)

	local function tooltipPos(x, y)
		local vpX, vpY = camera.ViewportSize.X, camera.ViewportSize.Y
		local w = tooltipBg.AbsoluteSize.X
		local px = math.clamp(x + 16, 4, vpX - w - 4)
		local py = math.clamp(y + 20, 4, vpY - 30)
		tooltipBg.Position = UDim2.fromOffset(px, py)
	end
	local function showTooltip(text, x, y)
		if not text or text == "" then return end
		tooltipLbl.Text = text
		tooltipBg.Visible = true
		tooltipPos(x, y)
	end
	local function moveTooltip(x, y)
		if tooltipBg.Visible then tooltipPos(x, y) end
	end
	local function hideTooltip()
		tooltipBg.Visible = false
	end

	function Window:CreateTag(text, bgColor, textColor, iconName, copyButton)
		tagCount = tagCount + 1
		local accent = bgColor
		local tWrap = frame(tagContainer,{
			name="Tag_"..text, colorKey="raised",
			size=UDim2.new(0,0,0,22), z=6,
		})
		tWrap.AutomaticSize = Enum.AutomaticSize.X
		tWrap.LayoutOrder = tagCount
		rnd(tWrap, 6)
		brd(tWrap, accent and shade(accent, 0.85) or "border", 1)

		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder,
			VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0,4),
		}, tWrap)
		inst("UIPadding",{
			PaddingLeft=UDim.new(0,7), PaddingRight=UDim.new(0,7)
		}, tWrap)

		if iconName and lucide then
			local ic = img(tWrap,{
				name="Icon", img=getLucide(iconName, 14),
				color=accent, colorKey=not accent and "sub" or nil,
				sz=UDim2.new(0,13,0,13), z=7,
			})
			ic.LayoutOrder = 0
		end

		local tLbl = lbl(tWrap,{
			text=text, font=Enum.Font.BuilderSansMedium, size=12,
			color=textColor, colorKey=not textColor and "text" or nil,
			sz=UDim2.new(0,0,0,0), z=7, xa=Enum.TextXAlignment.Center, ya=Enum.TextYAlignment.Center,
		})
		tLbl.AutomaticSize = Enum.AutomaticSize.XY
		tLbl.LayoutOrder = 1

		if copyButton then
			tWrap.Active = true

			tWrap.MouseEnter:Connect(function(x, y) showTooltip("Click to copy", x, y) end)
			tWrap.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
			tWrap.MouseLeave:Connect(hideTooltip)

			tWrap.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				if setclipboard then
					setclipboard(text)
				elseif toclipboard then
					toclipboard(text)
				else
					return
				end
				showTooltip("Copied!", input.Position.X, input.Position.Y)
				task.delay(0.8, hideTooltip)
			end)
		end
	end

	local riskyAcknowledged = false

	local riskyModalOpen = false
	local riskyQueue = {}

	local function showRiskyConfirm(onYes, onNo, customText)
		if riskyAcknowledged then
			if onYes then onYes() end
			return
		end
		if riskyModalOpen then
			table.insert(riskyQueue, {onYes, onNo, customText})
			return
		end
		riskyModalOpen = true

		local backdrop = inst("TextButton", {
			Name="RiskyBackdrop", BackgroundColor3=Color3.new(0,0,0),
			BackgroundTransparency=1, Text="", AutoButtonColor=false,
			Size=UDim2.fromScale(1,1), ZIndex=500,
		}, sg)

		local card = inst("CanvasGroup", {
			Name="RiskyCard", BackgroundColor3=K.bg, GroupTransparency=1,
			Size=UDim2.new(0,320,0,0), AutomaticSize=Enum.AutomaticSize.Y,
			Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=501,
		}, backdrop)
		rnd(card,12)
		brd(card,"borderHi",1)
		registerThemeUpdater(function() card.BackgroundColor3 = K.bg end, card)
		local cardScale = inst("UIScale", {Scale=0.9}, card)
		pad(card,18,18,18,18)
		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,14),
		}, card)

		local iconLoaded = lucide and getLucide("triangle-alert", 22) ~= ""

		local header = inst("Frame",{
			Name="Header", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0, iconLoaded and 40 or 20), LayoutOrder=1, ZIndex=502,
		}, card)

		if iconLoaded then
			local iconBox = inst("Frame",{
				Name="IconBox", BackgroundColor3=RISKY, BackgroundTransparency=0.85,
				Size=UDim2.new(0,40,0,40), ZIndex=503,
			}, header)
			rnd(iconBox,10)
			img(iconBox,{
				name="Ic", img=getLucide("triangle-alert", 22),
				color=RISKY, sz=UDim2.new(0,22,0,22),
				pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=504,
			})
		end

		lbl(header,{
			text="Risky Feature", font=Enum.Font.BuilderSansBold, size=16, colorKey="text",
			sz=UDim2.new(1,iconLoaded and -52 or 0,0,20),
			pos=UDim2.new(0,iconLoaded and 52 or 0,0.5,0), anchor=Vector2.new(0,0.5), z=503,
		})

		local body = lbl(card,{
			text=customText or "Red features can get you detected or break stuff. Only turn them on if you know what they do.",
			font=Enum.Font.BuilderSans, size=13, colorKey="sub", wrap=true,
			sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=502, ya=Enum.TextYAlignment.Top,
		})
		body.LayoutOrder = 2
		body.AutomaticSize = Enum.AutomaticSize.Y

		local btnRow = inst("Frame",{
			Name="Btns", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0,36), LayoutOrder=3, ZIndex=502,
		}, card)

		local noBtn = btn(btnRow,{
			name="No", text="Cancel", font=Enum.Font.BuilderSansMedium, size=13,
			colorKey="raised", tcKey="sub",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(0,0,0,0), z=503,
		})
		rnd(noBtn,7)
		noBtn.MouseEnter:Connect(function() tw(noBtn,{BackgroundColor3=K.border},0.1):Play() end)
		noBtn.MouseLeave:Connect(function() tw(noBtn,{BackgroundColor3=K.raised},0.1):Play() end)

		local yesBtn = btn(btnRow,{
			name="Yes", text="I Understand", font=Enum.Font.BuilderSansBold, size=13,
			colorKey="white", tcKey="black",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(1,0,0,0), anchor=Vector2.new(1,0), z=503,
		})
		rnd(yesBtn,7)
		yesBtn.MouseEnter:Connect(function() tw(yesBtn,{BackgroundColor3=shade(K.white,0.85)},0.1):Play() end)
		yesBtn.MouseLeave:Connect(function() tw(yesBtn,{BackgroundColor3=K.white},0.1):Play() end)

		local function close(confirmed)
			riskyModalOpen = false
			tw(backdrop,{BackgroundTransparency=1},0.12):Play()
			tw(card,{GroupTransparency=1},0.12):Play()
			local st = tw(cardScale,{Scale=0.92},0.12)
			st.Completed:Connect(function() backdrop:Destroy() end)
			st:Play()

			if confirmed then
				riskyAcknowledged = true
				if onYes then onYes() end
			elseif onNo then
				onNo()
			end

			local nextItem = table.remove(riskyQueue, 1)
			if nextItem then
				task.defer(showRiskyConfirm, nextItem[1], nextItem[2], nextItem[3])
			end
		end

		noBtn.MouseButton1Click:Connect(function() close(false) end)
		yesBtn.MouseButton1Click:Connect(function() close(true) end)
		backdrop.MouseButton1Click:Connect(function() close(false) end)

		tw(backdrop,{BackgroundTransparency=0.45},0.16):Play()
		tw(card,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
		tw(cardScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
	end

	local betaAcknowledged = false

	local betaModalOpen = false
	local betaQueue = {}

	local function showBetaConfirm(onYes, onNo, customText)
		if betaAcknowledged then
			if onYes then onYes() end
			return
		end
		if betaModalOpen then
			table.insert(betaQueue, {onYes, onNo, customText})
			return
		end
		betaModalOpen = true

		local backdrop = inst("TextButton", {
			Name="BetaBackdrop", BackgroundColor3=Color3.new(0,0,0),
			BackgroundTransparency=1, Text="", AutoButtonColor=false,
			Size=UDim2.fromScale(1,1), ZIndex=500,
		}, sg)

		local card = inst("CanvasGroup", {
			Name="BetaCard", BackgroundColor3=K.bg, GroupTransparency=1,
			Size=UDim2.new(0,320,0,0), AutomaticSize=Enum.AutomaticSize.Y,
			Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=501,
		}, backdrop)
		rnd(card,12)
		brd(card,"borderHi",1)
		registerThemeUpdater(function() card.BackgroundColor3 = K.bg end, card)
		local cardScale = inst("UIScale", {Scale=0.9}, card)
		pad(card,18,18,18,18)
		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,14),
		}, card)

		local iconLoaded = lucide and getLucide("flask-conical", 22) ~= ""

		local header = inst("Frame",{
			Name="Header", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0, iconLoaded and 40 or 20), LayoutOrder=1, ZIndex=502,
		}, card)

		if iconLoaded then
			local iconBox = inst("Frame",{
				Name="IconBox", BackgroundColor3=BETA, BackgroundTransparency=0.85,
				Size=UDim2.new(0,40,0,40), ZIndex=503,
			}, header)
			rnd(iconBox,10)
			img(iconBox,{
				name="Ic", img=getLucide("flask-conical", 22),
				color=BETA, sz=UDim2.new(0,22,0,22),
				pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=504,
			})
		end

		lbl(header,{
			text="Beta Feature", font=Enum.Font.BuilderSansBold, size=16, colorKey="text",
			sz=UDim2.new(1,iconLoaded and -52 or 0,0,20),
			pos=UDim2.new(0,iconLoaded and 52 or 0,0.5,0), anchor=Vector2.new(0,0.5), z=503,
		})

		local body = lbl(card,{
			text=customText or "Yellow features are still being tested and can be buggy or change at any time.",
			font=Enum.Font.BuilderSans, size=13, colorKey="sub", wrap=true,
			sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=502, ya=Enum.TextYAlignment.Top,
		})
		body.LayoutOrder = 2
		body.AutomaticSize = Enum.AutomaticSize.Y

		local btnRow = inst("Frame",{
			Name="Btns", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0,36), LayoutOrder=3, ZIndex=502,
		}, card)

		local noBtn = btn(btnRow,{
			name="No", text="Cancel", font=Enum.Font.BuilderSansMedium, size=13,
			colorKey="raised", tcKey="sub",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(0,0,0,0), z=503,
		})
		rnd(noBtn,7)
		noBtn.MouseEnter:Connect(function() tw(noBtn,{BackgroundColor3=K.border},0.1):Play() end)
		noBtn.MouseLeave:Connect(function() tw(noBtn,{BackgroundColor3=K.raised},0.1):Play() end)

		local yesBtn = btn(btnRow,{
			name="Yes", text="I Understand", font=Enum.Font.BuilderSansBold, size=13,
			colorKey="white", tcKey="black",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(1,0,0,0), anchor=Vector2.new(1,0), z=503,
		})
		rnd(yesBtn,7)
		yesBtn.MouseEnter:Connect(function() tw(yesBtn,{BackgroundColor3=shade(K.white,0.85)},0.1):Play() end)
		yesBtn.MouseLeave:Connect(function() tw(yesBtn,{BackgroundColor3=K.white},0.1):Play() end)

		local function close(confirmed)
			betaModalOpen = false
			tw(backdrop,{BackgroundTransparency=1},0.12):Play()
			tw(card,{GroupTransparency=1},0.12):Play()
			local st = tw(cardScale,{Scale=0.92},0.12)
			st.Completed:Connect(function() backdrop:Destroy() end)
			st:Play()

			if confirmed then
				betaAcknowledged = true
				if onYes then onYes() end
			elseif onNo then
				onNo()
			end

			local nextItem = table.remove(betaQueue, 1)
			if nextItem then
				task.defer(showBetaConfirm, nextItem[1], nextItem[2], nextItem[3])
			end
		end

		noBtn.MouseButton1Click:Connect(function() close(false) end)
		yesBtn.MouseButton1Click:Connect(function() close(true) end)
		backdrop.MouseButton1Click:Connect(function() close(false) end)

		tw(backdrop,{BackgroundTransparency=0.45},0.16):Play()
		tw(card,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
		tw(cardScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
	end

	-- why a locked feature cannot be used (missing executor function and so on); just an OK button
	local function showLockedNotice(reason)
		local backdrop = inst("TextButton", {
			Name="LockedBackdrop", BackgroundColor3=Color3.new(0,0,0),
			BackgroundTransparency=1, Text="", AutoButtonColor=false,
			Size=UDim2.fromScale(1,1), ZIndex=500,
		}, sg)

		local card = inst("CanvasGroup", {
			Name="LockedCard", BackgroundColor3=K.bg, GroupTransparency=1,
			Size=UDim2.new(0,320,0,0), AutomaticSize=Enum.AutomaticSize.Y,
			Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=501,
		}, backdrop)
		rnd(card,12)
		brd(card,"borderHi",1)
		local cardScale = inst("UIScale", {Scale=0.9}, card)
		pad(card,18,18,18,18)
		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,14),
		}, card)

		local iconLoaded = lucide and getLucide("lock", 22) ~= ""
		local header = inst("Frame",{
			Name="Header", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0, iconLoaded and 40 or 20), LayoutOrder=1, ZIndex=502,
		}, card)
		if iconLoaded then
			local iconBox = inst("Frame",{
				Name="IconBox", BackgroundColor3=K.sub, BackgroundTransparency=0.85,
				Size=UDim2.new(0,40,0,40), ZIndex=503,
			}, header)
			rnd(iconBox,10)
			img(iconBox,{
				name="Ic", img=getLucide("lock", 22),
				colorKey="sub", sz=UDim2.new(0,22,0,22),
				pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=504,
			})
		end
		lbl(header,{
			text="Locked", font=Enum.Font.BuilderSansBold, size=16, colorKey="text",
			sz=UDim2.new(1,iconLoaded and -52 or 0,0,20),
			pos=UDim2.new(0,iconLoaded and 52 or 0,0.5,0), anchor=Vector2.new(0,0.5), z=503,
		})

		local body = lbl(card,{
			text=reason, font=Enum.Font.BuilderSans, size=13, colorKey="sub", wrap=true,
			sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=502, ya=Enum.TextYAlignment.Top,
		})
		body.LayoutOrder = 2
		body.AutomaticSize = Enum.AutomaticSize.Y

		local okBtn = btn(card,{
			name="Ok", text="OK", font=Enum.Font.BuilderSansBold, size=13,
			colorKey="white", tcKey="black",
			sz=UDim2.new(1,0,0,36), pos=UDim2.new(0,0,0,0), z=503,
		})
		okBtn.LayoutOrder = 3
		rnd(okBtn,7)

		local function close()
			tw(backdrop,{BackgroundTransparency=1},0.12):Play()
			tw(card,{GroupTransparency=1},0.12):Play()
			local st = tw(cardScale,{Scale=0.92},0.12)
			st.Completed:Connect(function() backdrop:Destroy() end)
			st:Play()
		end
		okBtn.MouseButton1Click:Connect(close)
		backdrop.MouseButton1Click:Connect(close)

		tw(backdrop,{BackgroundTransparency=0.45},0.16):Play()
		tw(card,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
		tw(cardScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
	end

	local DEFAULT_LOCK_REASON = "Your executor is lacking functions to support this feature."

	function Window:AddTab(tabName, iconName)
		tabCount = tabCount + 1
		local tabKey = tabName

		local tabContent = frame(contentArea,{
			name="Tab_"..tabName, colorKey="bg", trans=1,
			size=UDim2.fromScale(1,1), z=5,
		})
		tabContent.Visible = false

		local pageHdr = lbl(tabContent,{
			name="PageHdr", text=tabName,
			font=Enum.Font.BuilderSansBold, size=MOBILE and 18 or 16, colorKey="white",
			sz=UDim2.new(1,-24,0,20), pos=UDim2.new(0,18,0,14), z=6,
		})

		frame(tabContent,{
			name="HDiv",colorKey="border",
			size=UDim2.new(1,-20,0,1),pos=UDim2.new(0,10,0,40),z=6,
		})

		local scroll = inst("ScrollingFrame",{
			Name="Scroll",
			Size=UDim2.new(1,0,1,-46), Position=UDim2.new(0,0,0,46),
			BackgroundTransparency=1, BorderSizePixel=0,
			ScrollBarThickness=2, ScrollBarImageColor3=K.border,
			ScrollingDirection=Enum.ScrollingDirection.Y,
			CanvasSize=UDim2.new(0,0,0,0),
			AutomaticCanvasSize=Enum.AutomaticSize.Y,
			ZIndex=6,
		},tabContent)
		registerThemeUpdater(function()
			scroll.ScrollBarImageColor3 = K.border
		end, scroll)
		pad(scroll,18,18,10,18)

		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,4),
		},scroll)

		if sidebar then
			local nb = frame(sidebarScroll,{
				name="NB_"..tabName, colorKey="white", trans=1,
				size=UDim2.new(1,0,0,36), z=6,
			})
			nb.LayoutOrder = tabCount
			rnd(nb,6)

			local accent=frame(nb,{
				name="Accent",colorKey="white",trans=1,
				size=UDim2.new(0,3,0,16),pos=UDim2.new(0,0,0.5,0),anchor=Vector2.new(0,0.5),z=8,
			})
			rnd(accent,99)

			local nl=lbl(nb,{
				text=tabName,font=Enum.Font.BuilderSansMedium,size=SIDE_W < 140 and 12 or 15,colorKey="sub",
				sz=UDim2.new(1,0,1,0),pos=UDim2.new(0,(iconName and lucide) and (SIDE_W < 140 and 32 or 38) or (SIDE_W < 140 and 8 or 16),0,0),z=7,
			})
			nl.TextTruncate = Enum.TextTruncate.AtEnd

			local iconImg
			if iconName and lucide then
				iconImg = img(nb,{
					name="Icon", img=getLucide(iconName, 18),
					colorKey="sub", sz=UDim2.new(0,SIDE_W < 140 and 16 or 19,0,SIDE_W < 140 and 16 or 19), pos=UDim2.new(0,SIDE_W < 140 and 10 or 12,0.5,0), anchor=Vector2.new(0,0.5), z=7,
				})
			end

			local tbb=inst("TextButton",{
				BackgroundTransparency=1,Text="",
				Size=UDim2.fromScale(1,1),ZIndex=9,AutoButtonColor=false,
			},nb)
			tbb.MouseButton1Click:Connect(function() setNav(tabKey) end)

			navBtns[tabKey]={bg=nb,accent=accent,lbl=nl,icon=iconImg}
		end

		local items = {}
		tabs[tabKey] = { content=tabContent, scroll=scroll, items=items }

		if tabCount == 1 then
			task.defer(function() setNav(tabKey) end)
		end

		local Tab = {}
		local rowCounter = 0
		local currentGroup = nil
		local groupRowCounter = 0

		local function getGroup()
			local isFirst = not currentGroup
			if isFirst then
				rowCounter = rowCounter + 1
				groupRowCounter = 0
				currentGroup = frame(scroll, {
					name="Group_"..rowCounter, colorKey="raised",
					size=UDim2.new(1,0,0,0), z=7,
				})
				currentGroup.LayoutOrder = rowCounter
				currentGroup.AutomaticSize = Enum.AutomaticSize.Y
				rnd(currentGroup, 8)
				local groupStroke = brd(currentGroup, "border", 1)
				groupStroke.Transparency = 0.5
				inst("UIListLayout",{
					FillDirection=Enum.FillDirection.Vertical,
					SortOrder=Enum.SortOrder.LayoutOrder,
					Padding=UDim.new(0,0),
				}, currentGroup)
			end
			groupRowCounter = groupRowCounter + 1
			return currentGroup, isFirst, groupRowCounter
		end

		local function endGroup()
			currentGroup = nil
		end

		local function makeRow(title, subtitle, iconName, risky, tooltipText, beta)
			local group, isFirst, orderInGroup = getGroup()
			local accentColor = risky and RISKY or beta and BETA or nil
			local rowH = subtitle and 54 or 42
			local r = frame(group,{
				name="Row_"..title, colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,rowH), z=7,
			})
			r.LayoutOrder = orderInGroup
			table.insert(items, {inst=r, group=group, text=string.lower(title .. " " .. (subtitle or ""))})

			if not isFirst then
				frame(r,{
					name="Div", colorKey="border", trans=0.5,
					size=UDim2.new(1,0,0,1), pos=UDim2.new(0,0,0,0), z=8,
				})
			end

			if tooltipText and tooltipText ~= "" then
				r.MouseEnter:Connect(function(x, y) showTooltip(tooltipText, x, y) end)
				r.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
				r.MouseLeave:Connect(hideTooltip)
			end

			local textOffset = (iconName and lucide) and (ROW_PAD+28) or ROW_PAD

			if iconName and lucide then
				img(r,{
					name="Icon", img=getLucide(iconName, 20),
					color=accentColor, colorKey=not accentColor and "text" or nil,
					sz=UDim2.new(0,21,0,21), pos=UDim2.new(0,ROW_PAD,0.5,0), anchor=Vector2.new(0,0.5), z=8,
				})
			end

			local titleLbl = lbl(r,{
				name="Title", text=title, font=Enum.Font.BuilderSansMedium, size=14,
				color=accentColor, colorKey=not accentColor and "text" or nil,
				sz=UDim2.new(0.6,0,0,20),
				pos=UDim2.new(0,textOffset,0, subtitle and 8 or 11), z=8,
			})
			titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
			if subtitle then
				local subLbl = lbl(r,{
					name="Sub", text=subtitle, font=Enum.Font.BuilderSans, size=12, colorKey="muted",
					sz=UDim2.new(0.6,0,0,16), pos=UDim2.new(0,textOffset,0,28), z=8,
				})
				subLbl.TextTruncate = Enum.TextTruncate.AtEnd
			end

			r:SetAttribute("TextX", textOffset)
			return r
		end

		local function fitRow(r, ctrl)
			local textX = r:GetAttribute("TextX") or ROW_PAD
			local function apply()
				local w = UDim2.new(1, -(textX + ctrl.Size.X.Offset + ROW_PAD + 10), 0, 0)
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.Size = UDim2.new(w.X.Scale, w.X.Offset, 0, l.Size.Y.Offset) end
				end
			end
			apply()
			ctrl:GetPropertyChangedSignal("Size"):Connect(apply)
		end

		-- greys out a row and puts a "Locked" pill left of its control; returns a function(on) to switch it
		local function makeLockBadge(r, ctrl, fadeTarget)
			fadeTarget = fadeTarget or ctrl
			local pill = frame(r,{
				name="Locked", colorKey="raised", trans=0,
				size=UDim2.new(0,0,0,22), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(1,0.5), z=9,
			})
			pill.AutomaticSize = Enum.AutomaticSize.X
			pill.Visible = false
			rnd(pill,99)
			pad(pill,8,8,0,0)
			inst("UIListLayout",{
				FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder,
				VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0,4),
			}, pill)
			if lucide and getLucide("lock", 12) ~= "" then
				img(pill,{
					name="Ic", img=getLucide("lock", 12), colorKey="muted",
					sz=UDim2.new(0,12,0,12), z=10,
				}).LayoutOrder = 1
			end
			local t = lbl(pill,{
				text="Locked", font=Enum.Font.BuilderSansMedium, size=11, colorKey="muted",
				sz=UDim2.new(0,0,1,0), z=10,
			})
			t.AutomaticSize = Enum.AutomaticSize.X
			t.LayoutOrder = 2

			return function(on)
				pill.Visible = on
				pill.Position = UDim2.new(1, -(ROW_PAD + ctrl.Size.X.Offset + 8), 0.5, 0)
				local fade = on and 0.55 or 0
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.TextTransparency = fade end
				end
				local icon = r:FindFirstChild("Icon")
				if icon then icon.ImageTransparency = fade end
				if fadeTarget:IsA("GuiObject") then fadeTarget.BackgroundTransparency = on and 0.5 or 0 end
				-- keep the title clear of the pill
				local textX = r:GetAttribute("TextX") or ROW_PAD
				local extra = on and ((pill.AbsoluteSize.X > 0 and pill.AbsoluteSize.X or 64) + 8) or 0
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.Size = UDim2.new(1, -(textX + ctrl.Size.X.Offset + ROW_PAD + 10 + extra), 0, l.Size.Y.Offset) end
				end
			end
		end

		local function makeSliderRow(title, iconName, risky, tooltipText, beta)
			local group, isFirst, orderInGroup = getGroup()
			local accentColor = risky and RISKY or beta and BETA or nil
			local r = frame(group,{
				name="SlRow_"..title, colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,60), z=7,
			})
			r.LayoutOrder = orderInGroup
			table.insert(items, {inst=r, group=group, text=string.lower(title)})

			if not isFirst then
				frame(r,{
					name="Div", colorKey="border", trans=0.5,
					size=UDim2.new(1,0,0,1), pos=UDim2.new(0,0,0,0), z=8,
				})
			end

			if tooltipText and tooltipText ~= "" then
				r.MouseEnter:Connect(function(x, y) showTooltip(tooltipText, x, y) end)
				r.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
				r.MouseLeave:Connect(hideTooltip)
			end

			local textOffset = (iconName and lucide) and (ROW_PAD+28) or ROW_PAD

			if iconName and lucide then
				img(r,{
					name="Icon", img=getLucide(iconName, 20),
					color=accentColor, colorKey=not accentColor and "text" or nil,
					sz=UDim2.new(0,21,0,21), pos=UDim2.new(0,ROW_PAD,0,10), z=8,
				})
			end

			lbl(r,{
				text=title, font=Enum.Font.BuilderSansMedium, size=14,
				color=accentColor, colorKey=not accentColor and "text" or nil,
				sz=UDim2.new(1,-(textOffset + ROW_PAD + 62),0,20), pos=UDim2.new(0,textOffset,0,10), z=8,
			}).TextTruncate = Enum.TextTruncate.AtEnd

			return r
		end

		function Tab:AddToggle(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Toggle", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			-- Locked = "reason" (or true): the toggle stays off and turning it on shows the reason instead
			local lockReason = opts.Locked and (typeof(opts.Locked)=="string" and opts.Locked or DEFAULT_LOCK_REASON) or nil
			local flagGuard = opts.Risky and function(proceed) showRiskyConfirm(proceed, nil, typeof(opts.Risky)=="string" and opts.Risky or nil) end
				or opts.Beta and function(proceed) showBetaConfirm(proceed, nil, typeof(opts.Beta)=="string" and opts.Beta or nil) end
				or nil
			local function guard(proceed)
				if lockReason then showLockedNotice(lockReason) return end
				if flagGuard then flagGuard(proceed) else proceed() end
			end
			local ctl = frame(r,{
				name="Ctl", trans=1,
				size=UDim2.new(0,44,0,24), pos=UDim2.new(1,-ROW_PAD,0.5,0), anchor=Vector2.new(1,0.5), z=9,
			})
			inst("UIListLayout",{
				FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder,
				HorizontalAlignment=Enum.HorizontalAlignment.Right, VerticalAlignment=Enum.VerticalAlignment.Center,
				Padding=UDim.new(0,6),
			}, ctl)
			local tog = makeToggle(ctl, (not lockReason) and opts.Default or false, guard)
			tog.frame.LayoutOrder = 2
			tog.frame.ZIndex = 9

			local bindKey = typeof(opts.Keybind) == "EnumItem" and opts.Keybind ~= Enum.KeyCode.Unknown and opts.Keybind or nil
			local bindMode = opts.KeyMode == "Hold" and "Hold" or "Toggle"
			local keyChanged = Instance.new("BindableEvent")
			local chip, chipLbl, dots, bindObj
			local spacer = opts.Keybind == false and not keyboardless

			local function refreshCtl()
				local w = 44
				if dots or spacer then w += 28 end
				if chip then
					if bindKey then
						local txt = bindMode == "Hold" and ("Hold " .. keyName(bindKey)) or keyName(bindKey)
						chipLbl.Text = txt
						local tx = 30
						pcall(function() tx = game:GetService("TextService"):GetTextSize(txt, 11, Enum.Font.BuilderSansMedium, Vector2.new(1000, 20)).X + 14 end)
						chip.Size = UDim2.new(0, tx, 0, 20)
						chip.Visible = true
						w += tx + 6
					else
						chip.Visible = false
					end
				end
				ctl.Size = UDim2.new(0, w, 0, 24)
			end

			if opts.Keybind ~= false and not keyboardless then
				chip = frame(ctl,{name="KeyChip", colorKey="bg", size=UDim2.new(0,30,0,20), z=10})
				chip.LayoutOrder = 1
				rnd(chip, 5)
				brd(chip, "border", 1)
				chipLbl = lbl(chip,{text="", size=11, colorKey="sub", xa=Enum.TextXAlignment.Center, z=11})

				dots = btn(ctl,{name="KeyMenu", text=lucide and "" or "...", size=13, colorKey="raised", tcKey="muted", trans=1, sz=UDim2.new(0,22,0,24), z=10})
				dots.LayoutOrder = 3
				rnd(dots, 6)
				local dotsIc
				if lucide then
					dotsIc = img(dots,{img=getLucide("ellipsis-vertical", 16), colorKey="muted", sz=UDim2.new(0,16,0,16), pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=11})
				end
				dots.MouseEnter:Connect(function()
					tw(dots,{BackgroundTransparency=0, BackgroundColor3=K.border},0.1):Play()
					if dotsIc then tw(dotsIc,{ImageColor3=K.white},0.1):Play() end
				end)
				dots.MouseLeave:Connect(function()
					tw(dots,{BackgroundTransparency=1},0.1):Play()
					if dotsIc then tw(dotsIc,{ImageColor3=K.muted},0.1):Play() end
				end)

				bindObj = {
					title = opts.Title or "Toggle",
					getKey = function() return bindKey end,
					getMode = function() return bindMode end,
					setKey = function(k)
						if k == Enum.KeyCode.Unknown then k = nil end
						bindKey = k
						refreshCtl()
						keyChanged:Fire(k or Enum.KeyCode.Unknown)
					end,
					setMode = function(m)
						bindMode = m == "Hold" and "Hold" or "Toggle"
						refreshCtl()
					end,
					press = function(down)
						if lockReason then return end
						if bindMode == "Hold" then
							if down ~= tog.getState() then tog.request(down) end
						elseif down then
							tog.request(not tog.getState())
						end
					end,
				}
				table.insert(boundToggles, bindObj)
				dots.MouseButton1Click:Connect(function() openKeyPop(bindObj, dots) end)
			end
			if spacer then
				frame(ctl,{name="KeySpace", trans=1, size=UDim2.new(0,22,0,24), z=9}).LayoutOrder = 3
			end
			refreshCtl()
			fitRow(r, ctl)
			local showLock = makeLockBadge(r, ctl, tog.frame)

			if opts.Callback then
				tog.changed:Connect(guarded(opts.Callback))
			end

			local toggleObj = {
				SetKeybind = function(_, key, mode)
					if not bindObj then return end
					if mode then bindObj.setMode(mode) end
					bindObj.setKey(key)
				end,
				GetKeybind = function() return bindKey, bindMode end,
				Keybind = {
					Get = function() return bindKey or Enum.KeyCode.Unknown end,
					Set = function(_, key) if bindObj then bindObj.setKey(key) end end,
					Changed = keyChanged.Event,
				},
				KeyMode = {
					Get = function() return bindMode end,
					Set = function(_, mode) if bindObj then bindObj.setMode(mode) end end,
				},
				Set = function(_, state)
					-- a locked toggle never turns on, not even from a loaded config
					if state and lockReason then return end
					if tog.getState() ~= state then tog.set(state, true) end
					if opts.Callback then
						safeCall(opts.Callback, state)
					end
				end,
				Get = function()
					return tog.getState()
				end,
				Changed = tog.changed,
				Lock = function(_, reason)
					lockReason = typeof(reason)=="string" and reason or DEFAULT_LOCK_REASON
					if tog.getState() then
						tog.set(false, true)
						if opts.Callback then safeCall(opts.Callback, false) end
					end
					showLock(true)
				end,
				Unlock = function()
					lockReason = nil
					showLock(false)
				end,
				IsLocked = function()
					return lockReason ~= nil
				end,
			}
			if lockReason then showLock(true) end
			table.insert(allToggles, toggleObj)
			return toggleObj
		end

		function Tab:AddSlider(opts)
			opts = opts or {}
			local r = makeSliderRow(opts.Title or "Slider", opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			local sl = makeSlider(r, opts.Min or 0, opts.Max or 100, opts.Default or 0)
			sl.frame.Position = UDim2.new(0,ROW_PAD,0,30)
			sl.frame.Size     = UDim2.new(1,-ROW_PAD*2,sl.frame.Size.Y.Scale,sl.frame.Size.Y.Offset)
			sl.frame.ZIndex   = 8

			local initVal = opts.Default or opts.Min or 0
			local valLbl = lbl(r,{
				text=tostring(math.round(initVal)),
				font=Enum.Font.BuilderSansBold, size=13, colorKey="white",
				sz=UDim2.new(0,55,0,20),
				pos=UDim2.new(1,-ROW_PAD,0,8), anchor=Vector2.new(1,0),
				xa=Enum.TextXAlignment.Right, z=9,
			})
			local shown = valLbl.Text
			sl.changed:Connect(function(v)
				local s = tostring(math.round(v))
				if s ~= shown then shown = s; valLbl.Text = s end
			end)

			if opts.Callback then
				sl.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, value)
					sl.setValue(value)
				end,
				Get = function()
					return sl.getValue()
				end,
				Changed = sl.changed,
			}
		end

		function Tab:AddButton(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Button", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local btnText = opts.ButtonText or opts.Text or "Execute"
			local bW = 70
			pcall(function() bW = math.max(70, game:GetService("TextService"):GetTextSize(btnText, 12, Enum.Font.BuilderSansMedium, Vector2.new(1000, 30)).X + 24) end)

			local ab = btn(r,{
				text=btnText, font=Enum.Font.BuilderSansMedium, size=12,
				colorKey="bg", tcKey="white",
				sz=UDim2.new(0,bW,0,28), pos=UDim2.new(1,-ROW_PAD,0.5,0), anchor=Vector2.new(1,0.5), z=9,
			})
			rnd(ab,6)
			brd(ab,"border",1)
			fitRow(r, ab)

			ab.MouseEnter:Connect(function()
				ab:SetAttribute("Hovered", true)
				tw(ab,{BackgroundColor3=K.border},0.1):Play()
			end)
			ab.MouseLeave:Connect(function()
				ab:SetAttribute("Hovered", false)
				tw(ab,{BackgroundColor3=K.bg},0.1):Play()
			end)
			local function fireButton()
				if opts.Callback then safeCall(opts.Callback) end
				tw(ab,{BackgroundColor3=K.white,TextColor3=K.black},0.08):Play()
				task.delay(0.16,function()
					tw(ab,{BackgroundColor3=K.bg,TextColor3=K.white},0.12):Play()
				end)
			end
			local lockReason = opts.Locked and (typeof(opts.Locked)=="string" and opts.Locked or DEFAULT_LOCK_REASON) or nil
			local showLock = makeLockBadge(r, ab)
			if lockReason then showLock(true) end
			ab.MouseButton1Click:Connect(function()
				if lockReason then
					showLockedNotice(lockReason)
				elseif opts.Risky then
					showRiskyConfirm(fireButton, nil, typeof(opts.Risky)=="string" and opts.Risky or nil)
				elseif opts.Beta then
					showBetaConfirm(fireButton, nil, typeof(opts.Beta)=="string" and opts.Beta or nil)
				else
					fireButton()
				end
			end)

			return ab
		end

		function Tab:AddLabel(text, iconName)
			endGroup()
			rowCounter = rowCounter + 1
			local r = frame(scroll,{
				name="LblRow", colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,34), z=7,
			})
			r.LayoutOrder = rowCounter
			table.insert(items, {inst=r, text=string.lower(text or "")})

			local textOffset = (iconName and lucide) and 28 or 0

			if iconName and lucide then
				img(r,{
					name="Icon", img=getLucide(iconName, 18),
					colorKey="sub", sz=UDim2.new(0,19,0,19), pos=UDim2.new(0,0,0.5,0), anchor=Vector2.new(0,0.5), z=8,
				})
			end

			local l = lbl(r,{
				text=text or "", font=Enum.Font.BuilderSans, size=13, colorKey="sub",
				sz=UDim2.new(1,0,1,0), pos=UDim2.new(0,textOffset,0,0), z=8,
			})

			frame(r,{
				name="Div", colorKey="border", trans=0.45,
				size=UDim2.new(1,0,0,1),
				pos=UDim2.new(0,0,1,-1), z=8,
			})

			local shown = l.Text
			return {
				Set = function(_, newText)
					if newText ~= shown then shown = newText; l.Text = newText end
				end,
				Get = function() return l.Text end,
			}
		end

		function Tab:AddConsole(opts)
			opts = opts or {}
			endGroup()
			rowCounter = rowCounter + 1

			local h = opts.Height or 140
			local titleH = opts.Title and 24 or 0

			local wrap = frame(scroll,{
				name="ConsoleRow", colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,h+titleH+ROW_PAD), z=7,
			})
			wrap.LayoutOrder = rowCounter

			if opts.Title then
				lbl(wrap,{
					text=opts.Title, font=Enum.Font.BuilderSansMedium, size=13, colorKey="text",
					sz=UDim2.new(1,0,0,18), pos=UDim2.new(0,0,0,0), z=8,
				})
			end

			local box = frame(wrap,{
				name="Box", colorKey="raised", clip=true,
				size=UDim2.new(1,0,0,h), pos=UDim2.new(0,0,0,titleH), z=8,
			})
			rnd(box,8)
			brd(box,"border",1)

			local out = inst("ScrollingFrame",{
				Name="Out", BackgroundTransparency=1, BorderSizePixel=0,
				Size=UDim2.new(1,-16,1,-12), Position=UDim2.new(0,8,0,6),
				CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y,
				ScrollBarThickness=4, ScrollBarImageColor3=K.border,
				ZIndex=9,
			}, box)

			local textLbl = lbl(out,{
				text=opts.Text or "", font=Enum.Font.Code, size=12, colorKey="sub", wrap=true,
				sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=10,
				xa=Enum.TextXAlignment.Left, ya=Enum.TextYAlignment.Top,
			})
			textLbl.AutomaticSize = Enum.AutomaticSize.Y

			frame(wrap,{
				name="Div", colorKey="border", trans=0.45,
				size=UDim2.new(1,0,0,1), pos=UDim2.new(0,0,1,-1), z=8,
			})

			local maxLines = opts.MaxLines or 300
			local lines = opts.Text and opts.Text ~= "" and string.split(opts.Text, "\n") or {}

			-- many writes in one frame only rebuild the text once
			local redrawQueued = false
			local function redraw()
				if redrawQueued then return end
				redrawQueued = true
				task.defer(function()
					redrawQueued = false
					textLbl.Text = table.concat(lines, "\n")
					task.defer(function()
						out.CanvasPosition = Vector2.new(0, math.max(0, textLbl.AbsoluteSize.Y - out.AbsoluteSize.Y))
					end)
				end)
			end

			return {
				Write = function(_, line)
					table.insert(lines, tostring(line))
					while #lines > maxLines do table.remove(lines, 1) end
					redraw()
				end,
				Set = function(_, newText)
					lines = newText ~= "" and string.split(tostring(newText), "\n") or {}
					redraw()
				end,
				Get = function() return table.concat(lines, "\n") end,
				Clear = function() lines = {}; redraw() end,
			}
		end

		function Tab:AddDropdown(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Dropdown", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local onOpenStart = function()
				for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
			end

			local optionsList = opts.Options or opts.List or {"Option 1"}
			local dd = makeDropdown(r, optionsList, opts.Default or 1, onOpenStart)
			dd.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			dd.frame.AnchorPoint = Vector2.new(1,0.5)
			dd.frame.ZIndex = 10
			fitRow(r, dd.frame)

			table.insert(allDropdownClosers, dd.close)

			if opts.Callback then
				dd.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, val) dd.setValue(val) end,
				Get = function() return dd.getValue() end,
				SetOptions = function(_, newOpts) dd.setOptions(newOpts) end,
				Refresh = function(_, newOpts) dd.setOptions(newOpts) end,
				Changed = dd.changed,
			}
		end

		function Tab:AddMultiDropdown(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Multi Dropdown", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local onOpenStart = function()
				for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
			end

			local optionsList = opts.Options or opts.List or {"Option 1"}
			local dd = makeMultiDropdown(r, optionsList, opts.Default or {}, onOpenStart)
			dd.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			dd.frame.AnchorPoint = Vector2.new(1,0.5)
			dd.frame.ZIndex = 10
			fitRow(r, dd.frame)

			table.insert(allDropdownClosers, dd.close)

			if opts.Callback then
				dd.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, val) dd.setValue(val) end,
				Get = function() return dd.getValue() end,
				SetOptions = function(_, newOpts) dd.setOptions(newOpts) end,
				Refresh = function(_, newOpts) dd.setOptions(newOpts) end,
				Changed = dd.changed,
			}
		end

		function Tab:AddTextBox(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Input", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local tb = makeTextBox(r, opts.Placeholder, opts.Default)
			tb.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			tb.frame.AnchorPoint = Vector2.new(1,0.5)
			tb.frame.ZIndex = 10
			fitRow(r, tb.frame)

			if opts.Callback then
				tb.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, text) tb.setText(text) end,
				Get = function() return tb.getText() end,
				Changed = tb.changed,
			}
		end

		function Tab:AddColorPicker(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Color Picker", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			
			local defaultColor = opts.Default or Color3.fromRGB(255,255,255)
			if type(opts.Default) == "string" then
				pcall(function() defaultColor = Color3.fromHex(opts.Default) end)
			end

			local onOpenStart = function()
				for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
			end

			local cp = makeColorPicker(r, defaultColor, onOpenStart)
			cp.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			cp.frame.AnchorPoint = Vector2.new(1,0.5)
			cp.frame.ZIndex = 10
			fitRow(r, cp.frame)

			table.insert(allDropdownClosers, cp.close)

			if opts.Callback then
				cp.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, color) cp.setValue(color) end,
				Get = function() return cp.getValue() end,
				Changed = cp.changed,
			}
		end

		function Tab:AddKeybind(opts)
			opts = opts or {}
			local currentKey = opts.Default or Enum.KeyCode.Unknown
			local r = makeRow(opts.Title or "Keybind", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			local changedEvent = Instance.new("BindableEvent")

			-- KeyCode or MouseButton3 (mouse 4/5 dont fire)
			local function keyLabel(key)
				if key == Enum.KeyCode.Unknown then return "None" end
				if key == Enum.UserInputType.MouseButton3 then return "Mouse3" end
				return key.Name
			end
			local function matches(inp)
				if currentKey == Enum.KeyCode.Unknown then return false end
				if currentKey == Enum.UserInputType.MouseButton3 then
					return inp.UserInputType == Enum.UserInputType.MouseButton3
				end
				return inp.KeyCode == currentKey
			end

			local keyBtn = btn(r,{
				text = keyLabel(currentKey),
				font=Enum.Font.BuilderSansMedium, size=13,
				colorKey="bg", tcKey="sub",
				sz=UDim2.new(0,90,0,28),
				pos=UDim2.new(1,-ROW_PAD,0.5,0), anchor=Vector2.new(1,0.5), z=10,
			})
			rnd(keyBtn,6)
			brd(keyBtn,"border",1)
			fitRow(r, keyBtn)

			local listening = false
			keyBtn.MouseButton1Click:Connect(function()
				listening = true
				keyBtn.Text = "..."
				keyBtn:SetAttribute("Hovered", true)
				tw(keyBtn,{BackgroundColor3=K.border},0.1):Play()
			end)

			bind(UIS.InputBegan, function(inp, gpe)
				if not listening then
					if matches(inp) and not UIS:GetFocusedTextBox() and opts.Callback then
						if opts.Risky then
							showRiskyConfirm(function() safeCall(opts.Callback) end, nil, typeof(opts.Risky)=="string" and opts.Risky or nil)
						elseif opts.Beta then
							showBetaConfirm(function() safeCall(opts.Callback) end, nil, typeof(opts.Beta)=="string" and opts.Beta or nil)
						else
							safeCall(opts.Callback)
						end
					end
					return
				end
				local isMiddle = inp.UserInputType == Enum.UserInputType.MouseButton3
				if inp.KeyCode ~= Enum.KeyCode.Unknown or isMiddle then
					if inp.KeyCode == Enum.KeyCode.Escape then
						currentKey = Enum.KeyCode.Unknown
					elseif isMiddle then
						currentKey = Enum.UserInputType.MouseButton3
					else
						currentKey = inp.KeyCode
					end
					keyBtn.Text = keyLabel(currentKey)
					listening = false
					keyBtn:SetAttribute("Hovered", false)
					tw(keyBtn,{BackgroundColor3=K.bg},0.1):Play()
					changedEvent:Fire(currentKey)
				end
			end)

			return {
				Set = function(_, key)
					currentKey = key
					keyBtn.Text = keyLabel(key)
					changedEvent:Fire(currentKey)
				end,
				Get = function() return currentKey end,
				Changed = changedEvent.Event,
			}
		end

		function Tab:AddSeparator()
			endGroup()
			rowCounter = rowCounter + 1
			local r = frame(scroll,{
				name="Sep", colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,12), z=7,
			})
			r.LayoutOrder = rowCounter
		end

		-- dropdown for the minimize key
		function Tab:AddToggleKey(opts)
			opts = opts or {}
			local keys = opts.Keys or {
				"RightShift", "LeftShift", "RightControl", "LeftControl", "RightAlt", "LeftAlt",
				"Insert", "Delete", "Home", "End", "PageUp", "PageDown",
				"F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12",
			}
			local current = (toggleKey and toggleKey.Name) or keys[1]
			local present = false
			for _, k in ipairs(keys) do if k == current then present = true break end end
			if not present then table.insert(keys, 1, current) end
			return self:AddDropdown({
				Title    = opts.Title or "UI Toggle Key",
				Subtitle = opts.Subtitle,
				Icon     = opts.Icon or "keyboard",
				Options  = keys,
				Default  = current,
				Callback = function(sel)
					local ok, key = pcall(function() return Enum.KeyCode[sel] end)
					if ok and key then
						setToggleKey(key)
						if opts.Callback then safeCall(opts.Callback, key) end
					end
				end,
			})
		end

		-- toggle to hide the floating "Open <Title>" button shown when minimized (off by default, locked on mobile)
		function Tab:AddOpenButtonToggle(opts)
			opts = opts or {}
			local lockMsg = requireOpenButton and (opts.Locked or "Mobile devices need the on-screen menu button because there is no keyboard toggle key.") or opts.Locked
			if not requireOpenButton and opts.Default ~= nil then
				setShowOpenButton(not opts.Default)
			elseif requireOpenButton then
				setShowOpenButton(true)
			end
			local userCb = opts.Callback
			local syncing = false
			local toggleOpts = {
				Title    = opts.Title or "Hide On-Screen Menu Button",
				Subtitle = opts.Subtitle or "Hide the floating button when minimized (menu key only)",
				Icon     = opts.Icon or "eye-off",
				Default  = not showOpenButton,
				Locked   = lockMsg,
				Keybind  = opts.Keybind ~= nil and opts.Keybind or false,
				KeyMode  = opts.KeyMode,
				Tooltip  = opts.Tooltip,
				Callback = function(hidden)
					if syncing then return end
					setShowOpenButton(not hidden)
					if hidden and not requireOpenButton and not tornDown then
						Window:Notify({
							Title = TITLE,
							Text = toggleKey and ("Open button hidden - press " .. toggleKey.Name .. " to toggle the menu") or "Open button hidden - set a UI Toggle Key to reopen the menu",
							Icon = "eye-off",
							Duration = 3,
						})
					end
					if userCb then safeCall(userCb, hidden) end
				end,
			}
			local tgl = self:AddToggle(toggleOpts)
			table.insert(openButtonListeners, function(shown)
				local hidden = not shown
				if tgl:Get() ~= hidden then
					syncing = true
					tgl:Set(hidden)
					syncing = false
				end
			end)
			return tgl
		end

		return Tab
	end

	local notifContainer = frame(sg,{
		name="NotifContainer", color=K.bg, trans=1,
		size=UDim2.new(0, 280, 1, 0), pos=UDim2.new(1, -296, 0, 0), z=50,
		clip=false
	})
	
	local notifLayout = inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Vertical,
		HorizontalAlignment=Enum.HorizontalAlignment.Right,
		VerticalAlignment=Enum.VerticalAlignment.Top,
		SortOrder=Enum.SortOrder.LayoutOrder,
		Padding=UDim.new(0, 8),
	}, notifContainer)
	pad(notifContainer, 0, 0, 24, 0)

	local notifCount = 0

	local muteUntil = 0
	function Window:MuteNotifications(seconds)
		muteUntil = math.max(muteUntil, os.clock() + (seconds or 1))
	end

	function Window:Notify(opts)
		opts = opts or {}
		if os.clock() < muteUntil and not opts.Force and opts.Title ~= "Config" then return end
		local duration = opts.Duration or 3
		local hasTitle = opts.Title and opts.Title ~= ""
		local hasText  = opts.Text  and opts.Text  ~= ""
		local NOTIF_H  = (hasTitle and hasText) and 68 or 46

		if not hasTitle and not hasText then return end

		notifCount = notifCount + 1

		local nf = inst("Frame", {
			Name                   = "NF_" .. notifCount,
			BackgroundTransparency = 1,
			Size                   = UDim2.new(1, 0, 0, 0),
			ClipsDescendants       = false,
			ZIndex                 = 51,
			LayoutOrder            = notifCount,
		}, notifContainer)

		local outerGlow = inst("Frame", {
			Name                   = "OuterGlow",
			BackgroundColor3       = K.white,
			BackgroundTransparency = 1,
			Size                   = UDim2.new(1, 10, 0, NOTIF_H + 10),
			Position               = UDim2.new(0, 23, 0, -5),
			BorderSizePixel        = 0,
			ZIndex                 = 50,
		}, nf)
		rnd(outerGlow, 14)
		registerThemeUpdater(function() outerGlow.BackgroundColor3 = K.white end, outerGlow)

		local card = inst("CanvasGroup", {
			Name                   = "Card",
			BackgroundColor3       = K.bg,
			BackgroundTransparency = 0,
			GroupTransparency      = 1,
			Size                   = UDim2.new(1, 0, 0, NOTIF_H),
			Position               = UDim2.new(0, 28, 0, 0),
			ClipsDescendants       = true,
			ZIndex                 = 52,
		}, nf)
		rnd(card, 10)
		registerThemeUpdater(function() card.BackgroundColor3 = K.bg end, card)

		local stroke = inst("UIStroke", {
			Color               = K.borderHi,
			Thickness           = 1,
			Transparency        = 0.25,
			ApplyStrokeMode     = Enum.ApplyStrokeMode.Border,
		}, card)
		registerThemeUpdater(function() stroke.Color = K.borderHi end, stroke)

		local cardScale = inst("UIScale", {Scale = 0.94}, card)

		local accent = inst("Frame", {
			Name            = "Accent",
			BackgroundColor3 = K.white,
			BorderSizePixel  = 0,
			Size             = UDim2.new(0, 3, 1, 0),
			ZIndex           = 54,
		}, card)
		rnd(accent, 2)
		registerThemeUpdater(function() accent.BackgroundColor3 = K.white end, accent)

		local iconLoaded = opts.Icon and lucide and getLucide(opts.Icon, 18) ~= ""
		local txtX = iconLoaded and 54 or 14

		if iconLoaded then
			local iconBox = inst("Frame", {
				Name             = "IconBox",
				BackgroundColor3 = K.raised,
				BorderSizePixel  = 0,
				Size             = UDim2.new(0, 32, 0, 32),
				Position         = UDim2.new(0, 12, 0.5, 0),
				AnchorPoint      = Vector2.new(0, 0.5),
				ZIndex           = 54,
			}, card)
			rnd(iconBox, 7)
			registerThemeUpdater(function() iconBox.BackgroundColor3 = K.raised end, iconBox)
			img(iconBox, {
				name="Ic", img=getLucide(opts.Icon, 18),
				colorKey="white",
				sz=UDim2.new(0, 16, 0, 16),
				pos=UDim2.new(0.5, 0, 0.5, 0), anchor=Vector2.new(0.5, 0.5), z=55,
			})
		end

		if hasTitle and hasText then
			local tl = inst("TextLabel", {
				BackgroundTransparency = 1,
				Text           = opts.Title,
				TextColor3     = K.text,
				Font           = Enum.Font.BuilderSansBold,
				TextSize       = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextTruncate   = Enum.TextTruncate.AtEnd,
				Size           = UDim2.new(1, -txtX - 34, 0, 18),
				Position       = UDim2.new(0, txtX, 0, 10),
				ZIndex         = 53,
			}, card)
			registerThemeUpdater(function() tl.TextColor3 = K.text end, tl)

			local sl = inst("TextLabel", {
				BackgroundTransparency = 1,
				Text           = opts.Text,
				TextColor3     = K.muted,
				Font           = Enum.Font.BuilderSansMedium,
				TextSize       = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextWrapped    = true,
				Size           = UDim2.new(1, -txtX - 34, 0, 28),
				Position       = UDim2.new(0, txtX, 0, 30),
				ZIndex         = 53,
			}, card)
			registerThemeUpdater(function() sl.TextColor3 = K.muted end, sl)
		else
			local single = inst("TextLabel", {
				BackgroundTransparency = 1,
				Text           = hasTitle and opts.Title or opts.Text,
				TextColor3     = K.text,
				Font           = Enum.Font.BuilderSansBold,
				TextSize       = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextWrapped    = true,
				Size           = UDim2.new(1, -txtX - 34, 1, 0),
				Position       = UDim2.new(0, txtX, 0, 0),
				ZIndex         = 53,
			}, card)
			registerThemeUpdater(function() single.TextColor3 = K.text end, single)
		end

		local xBtn = inst("TextButton", {
			Name                   = "X",
			BackgroundTransparency = 1,
			Text                   = "×",
			TextColor3             = K.sub,
			Font                   = Enum.Font.BuilderSansBold,
			TextSize               = 18,
			Size                   = UDim2.new(0, 26, 0, 26),
			Position               = UDim2.new(1, -30, 0, 4),
			AutoButtonColor        = false,
			ZIndex                 = 55,
		}, card)
		registerThemeUpdater(function() xBtn.TextColor3 = K.sub end, xBtn)
		xBtn.MouseEnter:Connect(function() tw(xBtn, {TextColor3=K.text}, 0.08):Play() end)
		xBtn.MouseLeave:Connect(function() tw(xBtn, {TextColor3=K.sub}, 0.08):Play() end)

		tw(nf, {Size=UDim2.new(1, 0, 0, NOTIF_H)}, 0.22, Enum.EasingStyle.Quint):Play()
		tw(card, {GroupTransparency=0, Position=UDim2.new(0, 0, 0, 0)}, 0.24, Enum.EasingStyle.Quint):Play()
		tw(outerGlow, {BackgroundTransparency=0.93, Position=UDim2.new(0, -5, 0, -5)}, 0.24, Enum.EasingStyle.Quint):Play()
		tw(cardScale, {Scale=1}, 0.28, Enum.EasingStyle.Back):Play()

		local dismissed = false
		local function dismiss()
			if dismissed then return end
			dismissed = true
			xBtn.Active = false

			local fadeOut = tw(card, {GroupTransparency=1, Position=UDim2.new(0, 34, 0, 0)}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			fadeOut:Play()
			tw(outerGlow, {BackgroundTransparency=1, Position=UDim2.new(0, 29, 0, -5)}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In):Play()
			tw(cardScale, {Scale=0.92}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In):Play()

			fadeOut.Completed:Connect(function()
				card.Visible = false
				outerGlow.Visible = false
				nf.ClipsDescendants = true
				local shrink = tw(nf, {Size=UDim2.new(1, 0, 0, 0)}, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				shrink:Play()
				shrink.Completed:Connect(function() nf:Destroy() end)
			end)
		end

		xBtn.MouseButton1Click:Connect(dismiss)
		task.delay(duration, dismiss)
	end

	function Window:Destroy()
		if win:GetAttribute("Closing") then return end
		win:SetAttribute("Closing", true)
		teardown()

		local winScale = Instance.new("UIScale")
		winScale.Scale = 1
		winScale.Parent = win

		local t = tw(winScale, {Scale = 0}, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t:Play()

		pcall(function()
			tw(outerGlow, {BackgroundTransparency = 1}, 0.15):Play()
		end)

		task.delay(0.25, function()
			sg:Destroy()
		end)
	end


	-- some executors break the intro tweens, force the reveal
	local revealed = false
	local function reveal()
		if revealed then return end
		revealed = true
		if not userResized then win.Size = UDim2.new(0, WIN_W, 0, WIN_H) end
		titlebar.Visible = true
		body.Visible = true
		cursorSink.Visible = true
		pcall(function() tw(body,{BackgroundTransparency=0},0.28):Play() end)
		pcall(function() tw(contentArea,{BackgroundTransparency=0},0.28):Play() end)
		if sidebar then pcall(function() tw(sidebar,{BackgroundTransparency=0},0.28):Play() end) end
		pcall(function()
			for _,d in ipairs(loadLayer:GetDescendants()) do
				if d:IsA("TextLabel") then tw(d,{TextTransparency=1},0.2):Play()
				elseif d:IsA("ImageLabel") then tw(d,{ImageTransparency=1},0.2):Play()
				elseif d:IsA("Frame") then tw(d,{BackgroundTransparency=1},0.2):Play() end
			end
			tw(loadLayer,{BackgroundTransparency=1},0.22):Play()
		end)
		task.delay(0.3, function() pcall(function() loadLayer:Destroy() end) end)
	end

	task.spawn(function()
		local ok = pcall(function()
			task.wait(0.05)
			if not userResized then
				introTween = tw(win,{Size=UDim2.new(0,WIN_W,0,WIN_H)},0.38,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
				introTween:Play()
			end
			task.wait(0.28)

			logoImg.Position=UDim2.new(0.5,0,0.5,10)
			tw(logoImg,{ImageTransparency=0,Position=UDim2.new(0.5,0,0.5,0)},0.44,Enum.EasingStyle.Quint):Play()
			tw(logoScale,{Scale=1},0.5,Enum.EasingStyle.Back,Enum.EasingDirection.Out):Play()

			task.delay(0.5,function()
				pcall(function() tw(loadSub,{TextTransparency=0},0.4):Play() end)
			end)

			local shimAt=0.9
			task.delay(shimAt,function()
				pcall(function()
					shimF.BackgroundTransparency=0
					local t0,dur=os.clock(),0.55
					local conn
					conn=RunService.Heartbeat:Connect(function()
						local t=math.min((os.clock()-t0)/dur,1)
						local e=t<.5 and 2*t*t or -1+(4-2*t)*t
						shimG.Offset=Vector2.new(-1+e*2,(-1+e*2)*0.4)
						if t>=1 then conn:Disconnect(); shimF.BackgroundTransparency=1 end
					end)
				end)
			end)

			task.delay(shimAt+0.72, reveal)
		end)
		if not ok then reveal() end
	end)

	task.delay(2.2, reveal)

	local HttpService = game:GetService("HttpService")
	local files = isfolder and makefolder and writefile and readfile and isfile

	local function ensureFolder(dir)
		if not files then return end
		local built
		for _, part in ipairs(string.split(dir, "/")) do
			built = built and (built .. "/" .. part) or part
			if not isfolder(built) then pcall(makefolder, built) end
		end
	end

	local function pack(value)
		local t = typeof(value)
		if t == "EnumItem" then
			return { kind = "Enum", enum = tostring(value.EnumType), name = value.Name }
		elseif t == "Color3" then
			return { kind = "Color3", rgb = { value.R, value.G, value.B } }
		end
		return { kind = "Raw", value = value }
	end

	local function unpack(stored)
		if type(stored) ~= "table" then return stored, true end
		if stored.kind == "Enum" then
			local enum = Enum[stored.enum]
			return enum and enum[stored.name], enum ~= nil
		elseif stored.kind == "Color3" then
			local c = stored.rgb
			return Color3.new(c[1], c[2], c[3]), true
		end
		return stored.value, true
	end

	Window.ConfigManager = {}
	local ConfigManager = Window.ConfigManager
	ConfigManager.Folder = "VantixUI_Configs"

	function ConfigManager:SetFolder(name)
		self.Folder = name
		ensureFolder(name)
	end

	function ConfigManager:GetConfigs()
		local list = {}
		if files and listfiles and isfolder(self.Folder) then
			local ok, entries = pcall(listfiles, self.Folder)
			if ok and entries then
				for _, file in ipairs(entries) do
					local name = file:match("([^/\\]+)%.json$")
					if name then list[#list + 1] = name end
				end
			end
		end
		return list
	end

	function ConfigManager:DeleteConfig(name)
		local path = self.Folder .. "/" .. name .. ".json"
		if files and isfile(path) and delfile then pcall(delfile, path) end
	end

	function ConfigManager:CreateConfig(configName)
		local config = { Name = configName, Elements = {} }

		function config:RegisterElement(id, element)
			self.Elements[id] = element
			if type(element) == "table" and type(element.Keybind) == "table" then
				self.Elements[id .. "#key"] = element.Keybind
				if type(element.KeyMode) == "table" then self.Elements[id .. "#mode"] = element.KeyMode end
			end
		end

		function config:Save()
			if not files then return false end
			local data = {}
			for id, el in pairs(self.Elements) do
				if el and el.Get then data[id] = pack(el:Get()) end
			end
			ensureFolder(ConfigManager.Folder)
			return (pcall(writefile, ConfigManager.Folder .. "/" .. self.Name .. ".json", HttpService:JSONEncode(data)))
		end

		function config:Load()
			local path = ConfigManager.Folder .. "/" .. self.Name .. ".json"
			if not (files and isfile(path)) then return false end
			local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
			if not ok or type(data) ~= "table" then return false end
			Window:MuteNotifications(1)
			for id, stored in pairs(data) do
				local el = self.Elements[id]
				if el and el.Set then
					local okv, value, valid = pcall(unpack, stored)
					if okv and valid then pcall(el.Set, el, value) end
				end
			end
			Window:MuteNotifications(0.6)
			return true
		end

		return config
	end

	function ConfigManager:GetLast()
		if not files then return nil end
		local path = self.Folder .. "/_last.txt"
		if not isfile(path) then return nil end
		local ok, name = pcall(readfile, path)
		if ok and type(name) == "string" and name ~= "" then return name end
		return nil
	end

	function ConfigManager:SetLast(name)
		if not files then return end
		ensureFolder(self.Folder)
		pcall(writefile, self.Folder .. "/_last.txt", tostring(name))
	end

	function ConfigManager:UseLast(cfg)
		local last = self:GetLast()
		if last and files and isfile(self.Folder .. "/" .. last .. ".json") then cfg.Name = last end
		return cfg.Name
	end

	function ConfigManager:AddConfigSection(tab, cfg, opts)
		opts = opts or {}
		local manager = self
		local function note(text)
			if opts.Notify then safeCall(opts.Notify, text) return end
			Window:Notify({Title = "Config", Text = text, Icon = "save", Duration = 2, Force = true})
		end
		local function load()
			if opts.Load then
				local ok, res = pcall(opts.Load)
				return ok and res
			end
			return cfg:Load()
		end
		local function configs()
			local names = {}
			for _, n in ipairs(manager:GetConfigs()) do
				if not (opts.Exclude and n:match(opts.Exclude)) then names[#names + 1] = n end
			end
			return names
		end
		local function list()
			local names = configs()
			local found = false
			for _, n in ipairs(names) do if n == cfg.Name then found = true break end end
			if not found then table.insert(names, 1, cfg.Name) end
			return names
		end

		local dd = tab:AddDropdown({
			Title = opts.Title or "Config",
			Subtitle = "The last loaded one loads on start",
			Icon = "folder",
			Options = list(),
			Default = cfg.Name,
			Callback = function(name)
				if name == "" or name == cfg.Name then return end
				cfg.Name = name
				manager:SetLast(name)
				note(load() and ("Loaded " .. name) or (name .. " has no saved settings yet"))
			end,
		})
		local nameBox = tab:AddTextBox({Title = "New Config", Icon = "file-plus", Placeholder = "Name..."})
		tab:AddButton({
			Title = "Create Config",
			Subtitle = "Saves the current settings under the new name",
			Icon = "plus",
			Text = "Create",
			Callback = function()
				local n = (tostring(nameBox:Get() or ""):gsub("[^%w%-_ ]", ""))
				n = n:match("^%s*(.-)%s*$")
				if n == "" then note("Enter a name first") return end
				cfg.Name = n
				cfg:Save()
				manager:SetLast(n)
				nameBox:Set("")
				dd:SetOptions(list())
				dd:Set(n)
				note("Created " .. n)
			end,
		})
		tab:AddButton({
			Title = "Delete Config",
			Subtitle = "Deletes the selected config",
			Icon = "trash-2",
			Text = "Delete",
			Callback = function()
				local names = configs()
				if #names <= 1 then note("The last config can't be deleted") return end
				local old = cfg.Name
				manager:DeleteConfig(old)
				local nxt = configs()[1]
				cfg.Name = nxt
				manager:SetLast(nxt)
				load()
				dd:SetOptions(list())
				dd:Set(nxt)
				note("Deleted " .. old)
			end,
		})
		return dd
	end

	function Window:SetTheme(name)
		setTheme(name)
	end

	function Window:GetTheme()
		return activeThemeName
	end

	function Window:Minimize()
		doMinimize()
	end

	function Window:Restore()
		doRestore()
	end

	function Window:Toggle()
		if minimized then doRestore() else doMinimize() end
	end

	function Window:IsMinimized()
		return minimized
	end

	-- nil = no hotkey
	function Window:SetToggleKey(key)
		setToggleKey(key)
	end

	function Window:GetToggleKey()
		return toggleKey
	end

	function Window:SetShowOpenButton(enabled)
		setShowOpenButton(enabled)
	end

	function Window:GetShowOpenButton()
		return showOpenButton
	end

	return Window
end

-- panel rows get set on a timer, mostly with the same value
local function textSetter(label)
	local shown = label.Text
	return function(_, v)
		v = tostring(v)
		if v ~= shown then
			shown = v
			label.Text = v
		end
	end
end

function VantixUI:CreateNewWindow(config)
	config = config or {}
	local width = (config.Size and config.Size[1]) or 300
	local title = config.Title or "Panel"
	local minimizable = config.Minimizable == true
	local panelLayout = config.Layout == "Horizontal" and "Horizontal" or "Vertical"

	-- gethui -> cloneref(CoreGui) -> CoreGui
	local parent = CoreGui
	pcall(function()
		if typeof(gethui) == "function" then
			parent = gethui()
		elseif typeof(cloneref) == "function" then
			parent = cloneref(CoreGui)
		end
	end)

	local sg = inst("ScreenGui", {
		Name = randomName(), ResetOnSpawn = false,
		IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 998,
	}, parent)
	VantixPanels[#VantixPanels + 1] = sg

	local card = frame(sg, {
		name = "Card", trans = 1,
		size = UDim2.new(0, width, 0, 0),
		pos = config.Position or UDim2.new(1, -18 - width, 0, 88),
		z = 2,
	})
	card.AutomaticSize = Enum.AutomaticSize.Y

	local cardScale = inst("UIScale", { Scale = 0.94 }, card)
	tw(cardScale, { Scale = 1 }, 0.28, Enum.EasingStyle.Back):Play()

	local glow = frame(card, {
		name = "OuterGlow", colorKey = "white", trans = 1,
		size = UDim2.new(1, 10, 1, 10), pos = UDim2.new(0, -5, 0, -5), z = 1,
	})
	rnd(glow, 14)
	tw(glow, { BackgroundTransparency = 0.93 }, 0.22, Enum.EasingStyle.Quint):Play()

	local panel = inst("CanvasGroup", {
		Name = "Panel", BackgroundColor3 = K.bg, GroupTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0), ZIndex = 2,
	}, card)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	brd(panel, "border", 1)
	rnd(panel, CORNER)
	registerThemeUpdater(function() panel.BackgroundColor3 = K.bg end, panel)
	inst("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, panel)
	tw(panel, { GroupTransparency = 0 }, 0.22, Enum.EasingStyle.Quint):Play()

	local header = frame(panel, { name = "Header", colorKey = "surface", size = UDim2.new(1, 0, 0, 38), z = 3 })
	rnd(header, CORNER)
	local headerGlint = inst("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.82),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(K.white),
	}, header)
	registerThemeUpdater(function()
		headerGlint.Color = ColorSequence.new(K.white)
	end, headerGlint)
	frame(header, {
		name = "Accent", colorKey = "white",
		size = UDim2.new(1, 0, 0, 2), pos = UDim2.new(0, 0, 1, -2), z = 4,
	})
	local titleLbl = lbl(header, {
		text = title, font = Enum.Font.BuilderSansBold, size = 14,
		sz = UDim2.new(1, minimizable and -86 or -54, 1, 0), pos = UDim2.new(0, 14, 0, 0),
	})

	header.MouseEnter:Connect(function() tw(header, { BackgroundColor3 = K.border }, 0.12):Play() end)
	header.MouseLeave:Connect(function() tw(header, { BackgroundColor3 = K.surface }, 0.12):Play() end)

	local closeBtn = btn(header, {
		name = "Close", colorKey = "raised", trans = 1,
		sz = UDim2.new(0, 28, 0, 28), pos = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 5,
	})
	rnd(closeBtn, 6)
	local closeIc = img(closeBtn, {
		name = "Icon", img = getLucide("x", 16), colorKey = "sub",
		sz = UDim2.new(0, 16, 0, 16), pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 6,
	})
	local closeTxt
	if not lucide then
		closeIc.Visible = false
		closeTxt = lbl(closeBtn, {
			text = "X", font = Enum.Font.BuilderSansBold, size = 13, colorKey = "sub",
			sz = UDim2.fromScale(1, 1), xa = Enum.TextXAlignment.Center, ya = Enum.TextYAlignment.Center, z = 6,
		})
	end
	closeBtn.MouseEnter:Connect(function()
		tw(closeBtn, { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(220, 60, 60) }, 0.1):Play()
		tw(closeIc, { ImageColor3 = K.white }, 0.1):Play()
		if closeTxt then tw(closeTxt, { TextColor3 = K.white }, 0.1):Play() end
	end)
	closeBtn.MouseLeave:Connect(function()
		tw(closeBtn, { BackgroundTransparency = 1 }, 0.1):Play()
		tw(closeIc, { ImageColor3 = K.sub }, 0.1):Play()
		if closeTxt then tw(closeTxt, { TextColor3 = K.sub }, 0.1):Play() end
	end)

	local body = frame(panel, {
		name = "Body", trans = 1,
		size = panelLayout == "Horizontal" and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0),
		z = 3,
	})
	body.AutomaticSize = panelLayout == "Horizontal" and Enum.AutomaticSize.XY or Enum.AutomaticSize.Y
	body.LayoutOrder = 1
	pad(body, 12, 12, 10, 12)
	inst("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = panelLayout == "Horizontal" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		VerticalAlignment = panelLayout == "Horizontal" and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, panelLayout == "Horizontal" and 8 or 6),
	}, body)

	if panelLayout == "Horizontal" then
		-- copy the body width onto the card (AutomaticSize + Scale looped)
		local function syncWidth()
			if not body.Visible then return end
			local w = body.AbsoluteSize.X
			if card.Size.X.Offset ~= w then card.Size = UDim2.new(0, w, 0, 0) end
		end
		body:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncWidth)
		task.defer(syncWidth)
	end

	local dragging, startPos, startInput, stopDrag
	header.InputBegan:Connect(function(input)
		if (input.UserInputType == MOUSE1 or input.UserInputType == TOUCH) and not dragging then
			dragging, startInput, startPos = true, input.Position, card.Position
			stopDrag = trackDrag(function(m)
				local d = m.Position - startInput
				card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end, function()
				dragging, stopDrag = false, nil
			end)
		end
	end)
	-- UIS connections dont die with the gui
	sg.Destroying:Connect(function()
		if stopDrag then stopDrag() end
	end)

	local Panel = { Gui = sg, Card = card }
	local order = 1

	local minimized = false
	local minimizeButton, minimizeIcon, minimizeText
	local expandedSize, expandedAutomaticSize
	local function setMinimized(on)
		if not minimizable or not sg.Parent then return end
		on = on == true
		if minimized == on then return end
		minimized = on
		body.Visible = not on
		if on then
			expandedSize, expandedAutomaticSize = panel.Size, panel.AutomaticSize
			panel.AutomaticSize = Enum.AutomaticSize.None
			panel.Size = UDim2.new(1, 0, 0, header.Size.Y.Offset)
		else
			panel.Size = expandedSize
			panel.AutomaticSize = expandedAutomaticSize
		end
		if minimizeIcon then minimizeIcon.Image = getLucide(on and "plus" or "minus", 16) end
		if minimizeText then minimizeText.Text = on and "+" or "-" end
	end
	if minimizable then
		minimizeButton = btn(header, {
			name = "Minimize", colorKey = "raised", trans = 1,
			sz = UDim2.new(0, 28, 0, 28), pos = UDim2.new(1, -40, 0.5, 0),
			anchor = Vector2.new(1, 0.5), z = 5,
		})
		rnd(minimizeButton, 6)
		minimizeIcon = img(minimizeButton, {
			name = "Icon", img = getLucide("minus", 16), colorKey = "sub",
			sz = UDim2.new(0, 16, 0, 16), pos = UDim2.new(0.5, 0, 0.5, 0),
			anchor = Vector2.new(0.5, 0.5), z = 6,
		})
		if not lucide then
			minimizeIcon.Visible = false
			minimizeText = lbl(minimizeButton, {
				text = "-", font = titleLbl.Font, size = 16, colorKey = "sub",
				sz = UDim2.fromScale(1, 1), xa = Enum.TextXAlignment.Center,
				ya = Enum.TextYAlignment.Center, z = 6,
			})
		end
		minimizeButton.MouseEnter:Connect(function()
			tw(minimizeButton, { BackgroundTransparency = 0 }, 0.1):Play()
		end)
		minimizeButton.MouseLeave:Connect(function()
			tw(minimizeButton, { BackgroundTransparency = 1 }, 0.1):Play()
		end)
		minimizeButton.MouseButton1Click:Connect(function() setMinimized(not minimized) end)
	end

	closeBtn.MouseButton1Click:Connect(function()
		sg.Enabled = false
		if config.OnClose then safeCall(config.OnClose) end
	end)

	function Panel:AddRow(label, accentKeyOrOpts)
		local accentKey, valueColorKey, style
		if typeof(accentKeyOrOpts) == "table" then
			accentKey = accentKeyOrOpts.AccentKey
			valueColorKey = accentKeyOrOpts.ValueColorKey
			style = accentKeyOrOpts.Style
		else
			accentKey = accentKeyOrOpts
		end
		style = style or "Horizontal"
		order = order + 1

		local function hoverable(row)
			row.Active = true
			row.MouseEnter:Connect(function() tw(row, { BackgroundColor3 = K.border }, 0.12):Play() end)
			row.MouseLeave:Connect(function() tw(row, { BackgroundColor3 = K.surface }, 0.12):Play() end)
		end

		local function accentTick(row, inset)
			if not accentKey then return end
			local tick = frame(row, {
				name = "Tick", colorKey = accentKey,
				size = UDim2.new(0, 2, 1, -inset * 2), pos = UDim2.new(0, 0, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6,
			})
			rnd(tick, 1)
		end

		-- horizontal panels only work with chip rows
		if panelLayout == "Horizontal" then
			local row = frame(body, { name = "Row", colorKey = "surface", size = UDim2.new(0, 0, 0, 0), z = 4 })
			row.AutomaticSize = Enum.AutomaticSize.XY
			row.LayoutOrder = order
			rnd(row, 6)
			hoverable(row)
			pad(row, 10, 10, 6, 6)
			inst("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 2),
			}, row)

			local top = lbl(row, {
				text = label or "", font = Enum.Font.BuilderSansMedium, size = 11, colorKey = accentKey or "sub",
				sz = UDim2.new(0, 0, 0, 14), z = 5, xa = Enum.TextXAlignment.Center,
			})
			top.AutomaticSize = Enum.AutomaticSize.X
			top.LayoutOrder = 1

			local bottom = lbl(row, {
				text = "-", font = Enum.Font.BuilderSansBold, size = 14, colorKey = valueColorKey or "text",
				sz = UDim2.new(0, 0, 0, 18), z = 5, xa = Enum.TextXAlignment.Center,
			})
			bottom.AutomaticSize = Enum.AutomaticSize.X
			bottom.LayoutOrder = 2

			return {
				Instance = row,
				Set      = textSetter(bottom),
				SetLabel = textSetter(top),
				Destroy  = function() row:Destroy() end,
			}
		end

		if style == "Vertical" then
			local row = frame(body, { name = "Row", colorKey = "surface", size = UDim2.new(1, 0, 0, 0), z = 4 })
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.LayoutOrder = order
			rnd(row, 6)
			hoverable(row)
			accentTick(row, 6)

			local stack = frame(row, { name = "Stack", trans = 1, size = UDim2.new(1, 0, 0, 0), z = 5 })
			stack.AutomaticSize = Enum.AutomaticSize.Y
			pad(stack, 10, 10, 6, 6)
			inst("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, stack)

			local top = lbl(stack, {
				text = label or "", font = Enum.Font.BuilderSansMedium, size = 11, colorKey = accentKey or "sub",
				sz = UDim2.new(1, 0, 0, 14), z = 6,
			})
			top.LayoutOrder = 1
			local bottom = lbl(stack, {
				text = "-", font = Enum.Font.BuilderSansBold, size = 14, colorKey = valueColorKey or "text",
				sz = UDim2.new(1, 0, 0, 18), z = 6,
			})
			bottom.LayoutOrder = 2
			bottom.TextTruncate = Enum.TextTruncate.AtEnd
			return {
				Instance = row,
				Set      = textSetter(bottom),
				SetLabel = textSetter(top),
				Destroy  = function() row:Destroy() end,
			}
		end

		local row = frame(body, { name = "Row", colorKey = "surface", size = UDim2.new(1, 0, 0, 22), z = 4 })
		row.LayoutOrder = order
		rnd(row, 6)
		hoverable(row)
		accentTick(row, 4)
		local left = lbl(row, {
			text = label or "", font = Enum.Font.BuilderSansMedium, size = 12, colorKey = accentKey or "sub",
			sz = UDim2.new(0.45, -8, 1, 0), pos = UDim2.new(0, 10, 0, 0),
		})
		local right = lbl(row, {
			text = "-", font = Enum.Font.BuilderSansBold, size = 12, colorKey = valueColorKey,
			sz = UDim2.new(0.55, -10, 1, 0), pos = UDim2.new(0.45, 0, 0, 0),
			xa = Enum.TextXAlignment.Right,
		})
		right.TextTruncate = Enum.TextTruncate.AtEnd
		return {
			Instance = row,
			Set      = textSetter(right),
			SetLabel = textSetter(left),
			Destroy  = function() row:Destroy() end,
		}
	end

	function Panel:AddHeader(text, accentKey)
		order = order + 1

		if panelLayout == "Horizontal" then
			local row = frame(body, { name = "Head", trans = 1, size = UDim2.new(0, 0, 0, 0), z = 4 })
			row.AutomaticSize = Enum.AutomaticSize.XY
			row.LayoutOrder = order
			local l = lbl(row, {
				text = text or "", font = Enum.Font.BuilderSansBold, size = 12, colorKey = accentKey or "white",
				sz = UDim2.new(0, 0, 0, 16), z = 5,
			})
			l.AutomaticSize = Enum.AutomaticSize.X
			return {
				Instance = row,
				Set     = textSetter(l),
				Destroy = function() row:Destroy() end,
			}
		end

		local row = frame(body, { name = "Head", trans = 1, size = UDim2.new(1, 0, 0, 16), z = 4 })
		row.LayoutOrder = order
		local l = lbl(row, {
			text = text or "", font = Enum.Font.BuilderSansBold, size = 12, colorKey = accentKey or "white",
			sz = UDim2.new(1, -4, 1, 0), pos = UDim2.new(0, 4, 0, 0),
		})
		return {
			Instance = row,
			Set     = textSetter(l),
			Destroy = function() row:Destroy() end,
		}
	end

	function Panel:AddSeparator()
		order = order + 1
		local sep
		if panelLayout == "Horizontal" then
			sep = frame(body, { name = "Sep", colorKey = "border", size = UDim2.new(0, 1, 0, 32), z = 4 })
		else
			sep = frame(body, { name = "Sep", colorKey = "border", size = UDim2.new(1, 0, 0, 1), z = 4 })
		end
		sep.LayoutOrder = order
		return sep
	end

	-- Panel:AddButton("Text", callback)  or  Panel:AddButton({ Text, Callback, AccentKey })
	function Panel:AddButton(textOrOpts, callback)
		local opts = typeof(textOrOpts) == "table" and textOrOpts or { Text = textOrOpts, Callback = callback }
		local accentKey = opts.AccentKey
		order = order + 1

		local b = btn(body, {
			name = "Button", colorKey = "raised", tcKey = accentKey or "text",
			text = opts.Text or "Button", font = Enum.Font.BuilderSansBold, size = 12,
			sz = panelLayout == "Horizontal" and UDim2.new(0, 0, 0, 30) or UDim2.new(1, 0, 0, 28), z = 4,
		})
		b.LayoutOrder = order
		if panelLayout == "Horizontal" then
			b.AutomaticSize = Enum.AutomaticSize.X
			pad(b, 12, 12, 0, 0)
		end
		rnd(b, 6)
		brd(b, "border", 1)

		b.MouseEnter:Connect(function()
			b:SetAttribute("Hovered", true)
			tw(b, { BackgroundColor3 = K.border }, 0.12):Play()
		end)
		b.MouseLeave:Connect(function()
			b:SetAttribute("Hovered", nil)
			tw(b, { BackgroundColor3 = K.raised }, 0.12):Play()
		end)
		b.MouseButton1Click:Connect(function()
			if opts.Callback then task.spawn(safeCall, opts.Callback) end
		end)

		return {
			Instance = b,
			SetText  = textSetter(b),
			Destroy  = function() b:Destroy() end,
		}
	end

	-- Panel:AddToggle("Label", default, callback)  or  Panel:AddToggle({ Text, Default, Callback })
	function Panel:AddToggle(textOrOpts, default, callback)
		local opts = typeof(textOrOpts) == "table" and textOrOpts or { Text = textOrOpts, Default = default, Callback = callback }
		local state = opts.Default == true
		order = order + 1

		local horizontal = panelLayout == "Horizontal"
		local row = btn(body, {
			name = "Toggle", colorKey = "surface", text = "",
			sz = horizontal and UDim2.new(0, 0, 0, 30) or UDim2.new(1, 0, 0, 28), z = 4,
		})
		row.LayoutOrder = order
		rnd(row, 6)

		local text = lbl(row, {
			text = opts.Text or "Toggle", font = Enum.Font.BuilderSansMedium, size = 12, colorKey = "sub",
			sz = horizontal and UDim2.new(0, 0, 1, 0) or UDim2.new(1, -52, 1, 0), pos = UDim2.new(0, 10, 0, 0), z = 5,
		})
		text.TextTruncate = Enum.TextTruncate.AtEnd
		if horizontal then
			-- chip: label + switch
			text.AutomaticSize = Enum.AutomaticSize.X
			text.Position = UDim2.new(0, 0, 0, 0)
			text.LayoutOrder = 1
			row.AutomaticSize = Enum.AutomaticSize.X
			pad(row, 10, 10, 0, 0)
			inst("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8),
			}, row)
		end

		local track = frame(row, {
			name = "Track", colorKey = "border",
			size = UDim2.new(0, 30, 0, 16), pos = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 5,
		})
		if horizontal then
			track.Position = UDim2.new(0, 0, 0, 0)
			track.AnchorPoint = Vector2.zero
			track.LayoutOrder = 2
		end
		rnd(track, 8)
		local knob = frame(track, {
			name = "Knob", color = Color3.fromRGB(235, 235, 235),
			size = UDim2.new(0, 12, 0, 12), pos = UDim2.new(0, 2, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6,
		})
		rnd(knob, 6)

		local function render(animate)
			local goals = { BackgroundColor3 = state and K.white or K.border }
			local knobPos = state and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
			if animate then
				tw(track, goals, 0.15):Play()
				tw(knob, { Position = knobPos }, 0.15):Play()
			else
				track.BackgroundColor3 = goals.BackgroundColor3
				knob.Position = knobPos
			end
		end
		render(false)
		registerThemeUpdater(function() render(false) end, track)

		row.MouseEnter:Connect(function() tw(row, { BackgroundColor3 = K.border }, 0.12):Play() end)
		row.MouseLeave:Connect(function() tw(row, { BackgroundColor3 = K.surface }, 0.12):Play() end)

		local handle = { Instance = row }
		function handle:Set(value, silent)
			state = value == true
			render(true)
			if not silent and opts.Callback then task.spawn(safeCall, opts.Callback, state) end
		end
		function handle:Get() return state end
		function handle:Destroy() row:Destroy() end
		row.MouseButton1Click:Connect(function() handle:Set(not state) end)
		return handle
	end

	function Panel:Minimize() setMinimized(true) end
	function Panel:Restore()
		sg.Enabled = true
		setMinimized(false)
	end
	function Panel:ToggleMinimize() setMinimized(not minimized) end
	function Panel:IsMinimized() return minimized end

	function Panel:SetTitle(text) titleLbl.Text = tostring(text) end
	function Panel:SetVisible(on) sg.Enabled = on ~= false end
	function Panel:Destroy() sg:Destroy() end

	return Panel
end

return VantixUI