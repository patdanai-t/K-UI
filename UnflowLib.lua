local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local CoreGui      = game:GetService("CoreGui")
local TextService  = game:GetService("TextService")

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

local function getLucide(iconName)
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
	return "rbxassetid://" .. id
end

local CORNER   = 14
local CARD_R   = 12
local RISKY    = Color3.fromRGB(235, 80, 80)
local BETA     = Color3.fromRGB(235, 190, 60)
local ROW_PAD  = 12
local CARD_T   = 0.25 -- card glass transparency

-- themes: black, bg, surface, raised, border, borderHi, muted, sub, text, white(accent), logoTop, logoMid, logoBot
local THEME_KEYS = {"black","bg","surface","raised","border","borderHi","muted","sub","text","white","logoTop","logoMid","logoBot"}
local function mk(...)
	local t, args = {}, {...}
	for i, k in ipairs(THEME_KEYS) do
		local c = args[i]
		t[k] = Color3.fromRGB(c[1], c[2], c[3])
	end
	return t
end

local THEMES = {
	Vantix     = mk({0,0,0},{18,18,18},{24,24,24},{30,30,30},{48,48,48},{60,60,60},{120,120,120},{160,160,160},{250,250,250},{255,255,255},{210,210,210},{155,155,155},{90,90,90}),
	DeepVantix = mk({0,5,15},{8,18,38},{12,26,52},{18,38,72},{30,60,110},{50,90,150},{80,130,180},{120,170,220},{220,240,255},{150,210,255},{100,200,255},{60,140,220},{20,70,150}),
	Christmas  = mk({0,0,0},{10,30,14},{15,40,18},{100,20,20},{160,30,30},{200,50,50},{170,130,100},{210,170,130},{255,240,220},{255,215,0},{255,60,60},{30,160,60},{10,80,30}),
	Easter     = mk({40,0,60},{42,18,60},{55,28,78},{80,50,110},{160,100,200},{200,140,240},{190,160,210},{220,190,240},{255,245,255},{255,240,100},{255,180,200},{180,120,240},{100,50,160}),
	Blood      = mk({0,0,0},{14,4,4},{22,6,6},{50,8,8},{100,10,10},{160,20,20},{160,80,80},{200,110,110},{255,220,220},{230,30,30},{220,20,20},{140,10,10},{60,0,0}),
	Camo       = mk({0,0,0},{26,30,16},{36,42,22},{52,62,30},{80,95,45},{110,130,60},{140,160,90},{170,190,110},{230,230,200},{200,220,140},{160,200,80},{100,130,50},{50,70,20}),
	VantixBlue = mk({0,10,20},{10,30,50},{14,40,65},{20,60,90},{30,90,130},{50,120,170},{80,160,190},{120,190,220},{220,245,255},{0,210,200},{0,220,210},{0,160,180},{0,80,120}),
	Neon       = mk({0,0,0},{8,6,18},{12,10,28},{22,16,46},{80,0,160},{140,0,255},{160,80,200},{200,120,240},{240,220,255},{255,0,200},{200,0,255},{120,0,200},{60,0,120}),
	Midnight   = mk({0,0,8},{6,6,20},{10,10,30},{16,16,48},{40,40,100},{60,60,140},{100,100,180},{140,140,210},{220,220,255},{180,180,255},{160,160,255},{100,100,200},{40,40,120}),
	RoseGold   = mk({20,8,12},{32,16,20},{44,22,28},{70,38,46},{160,90,100},{200,120,130},{200,150,155},{230,180,185},{255,235,238},{255,185,140},{255,180,130},{200,110,100},{120,50,60}),
	Light      = mk({220,220,220},{245,245,248},{235,235,240},{210,212,220},{180,182,192},{140,142,155},{110,112,125},{70,72,85},{20,20,30},{50,100,220},{60,80,200},{100,120,210},{160,175,230}),
	MattVantix = mk({0,0,0},{10,10,10},{14,14,14},{20,20,20},{32,32,32},{42,42,42},{115,115,115},{145,145,145},{205,205,205},{175,175,175},{150,150,150},{110,110,110},{70,70,70}),
	Halloween  = mk({10,4,0},{16,10,20},{24,14,30},{40,22,48},{80,40,90},{120,60,130},{150,120,160},{190,160,195},{255,240,225},{255,130,20},{255,170,40},{240,100,10},{110,40,130}),
	Valentine  = mk({30,0,10},{30,10,18},{42,14,26},{66,22,40},{130,40,75},{180,60,105},{200,140,165},{235,175,200},{255,235,242},{255,80,140},{255,150,190},{240,60,120},{140,20,60}),
	Winter     = mk({5,15,30},{14,22,34},{20,30,46},{32,46,66},{70,95,125},{110,140,175},{140,165,190},{185,205,225},{240,248,255},{190,230,255},{255,255,255},{170,215,245},{80,130,185}),
	["New Year"]   = mk({0,0,0},{12,12,14},{20,20,22},{34,32,28},{80,70,45},{130,110,60},{160,150,125},{200,190,165},{255,250,235},{240,200,90},{255,235,150},{225,180,70},{130,95,30}),
	["St Patrick"] = mk({0,15,5},{10,24,14},{14,34,20},{22,54,32},{45,105,60},{70,150,85},{130,175,135},{170,215,175},{235,255,235},{60,220,100},{255,215,80},{60,200,90},{15,100,40}),
	Summer     = mk({0,20,30},{10,26,34},{14,36,46},{22,56,68},{40,110,125},{60,155,170},{130,185,190},{175,220,222},{240,255,252},{255,200,60},{255,220,90},{255,140,70},{20,150,170}),
	Autumn     = mk({20,8,0},{26,16,10},{36,22,14},{58,34,20},{110,65,35},{155,95,50},{180,145,115},{215,180,145},{255,242,225},{225,110,40},{240,180,60},{210,90,30},{120,40,20}),
}

local activeThemeName = "Vantix"
local K = {}
for k, v in pairs(THEMES.Vantix) do K[k] = v end

local themeUpdaters = {}
local updatersSincePrune = 0
local function pruneThemeUpdaters()
	local alive = {}
	for _, item in ipairs(themeUpdaters) do
		if not item.target or item.target.Parent then alive[#alive + 1] = item end
	end
	themeUpdaters = alive
end
local function registerThemeUpdater(callback, targetInstance, skipInitial)
	table.insert(themeUpdaters, {cb = callback, target = targetInstance})
	updatersSincePrune += 1
	if updatersSincePrune >= 300 then
		updatersSincePrune = 0
		pruneThemeUpdaters()
	end
	if not skipInitial then pcall(callback) end
end

local function refreshThemeUpdaters()
	local active = {}
	for _, item in ipairs(themeUpdaters) do
		if not item.target or item.target.Parent then
			active[#active + 1] = item
			pcall(item.cb)
		end
	end
	themeUpdaters = active
end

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
	for k, v in pairs(THEMES[themeName]) do K[k] = v end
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
	for k, v in pairs(props or {}) do o[k] = v end
	if parent then o.Parent = parent end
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

local function isPress(inp)
	return inp.UserInputType == MOUSE1 or inp.UserInputType == TOUCH
end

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
		if isPress(inp) then stop() end
	end)
	return stop
end

local function rnd(p, r)
	return inst("UICorner", {CornerRadius = UDim.new(0, r or CORNER)}, p)
end

local function pad(p, l, r, t, b)
	return inst("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0), PaddingRight = UDim.new(0, r or 0),
		PaddingTop = UDim.new(0, t or 0), PaddingBottom = UDim.new(0, b or 0),
	}, p)
end

local function list(p, padding, dir, extra)
	local props = {
		FillDirection = dir or Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, padding or 0),
	}
	for k, v in pairs(extra or {}) do props[k] = v end
	return inst("UIListLayout", props, p)
end

local function brd(p, col, thick, trans)
	local colorKey, color = "border", col
	if typeof(col) == "string" then colorKey = col; color = nil end
	local stroke = inst("UIStroke", {
		Color = color or K[colorKey] or K.border, Thickness = thick or 1,
		Transparency = trans or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, p)
	if not color then
		registerThemeUpdater(function() stroke.Color = K[colorKey] end, stroke, true)
	end
	return stroke
end

local function frame(parent, p)
	local colorKey, color = p.colorKey, p.color
	if typeof(color) == "string" then colorKey = color; color = nil end
	if not color and not colorKey and p.trans ~= 1 then colorKey = "surface" end
	local f = inst(p.class or "Frame", {
		BackgroundColor3 = color or (colorKey and K[colorKey]) or K.surface,
		BackgroundTransparency = p.trans or 0,
		BorderSizePixel = 0,
		Size = p.size or UDim2.fromScale(1, 1),
		Position = p.pos or UDim2.fromScale(0, 0),
		AnchorPoint = p.anchor or Vector2.zero,
		Name = p.name or "Frame",
		ZIndex = p.z or 1,
		ClipsDescendants = p.clip or false,
	}, parent)
	if colorKey then
		registerThemeUpdater(function() f.BackgroundColor3 = K[colorKey] end, f, true)
	end
	return f
end

local function lbl(parent, p)
	local colorKey, color = p.colorKey, p.color
	if typeof(color) == "string" then colorKey = color; color = nil end
	if not color and not colorKey then colorKey = "text" end
	local l = inst("TextLabel", {
		BackgroundTransparency = 1,
		AutoLocalize = false,
		Font = p.font or Enum.Font.BuilderSansMedium,
		Text = p.text or "",
		TextColor3 = color or K[colorKey] or K.text,
		TextSize = p.size or 14,
		TextXAlignment = p.xa or Enum.TextXAlignment.Left,
		TextYAlignment = p.ya or Enum.TextYAlignment.Center,
		TextTransparency = p.trans or 0,
		TextWrapped = p.wrap or false,
		Size = p.sz or UDim2.fromScale(1, 1),
		Position = p.pos or UDim2.fromScale(0, 0),
		AnchorPoint = p.anchor or Vector2.zero,
		Name = p.name or "Lbl",
		ZIndex = p.z or 2,
	}, parent)
	if colorKey then
		registerThemeUpdater(function() l.TextColor3 = K[colorKey] end, l, true)
	end
	return l
end

local function btn(parent, p)
	local colorKey, color = p.colorKey, p.color
	if typeof(color) == "string" then colorKey = color; color = nil end
	local tcKey, tc = p.tcKey, p.tc
	if typeof(tc) == "string" then tcKey = tc; tc = nil end
	if not color and not colorKey then colorKey = "raised" end
	if not tc and not tcKey then tcKey = "text" end
	local b = inst("TextButton", {
		BackgroundColor3 = color or K[colorKey] or K.raised,
		BackgroundTransparency = p.trans or 0,
		BorderSizePixel = 0,
		AutoLocalize = false,
		Font = p.font or Enum.Font.BuilderSansMedium,
		Text = p.text or "",
		TextColor3 = tc or K[tcKey] or K.text,
		TextSize = p.size or 14,
		TextXAlignment = p.xa or Enum.TextXAlignment.Center,
		AutoButtonColor = false,
		Size = p.sz or UDim2.new(0, 80, 0, 34),
		Position = p.pos or UDim2.fromScale(0, 0),
		AnchorPoint = p.anchor or Vector2.zero,
		Name = p.name or "Btn",
		ZIndex = p.z or 3,
	}, parent)
	registerThemeUpdater(function()
		local ck = b:GetAttribute("colorKey") or colorKey
		local tk = b:GetAttribute("tcKey") or tcKey
		if not b:GetAttribute("Hovered") then
			if ck and K[ck] then b.BackgroundColor3 = K[ck] end
			if tk and K[tk] then b.TextColor3 = K[tk] end
		end
	end, b, true)
	return b
end

local function img(parent, p)
	local colorKey, color = p.colorKey, p.color
	if typeof(color) == "string" then colorKey = color; color = nil end
	if not color and not colorKey then colorKey = "text" end
	local i = inst("ImageLabel", {
		BackgroundTransparency = 1,
		Image = p.img or "",
		ImageColor3 = color or K[colorKey] or K.text,
		Size = p.sz or UDim2.fromScale(1, 1),
		Position = p.pos or UDim2.fromScale(0, 0),
		AnchorPoint = p.anchor or Vector2.zero,
		Name = p.name or "Img",
		ZIndex = p.z or 2,
		ScaleType = Enum.ScaleType.Fit,
	}, parent)
	if colorKey then
		registerThemeUpdater(function() i.ImageColor3 = K[colorKey] end, i, true)
	end
	return i
end

local function textW(text, size, font)
	local w = #tostring(text) * size * 0.55
	pcall(function()
		w = TextService:GetTextSize(tostring(text), size, font or Enum.Font.BuilderSansMedium, Vector2.new(1000, 30)).X
	end)
	return w
end

-- raises a row (and its card/column) above its siblings while a popup is open
local function raise(obj, on)
	local cur = obj
	while cur and not cur:IsA("ScrollingFrame") do
		if cur:IsA("GuiObject") then
			if on then
				if cur:GetAttribute("zs") == nil then cur:SetAttribute("zs", cur.ZIndex) end
				cur.ZIndex = 110
			else
				local z = cur:GetAttribute("zs")
				if z then cur.ZIndex = z; cur:SetAttribute("zs", nil) end
			end
		end
		cur = cur.Parent
	end
end

-- keeps room under the page so popups at the bottom can be reached
local function setScrollPad(obj, extra)
	local scroll = obj:FindFirstAncestorOfClass("ScrollingFrame")
	if scroll then
		local p = scroll:FindFirstChildOfClass("UIPadding")
		if p then p.PaddingBottom = UDim.new(0, 14 + (extra or 0)) end
	end
end

----------------------------------------------------------------------
-- controls
----------------------------------------------------------------------

local function makeToggle(parent, initialState, guard)
	local state = initialState or false
	local TRACK_W, TRACK_H, KNOB = 38, 20, 16

	local track = frame(parent, {
		name = "Track", color = K.raised,
		size = UDim2.new(0, TRACK_W, 0, TRACK_H), z = 5,
	})
	rnd(track, 99)
	brd(track, "border", 1)

	local knob = frame(track, {
		name = "Knob", color = K.white,
		size = UDim2.new(0, KNOB, 0, KNOB),
		pos = UDim2.new(0, 2, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6,
	})
	rnd(knob, 99)

	local check
	if lucide and getLucide("check") ~= "" then
		check = img(knob, {
			name = "Check", img = getLucide("check"), colorKey = "white",
			sz = UDim2.new(0, 10, 0, 10), pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 7,
		})
		check.ImageTransparency = 1
	else
		check = lbl(knob, {
			name = "Check", text = "✓", font = Enum.Font.BuilderSansBold, size = 11, colorKey = "white",
			xa = Enum.TextXAlignment.Center, z = 7,
		})
		check.TextTransparency = 1
	end

	local changedEvent = Instance.new("BindableEvent")

	local function update(s, animate)
		state = s
		local tx = s and (TRACK_W - KNOB - 2) or 2
		local tc = s and K.white or K.raised
		local kc = s and K.black or K.white
		local prop = check:IsA("ImageLabel") and "ImageTransparency" or "TextTransparency"
		local ct = s and 0 or 1
		if animate then
			tw(knob, {Position = UDim2.new(0, tx, 0.5, 0), BackgroundColor3 = kc}, 0.18):Play()
			tw(track, {BackgroundColor3 = tc}, 0.18):Play()
			tw(check, {[prop] = ct}, 0.18):Play()
		else
			knob.Position = UDim2.new(0, tx, 0.5, 0)
			track.BackgroundColor3 = tc
			knob.BackgroundColor3 = kc
			check[prop] = ct
		end
	end
	update(state, false)

	registerThemeUpdater(function() update(state, false) end, track, true)

	local tb = inst("TextButton", {
		BackgroundTransparency = 1, Text = "",
		Size = UDim2.fromScale(1, 1), ZIndex = 8, AutoButtonColor = false,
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

	return {frame = track, set = update, changed = changedEvent.Event, getState = function() return state end, request = request}
end

local function makeSlider(parent, minV, maxV, defaultV, step)
	local val = defaultV or minV
	local TRACK_H, KNOB_S, BTN = 4, 14, 18
	step = step or 1

	local changedEvent = Instance.new("BindableEvent")

	local wrap = frame(parent, {
		name = "SliderWrap", trans = 1,
		size = UDim2.new(1, 0, 0, 22), z = 5,
	})

	local function stepBtn(txt, iconName, alignRight)
		local b = btn(wrap, {
			name = txt, colorKey = "bg", tcKey = "sub", text = (lucide and getLucide(iconName) ~= "") and "" or txt,
			size = 14, font = Enum.Font.BuilderSansBold, trans = 0.3,
			sz = UDim2.new(0, BTN, 0, BTN),
			pos = alignRight and UDim2.new(1, 0, 0.5, 0) or UDim2.new(0, 0, 0.5, 0),
			anchor = Vector2.new(alignRight and 1 or 0, 0.5), z = 9,
		})
		rnd(b, 99)
		brd(b, "border", 1)
		if lucide and getLucide(iconName) ~= "" then
			img(b, {img = getLucide(iconName), colorKey = "sub", sz = UDim2.new(0, 10, 0, 10),
				pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 10})
		end
		return b
	end
	local minus = stepBtn("-", "minus", false)
	local plus = stepBtn("+", "plus", true)

	local SIDE = BTN + 8
	local track = frame(wrap, {
		name = "Track", colorKey = "border",
		size = UDim2.new(1, -(SIDE * 2 + KNOB_S), 0, TRACK_H),
		pos = UDim2.new(0, SIDE + KNOB_S / 2, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 5,
	})
	rnd(track, 99)

	local fill = frame(track, {name = "Fill", colorKey = "white", size = UDim2.new(0, 0, 1, 0), z = 6})
	rnd(fill, 99)

	local knobF = frame(track, {
		name = "Knob", colorKey = "white",
		size = UDim2.new(0, KNOB_S, 0, KNOB_S),
		pos = UDim2.new(0, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 7,
	})
	rnd(knobF, 99)

	local function setValue(v, silent, fromDrag)
		local nv = math.clamp(v, minV, maxV)
		if fromDrag and nv == val then return end
		val = nv
		local pct = maxV > minV and (val - minV) / (maxV - minV) or 0
		fill.Size = UDim2.new(pct, 0, 1, 0)
		knobF.Position = UDim2.new(pct, 0, 0.5, 0)
		if not silent then changedEvent:Fire(val) end
	end

	minus.MouseButton1Click:Connect(function() setValue(val - step) end)
	plus.MouseButton1Click:Connect(function() setValue(val + step) end)

	local dragging = false
	local dragConns = {}
	local ib = inst("TextButton", {
		BackgroundTransparency = 1, Text = "",
		Size = UDim2.new(1, -(SIDE * 2), 1, 0), Position = UDim2.new(0, SIDE, 0, 0),
		ZIndex = 8, AutoButtonColor = false,
	}, wrap)

	local function onInput(input)
		if not dragging then return end
		local pct = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		setValue(minV + pct * (maxV - minV), false, true)
	end

	local function knobScale(s) tw(knobF, {Size = UDim2.new(0, s, 0, s)}, 0.12):Play() end
	ib.MouseEnter:Connect(function() if not dragging then knobScale(KNOB_S + 3) end end)
	ib.MouseLeave:Connect(function() if not dragging then knobScale(KNOB_S) end end)

	local function stopDrag()
		dragging = false
		for _, c in ipairs(dragConns) do c:Disconnect() end
		table.clear(dragConns)
	end

	ib.InputBegan:Connect(function(inp)
		if isPress(inp) then
			stopDrag()
			dragging = true; knobScale(KNOB_S + 5); onInput(inp)
			dragConns[1] = UIS.InputChanged:Connect(function(i)
				if i.UserInputType == MOUSE_MOVE or i.UserInputType == TOUCH then onInput(i) end
			end)
			dragConns[2] = UIS.InputEnded:Connect(function(i)
				if isPress(i) then stopDrag(); knobScale(KNOB_S) end
			end)
		end
	end)
	wrap.Destroying:Connect(stopDrag)

	setValue(defaultV or minV, true)

	return {frame = wrap, setValue = setValue, getValue = function() return val end, changed = changedEvent.Event}
end

local function sameList(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do
		if a[i] ~= b[i] then return false end
	end
	return true
end

-- single and multi select share one implementation
local function makeDropdown(parent, options, default, onOpenStart, multi)
	local lastOpts = table.clone(options)
	local selected = multi and {} or ""
	if multi then
		if type(default) == "table" then
			for k, v in pairs(default) do
				if type(k) == "number" then selected[v] = true else selected[k] = v end
			end
		elseif type(default) == "string" then
			selected[default] = true
		end
	elseif type(default) == "string" then
		for _, opt in ipairs(options) do if opt == default then selected = opt break end end
		if selected == "" then selected = options[1] or "" end
	else
		selected = options[default or 1] or options[1] or ""
	end

	local open = false
	local changedEvent = Instance.new("BindableEvent")
	local DROP_H, ITEM_H = 24, 26

	local function headerText()
		if not multi then return selected end
		local t = {}
		for _, opt in ipairs(options) do if selected[opt] then t[#t + 1] = opt end end
		return #t == 0 and "None" or table.concat(t, ", ")
	end

	local function calcWidth()
		local maxW = 110
		for _, txt in ipairs(options) do maxW = math.max(maxW, textW(txt, 11) + 44) end
		maxW = math.max(maxW, textW(headerText(), 11) + 44)
		return math.min(maxW, 220)
	end
	local LIST_W = calcWidth()

	local wrap = frame(parent, {name = "DropdownWrap", trans = 1, size = UDim2.new(0, LIST_W, 0, DROP_H), z = 10})

	local header = btn(wrap, {
		name = "DHead", text = headerText(), size = 11, colorKey = "bg", tcKey = "text", trans = 0.3,
		sz = UDim2.new(1, 0, 0, DROP_H), z = 11, xa = Enum.TextXAlignment.Left,
	})
	header.TextTruncate = Enum.TextTruncate.AtEnd
	pad(header, 8, 24, 0, 0)
	rnd(header, 7)
	brd(header, "border", 1)

	local arrow
	if lucide then
		arrow = img(header, {name = "Arr", img = getLucide("chevron-down"), colorKey = "sub",
			sz = UDim2.new(0, 14, 0, 14), pos = UDim2.new(1, -18, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 12})
	else
		arrow = lbl(header, {text = "v", font = Enum.Font.BuilderSansBold, size = 11, colorKey = "sub",
			sz = UDim2.new(0, 18, 1, 0), pos = UDim2.new(1, -18, 0, 0), z = 12, xa = Enum.TextXAlignment.Center})
	end

	local listZ = 150
	local listFrame = inst("ScrollingFrame", {
		Name = "DList", BackgroundColor3 = K.raised, BorderSizePixel = 0,
		Size = UDim2.new(0, LIST_W, 0, 0), Position = UDim2.new(0, 0, 0, DROP_H + 3),
		ClipsDescendants = true, ZIndex = listZ,
		ScrollBarThickness = 3, ScrollBarImageColor3 = K.border,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, wrap)
	registerThemeUpdater(function()
		listFrame.BackgroundColor3 = K.raised
		listFrame.ScrollBarImageColor3 = K.border
	end, listFrame)
	rnd(listFrame, 8)
	local listStroke = brd(listFrame, "border", 1)
	listFrame.Visible = false
	list(listFrame, 0)

	wrap.AncestryChanged:Connect(function(_, p) if not p then listFrame:Destroy() end end)

	local function closeList()
		if not open then return end
		open = false
		raise(wrap, false)
		setScrollPad(wrap, 0)
		tw(arrow, {Rotation = 0}, 0.15, Enum.EasingStyle.Back):Play()
		tw(listStroke, {Transparency = 1}, 0.13):Play()
		local t = tw(listFrame, {Size = UDim2.new(0, LIST_W, 0, 0), BackgroundTransparency = 1}, 0.13)
		t.Completed:Connect(function() if not open then listFrame.Visible = false end end)
		t:Play()
	end

	local dirty = true
	local function populate()
		for _, c in ipairs(listFrame:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for i, opt in ipairs(options) do
			local isSel = multi and not not selected[opt] or (not multi and opt == selected)
			local ob = btn(listFrame, {
				name = "Opt_" .. opt, text = opt, size = 11, colorKey = "raised", tcKey = isSel and "white" or "sub",
				sz = UDim2.new(1, 0, 0, ITEM_H), z = listZ + 1, xa = Enum.TextXAlignment.Left,
			})
			ob:SetAttribute("tcKey", isSel and "white" or "sub")
			pad(ob, 10, 0, 0, 0)
			ob.LayoutOrder = i
			local check = lbl(ob, {name = "Check", text = "✓", font = Enum.Font.BuilderSansBold, size = 11, colorKey = "white",
				sz = UDim2.new(0, 20, 1, 0), pos = UDim2.new(1, -24, 0, 0), z = listZ + 2, xa = Enum.TextXAlignment.Right})
			check.Visible = isSel

			ob.MouseEnter:Connect(function()
				ob:SetAttribute("Hovered", true)
				tw(ob, {BackgroundColor3 = K.border, TextColor3 = K.white}, 0.08):Play()
			end)
			ob.MouseLeave:Connect(function()
				ob:SetAttribute("Hovered", false)
				tw(ob, {BackgroundColor3 = K.raised, TextColor3 = K[ob:GetAttribute("tcKey")]}, 0.08):Play()
			end)
			ob.MouseButton1Click:Connect(function()
				if multi then
					selected[opt] = not selected[opt]
					check.Visible = not not selected[opt]
					ob:SetAttribute("tcKey", selected[opt] and "white" or "sub")
					header.Text = headerText()
					changedEvent:Fire(selected)
				else
					selected = opt
					header.Text = opt
					closeList()
					changedEvent:Fire(selected)
					dirty = true
				end
			end)
		end
	end

	local function refreshList()
		if open then populate(); dirty = false else dirty = true end
	end

	header.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		if open then closeList() return end
		open = true
		if dirty then populate(); dirty = false end
		raise(wrap, true)
		listFrame.Visible = true
		listFrame.BackgroundTransparency = 1
		listStroke.Transparency = 1
		local targetH = math.min(182, #options * ITEM_H)
		setScrollPad(wrap, targetH)
		tw(listFrame, {Size = UDim2.new(0, LIST_W, 0, targetH), BackgroundTransparency = 0}, 0.16):Play()
		tw(listStroke, {Transparency = 0}, 0.16):Play()
		tw(arrow, {Rotation = 180}, 0.18, Enum.EasingStyle.Back):Play()
	end)

	local function resize()
		LIST_W = calcWidth()
		wrap.Size = UDim2.new(0, LIST_W, 0, DROP_H)
		listFrame.Size = UDim2.new(0, LIST_W, 0, listFrame.Size.Y.Offset)
	end

	local function setValue(v)
		if multi then
			selected = {}
			if type(v) == "table" then
				for k, val in pairs(v) do
					if type(k) == "number" then selected[val] = true else selected[k] = val end
				end
			elseif type(v) == "string" then
				selected[v] = true
			end
		elseif type(v) == "number" then
			selected = options[v] or selected
		elseif type(v) == "string" then
			selected = v
		end
		header.Text = headerText()
		resize()
		refreshList()
		changedEvent:Fire(selected)
	end

	local function setOptions(newOpts)
		if sameList(lastOpts, newOpts) then options = newOpts return end
		lastOpts = table.clone(newOpts)
		options = newOpts
		if multi then
			local valid, ns = {}, {}
			for _, o in ipairs(options) do valid[o] = true end
			for o, v in pairs(selected) do if valid[o] then ns[o] = v end end
			selected = ns
			header.Text = headerText()
			resize()
			refreshList()
			changedEvent:Fire(selected)
		else
			local found = false
			for _, o in ipairs(options) do if o == selected then found = true break end end
			if not found then
				selected = options[1] or ""
				header.Text = selected
				changedEvent:Fire(selected)
			end
			resize()
			refreshList()
		end
		if open then
			tw(listFrame, {Size = UDim2.new(0, LIST_W, 0, math.min(182, #options * ITEM_H))}, 0.18):Play()
		end
	end

	return {
		frame = wrap, getValue = function() return selected end,
		setValue = setValue, setOptions = setOptions,
		changed = changedEvent.Event, close = closeList,
	}
end

local function makeTextBox(parent, placeholder, defaultText)
	local changedEvent = Instance.new("BindableEvent")
	local box = inst("TextBox", {
		Name = "InputBox", AutoLocalize = false,
		BackgroundColor3 = K.bg, BackgroundTransparency = 0.3, BorderSizePixel = 0,
		Font = Enum.Font.BuilderSansMedium, Text = defaultText or "",
		PlaceholderText = placeholder or "Type here...", PlaceholderColor3 = K.muted,
		TextColor3 = K.text, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false, TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(0, 140, 0, 24), ZIndex = 10,
	}, parent)
	rnd(box, 7)
	brd(box, "border", 1)
	pad(box, 8, 8, 0, 0)
	box.Focused:Connect(function() tw(box, {BackgroundColor3 = K.border}, 0.1):Play() end)
	box.FocusLost:Connect(function(enter)
		tw(box, {BackgroundColor3 = K.bg}, 0.1):Play()
		changedEvent:Fire(box.Text, enter)
	end)
	registerThemeUpdater(function()
		box.BackgroundColor3 = K.bg
		box.PlaceholderColor3 = K.muted
		box.TextColor3 = K.text
	end, box)
	return {
		frame = box, getText = function() return box.Text end,
		setText = function(t) box.Text = t; changedEvent:Fire(box.Text, false) end,
		changed = changedEvent.Event,
	}
end

local function makeColorPicker(parent, defaultColor, onOpenStart)
	local col = defaultColor or Color3.new(1, 1, 1)
	local h, s, v = col:ToHSV()
	local changedEvent = Instance.new("BindableEvent")
	local open = false

	local wrap = frame(parent, {name = "CPWrap", trans = 1, size = UDim2.new(0, 44, 0, 24), z = 10})

	local preview = btn(wrap, {name = "Preview", text = "", color = col,
		sz = UDim2.new(1, 0, 1, 0), z = 11})
	rnd(preview, 7)
	brd(preview, "border", 1)

	local PANEL_W, PANEL_H = 200, 170
	local panel = inst("CanvasGroup", {
		Name = "Panel", BackgroundColor3 = K.raised, GroupTransparency = 1, ClipsDescendants = true,
		Size = UDim2.new(0, PANEL_W, 0, PANEL_H), Position = UDim2.new(1, -PANEL_W, 0, 28), ZIndex = 150,
	}, wrap)
	registerThemeUpdater(function() panel.BackgroundColor3 = K.raised end, panel)
	local panelScale = inst("UIScale", {Scale = 0.92}, panel)
	wrap.AncestryChanged:Connect(function(_, p) if not p then panel:Destroy() end end)
	rnd(panel, 10)
	brd(panel, "border", 1)
	panel.Visible = false

	local svMap = inst("TextButton", {
		Name = "SVMap", BackgroundColor3 = Color3.fromHSV(h, 1, 1), Text = "",
		Size = UDim2.new(1, -16, 0, 100), Position = UDim2.new(0, 8, 0, 8), ZIndex = 151, AutoButtonColor = false,
	}, panel)
	rnd(svMap, 6)
	local wg = frame(svMap, {name = "WhiteGrad", size = UDim2.fromScale(1, 1), color = Color3.new(1, 1, 1), z = 152})
	rnd(wg, 6)
	inst("UIGradient", {Color = ColorSequence.new(Color3.new(1, 1, 1)),
		Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)}}, wg)
	local bgF = frame(svMap, {name = "BlackGrad", size = UDim2.fromScale(1, 1), color = Color3.new(0, 0, 0), z = 153})
	rnd(bgF, 6)
	inst("UIGradient", {Color = ColorSequence.new(Color3.new(0, 0, 0)), Rotation = 90,
		Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)}}, bgF)
	local svCursor = frame(bgF, {size = UDim2.new(0, 12, 0, 12), trans = 1, anchor = Vector2.new(0.5, 0.5),
		pos = UDim2.new(s, 0, 1 - v, 0), z = 155})
	rnd(svCursor, 99)
	brd(svCursor, Color3.new(1, 1, 1), 2)

	local hueTrack = inst("TextButton", {
		Name = "HueTrack", BackgroundColor3 = Color3.new(1, 1, 1), Text = "",
		Size = UDim2.new(1, -16, 0, 14), Position = UDim2.new(0, 8, 0, 116), ZIndex = 151, AutoButtonColor = false,
	}, panel)
	rnd(hueTrack, 7)
	inst("UIGradient", {Color = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)), ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255, 255, 0)),
		ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0, 255, 0)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 255, 255)),
		ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0, 0, 255)), ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255, 0, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0))}}, hueTrack)
	local hCursor = frame(hueTrack, {size = UDim2.new(0, 5, 1, 4), pos = UDim2.new(h, 0, 0.5, 0),
		anchor = Vector2.new(0.5, 0.5), color = Color3.new(1, 1, 1), z = 155})
	rnd(hCursor, 2)
	brd(hCursor, Color3.new(0, 0, 0), 1)

	local hexSwatch = inst("Frame", {Name = "HexSwatch", BackgroundColor3 = col, BorderSizePixel = 0,
		Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(0, 8, 0, 138), ZIndex = 151}, panel)
	rnd(hexSwatch, 6)
	brd(hexSwatch, "border", 1)

	local function updateColor(silence)
		col = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = col
		hexSwatch.BackgroundColor3 = col
		svMap.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		svCursor.Position = UDim2.new(math.clamp(s, 0, 1), 0, math.clamp(1 - v, 0, 1), 0)
		hCursor.Position = UDim2.new(math.clamp(h, 0, 1), 0, 0.5, 0)
		if not silence then changedEvent:Fire(col) end
	end

	local dragSV, dragH = false, false
	local function updateSV(inp)
		local px = math.clamp(inp.Position.X - svMap.AbsolutePosition.X, 0, svMap.AbsoluteSize.X)
		local py = math.clamp(inp.Position.Y - svMap.AbsolutePosition.Y, 0, svMap.AbsoluteSize.Y)
		local ns, nv = px / svMap.AbsoluteSize.X, 1 - (py / svMap.AbsoluteSize.Y)
		if ns == s and nv == v then return end
		s, v = ns, nv
		updateColor()
	end
	local function updateH(inp)
		local nh = math.clamp(inp.Position.X - hueTrack.AbsolutePosition.X, 0, hueTrack.AbsoluteSize.X) / hueTrack.AbsoluteSize.X
		if nh == h then return end
		h = nh
		updateColor()
	end

	local dragConns = {}
	local function stopDrag()
		dragSV, dragH = false, false
		for _, c in ipairs(dragConns) do c:Disconnect() end
		table.clear(dragConns)
	end
	local function startDrag()
		if #dragConns > 0 then return end
		dragConns[1] = UIS.InputChanged:Connect(function(inp)
			if inp.UserInputType == MOUSE_MOVE or inp.UserInputType == TOUCH then
				if dragSV then updateSV(inp) end
				if dragH then updateH(inp) end
			end
		end)
		dragConns[2] = UIS.InputEnded:Connect(function(inp) if isPress(inp) then stopDrag() end end)
	end
	svMap.InputBegan:Connect(function(inp) if isPress(inp) then dragSV = true; updateSV(inp); startDrag() end end)
	hueTrack.InputBegan:Connect(function(inp) if isPress(inp) then dragH = true; updateH(inp); startDrag() end end)
	wrap.Destroying:Connect(stopDrag)

	local function closeCP()
		if not open then return end
		open = false
		raise(wrap, false)
		setScrollPad(wrap, 0)
		tw(panel, {GroupTransparency = 1}, 0.12):Play()
		local st = tw(panelScale, {Scale = 0.92}, 0.12)
		st.Completed:Connect(function() if not open then panel.Visible = false end end)
		st:Play()
	end

	preview.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		if open then closeCP() return end
		open = true
		raise(wrap, true)
		panel.Visible = true
		panel.GroupTransparency = 1
		panelScale.Scale = 0.92
		setScrollPad(wrap, PANEL_H)
		tw(panel, {GroupTransparency = 0}, 0.16):Play()
		tw(panelScale, {Scale = 1}, 0.2, Enum.EasingStyle.Back):Play()
	end)

	local hexBox = inst("TextBox", {
		BackgroundColor3 = K.bg, BorderSizePixel = 0, TextColor3 = K.text,
		Font = Enum.Font.Code, TextSize = 11, Size = UDim2.new(1, -46, 0, 20),
		Position = UDim2.new(0, 34, 0, 138), ZIndex = 151, ClearTextOnFocus = false, Text = "",
	}, panel)
	rnd(hexBox, 6)
	brd(hexBox, "border", 1)
	registerThemeUpdater(function() hexBox.BackgroundColor3 = K.bg; hexBox.TextColor3 = K.text end, hexBox)

	local function updateHex()
		hexBox.Text = string.format("#%02X%02X%02X", math.floor(col.R * 255 + 0.5), math.floor(col.G * 255 + 0.5), math.floor(col.B * 255 + 0.5))
	end
	changedEvent.Event:Connect(updateHex)
	hexBox.FocusLost:Connect(function()
		local ok, c = pcall(Color3.fromHex, hexBox.Text)
		if ok and c then h, s, v = c:ToHSV(); updateColor(false) else updateHex() end
	end)
	updateHex()
	updateColor(true)

	return {
		frame = wrap, getValue = function() return col end,
		setValue = function(nc) col = nc; h, s, v = col:ToHSV(); updateColor(false); updateHex() end,
		changed = changedEvent.Event, close = closeCP,
	}
end

----------------------------------------------------------------------
-- library
----------------------------------------------------------------------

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

local VantixPanels = {}
local function closeVantixPanels()
	for _, p in ipairs(VantixPanels) do pcall(function() p:Destroy() end) end
	table.clear(VantixPanels)
end

function VantixUI:SetTheme(name) setTheme(name) end
function VantixUI:GetTheme() return activeThemeName end
function VantixUI:SetAccentColor(color) setAccentColor(color) end
function VantixUI:GetAccentColor() return K.white end

local function getGuiParent()
	local p = CoreGui
	pcall(function()
		if typeof(gethui) == "function" then p = gethui()
		elseif typeof(cloneref) == "function" then p = cloneref(CoreGui) end
	end)
	return p
end

local function keyName(k)
	if not k or k == Enum.KeyCode.Unknown then return "None" end
	if k == Enum.UserInputType.MouseButton3 then return "Mouse3" end
	return k.Name
end

local DEFAULT_LOCK_REASON = "Your executor is lacking functions to support this feature."

function VantixUI:CreateWindow(config)
	config = config or {}
	if config.Theme and THEMES[config.Theme] then setTheme(config.Theme) end
	if config.AccentColor then setAccentColor(config.AccentColor) end

	local allDropdownClosers = {}
	local allToggles = {}
	local function disableAllToggles()
		for _, t in ipairs(allToggles) do
			pcall(function() if t:Get() then t:Set(false) end end)
		end
	end

	local MOBILE = isMobile()
	local vp = camera.ViewportSize
	local WIN_W, WIN_H
	if MOBILE then
		WIN_W = math.min(vp.X - 20, 680)
		WIN_H = math.min(vp.Y - 40, 420)
	else
		WIN_W = config.Size and math.clamp(config.Size[1], 200, vp.X - 20) or math.min(vp.X - 20, 680)
		WIN_H = config.Size and math.clamp(config.Size[2], 200, vp.Y - 40) or math.min(vp.Y - 40, 420)
	end
	local SIDE_W = math.clamp(math.floor(WIN_W * 0.25), 100, 180)
	local TITLE = config.Title or "Vantix"
	local LOGO = (config.Logo or config.LogoID) and tostring(config.Logo or config.LogoID) or LOGO_ASSET
	local TWO_COL = (WIN_W - SIDE_W) >= 470

	local guiParent = getGuiParent()
	local existing = getgenv().VantixUIGui
	if typeof(existing) ~= "Instance" or not existing.Parent then existing = nil end
	existing = existing or guiParent:FindFirstChild("VantixUI") or CoreGui:FindFirstChild("VantixUI")
	if existing then existing:Destroy() end
	closeVantixPanels()

	local sg = inst("ScreenGui", {
		Name = randomName(), ResetOnSpawn = false,
		IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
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

	local cursorSink = inst("TextButton", {
		Name = "CursorSink", Modal = true, Text = "", AutoButtonColor = false,
		BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1),
		Position = UDim2.fromOffset(-10, -10), Visible = false,
	}, sg)

	pcall(function() RunService:UnbindFromRenderStep("VantixUICursorFree") end)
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
	cursorSink:GetPropertyChangedSignal("Visible"):Connect(function() setCursorStep(cursorSink.Visible) end)
	sg.Destroying:Connect(function() setCursorStep(false) end)

	local win = frame(sg, {
		name = "Win", colorKey = "bg", trans = 0.04,
		size = UDim2.new(0, WIN_W, 0, 0),
		pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 2,
	})
	brd(win, "borderHi", 1, 0.4)
	rnd(win, CORNER)
	local winGrad = inst("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.1)}),
	}, win)

	local outerGlow = frame(win, {
		name = "OuterGlow", colorKey = "white", trans = 0.94,
		size = UDim2.new(1, 12, 1, 12), pos = UDim2.new(0, -6, 0, -6), z = 1,
	})
	rnd(outerGlow, CORNER + 4)

	local minWinW, minWinH = WIN_W, WIN_H
	local maxWinW, maxWinH = 900, 700
	local userResized, introTween = false, nil

	local resizeHandle = frame(win, {
		name = "ResizeHandle", colorKey = "white", trans = 1,
		size = UDim2.new(0, 26, 0, 26), pos = UDim2.new(1, -5, 1, -5), z = 20, clip = true,
	})
	local resizeCurve = frame(resizeHandle, {
		name = "Curve", colorKey = "bg", trans = 1,
		size = UDim2.new(0, 36, 0, 36), pos = UDim2.new(0, -18, 0, -18), z = 20,
	})
	rnd(resizeCurve, 99)
	local resizeStrk = inst("UIStroke", {Color = K.white, Thickness = 3, Transparency = 0.62}, resizeCurve)
	registerThemeUpdater(function() resizeStrk.Color = K.white end, resizeStrk)

	local grabLine = frame(win, {
		name = "GrabLine", colorKey = "white", trans = 0.62,
		size = UDim2.new(0.4, 0, 0, 3), pos = UDim2.new(0.5, 0, 1, 10), anchor = Vector2.new(0.5, 0), z = 20,
	})
	rnd(grabLine, 99)
	local grabHandle = inst("TextButton", {
		Name = "GrabHandle", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.new(0.4, 24, 0, 22), Position = UDim2.new(0.5, 0, 1, 2), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 21,
	}, win)
	do
		local gDrag, gds, gws
		grabHandle.MouseEnter:Connect(function() tw(grabLine, {BackgroundTransparency = 0.25}, 0.12):Play() end)
		grabHandle.MouseLeave:Connect(function() if not gDrag then tw(grabLine, {BackgroundTransparency = 0.62}, 0.12):Play() end end)
		grabHandle.InputBegan:Connect(function(inp)
			if isPress(inp) and not gDrag then
				gDrag = true; gds = inp.Position; gws = win.Position
				windowDrag(function(m)
					local d = m.Position - gds
					win.Position = UDim2.new(gws.X.Scale, gws.X.Offset + d.X, gws.Y.Scale, gws.Y.Offset + d.Y)
				end, function()
					gDrag = false; tw(grabLine, {BackgroundTransparency = 0.62}, 0.12):Play()
				end)
			end
		end)
	end

	local resizeBtn = inst("TextButton", {
		BackgroundTransparency = 1, Text = "", Size = UDim2.new(0, 44, 0, 44),
		Position = UDim2.new(1, 10, 1, 10), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 25, AutoButtonColor = false,
	}, win)
	do
		local rDragging, rStartInput, rStartSize = false, Vector2.zero, Vector2.zero
		local function onResize(inp)
			local nw = math.clamp(rStartSize.X + inp.Position.X - rStartInput.X, minWinW, maxWinW)
			local nh = math.clamp(rStartSize.Y + inp.Position.Y - rStartInput.Y, minWinH, maxWinH)
			userResized = true
			if introTween then pcall(function() introTween:Cancel() end); introTween = nil end
			win.Size = UDim2.new(0, nw, 0, nh)
		end
		resizeBtn.InputBegan:Connect(function(inp)
			if isPress(inp) and not rDragging then
				rDragging = true
				rStartInput = Vector2.new(inp.Position.X, inp.Position.Y)
				rStartSize = Vector2.new(win.AbsoluteSize.X, win.AbsoluteSize.Y)
				windowDrag(onResize, function() rDragging = false end)
			end
		end)
		resizeBtn.MouseEnter:Connect(function() tw(resizeStrk, {Transparency = 0.2}, 0.1):Play() end)
		resizeBtn.MouseLeave:Connect(function() tw(resizeStrk, {Transparency = 0.62}, 0.1):Play() end)
	end

	-- intro layer
	local loadLayer = frame(win, {name = "Load", colorKey = "bg", z = 30, clip = true})
	rnd(loadLayer, CORNER)
	local logoWrap = frame(loadLayer, {
		name = "LW", colorKey = "bg", trans = 1, size = UDim2.new(0, 140, 0, 105),
		pos = UDim2.new(0.5, 0, 0.5, -12), anchor = Vector2.new(0.5, 0.5), z = 31,
	})
	local logoImg = inst("ImageLabel", {
		Name = "LogoMark", BackgroundTransparency = 1, Image = assetImage(LOGO), ImageTransparency = 1,
		ImageColor3 = K.logoTop, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(0.8, 0.8),
		Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 32,
	}, logoWrap)
	local logoScale = inst("UIScale", {Scale = 0.72}, logoImg)
	local function logoSeq()
		return ColorSequence.new({
			ColorSequenceKeypoint.new(0, K.logoTop), ColorSequenceKeypoint.new(0.45, K.logoMid), ColorSequenceKeypoint.new(1, K.logoBot),
		})
	end
	local logoGrad = inst("UIGradient", {Rotation = 90, Color = logoSeq()}, logoImg)
	registerThemeUpdater(function() logoGrad.Color = logoSeq() end, logoGrad)

	local loadSub = lbl(loadLayer, {
		text = string.upper(TITLE), font = Enum.Font.BuilderSans, size = 12, colorKey = "muted", trans = 1,
		sz = UDim2.new(0, 260, 0, 18), pos = UDim2.new(0.5, 0, 0.5, 36), anchor = Vector2.new(0.5, 0),
		xa = Enum.TextXAlignment.Center, z = 32,
	})
	local shimF = frame(loadLayer, {name = "Shim", colorKey = "white", trans = 1, z = 35})
	local shimG = inst("UIGradient", {
		Rotation = 45,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1),
			NumberSequenceKeypoint.new(0.5, 0.82), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
		}),
	}, shimF)

	-- titlebar
	local titlebar = frame(win, {name = "Titlebar", colorKey = "bg", trans = 1, size = UDim2.new(1, 0, 0, 42), z = 5})
	titlebar.Visible = false
	frame(titlebar, {name = "Div", colorKey = "border", trans = 0.4, size = UDim2.new(1, 0, 0, 1), pos = UDim2.new(0, 0, 1, -1), z = 6})

	local titleLbl = lbl(titlebar, {
		text = TITLE, font = Enum.Font.BuilderSansBold, size = 17, colorKey = "white",
		sz = UDim2.new(0, SIDE_W - 20, 1, 0), pos = UDim2.new(0, 18, 0, 0), z = 6,
	})
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local tagContainer = frame(titlebar, {
		name = "TagContainer", trans = 1, size = UDim2.new(0, 300, 1, 0),
		pos = UDim2.new(0, SIDE_W + 16, 0, 0), z = 6,
	})
	list(tagContainer, 8, Enum.FillDirection.Horizontal, {VerticalAlignment = Enum.VerticalAlignment.Center})

	-- sub-page pills (center of the titlebar)
	local pillHolder = frame(titlebar, {
		name = "Pills", colorKey = "surface", trans = 0.35,
		size = UDim2.new(0, 0, 0, 28), pos = UDim2.new(0.5, SIDE_W / 2, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 6,
	})
	pillHolder.AutomaticSize = Enum.AutomaticSize.X
	pillHolder.Visible = false
	rnd(pillHolder, 99)
	brd(pillHolder, "border", 1, 0.5)
	pad(pillHolder, 3, 3, 3, 3)
	list(pillHolder, 2, Enum.FillDirection.Horizontal, {VerticalAlignment = Enum.VerticalAlignment.Center})

	local ctrlFrame = frame(titlebar, {
		name = "Controls", trans = 1, size = UDim2.new(0, 116, 0, 32),
		pos = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 6,
	})
	list(ctrlFrame, 6, Enum.FillDirection.Horizontal, {
		HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center,
	})

	local function makeCtrlBtn(iconName, name, isClose, fallbackText)
		local b = btn(ctrlFrame, {name = name, colorKey = "raised", trans = 1, sz = UDim2.new(0, 30, 0, 30), z = 7})
		rnd(b, 99)
		b:SetAttribute("colorKey", "raised")
		b:SetAttribute("tcKey", "text")
		local ic
		if lucide and getLucide(iconName) ~= "" then
			ic = img(b, {name = "Icon", img = getLucide(iconName), colorKey = "sub",
				sz = UDim2.new(0, 18, 0, 18), pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 8})
		else
			ic = lbl(b, {name = "Icon", text = fallbackText or "?", font = Enum.Font.BuilderSansBold, size = 14, colorKey = "sub",
				xa = Enum.TextXAlignment.Center, z = 8})
		end
		local prop = ic:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
		b.MouseEnter:Connect(function()
			b:SetAttribute("Hovered", true)
			tw(b, {BackgroundTransparency = 0, BackgroundColor3 = isClose and Color3.fromRGB(220, 60, 60) or K.border}, 0.1):Play()
			tw(ic, {[prop] = K.white}, 0.1):Play()
		end)
		b.MouseLeave:Connect(function()
			b:SetAttribute("Hovered", false)
			tw(b, {BackgroundTransparency = 1, BackgroundColor3 = K.raised}, 0.1):Play()
			tw(ic, {[prop] = K.sub}, 0.1):Play()
		end)
		return b, ic
	end

	local searchBtn, searchIc = makeCtrlBtn("search", "Search", false, "?")
	local minBtn = makeCtrlBtn("minus", "Minimize", false, "-")
	local closeBtn = makeCtrlBtn("x", "Close", true, "x")
	searchBtn.LayoutOrder, minBtn.LayoutOrder, closeBtn.LayoutOrder = 0, 1, 2
	if searchIc:IsA("ImageLabel") then searchIc.Size = UDim2.new(0, 16, 0, 16) end

	local function closeWindow()
		if win:GetAttribute("Closing") then return end
		win:SetAttribute("Closing", true)
		teardown()
		local winScale = inst("UIScale", {Scale = 1}, win)
		tw(winScale, {Scale = 0}, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In):Play()
		pcall(function() tw(outerGlow, {BackgroundTransparency = 1}, 0.15):Play() end)
		task.delay(0.25, function() sg:Destroy() end)
	end
	closeBtn.MouseButton1Click:Connect(closeWindow)

	-- floating "open" pill (kept hidden, same as the original lib)
	local pillText = "Open " .. TITLE
	local pillTextX = lucide and 33 or 10
	local pillTextPad = 14
	local pillW = math.max(140, textW(pillText, 12) + 41 + pillTextX + pillTextPad)

	local minOverlay = frame(sg, {
		name = "MinOverlay", colorKey = "bg", size = UDim2.new(0, pillW, 0, 38),
		pos = UDim2.new(0.5, 0, 0.05, 0), anchor = Vector2.new(0.5, 0.5), z = 100,
	})
	rnd(minOverlay, 14)
	brd(minOverlay, "borderHi", 1)
	minOverlay.Visible = false
	local minGlow = frame(minOverlay, {
		name = "OuterGlow", colorKey = "white", trans = 0.93,
		size = UDim2.new(1, 10, 1, 10), pos = UDim2.new(0, -5, 0, -5), z = 99,
	})
	rnd(minGlow, 18)

	local dragArea = inst("TextButton", {
		Name = "DragArea", BackgroundTransparency = 1, Text = "",
		Size = UDim2.new(0, 40, 1, 0), ZIndex = 102, AutoButtonColor = false,
	}, minOverlay)
	local dragIcon, dragIconProp
	if lucide then
		dragIcon = img(dragArea, {img = getLucide("move"), colorKey = "sub", sz = UDim2.new(0, 16, 0, 16),
			pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 103})
		dragIconProp = "ImageColor3"
	else
		dragIcon = lbl(dragArea, {text = "+", size = 16, colorKey = "sub", xa = Enum.TextXAlignment.Center, z = 103})
		dragIconProp = "TextColor3"
	end
	dragArea.MouseEnter:Connect(function() tw(dragIcon, {[dragIconProp] = K.white}, 0.1):Play() end)
	dragArea.MouseLeave:Connect(function() tw(dragIcon, {[dragIconProp] = K.sub}, 0.1):Play() end)
	frame(minOverlay, {name = "Sep", colorKey = "border", size = UDim2.new(0, 1, 0, 18), pos = UDim2.new(0, 40, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 102})

	local clickArea = inst("TextButton", {
		Name = "ClickArea", BackgroundTransparency = 1, Text = "",
		Size = UDim2.new(1, -41, 1, 0), Position = UDim2.new(0, 41, 0, 0), ZIndex = 102, AutoButtonColor = false,
	}, minOverlay)
	if lucide then
		img(clickArea, {img = getLucide("layout-dashboard"), colorKey = "white", sz = UDim2.new(0, 16, 0, 16),
			pos = UDim2.new(0, 10, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 103})
	end
	lbl(clickArea, {text = pillText, size = 12, colorKey = "white",
		sz = UDim2.new(1, -(pillTextX + pillTextPad), 1, 0), pos = UDim2.new(0, pillTextX, 0, 0), z = 103})
	clickArea.MouseEnter:Connect(function() tw(minOverlay, {BackgroundColor3 = K.raised}, 0.12):Play() end)
	clickArea.MouseLeave:Connect(function() tw(minOverlay, {BackgroundColor3 = K.bg}, 0.12):Play() end)

	local topInset = 36
	pcall(function() topInset = game:GetService("GuiService"):GetGuiInset().Y end)
	local savedMinPos = UDim2.new(0.5, 0, 0, topInset + 70)
	do
		local dd, ds, ws = false, nil, nil
		dragArea.InputBegan:Connect(function(inp)
			if isPress(inp) and not dd then
				dd = true; ds = inp.Position; ws = minOverlay.Position
				windowDrag(function(m)
					local d = m.Position - ds
					minOverlay.Position = UDim2.new(ws.X.Scale, ws.X.Offset + d.X, ws.Y.Scale, ws.Y.Offset + d.Y)
					savedMinPos = minOverlay.Position
				end, function() dd = false end)
			end
		end)
	end

	local minimized, animating = false, false
	local requireOpenButton = false
	local showOpenButton = false
	local openButtonListeners = {}
	local winRestorePos = win.Position

	local function setShowOpenButton()
		showOpenButton = false
		minOverlay.Visible = false
		for _, l in ipairs(openButtonListeners) do pcall(l, false) end
	end

	local function doMinimize()
		if minimized or animating then return end
		animating = true
		minimized = true
		cursorSink.Visible = false
		for _, c in ipairs(allDropdownClosers) do pcall(c) end
		resizeBtn.Visible = false
		resizeHandle.Visible = false
		win.ClipsDescendants = true
		tw(outerGlow, {BackgroundTransparency = 1}, 0.1):Play()
		local curSize = win.Size
		win:SetAttribute("RestoreSizeX", curSize.X.Offset)
		win:SetAttribute("RestoreSizeY", curSize.Y.Offset)
		winRestorePos = win.Position

		if showOpenButton then
			minOverlay.Visible = true
			minOverlay.ZIndex = 1000
			minOverlay.BackgroundTransparency = 0
			minOverlay.Position = UDim2.new(savedMinPos.X.Scale, savedMinPos.X.Offset, savedMinPos.Y.Scale, savedMinPos.Y.Offset - 40)
			tw(minOverlay, {Position = savedMinPos}, 0.35, Enum.EasingStyle.Back):Play()
		else
			minOverlay.Visible = false
		end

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
		if showOpenButton then
			win.Size = UDim2.new(0, pillW, 0, 0)
			win.Position = savedMinPos
		else
			win.Size = UDim2.new(0, rW, 0, 0)
			win.Position = winRestorePos
		end
		win.BackgroundTransparency = 1
		local tr = tw(win, {Size = UDim2.new(0, rW, 0, rH), Position = winRestorePos, BackgroundTransparency = 0.04}, 0.3)
		tr.Completed:Connect(function()
			win.ClipsDescendants = false
			tw(outerGlow, {BackgroundTransparency = 0.94}, 0.15):Play()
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
	local function setToggleKey(key) toggleKey = key end
	local capturing = false

	if getgenv().VantixUIToggleConn then
		pcall(function() getgenv().VantixUIToggleConn:Disconnect() end)
	end
	getgenv().VantixUIToggleConn = bind(UIS.InputBegan, function(inp)
		if toggleKey and inp.KeyCode == toggleKey and not capturing and not UIS:GetFocusedTextBox() then
			if minimized then doRestore() else doMinimize() end
		end
	end)

	do
		local dragging, ds, ws = false, nil, nil
		titlebar.InputBegan:Connect(function(inp)
			if isPress(inp) and not dragging then
				dragging = true; ds = inp.Position; ws = win.Position
				windowDrag(function(m)
					local d = m.Position - ds
					win.Position = UDim2.new(ws.X.Scale, ws.X.Offset + d.X, ws.Y.Scale, ws.Y.Offset + d.Y)
				end, function() dragging = false end)
			end
		end)
	end

	local body = frame(win, {
		name = "Body", trans = 1, size = UDim2.new(1, 0, 1, -42), pos = UDim2.new(0, 0, 0, 42), z = 4, clip = true,
	})
	rnd(body, CORNER)
	body.Visible = false

	local sidebar, sidebarScroll
	local tabs = {}          -- key -> tab data
	local navItems = {}      -- key -> {kind, ...}
	local activeKey = nil
	local searchQuery = ""
	local searchOpen = false
	local tabCount = 0
	local tagCount = 0

	local function refreshTop()
		local t = activeKey and tabs[activeKey]
		local hasPills = t and #t.pages > 1
		pillHolder.Visible = (hasPills and not searchOpen) and true or false
		for k, tab in pairs(tabs) do tab.pillBtnsVisible(k == activeKey) end
		tagContainer.Visible = not pillHolder.Visible and not searchOpen
	end

	local function paintNav()
		for key, it in pairs(navItems) do
			local active = key == activeKey
			if it.kind == "tab" then
				tw(it.accent, {BackgroundTransparency = active and 0 or 1}, 0.15):Play()
				it.lbl.Font = active and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
				it.lbl:SetAttribute("tcKey", active and "white" or "sub")
				tw(it.lbl, {TextColor3 = active and K.white or K.sub}, 0.15):Play()
				if it.icon then
					it.icon:SetAttribute("tcKey", active and "white" or "sub")
					tw(it.icon, {ImageColor3 = active and K.white or K.sub}, 0.15):Play()
				end
				tw(it.bg, {BackgroundTransparency = active and 0.92 or 1}, 0.15):Play()
			elseif it.kind == "sub" then
				it.lbl.Font = active and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
				it.lbl:SetAttribute("tcKey", active and "white" or "sub")
				tw(it.lbl, {TextColor3 = active and K.white or K.sub}, 0.15):Play()
				tw(it.dot, {BackgroundTransparency = active and 0 or 1}, 0.15):Play()
				tw(it.bg, {BackgroundTransparency = active and 0.9 or 1}, 0.15):Play()
			end
		end
	end

	local function setNav(key)
		activeKey = key
		for _, c in ipairs(allDropdownClosers) do pcall(c) end
		for k, tab in pairs(tabs) do tab.content.Visible = (k == key) end
		paintNav()
		refreshTop()
	end

	local function applySearch()
		local q = string.lower(searchQuery)
		local searching = q ~= ""
		for _, tab in pairs(tabs) do
			for _, page in ipairs(tab.pages) do
				for _, card in ipairs(page.cards) do
					local cardHit = searching and string.find(card.text, q, 1, true) ~= nil
					local any = false
					for _, it in ipairs(card.items) do
						local hit = not searching or cardHit or string.find(it.text, q, 1, true) ~= nil
						it.inst.Visible = hit
						if hit then any = true end
					end
					card.frame.Visible = not searching or any or cardHit
				end
			end
		end
	end

	-- search
	local searchBox = inst("TextBox", {
		Name = "SearchBox", AutoLocalize = false, BackgroundColor3 = K.bg, BorderSizePixel = 0,
		Font = Enum.Font.BuilderSansMedium, Text = "", PlaceholderText = "Search", PlaceholderColor3 = K.muted,
		TextColor3 = K.text, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false,
		TextTruncate = Enum.TextTruncate.AtEnd, ClipsDescendants = true,
		Size = UDim2.new(0, 0, 0, 28), Position = UDim2.new(1, -132, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
		ZIndex = 7, Visible = false, TextEditable = false,
	}, titlebar)
	rnd(searchBox, 99)
	local searchStroke = brd(searchBox, "border", 1)
	pad(searchBox, 12, 10, 0, 0)
	registerThemeUpdater(function()
		searchBox.BackgroundColor3 = K.bg
		searchBox.PlaceholderColor3 = K.muted
		searchBox.TextColor3 = K.text
	end, searchBox)

	local function paintSearchBtn()
		local prop = searchIc:IsA("ImageLabel") and "ImageColor3" or "TextColor3"
		if searchOpen then
			tw(searchBtn, {BackgroundTransparency = 0, BackgroundColor3 = K.border}, 0.1):Play()
			tw(searchIc, {[prop] = K.white}, 0.1):Play()
		else
			tw(searchBtn, {BackgroundTransparency = 1}, 0.1):Play()
			tw(searchIc, {[prop] = K.sub}, 0.1):Play()
		end
	end
	searchBtn.MouseLeave:Connect(function() task.defer(paintSearchBtn) end)

	local function setSearchOpen(on)
		if on == searchOpen then return end
		searchOpen = on
		paintSearchBtn()
		if on then
			searchBox.TextEditable = true
			searchBox.Visible = true
			tw(searchBox, {Size = UDim2.new(0, 170, 0, 28)}, 0.2):Play()
			searchBox:CaptureFocus()
		else
			searchBox:ReleaseFocus()
			searchBox.TextEditable = false
			searchBox.Text = ""
			local t = tw(searchBox, {Size = UDim2.new(0, 0, 0, 28)}, 0.15)
			t.Completed:Connect(function() if not searchOpen then searchBox.Visible = false end end)
			t:Play()
		end
		refreshTop()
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

	-- keybind popup
	local popTarget
	local boundToggles = {}
	local popBackdrop = inst("TextButton", {
		Name = "KeyPopBackdrop", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = 400, Visible = false,
	}, sg)
	local pop = frame(sg, {name = "KeyPop", colorKey = "raised", size = UDim2.new(0, 200, 0, 0), z = 401})
	pop.AutomaticSize = Enum.AutomaticSize.Y
	pop.Visible = false
	rnd(pop, 10)
	brd(pop, "border", 1)
	pad(pop, 10, 10, 8, 10)
	list(pop, 6)

	local popTitle = lbl(pop, {text = "Keybind", font = Enum.Font.BuilderSansBold, size = 13, colorKey = "white", sz = UDim2.new(1, 0, 0, 18), z = 402})
	popTitle.TextTruncate = Enum.TextTruncate.AtEnd
	popTitle.LayoutOrder = 1

	local keyRow = frame(pop, {name = "KeyRow", trans = 1, size = UDim2.new(1, 0, 0, 26), z = 402})
	keyRow.LayoutOrder = 2
	lbl(keyRow, {text = "Key", size = 12, colorKey = "sub", sz = UDim2.new(0, 60, 1, 0), z = 403})
	local popKeyBtn = btn(keyRow, {name = "Key", text = "None", size = 12, colorKey = "bg", tcKey = "text",
		sz = UDim2.new(0, 110, 0, 26), pos = UDim2.new(1, 0, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 403})
	rnd(popKeyBtn, 6)
	brd(popKeyBtn, "border", 1)

	local modeRow = frame(pop, {name = "ModeRow", trans = 1, size = UDim2.new(1, 0, 0, 26), z = 402})
	modeRow.LayoutOrder = 3
	lbl(modeRow, {text = "Mode", size = 12, colorKey = "sub", sz = UDim2.new(0, 60, 1, 0), z = 403})
	local seg = frame(modeRow, {name = "Seg", colorKey = "bg", size = UDim2.new(0, 110, 0, 26), pos = UDim2.new(1, 0, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 403})
	rnd(seg, 6)
	brd(seg, "border", 1)
	local modeBtns = {}
	for i, m in ipairs({"Toggle", "Hold"}) do
		local b = btn(seg, {name = m, text = m, size = 12, colorKey = "bg", tcKey = "sub",
			sz = UDim2.new(0.5, -3, 1, -6), pos = UDim2.new(i == 1 and 0 or 0.5, i == 1 and 3 or 0, 0, 3), z = 404})
		rnd(b, 4)
		modeBtns[m] = b
	end
	local popHint = lbl(pop, {text = "Esc removes the key", size = 11, colorKey = "muted", sz = UDim2.new(1, 0, 0, 14), z = 402})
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
			local cy = ap.Y + as.Y / 2
			if cy < sp.Y or cy > sp.Y + ss.Y then pop.Visible = false return end
		end
		local v = camera.ViewportSize
		local x = math.clamp(ap.X + as.X - 200, 4, v.X - 204)
		local y = ap.Y + as.Y + 4
		if y + 124 > v.Y then y = ap.Y - 128 end
		pop.Position = UDim2.fromOffset(x, y)
		pop.Visible = true
	end

	local function openKeyPop(target, anchor)
		for _, c in ipairs(allDropdownClosers) do pcall(c) end
		popTarget = target
		popTitle.Text = target.title
		paintPop()
		local scroller = anchor:FindFirstAncestorWhichIsA("ScrollingFrame")
		placePop(anchor, scroller)
		popBackdrop.Visible = true
		popFollow = anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(function() placePop(anchor, scroller) end)
	end

	popBackdrop.MouseButton1Click:Connect(closeKeyPop)
	popKeyBtn.MouseButton1Click:Connect(function() capturing = true; paintPop() end)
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
			if middle then k = Enum.UserInputType.MouseButton3
			elseif inp.KeyCode ~= Enum.KeyCode.Escape then k = inp.KeyCode end
			popTarget.setKey(k)
			task.defer(function() capturing = false; paintPop() end)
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

	-- sidebar
	sidebar = frame(body, {name = "Sidebar", trans = 1, size = UDim2.new(0, SIDE_W, 1, 0), z = 5})
	frame(win, {name = "SidebarSep", colorKey = "border", trans = 0.4, size = UDim2.new(0, 1, 1, -42), pos = UDim2.new(0, SIDE_W - 1, 0, 42), z = 15})

	local profileH = 70
	sidebarScroll = inst("ScrollingFrame", {
		Name = "SidebarScroll", Size = UDim2.new(1, 0, 1, -profileH), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 6,
	}, sidebar)
	list(sidebarScroll, 6)
	pad(sidebarScroll, 8, 8, 10, 8)

	do
		local card = frame(sidebar, {
			name = "Profile", colorKey = "surface", trans = CARD_T,
			size = UDim2.new(1, -16, 0, 54), pos = UDim2.new(0, 8, 1, -8), anchor = Vector2.new(0, 1), z = 6,
		})
		rnd(card, CARD_R)
		brd(card, "border", 1, 0.5)
		local AVA = 36
		local avatarHolder = frame(card, {name = "Avatar", colorKey = "raised", size = UDim2.new(0, AVA, 0, AVA),
			pos = UDim2.new(0, 9, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 7})
		rnd(avatarHolder, 99)
		brd(avatarHolder, "border", 1)
		local avatarImg = inst("ImageLabel", {BackgroundTransparency = 1, Image = "", Size = UDim2.fromScale(1, 1),
			ZIndex = 8, ScaleType = Enum.ScaleType.Crop}, avatarHolder)
		rnd(avatarImg, 99)

		local txtX = AVA + 18
		local nameLbl = lbl(card, {text = player.DisplayName, font = Enum.Font.BuilderSansBold, size = 13,
			sz = UDim2.new(1, -txtX - 30, 0, 16), pos = UDim2.new(0, txtX, 0.5, -15), z = 7})
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		local execLbl = lbl(card, {text = "", size = 11, colorKey = "muted",
			sz = UDim2.new(1, -txtX - 30, 0, 14), pos = UDim2.new(0, txtX, 0.5, 2), z = 7})
		execLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local arrowB = btn(card, {name = "Arrow", colorKey = "raised", trans = 1, text = (lucide and getLucide("arrow-up-right") ~= "") and "" or ">",
			sz = UDim2.new(0, 22, 0, 22), pos = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 8})
		rnd(arrowB, 6)
		if lucide and getLucide("arrow-up-right") ~= "" then
			img(arrowB, {img = getLucide("arrow-up-right"), colorKey = "sub", sz = UDim2.new(0, 14, 0, 14),
				pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 9})
		end
		arrowB.MouseButton1Click:Connect(function()
			if config.ProfileCallback then safeCall(config.ProfileCallback) end
		end)

		task.spawn(function()
			local ok, thumb = pcall(function()
				return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.AvatarBust, Enum.ThumbnailSize.Size100x100)
			end)
			if ok and type(thumb) == "string" then avatarImg.Image = thumb end
			local execName = "Unknown"
			pcall(function()
				if identifyexecutor then execName = identifyexecutor()
				elseif getexecutorname then execName = getexecutorname() end
			end)
			execLbl.Text = execName
		end)
	end

	local contentX = SIDE_W
	local contentArea = frame(body, {
		name = "ContentArea", trans = 1, size = UDim2.new(1, -contentX, 1, 0), pos = UDim2.new(0, contentX, 0, 0), clip = true, z = 5,
	})
	rnd(contentArea, CORNER)

	do
		local BG_H = MOBILE and 150 or 220
		local BG_W = MOBILE and 470 or 680
		local bgWrap = frame(contentArea, {name = "BgLogo", trans = 1, size = UDim2.new(0, BG_W, 0, BG_H),
			pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 1})
		local bgImg = inst("ImageLabel", {
			Name = "BgMark", BackgroundTransparency = 1, Image = assetImage(LOGO), ImageColor3 = K.white, ImageTransparency = 0.9,
			ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 1,
		}, bgWrap)
		local grad = inst("UIGradient", {Rotation = 90, Color = logoSeq()}, bgImg)
		registerThemeUpdater(function() bgImg.ImageColor3 = K.white; grad.Color = logoSeq() end, bgImg)
		local bgScale = inst("UIScale", {Scale = 1}, bgWrap)
		local baseW = WIN_W - contentX
		contentArea:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			bgScale.Scale = math.max(1, contentArea.AbsoluteSize.X / baseW)
		end)
	end

	local Window = {Gui = sg}

	-- tooltip
	local tooltipBg = frame(sg, {name = "TooltipBg", colorKey = "raised", z = 179, size = UDim2.new(0, 0, 0, 26)})
	tooltipBg.Visible = false
	tooltipBg.AutomaticSize = Enum.AutomaticSize.X
	rnd(tooltipBg, 6)
	brd(tooltipBg, "borderHi", 1)
	local tooltipLbl = lbl(tooltipBg, {name = "Tooltip", text = "", size = 12, sz = UDim2.new(1, 0, 1, 0), z = 180})
	pad(tooltipLbl, 8, 8, 0, 0)
	tooltipLbl.AutomaticSize = Enum.AutomaticSize.X
	local function tooltipPos(x, y)
		local v = camera.ViewportSize
		local w = tooltipBg.AbsoluteSize.X
		tooltipBg.Position = UDim2.fromOffset(math.clamp(x + 16, 4, v.X - w - 4), math.clamp(y + 20, 4, v.Y - 30))
	end
	local function showTooltip(text, x, y)
		if not text or text == "" then return end
		tooltipLbl.Text = text
		tooltipBg.Visible = true
		tooltipPos(x, y)
	end
	local function moveTooltip(x, y) if tooltipBg.Visible then tooltipPos(x, y) end end
	local function hideTooltip() tooltipBg.Visible = false end

	function Window:CreateTag(text, bgColor, textColor, iconName, copyButton)
		tagCount += 1
		local accent = bgColor
		local tWrap = frame(tagContainer, {name = "Tag_" .. text, colorKey = "raised", size = UDim2.new(0, 0, 0, 22), z = 6})
		tWrap.AutomaticSize = Enum.AutomaticSize.X
		tWrap.LayoutOrder = tagCount
		rnd(tWrap, 99)
		brd(tWrap, accent and shade(accent, 0.85) or "border", 1)
		list(tWrap, 4, Enum.FillDirection.Horizontal, {VerticalAlignment = Enum.VerticalAlignment.Center})
		pad(tWrap, 8, 8, 0, 0)
		if iconName and lucide then
			img(tWrap, {name = "Icon", img = getLucide(iconName), color = accent, colorKey = not accent and "sub" or nil,
				sz = UDim2.new(0, 13, 0, 13), z = 7}).LayoutOrder = 0
		end
		local tLbl = lbl(tWrap, {text = text, size = 12, color = textColor, colorKey = not textColor and "text" or nil,
			sz = UDim2.new(0, 0, 0, 0), z = 7, xa = Enum.TextXAlignment.Center})
		tLbl.AutomaticSize = Enum.AutomaticSize.XY
		tLbl.LayoutOrder = 1
		if copyButton then
			tWrap.Active = true
			tWrap.MouseEnter:Connect(function(x, y) showTooltip("Click to copy", x, y) end)
			tWrap.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
			tWrap.MouseLeave:Connect(hideTooltip)
			tWrap.InputBegan:Connect(function(input)
				if not isPress(input) then return end
				if setclipboard then setclipboard(text)
				elseif toclipboard then toclipboard(text)
				else return end
				showTooltip("Copied!", input.Position.X, input.Position.Y)
				task.delay(0.8, hideTooltip)
			end)
		end
	end

	-- modals (risky / beta / locked share one builder)
	local function buildModal(titleText, iconName, iconColor, text, buttons)
		local backdrop = inst("TextButton", {
			Name = "ModalBackdrop", BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
			Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = 500,
		}, sg)
		local card = inst("CanvasGroup", {
			Name = "ModalCard", BackgroundColor3 = K.bg, GroupTransparency = 1,
			Size = UDim2.new(0, 320, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
			Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 501,
		}, backdrop)
		rnd(card, 16)
		brd(card, "borderHi", 1)
		registerThemeUpdater(function() card.BackgroundColor3 = K.bg end, card)
		local cardScale = inst("UIScale", {Scale = 0.9}, card)
		pad(card, 18, 18, 18, 18)
		list(card, 14)

		local iconOk = lucide and getLucide(iconName) ~= ""
		local header = inst("Frame", {Name = "Header", BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, iconOk and 40 or 20), LayoutOrder = 1, ZIndex = 502}, card)
		if iconOk then
			local box = inst("Frame", {Name = "IconBox", BackgroundColor3 = iconColor or K.sub, BackgroundTransparency = 0.85,
				Size = UDim2.new(0, 40, 0, 40), ZIndex = 503}, header)
			rnd(box, 12)
			img(box, {name = "Ic", img = getLucide(iconName), color = iconColor or K.sub, sz = UDim2.new(0, 22, 0, 22),
				pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 504})
		end
		lbl(header, {text = titleText, font = Enum.Font.BuilderSansBold, size = 16,
			sz = UDim2.new(1, iconOk and -52 or 0, 0, 20), pos = UDim2.new(0, iconOk and 52 or 0, 0.5, 0),
			anchor = Vector2.new(0, 0.5), z = 503})
		local bodyL = lbl(card, {text = text, font = Enum.Font.BuilderSans, size = 13, colorKey = "sub", wrap = true,
			sz = UDim2.new(1, 0, 0, 0), z = 502, ya = Enum.TextYAlignment.Top})
		bodyL.LayoutOrder = 2
		bodyL.AutomaticSize = Enum.AutomaticSize.Y

		local row = inst("Frame", {Name = "Btns", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 3, ZIndex = 502}, card)
		local closed = false
		local function close(which)
			if closed then return end
			closed = true
			tw(backdrop, {BackgroundTransparency = 1}, 0.12):Play()
			tw(card, {GroupTransparency = 1}, 0.12):Play()
			local st = tw(cardScale, {Scale = 0.92}, 0.12)
			st.Completed:Connect(function() backdrop:Destroy() end)
			st:Play()
			local b = buttons[which]
			if b and b.Callback then b.Callback() end
		end
		local n = #buttons
		for i, b in ipairs(buttons) do
			local x = btn(row, {
				name = "B" .. i, text = b.Text, font = b.Primary and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium, size = 13,
				colorKey = b.Primary and "white" or "raised", tcKey = b.Primary and "black" or "sub",
				sz = UDim2.new(1 / n, i == n and 0 or -4, 1, 0), pos = UDim2.new((i - 1) / n, (i - 1) * 0, 0, 0), z = 503,
			})
			if n == 2 then
				x.Size = UDim2.new(0.5, -4, 1, 0)
				x.Position = i == 1 and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0)
				x.AnchorPoint = i == 1 and Vector2.zero or Vector2.new(1, 0)
			end
			rnd(x, 9)
			local base = b.Primary and "white" or "raised"
			x.MouseEnter:Connect(function() tw(x, {BackgroundColor3 = b.Primary and shade(K.white, 0.85) or K.border}, 0.1):Play() end)
			x.MouseLeave:Connect(function() tw(x, {BackgroundColor3 = K[base]}, 0.1):Play() end)
			x.MouseButton1Click:Connect(function() close(i) end)
		end
		backdrop.MouseButton1Click:Connect(function() close(0) end)

		tw(backdrop, {BackgroundTransparency = 0.45}, 0.16):Play()
		tw(card, {GroupTransparency = 0}, 0.16):Play()
		tw(cardScale, {Scale = 1}, 0.2, Enum.EasingStyle.Back):Play()
	end

	local function makeConfirm(titleText, iconName, color, defaultText)
		local acknowledged, modalOpen, queue = false, false, {}
		local show
		show = function(onYes, onNo, customText)
			if acknowledged then if onYes then onYes() end return end
			if modalOpen then table.insert(queue, {onYes, onNo, customText}) return end
			modalOpen = true
			local function after()
				modalOpen = false
				local nx = table.remove(queue, 1)
				if nx then task.defer(show, nx[1], nx[2], nx[3]) end
			end
			buildModal(titleText, iconName, color, customText or defaultText, {
				{Text = "Cancel", Callback = function() if onNo then onNo() end after() end},
				{Text = "I Understand", Primary = true, Callback = function() acknowledged = true; if onYes then onYes() end after() end},
			})
		end
		return show
	end
	local showRiskyConfirm = makeConfirm("Risky Feature", "triangle-alert", RISKY, "Red features can get you detected or break stuff. Only turn them on if you know what they do.")
	local showBetaConfirm = makeConfirm("Beta Feature", "flask-conical", BETA, "Yellow features are still being tested and can be buggy or change at any time.")
	local function showLockedNotice(reason)
		buildModal("Locked", "lock", K.sub, reason, {{Text = "OK", Primary = true}})
	end

	----------------------------------------------------------------
	-- tabs / pages / cards
	----------------------------------------------------------------

	local function newPage(tab, pageName)
		local Page = {}
		local page = {name = pageName, cards = {}}

		local scroll = inst("ScrollingFrame", {
			Name = "Scroll_" .. pageName, Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 2, ScrollBarImageColor3 = K.border,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 6,
		}, tab.content)
		registerThemeUpdater(function() scroll.ScrollBarImageColor3 = K.border end, scroll)
		pad(scroll, 0, 0, 12, 14)
		list(scroll, 0, Enum.FillDirection.Vertical, {HorizontalAlignment = Enum.HorizontalAlignment.Center})
		page.scroll = scroll

		local cols = frame(scroll, {name = "Cols", trans = 1, size = UDim2.new(1, -24, 0, 0), z = 6})
		cols.AutomaticSize = Enum.AutomaticSize.Y
		list(cols, 10, Enum.FillDirection.Horizontal, {VerticalAlignment = Enum.VerticalAlignment.Top})

		local columns = {}
		for i = 1, 2 do
			local c = frame(cols, {name = "Col" .. i, trans = 1, size = UDim2.new(0.5, -5, 0, 0), z = 6})
			c.AutomaticSize = Enum.AutomaticSize.Y
			c.LayoutOrder = i
			list(c, 10)
			columns[i] = c
		end

		-- 1 or 2 columns depending on the current width, recalculated on every resize
		local function relayout()
			local two = scroll.AbsoluteSize.X >= 470
			columns[1].Size = two and UDim2.new(0.5, -5, 0, 0) or UDim2.new(1, 0, 0, 0)
			columns[2].Visible = two
			for i, cd in ipairs(page.cards) do
				local idx = two and (cd.col or ((i - 1) % 2 + 1)) or 1
				local target = columns[math.clamp(idx, 1, 2)]
				if cd.frame.Parent ~= target then cd.frame.Parent = target end
			end
		end
		scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayout)

		local card, cardData
		local rowCounter = 0

		local function newCard(title, subtitle, opts)
			opts = opts or {}
			rowCounter += 1
			card = frame(columns[1], {name = "Card_" .. (title or rowCounter), colorKey = "surface", trans = CARD_T,
				size = UDim2.new(1, 0, 0, 0), z = 7})
			card.AutomaticSize = Enum.AutomaticSize.Y
			card.LayoutOrder = rowCounter
			rnd(card, CARD_R)
			brd(card, "border", 1, 0.45)
			list(card, 0)
			pad(card, 0, 0, 2, 4)
			cardData = {frame = card, items = {}, col = opts.Column, text = string.lower((title or "") .. " " .. (subtitle or ""))}
			table.insert(page.cards, cardData)
			relayout()

			local section = {}
			if title and title ~= "" then
				local hH = subtitle and 44 or 34
				local head = frame(card, {name = "Head", trans = 1, size = UDim2.new(1, 0, 0, hH), z = 8})
				head.LayoutOrder = 0
				local ix = (opts.Icon and lucide and getLucide(opts.Icon) ~= "") and 22 or 0
				if ix > 0 then
					img(head, {name = "Icon", img = getLucide(opts.Icon), colorKey = "sub", sz = UDim2.new(0, 15, 0, 15),
						pos = UDim2.new(0, ROW_PAD, 0, subtitle and 9 or 9), z = 9})
				end
				local tl = lbl(head, {text = title, font = Enum.Font.BuilderSansBold, size = 13,
					sz = UDim2.new(1, -(ROW_PAD * 2 + ix + (opts.Toggle and 50 or 0)), 0, 18),
					pos = UDim2.new(0, ROW_PAD + ix, 0, 8), z = 9})
				tl.TextTruncate = Enum.TextTruncate.AtEnd
				cardData.titleLbl = tl
				if subtitle then
					lbl(head, {text = subtitle, font = Enum.Font.BuilderSans, size = 10, colorKey = "muted",
						sz = UDim2.new(1, -(ROW_PAD * 2 + ix + (opts.Toggle and 50 or 0)), 0, 14),
						pos = UDim2.new(0, ROW_PAD + ix, 0, 26), z = 9}).TextTruncate = Enum.TextTruncate.AtEnd
				end
				if opts.Toggle then
					local holder = frame(head, {name = "Ctl", trans = 1, size = UDim2.new(0, 38, 0, 20),
						pos = UDim2.new(1, -ROW_PAD, 0, 8), anchor = Vector2.new(1, 0), z = 9})
					local tog = makeToggle(holder, opts.Default == true, nil)
					if opts.Callback then tog.changed:Connect(guarded(opts.Callback)) end
					section.Set = function(_, v)
						if tog.getState() ~= v then tog.set(v, true) end
						if opts.Callback then safeCall(opts.Callback, v) end
					end
					section.Get = function() return tog.getState() end
					section.Changed = tog.changed
					table.insert(allToggles, section)
				end
			end
			return section
		end

		local function ensureCard()
			if not card then newCard(nil, nil, nil) end
			return card
		end
		local function endCard() card = nil end

		local function addItem(inst_, text)
			table.insert(cardData.items, {inst = inst_, text = string.lower(text or "")})
		end

		local function makeRow(title, subtitle, risky, tooltipText, beta)
			ensureCard()
			local accentColor = risky and RISKY or beta and BETA or nil
			local rowH = subtitle and 42 or 32
			local r = frame(card, {name = "Row_" .. title, trans = 1, size = UDim2.new(1, 0, 0, rowH), z = 8})
			r.LayoutOrder = #cardData.items + 1
			addItem(r, title .. " " .. (subtitle or ""))

			if tooltipText and tooltipText ~= "" then
				r.MouseEnter:Connect(function(x, y) showTooltip(tooltipText, x, y) end)
				r.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
				r.MouseLeave:Connect(hideTooltip)
			end

			local t = lbl(r, {name = "Title", text = title, size = 13, color = accentColor,
				colorKey = not accentColor and "text" or nil,
				sz = UDim2.new(0.6, 0, 0, 16), pos = UDim2.new(0, ROW_PAD, 0, subtitle and 6 or 8), z = 9})
			t.TextTruncate = Enum.TextTruncate.AtEnd
			if subtitle then
				lbl(r, {name = "Sub", text = subtitle, font = Enum.Font.BuilderSans, size = 10, colorKey = "muted",
					sz = UDim2.new(0.6, 0, 0, 14), pos = UDim2.new(0, ROW_PAD, 0, 23), z = 9}).TextTruncate = Enum.TextTruncate.AtEnd
			end
			return r
		end

		local function fitRow(r, ctrl)
			local function apply()
				local w = -(ROW_PAD * 2 + ctrl.Size.X.Offset + 8)
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.Size = UDim2.new(1, w, 0, l.Size.Y.Offset) end
				end
			end
			apply()
			ctrl:GetPropertyChangedSignal("Size"):Connect(apply)
		end

		local function makeLockBadge(r, ctrl, fadeTarget)
			fadeTarget = fadeTarget or ctrl
			local pill = frame(r, {name = "Locked", colorKey = "raised", size = UDim2.new(0, 0, 0, 20),
				pos = UDim2.new(1, 0, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 10})
			pill.AutomaticSize = Enum.AutomaticSize.X
			pill.Visible = false
			rnd(pill, 99)
			pad(pill, 8, 8, 0, 0)
			list(pill, 4, Enum.FillDirection.Horizontal, {VerticalAlignment = Enum.VerticalAlignment.Center})
			if lucide and getLucide("lock") ~= "" then
				img(pill, {name = "Ic", img = getLucide("lock"), colorKey = "muted", sz = UDim2.new(0, 11, 0, 11), z = 11}).LayoutOrder = 1
			end
			local tl = lbl(pill, {text = "Locked", size = 11, colorKey = "muted", sz = UDim2.new(0, 0, 1, 0), z = 11})
			tl.AutomaticSize = Enum.AutomaticSize.X
			tl.LayoutOrder = 2
			return function(on)
				pill.Visible = on
				pill.Position = UDim2.new(1, -(ROW_PAD + ctrl.Size.X.Offset + 8), 0.5, 0)
				local fade = on and 0.55 or 0
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.TextTransparency = fade end
				end
				if fadeTarget:IsA("GuiObject") then fadeTarget.BackgroundTransparency = on and 0.5 or 0 end
				local extra = on and ((pill.AbsoluteSize.X > 0 and pill.AbsoluteSize.X or 64) + 8) or 0
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.Size = UDim2.new(1, -(ROW_PAD * 2 + ctrl.Size.X.Offset + 8 + extra), 0, l.Size.Y.Offset) end
				end
			end
		end

		local function closeAll()
			for _, c in ipairs(allDropdownClosers) do pcall(c) end
		end

		----------------------------------------------------------------
		-- page API
		----------------------------------------------------------------

		-- AddSection(title, subtitle, {Toggle=bool, Default=bool, Callback=fn, Column=1|2})
		function Page:AddSection(title, subtitle, opts)
			if typeof(title) == "table" then
				opts = title; title = opts.Title; subtitle = opts.Subtitle
			end
			local section = newCard(title, subtitle, opts)
			return setmetatable(section, {__index = Page})
		end

		function Page:AddToggle(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Toggle", opts.Subtitle, opts.Risky, opts.Tooltip, opts.Beta)
			local lockReason = opts.Locked and (typeof(opts.Locked) == "string" and opts.Locked or DEFAULT_LOCK_REASON) or nil
			local flagGuard = opts.Risky and function(proceed) showRiskyConfirm(proceed, nil, typeof(opts.Risky) == "string" and opts.Risky or nil) end
				or opts.Beta and function(proceed) showBetaConfirm(proceed, nil, typeof(opts.Beta) == "string" and opts.Beta or nil) end
				or nil
			local function guard(proceed)
				if lockReason then showLockedNotice(lockReason) return end
				if flagGuard then flagGuard(proceed) else proceed() end
			end
			local ctl = frame(r, {name = "Ctl", trans = 1, size = UDim2.new(0, 38, 0, 22),
				pos = UDim2.new(1, -ROW_PAD, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 10})
			list(ctl, 6, Enum.FillDirection.Horizontal, {
				HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center,
			})
			local tog = makeToggle(ctl, (not lockReason) and opts.Default or false, guard)
			tog.frame.LayoutOrder = 2
			tog.frame.ZIndex = 10

			local bindKey = typeof(opts.Keybind) == "EnumItem" and opts.Keybind ~= Enum.KeyCode.Unknown and opts.Keybind or nil
			local bindMode = opts.KeyMode == "Hold" and "Hold" or "Toggle"
			local keyChanged = Instance.new("BindableEvent")
			local chipBtn, chipLbl, bindObj
			local spacer = opts.Keybind == false and not keyboardless

			local function refreshCtl()
				local w = 38
				if chipBtn then
					if bindKey or opts.Keybind == true then
						local txt = bindKey and (bindMode == "Hold" and ("Hold " .. keyName(bindKey)) or keyName(bindKey)) or "None"
						chipLbl.Text = txt
						chipLbl.TextColor3 = bindKey and K.text or K.muted
						local tx = textW(txt, 10) + 18
						chipBtn.Size = UDim2.new(0, tx, 0, 20)
						chipBtn.Visible = true
						w += tx + 6
					else
						chipBtn.Visible = false
					end
				end
				ctl.Size = UDim2.new(0, w, 0, 22)
			end

			if opts.Keybind ~= false and not keyboardless then
				chipBtn = btn(ctl, {name = "KeyChip", text = "", colorKey = "bg", trans = 0.3, sz = UDim2.new(0, 36, 0, 20), z = 10})
				chipBtn.LayoutOrder = 1
				rnd(chipBtn, 6)
				brd(chipBtn, "border", 1)
				chipLbl = lbl(chipBtn, {text = "None", size = 10, colorKey = "muted", xa = Enum.TextXAlignment.Center, z = 11})
				chipBtn.MouseEnter:Connect(function() tw(chipBtn, {BackgroundTransparency = 0}, 0.1):Play() end)
				chipBtn.MouseLeave:Connect(function() tw(chipBtn, {BackgroundTransparency = 0.3}, 0.1):Play() end)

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
					setMode = function(m) bindMode = m == "Hold" and "Hold" or "Toggle"; refreshCtl() end,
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
				chipBtn.MouseButton1Click:Connect(function() openKeyPop(bindObj, chipBtn) end)
				-- right click the row to set a key
				r.InputBegan:Connect(function(inp)
					if inp.UserInputType == Enum.UserInputType.MouseButton2 then openKeyPop(bindObj, r) end
				end)
			end
			refreshCtl()
			fitRow(r, ctl)
			local showLock = makeLockBadge(r, ctl, tog.frame)

			if opts.Callback then tog.changed:Connect(guarded(opts.Callback)) end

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
					if state and lockReason then return end
					if tog.getState() ~= state then tog.set(state, true) end
					if opts.Callback then safeCall(opts.Callback, state) end
				end,
				Get = function() return tog.getState() end,
				Changed = tog.changed,
				Lock = function(_, reason)
					lockReason = typeof(reason) == "string" and reason or DEFAULT_LOCK_REASON
					if tog.getState() then
						tog.set(false, true)
						if opts.Callback then safeCall(opts.Callback, false) end
					end
					showLock(true)
				end,
				Unlock = function() lockReason = nil; showLock(false) end,
				IsLocked = function() return lockReason ~= nil end,
			}
			if lockReason then showLock(true) end
			table.insert(allToggles, toggleObj)
			return toggleObj
		end

		function Page:AddSlider(opts)
			opts = opts or {}
			ensureCard()
			local accentColor = opts.Risky and RISKY or opts.Beta and BETA or nil
			local title = opts.Title or "Slider"
			local r = frame(card, {name = "SlRow_" .. title, trans = 1, size = UDim2.new(1, 0, 0, 50), z = 8})
			r.LayoutOrder = #cardData.items + 1
			addItem(r, title)
			if opts.Tooltip and opts.Tooltip ~= "" then
				r.MouseEnter:Connect(function(x, y) showTooltip(opts.Tooltip, x, y) end)
				r.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
				r.MouseLeave:Connect(hideTooltip)
			end
			lbl(r, {text = title, size = 13, color = accentColor, colorKey = not accentColor and "text" or nil,
				sz = UDim2.new(1, -(ROW_PAD * 2 + 56), 0, 16), pos = UDim2.new(0, ROW_PAD, 0, 6), z = 9}).TextTruncate = Enum.TextTruncate.AtEnd

			local sl = makeSlider(r, opts.Min or 0, opts.Max or 100, opts.Default or 0, opts.Step)
			sl.frame.Position = UDim2.new(0, ROW_PAD, 0, 24)
			sl.frame.Size = UDim2.new(1, -ROW_PAD * 2, 0, 22)
			sl.frame.ZIndex = 9

			local function fmt(v)
				if opts.Decimals then return string.format("%." .. opts.Decimals .. "f", v) end
				return tostring(math.round(v))
			end
			local valLbl = lbl(r, {text = fmt(opts.Default or opts.Min or 0), font = Enum.Font.BuilderSansBold, size = 12, colorKey = "white",
				sz = UDim2.new(0, 55, 0, 16), pos = UDim2.new(1, -ROW_PAD, 0, 6), anchor = Vector2.new(1, 0),
				xa = Enum.TextXAlignment.Right, z = 10})
			local shown = valLbl.Text
			sl.changed:Connect(function(v)
				local s = fmt(v)
				if s ~= shown then shown = s; valLbl.Text = s end
			end)
			if opts.Callback then sl.changed:Connect(guarded(opts.Callback)) end

			return {
				Set = function(_, value) sl.setValue(value) end,
				Get = function() return sl.getValue() end,
				Changed = sl.changed,
			}
		end

		function Page:AddButton(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Button", opts.Subtitle, opts.Risky, opts.Tooltip, opts.Beta)
			local btnText = opts.ButtonText or opts.Text or "Execute"
			local bW = math.max(64, textW(btnText, 11) + 24)

			local ab = btn(r, {text = btnText, size = 11, colorKey = "bg", tcKey = "white", trans = 0.3,
				sz = UDim2.new(0, bW, 0, 24), pos = UDim2.new(1, -ROW_PAD, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 10})
			rnd(ab, 7)
			brd(ab, "border", 1)
			fitRow(r, ab)

			ab.MouseEnter:Connect(function()
				ab:SetAttribute("Hovered", true)
				tw(ab, {BackgroundColor3 = K.border, BackgroundTransparency = 0}, 0.1):Play()
			end)
			ab.MouseLeave:Connect(function()
				ab:SetAttribute("Hovered", false)
				tw(ab, {BackgroundColor3 = K.bg, BackgroundTransparency = 0.3}, 0.1):Play()
			end)
			local function fireButton()
				if opts.Callback then safeCall(opts.Callback) end
				tw(ab, {BackgroundColor3 = K.white, TextColor3 = K.black}, 0.08):Play()
				task.delay(0.16, function() tw(ab, {BackgroundColor3 = K.bg, TextColor3 = K.white}, 0.12):Play() end)
			end
			local lockReason = opts.Locked and (typeof(opts.Locked) == "string" and opts.Locked or DEFAULT_LOCK_REASON) or nil
			local showLock = makeLockBadge(r, ab)
			if lockReason then showLock(true) end
			ab.MouseButton1Click:Connect(function()
				if lockReason then showLockedNotice(lockReason)
				elseif opts.Risky then showRiskyConfirm(fireButton, nil, typeof(opts.Risky) == "string" and opts.Risky or nil)
				elseif opts.Beta then showBetaConfirm(fireButton, nil, typeof(opts.Beta) == "string" and opts.Beta or nil)
				else fireButton() end
			end)
			return ab
		end

		function Page:AddLabel(text, iconName)
			if not card then
				newCard(text, nil, {Icon = iconName})
				local tl = cardData.titleLbl
				return {
					Set = function(_, nt) if tl then tl.Text = nt end end,
					Get = function() return tl and tl.Text or "" end,
				}
			end
			local r = frame(card, {name = "LblRow", trans = 1, size = UDim2.new(1, 0, 0, 26), z = 8})
			r.LayoutOrder = #cardData.items + 1
			addItem(r, text)
			local off = (iconName and lucide) and 22 or 0
			if iconName and lucide then
				img(r, {name = "Icon", img = getLucide(iconName), colorKey = "sub", sz = UDim2.new(0, 15, 0, 15),
					pos = UDim2.new(0, ROW_PAD, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 9})
			end
			local l = lbl(r, {text = text or "", font = Enum.Font.BuilderSans, size = 12, colorKey = "sub",
				sz = UDim2.new(1, -(ROW_PAD * 2 + off), 1, 0), pos = UDim2.new(0, ROW_PAD + off, 0, 0), z = 9})
			local shown = l.Text
			return {
				Set = function(_, nt) if nt ~= shown then shown = nt; l.Text = nt end end,
				Get = function() return l.Text end,
			}
		end

		function Page:AddConsole(opts)
			opts = opts or {}
			ensureCard()
			local h = opts.Height or 140
			local titleH = opts.Title and 22 or 0
			local wrap = frame(card, {name = "ConsoleRow", trans = 1, size = UDim2.new(1, 0, 0, h + titleH + 10), z = 8})
			wrap.LayoutOrder = #cardData.items + 1
			addItem(wrap, opts.Title or "console")
			if opts.Title then
				lbl(wrap, {text = opts.Title, size = 13, sz = UDim2.new(1, -ROW_PAD * 2, 0, 18), pos = UDim2.new(0, ROW_PAD, 0, 4), z = 9})
			end
			local box = frame(wrap, {name = "Box", colorKey = "bg", trans = 0.3, clip = true,
				size = UDim2.new(1, -ROW_PAD * 2, 0, h), pos = UDim2.new(0, ROW_PAD, 0, titleH + 4), z = 9})
			rnd(box, 8)
			brd(box, "border", 1)
			local out = inst("ScrollingFrame", {
				Name = "Out", BackgroundTransparency = 1, BorderSizePixel = 0,
				Size = UDim2.new(1, -16, 1, -12), Position = UDim2.new(0, 8, 0, 6),
				CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollBarThickness = 3, ScrollBarImageColor3 = K.border, ZIndex = 10,
			}, box)
			registerThemeUpdater(function() out.ScrollBarImageColor3 = K.border end, out)
			local textLbl = lbl(out, {text = opts.Text or "", font = Enum.Font.Code, size = 12, colorKey = "sub", wrap = true,
				sz = UDim2.new(1, 0, 0, 0), z = 11, xa = Enum.TextXAlignment.Left, ya = Enum.TextYAlignment.Top})
			textLbl.AutomaticSize = Enum.AutomaticSize.Y

			local maxLines = opts.MaxLines or 300
			local lines = opts.Text and opts.Text ~= "" and string.split(opts.Text, "\n") or {}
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
				Set = function(_, nt) lines = nt ~= "" and string.split(tostring(nt), "\n") or {}; redraw() end,
				Get = function() return table.concat(lines, "\n") end,
				Clear = function() lines = {}; redraw() end,
			}
		end

		local function dropdownRow(opts, multi, defTitle)
			local r = makeRow(opts.Title or defTitle, opts.Subtitle, opts.Risky, opts.Tooltip, opts.Beta)
			local optionsList = opts.Options or opts.List or {"Option 1"}
			local dd = makeDropdown(r, optionsList, multi and (opts.Default or {}) or (opts.Default or 1), closeAll, multi)
			dd.frame.Position = UDim2.new(1, -ROW_PAD, 0.5, 0)
			dd.frame.AnchorPoint = Vector2.new(1, 0.5)
			dd.frame.ZIndex = 10
			fitRow(r, dd.frame)
			table.insert(allDropdownClosers, dd.close)
			if opts.Callback then dd.changed:Connect(guarded(opts.Callback)) end
			return {
				Set = function(_, val) dd.setValue(val) end,
				Get = function() return dd.getValue() end,
				SetOptions = function(_, o) dd.setOptions(o) end,
				Refresh = function(_, o) dd.setOptions(o) end,
				Changed = dd.changed,
			}
		end
		function Page:AddDropdown(opts) return dropdownRow(opts or {}, false, "Dropdown") end
		function Page:AddMultiDropdown(opts) return dropdownRow(opts or {}, true, "Multi Dropdown") end

		function Page:AddTextBox(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Input", opts.Subtitle, opts.Risky, opts.Tooltip, opts.Beta)
			local tb = makeTextBox(r, opts.Placeholder, opts.Default)
			tb.frame.Position = UDim2.new(1, -ROW_PAD, 0.5, 0)
			tb.frame.AnchorPoint = Vector2.new(1, 0.5)
			tb.frame.ZIndex = 10
			fitRow(r, tb.frame)
			if opts.Callback then tb.changed:Connect(guarded(opts.Callback)) end
			return {
				Set = function(_, t) tb.setText(t) end,
				Get = function() return tb.getText() end,
				Changed = tb.changed,
			}
		end

		function Page:AddColorPicker(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Color Picker", opts.Subtitle, opts.Risky, opts.Tooltip, opts.Beta)
			local defaultColor = opts.Default or Color3.fromRGB(255, 255, 255)
			if type(opts.Default) == "string" then
				pcall(function() defaultColor = Color3.fromHex(opts.Default) end)
			end
			local cp = makeColorPicker(r, defaultColor, closeAll)
			cp.frame.Position = UDim2.new(1, -ROW_PAD, 0.5, 0)
			cp.frame.AnchorPoint = Vector2.new(1, 0.5)
			cp.frame.ZIndex = 10
			fitRow(r, cp.frame)
			table.insert(allDropdownClosers, cp.close)
			if opts.Callback then cp.changed:Connect(guarded(opts.Callback)) end
			return {
				Set = function(_, c) cp.setValue(c) end,
				Get = function() return cp.getValue() end,
				Changed = cp.changed,
			}
		end

		function Page:AddKeybind(opts)
			opts = opts or {}
			local currentKey = opts.Default or Enum.KeyCode.Unknown
			local r = makeRow(opts.Title or "Keybind", opts.Subtitle, opts.Risky, opts.Tooltip, opts.Beta)
			local changedEvent = Instance.new("BindableEvent")
			local function matches(inp)
				if currentKey == Enum.KeyCode.Unknown then return false end
				if currentKey == Enum.UserInputType.MouseButton3 then return inp.UserInputType == Enum.UserInputType.MouseButton3 end
				return inp.KeyCode == currentKey
			end
			local keyBtn = btn(r, {text = keyName(currentKey), size = 11, colorKey = "bg", tcKey = "sub", trans = 0.3,
				sz = UDim2.new(0, 84, 0, 24), pos = UDim2.new(1, -ROW_PAD, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 10})
			rnd(keyBtn, 7)
			brd(keyBtn, "border", 1)
			fitRow(r, keyBtn)

			local listening = false
			keyBtn.MouseButton1Click:Connect(function()
				listening = true
				keyBtn.Text = "..."
				keyBtn:SetAttribute("Hovered", true)
				tw(keyBtn, {BackgroundColor3 = K.border}, 0.1):Play()
			end)
			bind(UIS.InputBegan, function(inp)
				if not listening then
					if matches(inp) and not UIS:GetFocusedTextBox() and opts.Callback then
						if opts.Risky then showRiskyConfirm(function() safeCall(opts.Callback) end, nil, typeof(opts.Risky) == "string" and opts.Risky or nil)
						elseif opts.Beta then showBetaConfirm(function() safeCall(opts.Callback) end, nil, typeof(opts.Beta) == "string" and opts.Beta or nil)
						else safeCall(opts.Callback) end
					end
					return
				end
				local isMiddle = inp.UserInputType == Enum.UserInputType.MouseButton3
				if inp.KeyCode ~= Enum.KeyCode.Unknown or isMiddle then
					if inp.KeyCode == Enum.KeyCode.Escape then currentKey = Enum.KeyCode.Unknown
					elseif isMiddle then currentKey = Enum.UserInputType.MouseButton3
					else currentKey = inp.KeyCode end
					keyBtn.Text = keyName(currentKey)
					listening = false
					keyBtn:SetAttribute("Hovered", false)
					tw(keyBtn, {BackgroundColor3 = K.bg}, 0.1):Play()
					changedEvent:Fire(currentKey)
				end
			end)
			return {
				Set = function(_, key) currentKey = key; keyBtn.Text = keyName(key); changedEvent:Fire(currentKey) end,
				Get = function() return currentKey end,
				Changed = changedEvent.Event,
			}
		end

		-- ends the current card, next element starts a new one
		function Page:AddSeparator() endCard() end

		function Page:AddToggleKey(opts)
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
				Title = opts.Title or "UI Toggle Key", Subtitle = opts.Subtitle, Options = keys, Default = current,
				Callback = function(sel)
					local ok, key = pcall(function() return Enum.KeyCode[sel] end)
					if ok and key then
						setToggleKey(key)
						if opts.Callback then safeCall(opts.Callback, key) end
					end
				end,
			})
		end

		function Page:AddOpenButtonToggle(opts)
			opts = opts or {}
			local lockMsg = requireOpenButton and (opts.Locked or "Mobile devices need the on-screen menu button because there is no keyboard toggle key.") or opts.Locked
			if not requireOpenButton and opts.Default ~= nil then setShowOpenButton()
			elseif requireOpenButton then setShowOpenButton() end
			local userCb = opts.Callback
			local syncing = false
			local tgl = self:AddToggle({
				Title = opts.Title or "Hide On-Screen Menu Button",
				Subtitle = opts.Subtitle or "Hide the floating button when minimized (menu key only)",
				Default = not showOpenButton, Locked = lockMsg,
				Keybind = opts.Keybind ~= nil and opts.Keybind or false, KeyMode = opts.KeyMode, Tooltip = opts.Tooltip,
				Callback = function(hidden)
					if syncing then return end
					setShowOpenButton()
					if hidden and not requireOpenButton and not tornDown then
						Window:Notify({
							Title = TITLE,
							Text = toggleKey and ("Open button hidden - press " .. toggleKey.Name .. " to toggle the menu") or "Open button hidden - set a UI Toggle Key to reopen the menu",
							Icon = "eye-off", Duration = 3,
						})
					end
					if userCb then safeCall(userCb, hidden) end
				end,
			})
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

		page.api = Page
		return Page, page
	end

	-- pill buttons for a tab's pages
	local function buildTab(tabName, iconName, key)
		local content = frame(contentArea, {name = "Tab_" .. tabName, trans = 1, size = UDim2.fromScale(1, 1), z = 5})
		content.Visible = false

		local tab = {content = content, pages = {}, pillBtns = {}}
		tabs[key] = tab

		local function paintPills()
			for _, pb in ipairs(tab.pillBtns) do
				local on = pb.page == tab.activePage
				pb.btn:SetAttribute("colorKey", on and "raised" or "surface")
				pb.btn:SetAttribute("tcKey", on and "white" or "sub")
				pb.btn.BackgroundTransparency = on and 0 or 1
				pb.btn.BackgroundColor3 = on and K.raised or K.surface
				pb.btn.TextColor3 = on and K.white or K.sub
			end
		end
		local function setPage(page)
			tab.activePage = page
			for _, p in ipairs(tab.pages) do p.scroll.Visible = (p == page) end
			for _, c in ipairs(allDropdownClosers) do pcall(c) end
			paintPills()
		end
		local function rebuildPills()
			for _, pb in ipairs(tab.pillBtns) do pb.btn:Destroy() end
			tab.pillBtns = {}
			if #tab.pages > 1 then
				for i, p in ipairs(tab.pages) do
					local b = btn(pillHolder, {name = "Pill_" .. p.name, text = p.name, size = 12, colorKey = "surface", tcKey = "sub",
						trans = 1, sz = UDim2.new(0, textW(p.name, 12) + 24, 1, 0), z = 7})
					b.LayoutOrder = i
					rnd(b, 99)
					b.Visible = (key == activeKey)
					b.MouseButton1Click:Connect(function() setPage(p) end)
					table.insert(tab.pillBtns, {btn = b, page = p})
				end
			end
			paintPills()
			refreshTop()
		end
		tab.pillBtnsVisible = function(on)
			for _, pb in ipairs(tab.pillBtns) do pb.btn.Visible = on end
		end

		local Tab, defaultPage = newPage(tab, tabName)
		table.insert(tab.pages, defaultPage)
		tab.activePage = defaultPage

		function Tab:AddSubPage(name)
			-- an unused default page is dropped so the first sub-page is the first pill
			if #defaultPage.cards == 0 and tab.pages[1] == defaultPage and #tab.pages == 1 then
				defaultPage.scroll:Destroy()
				tab.pages = {}
			end
			local P, page = newPage(tab, name)
			table.insert(tab.pages, page)
			if #tab.pages == 1 then tab.activePage = page end
			for _, p in ipairs(tab.pages) do p.scroll.Visible = (p == tab.activePage) end
			rebuildPills()
			return P
		end

		return Tab
	end

	local function addNavTab(parent, tabName, iconName, depth)
		tabCount += 1
		local key = tabName
		local Tab = buildTab(tabName, iconName, key)

		if depth == 0 then
			local nb = frame(parent, {name = "NB_" .. tabName, colorKey = "white", trans = 1, size = UDim2.new(1, 0, 0, 36), z = 6})
			nb.LayoutOrder = tabCount
			rnd(nb, 10)
			local accent = frame(nb, {name = "Accent", colorKey = "white", trans = 1, size = UDim2.new(0, 3, 0, 16),
				pos = UDim2.new(0, 0, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 8})
			rnd(accent, 99)
			local nl = lbl(nb, {text = tabName, size = SIDE_W < 140 and 12 or 14, colorKey = "sub",
				pos = UDim2.new(0, (iconName and lucide) and 36 or 14, 0, 0), z = 7})
			nl.TextTruncate = Enum.TextTruncate.AtEnd
			local iconImg
			if iconName and lucide then
				iconImg = img(nb, {name = "Icon", img = getLucide(iconName), colorKey = "sub", sz = UDim2.new(0, 18, 0, 18),
					pos = UDim2.new(0, 11, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 7})
			end
			local tbb = inst("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 9, AutoButtonColor = false}, nb)
			tbb.MouseButton1Click:Connect(function() setNav(key) end)
			navItems[key] = {kind = "tab", bg = nb, accent = accent, lbl = nl, icon = iconImg}
		else
			local nb = frame(parent, {name = "NS_" .. tabName, colorKey = "white", trans = 1, size = UDim2.new(1, 0, 0, 30), z = 6})
			nb.LayoutOrder = tabCount
			rnd(nb, 8)
			local nl = lbl(nb, {text = tabName, size = 12, colorKey = "sub", pos = UDim2.new(0, 14, 0, 0), sz = UDim2.new(1, -34, 1, 0), z = 7})
			nl.TextTruncate = Enum.TextTruncate.AtEnd
			local dot = frame(nb, {name = "Dot", colorKey = "white", trans = 1, size = UDim2.new(0, 5, 0, 5),
				pos = UDim2.new(1, -14, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 8})
			rnd(dot, 99)
			local tbb = inst("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 9, AutoButtonColor = false}, nb)
			tbb.MouseButton1Click:Connect(function() setNav(key) end)
			navItems[key] = {kind = "sub", bg = nb, lbl = nl, dot = dot}
		end

		if next(tabs) and tabCount == 1 then task.defer(function() setNav(key) end) end
		return Tab
	end

	function Window:AddTab(tabName, iconName)
		return addNavTab(sidebarScroll, tabName, iconName, 0)
	end

	-- expandable sidebar group; Category:AddTab(name, icon) adds sub items
	function Window:AddCategory(name, iconName, startOpen)
		tabCount += 1
		local expanded = startOpen ~= false
		local cat = frame(sidebarScroll, {name = "Cat_" .. name, colorKey = "surface", trans = CARD_T, size = UDim2.new(1, 0, 0, 0), z = 6})
		cat.AutomaticSize = Enum.AutomaticSize.Y
		cat.LayoutOrder = tabCount
		rnd(cat, CARD_R)
		brd(cat, "border", 1, 0.5)
		list(cat, 0)

		local head = frame(cat, {name = "Head", trans = 1, size = UDim2.new(1, 0, 0, 36), z = 7})
		head.LayoutOrder = 0
		if iconName and lucide then
			img(head, {name = "Icon", img = getLucide(iconName), colorKey = "text", sz = UDim2.new(0, 17, 0, 17),
				pos = UDim2.new(0, 11, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 8})
		end
		lbl(head, {text = name, font = Enum.Font.BuilderSansBold, size = SIDE_W < 140 and 12 or 14,
			pos = UDim2.new(0, (iconName and lucide) and 36 or 14, 0, 0), sz = UDim2.new(1, -60, 1, 0), z = 8}).TextTruncate = Enum.TextTruncate.AtEnd
		local chev
		if lucide then
			chev = img(head, {img = getLucide("chevron-down"), colorKey = "sub", sz = UDim2.new(0, 14, 0, 14),
				pos = UDim2.new(1, -14, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 8})
		else
			chev = lbl(head, {text = "v", font = Enum.Font.BuilderSansBold, size = 12, colorKey = "sub",
				sz = UDim2.new(0, 14, 0, 14), pos = UDim2.new(1, -14, 0.5, 0), anchor = Vector2.new(0.5, 0.5), xa = Enum.TextXAlignment.Center, z = 8})
		end
		local items = frame(cat, {name = "Items", trans = 1, size = UDim2.new(1, 0, 0, 0), z = 7})
		items.AutomaticSize = Enum.AutomaticSize.Y
		items.LayoutOrder = 1
		pad(items, 6, 6, 0, 6)
		list(items, 2)

		local function render()
			items.Visible = expanded
			tw(chev, {Rotation = expanded and 0 or -90}, 0.15):Play()
		end
		render()
		local hb = inst("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 9, AutoButtonColor = false}, head)
		hb.MouseButton1Click:Connect(function() expanded = not expanded; render() end)

		local Category = {}
		function Category:AddTab(tabName, tIcon)
			return addNavTab(items, tabName, tIcon, 1)
		end
		function Category:SetExpanded(v) expanded = v == true; render() end
		return Category
	end

	-- notifications
	local notifContainer = frame(sg, {
		name = "NotifContainer", trans = 1, size = UDim2.new(0, 280, 1, 0), pos = UDim2.new(1, -296, 0, 0), z = 50,
	})
	list(notifContainer, 8, Enum.FillDirection.Vertical, {
		HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Top,
	})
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
		local hasText = opts.Text and opts.Text ~= ""
		local NOTIF_H = (hasTitle and hasText) and 68 or 46
		if not hasTitle and not hasText then return end
		notifCount += 1

		local nf = inst("Frame", {Name = "NF_" .. notifCount, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0),
			ClipsDescendants = false, ZIndex = 51, LayoutOrder = notifCount}, notifContainer)
		local glow = inst("Frame", {Name = "OuterGlow", BackgroundColor3 = K.white, BackgroundTransparency = 1,
			Size = UDim2.new(1, 10, 0, NOTIF_H + 10), Position = UDim2.new(0, 23, 0, -5), BorderSizePixel = 0, ZIndex = 50}, nf)
		rnd(glow, 18)
		registerThemeUpdater(function() glow.BackgroundColor3 = K.white end, glow)

		local card = inst("CanvasGroup", {Name = "Card", BackgroundColor3 = K.bg, BackgroundTransparency = 0, GroupTransparency = 1,
			Size = UDim2.new(1, 0, 0, NOTIF_H), Position = UDim2.new(0, 28, 0, 0), ClipsDescendants = true, ZIndex = 52}, nf)
		rnd(card, 14)
		registerThemeUpdater(function() card.BackgroundColor3 = K.bg end, card)
		local stroke = inst("UIStroke", {Color = K.borderHi, Thickness = 1, Transparency = 0.25, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, card)
		registerThemeUpdater(function() stroke.Color = K.borderHi end, stroke)
		local cardScale = inst("UIScale", {Scale = 0.94}, card)

		local accent = inst("Frame", {Name = "Accent", BackgroundColor3 = K.white, BorderSizePixel = 0, Size = UDim2.new(0, 3, 1, 0), ZIndex = 54}, card)
		registerThemeUpdater(function() accent.BackgroundColor3 = K.white end, accent)

		local iconLoaded = opts.Icon and lucide and getLucide(opts.Icon) ~= ""
		local txtX = iconLoaded and 54 or 14
		if iconLoaded then
			local box = inst("Frame", {Name = "IconBox", BackgroundColor3 = K.raised, BorderSizePixel = 0, Size = UDim2.new(0, 32, 0, 32),
				Position = UDim2.new(0, 12, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 54}, card)
			rnd(box, 9)
			registerThemeUpdater(function() box.BackgroundColor3 = K.raised end, box)
			img(box, {name = "Ic", img = getLucide(opts.Icon), colorKey = "white", sz = UDim2.new(0, 16, 0, 16),
				pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 55})
		end

		local function mkText(text, size, colorKey, font, pos, sz, ya, wrap)
			local t = inst("TextLabel", {BackgroundTransparency = 1, Text = text, TextColor3 = K[colorKey], Font = font, TextSize = size,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = ya, TextWrapped = wrap or false,
				TextTruncate = wrap and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd, Size = sz, Position = pos, ZIndex = 53}, card)
			registerThemeUpdater(function() t.TextColor3 = K[colorKey] end, t)
			return t
		end
		if hasTitle and hasText then
			mkText(opts.Title, 13, "text", Enum.Font.BuilderSansBold, UDim2.new(0, txtX, 0, 10), UDim2.new(1, -txtX - 34, 0, 18), Enum.TextYAlignment.Top)
			mkText(opts.Text, 11, "muted", Enum.Font.BuilderSansMedium, UDim2.new(0, txtX, 0, 30), UDim2.new(1, -txtX - 34, 0, 28), Enum.TextYAlignment.Top, true)
		else
			mkText(hasTitle and opts.Title or opts.Text, 13, "text", Enum.Font.BuilderSansBold, UDim2.new(0, txtX, 0, 0), UDim2.new(1, -txtX - 34, 1, 0), Enum.TextYAlignment.Center, true)
		end

		local xBtn = inst("TextButton", {Name = "X", BackgroundTransparency = 1, Text = "×", TextColor3 = K.sub, Font = Enum.Font.BuilderSansBold,
			TextSize = 18, Size = UDim2.new(0, 26, 0, 26), Position = UDim2.new(1, -30, 0, 4), AutoButtonColor = false, ZIndex = 55}, card)
		registerThemeUpdater(function() xBtn.TextColor3 = K.sub end, xBtn)
		xBtn.MouseEnter:Connect(function() tw(xBtn, {TextColor3 = K.text}, 0.08):Play() end)
		xBtn.MouseLeave:Connect(function() tw(xBtn, {TextColor3 = K.sub}, 0.08):Play() end)

		tw(nf, {Size = UDim2.new(1, 0, 0, NOTIF_H)}, 0.22):Play()
		tw(card, {GroupTransparency = 0, Position = UDim2.new(0, 0, 0, 0)}, 0.24):Play()
		tw(glow, {BackgroundTransparency = 0.93, Position = UDim2.new(0, -5, 0, -5)}, 0.24):Play()
		tw(cardScale, {Scale = 1}, 0.28, Enum.EasingStyle.Back):Play()

		local dismissed = false
		local function dismiss()
			if dismissed then return end
			dismissed = true
			xBtn.Active = false
			local fadeOut = tw(card, {GroupTransparency = 1, Position = UDim2.new(0, 34, 0, 0)}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			fadeOut:Play()
			tw(glow, {BackgroundTransparency = 1, Position = UDim2.new(0, 29, 0, -5)}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In):Play()
			tw(cardScale, {Scale = 0.92}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In):Play()
			fadeOut.Completed:Connect(function()
				card.Visible = false
				glow.Visible = false
				nf.ClipsDescendants = true
				local shrink = tw(nf, {Size = UDim2.new(1, 0, 0, 0)}, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				shrink:Play()
				shrink.Completed:Connect(function() nf:Destroy() end)
			end)
		end
		xBtn.MouseButton1Click:Connect(dismiss)
		task.delay(duration, dismiss)
	end

	function Window:Destroy() closeWindow() end

	-- intro
	local revealed = false
	local function reveal()
		if revealed then return end
		revealed = true
		if not userResized then win.Size = UDim2.new(0, WIN_W, 0, WIN_H) end
		titlebar.Visible = true
		body.Visible = true
		cursorSink.Visible = true
		pcall(function()
			for _, d in ipairs(loadLayer:GetDescendants()) do
				if d:IsA("TextLabel") then tw(d, {TextTransparency = 1}, 0.2):Play()
				elseif d:IsA("ImageLabel") then tw(d, {ImageTransparency = 1}, 0.2):Play()
				elseif d:IsA("Frame") then tw(d, {BackgroundTransparency = 1}, 0.2):Play() end
			end
			tw(loadLayer, {BackgroundTransparency = 1}, 0.22):Play()
		end)
		task.delay(0.3, function() pcall(function() loadLayer:Destroy() end) end)
	end

	task.spawn(function()
		local ok = pcall(function()
			task.wait(0.05)
			if not userResized then
				introTween = tw(win, {Size = UDim2.new(0, WIN_W, 0, WIN_H)}, 0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
				introTween:Play()
			end
			task.wait(0.28)
			logoImg.Position = UDim2.new(0.5, 0, 0.5, 10)
			tw(logoImg, {ImageTransparency = 0, Position = UDim2.new(0.5, 0, 0.5, 0)}, 0.44):Play()
			tw(logoScale, {Scale = 1}, 0.5, Enum.EasingStyle.Back):Play()
			task.delay(0.5, function() pcall(function() tw(loadSub, {TextTransparency = 0}, 0.4):Play() end) end)
			local shimAt = 0.9
			task.delay(shimAt, function()
				pcall(function()
					shimF.BackgroundTransparency = 0
					local t0, dur = os.clock(), 0.55
					local conn
					conn = RunService.Heartbeat:Connect(function()
						local t = math.min((os.clock() - t0) / dur, 1)
						local e = t < .5 and 2 * t * t or -1 + (4 - 2 * t) * t
						shimG.Offset = Vector2.new(-1 + e * 2, (-1 + e * 2) * 0.4)
						if t >= 1 then conn:Disconnect(); shimF.BackgroundTransparency = 1 end
					end)
				end)
			end)
			task.delay(shimAt + 0.72, reveal)
		end)
		if not ok then reveal() end
	end)
	task.delay(2.2, reveal)

	----------------------------------------------------------------
	-- config manager
	----------------------------------------------------------------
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
		if t == "EnumItem" then return {kind = "Enum", enum = tostring(value.EnumType), name = value.Name}
		elseif t == "Color3" then return {kind = "Color3", rgb = {value.R, value.G, value.B}} end
		return {kind = "Raw", value = value}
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

	function ConfigManager:SetFolder(name) self.Folder = name; ensureFolder(name) end

	function ConfigManager:GetConfigs()
		local out = {}
		if files and listfiles and isfolder(self.Folder) then
			local ok, entries = pcall(listfiles, self.Folder)
			if ok and entries then
				for _, file in ipairs(entries) do
					local name = file:match("([^/\\]+)%.json$")
					if name then out[#out + 1] = name end
				end
			end
		end
		return out
	end

	function ConfigManager:DeleteConfig(name)
		local path = self.Folder .. "/" .. name .. ".json"
		if files and isfile(path) and delfile then pcall(delfile, path) end
	end

	function ConfigManager:CreateConfig(configName)
		local cfg = {Name = configName, Elements = {}}
		function cfg:RegisterElement(id, element)
			self.Elements[id] = element
			if type(element) == "table" and type(element.Keybind) == "table" then
				self.Elements[id .. "#key"] = element.Keybind
				if type(element.KeyMode) == "table" then self.Elements[id .. "#mode"] = element.KeyMode end
			end
		end
		function cfg:Save()
			if not files then return false end
			local data = {}
			for id, el in pairs(self.Elements) do
				if el and el.Get then data[id] = pack(el:Get()) end
			end
			ensureFolder(ConfigManager.Folder)
			return (pcall(writefile, ConfigManager.Folder .. "/" .. self.Name .. ".json", HttpService:JSONEncode(data)))
		end
		function cfg:Load()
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
		return cfg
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
		local function optionList()
			local names = configs()
			local found = false
			for _, n in ipairs(names) do if n == cfg.Name then found = true break end end
			if not found then table.insert(names, 1, cfg.Name) end
			return names
		end

		tab:AddSection(opts.Title or "Config", "The last loaded one loads on start")
		local dd = tab:AddDropdown({
			Title = "Config", Options = optionList(), Default = cfg.Name,
			Callback = function(name)
				if name == "" or name == cfg.Name then return end
				cfg.Name = name
				manager:SetLast(name)
				note(load() and ("Loaded " .. name) or (name .. " has no saved settings yet"))
			end,
		})
		local nameBox = tab:AddTextBox({Title = "New Config", Placeholder = "Name..."})
		tab:AddButton({
			Title = "Create Config", Subtitle = "Saves the current settings under the new name", Text = "Create",
			Callback = function()
				local n = (tostring(nameBox:Get() or ""):gsub("[^%w%-_ ]", ""))
				n = n:match("^%s*(.-)%s*$")
				if n == "" then note("Enter a name first") return end
				cfg.Name = n
				cfg:Save()
				manager:SetLast(n)
				nameBox:Set("")
				dd:SetOptions(optionList())
				dd:Set(n)
				note("Created " .. n)
			end,
		})
		tab:AddButton({
			Title = "Delete Config", Subtitle = "Deletes the selected config", Text = "Delete",
			Callback = function()
				local names = configs()
				if #names <= 1 then note("The last config can't be deleted") return end
				local old = cfg.Name
				manager:DeleteConfig(old)
				local nxt = configs()[1]
				cfg.Name = nxt
				manager:SetLast(nxt)
				load()
				dd:SetOptions(optionList())
				dd:Set(nxt)
				note("Deleted " .. old)
			end,
		})
		return dd
	end

	function Window:SetTheme(name) setTheme(name) end
	function Window:GetTheme() return activeThemeName end
	function Window:Minimize() doMinimize() end
	function Window:Restore() doRestore() end
	function Window:Toggle() if minimized then doRestore() else doMinimize() end end
	function Window:IsMinimized() return minimized end
	function Window:SetToggleKey(key) setToggleKey(key) end
	function Window:GetToggleKey() return toggleKey end
	function Window:SetShowOpenButton(enabled) setShowOpenButton(enabled) end
	function Window:GetShowOpenButton() return showOpenButton end

	return Window
end

----------------------------------------------------------------------
-- floating panels
----------------------------------------------------------------------

local function textSetter(label)
	local shown = label.Text
	return function(_, v)
		v = tostring(v)
		if v ~= shown then shown = v; label.Text = v end
	end
end

function VantixUI:CreateNewWindow(config)
	config = config or {}
	local width = (config.Size and config.Size[1]) or 300
	local title = config.Title or "Panel"
	local minimizable = config.Minimizable == true
	local panelLayout = config.Layout == "Horizontal" and "Horizontal" or "Vertical"

	local sg = inst("ScreenGui", {
		Name = randomName(), ResetOnSpawn = false,
		IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 998,
	}, getGuiParent())
	VantixPanels[#VantixPanels + 1] = sg

	local card = frame(sg, {
		name = "Card", trans = 1, size = UDim2.new(0, width, 0, 0),
		pos = config.Position or UDim2.new(1, -18 - width, 0, 88), z = 2,
	})
	card.AutomaticSize = Enum.AutomaticSize.Y
	local cardScale = inst("UIScale", {Scale = 0.94}, card)
	tw(cardScale, {Scale = 1}, 0.28, Enum.EasingStyle.Back):Play()

	local glow = frame(card, {name = "OuterGlow", colorKey = "white", trans = 1,
		size = UDim2.new(1, 12, 1, 12), pos = UDim2.new(0, -6, 0, -6), z = 1})
	rnd(glow, CORNER + 4)
	tw(glow, {BackgroundTransparency = 0.94}, 0.22):Play()

	local panel = inst("CanvasGroup", {Name = "Panel", BackgroundColor3 = K.bg, GroupTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0), ZIndex = 2}, card)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	brd(panel, "borderHi", 1, 0.4)
	rnd(panel, CORNER)
	registerThemeUpdater(function() panel.BackgroundColor3 = K.bg end, panel)
	inst("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, panel)
	tw(panel, {GroupTransparency = 0}, 0.22):Play()

	local header = frame(panel, {name = "Header", colorKey = "surface", size = UDim2.new(1, 0, 0, 38), z = 3})
	local headerGlint = inst("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(1, 1)}),
		Color = ColorSequence.new(K.white),
	}, header)
	registerThemeUpdater(function() headerGlint.Color = ColorSequence.new(K.white) end, headerGlint)
	frame(header, {name = "Accent", colorKey = "white", size = UDim2.new(1, 0, 0, 2), pos = UDim2.new(0, 0, 1, -2), z = 4})
	local titleLbl = lbl(header, {text = title, font = Enum.Font.BuilderSansBold, size = 14,
		sz = UDim2.new(1, minimizable and -86 or -54, 1, 0), pos = UDim2.new(0, 14, 0, 0)})

	header.MouseEnter:Connect(function() tw(header, {BackgroundColor3 = K.border}, 0.12):Play() end)
	header.MouseLeave:Connect(function() tw(header, {BackgroundColor3 = K.surface}, 0.12):Play() end)

	local function headerButton(name, iconName, fallback, offsetX, hoverColor)
		local b = btn(header, {name = name, colorKey = "raised", trans = 1, sz = UDim2.new(0, 28, 0, 28),
			pos = UDim2.new(1, offsetX, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 5})
		rnd(b, 99)
		local ic = img(b, {name = "Icon", img = getLucide(iconName), colorKey = "sub", sz = UDim2.new(0, 16, 0, 16),
			pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 6})
		local txt
		if not lucide then
			ic.Visible = false
			txt = lbl(b, {text = fallback, font = Enum.Font.BuilderSansBold, size = 13, colorKey = "sub",
				xa = Enum.TextXAlignment.Center, z = 6})
		end
		b.MouseEnter:Connect(function()
			tw(b, {BackgroundTransparency = 0, BackgroundColor3 = hoverColor or K.border}, 0.1):Play()
			tw(ic, {ImageColor3 = K.white}, 0.1):Play()
			if txt then tw(txt, {TextColor3 = K.white}, 0.1):Play() end
		end)
		b.MouseLeave:Connect(function()
			tw(b, {BackgroundTransparency = 1}, 0.1):Play()
			tw(ic, {ImageColor3 = K.sub}, 0.1):Play()
			if txt then tw(txt, {TextColor3 = K.sub}, 0.1):Play() end
		end)
		return b, ic, txt
	end
	local closeBtn = headerButton("Close", "x", "X", -8, Color3.fromRGB(220, 60, 60))

	local body = frame(panel, {name = "Body", trans = 1,
		size = panelLayout == "Horizontal" and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0), z = 3})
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
		if isPress(input) and not dragging then
			dragging, startInput, startPos = true, input.Position, card.Position
			stopDrag = trackDrag(function(m)
				local d = m.Position - startInput
				card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end, function() dragging, stopDrag = false, nil end)
		end
	end)
	sg.Destroying:Connect(function() if stopDrag then stopDrag() end end)

	local Panel = {Gui = sg, Card = card}
	local order = 1

	local minimized = false
	local minimizeIcon, minimizeText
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
		if minimizeIcon then minimizeIcon.Image = getLucide(on and "plus" or "minus") end
		if minimizeText then minimizeText.Text = on and "+" or "-" end
	end
	if minimizable then
		local mb, mi, mt = headerButton("Minimize", "minus", "-", -40, nil)
		minimizeIcon, minimizeText = mi, mt
		mb.MouseButton1Click:Connect(function() setMinimized(not minimized) end)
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
		order += 1

		local function hoverable(row)
			row.Active = true
			row.MouseEnter:Connect(function() tw(row, {BackgroundColor3 = K.border}, 0.12):Play() end)
			row.MouseLeave:Connect(function() tw(row, {BackgroundColor3 = K.surface}, 0.12):Play() end)
		end
		local function accentTick(row, inset)
			if not accentKey then return end
			local t = frame(row, {name = "Tick", colorKey = accentKey, size = UDim2.new(0, 2, 1, -inset * 2),
				pos = UDim2.new(0, 0, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6})
			rnd(t, 1)
		end

		if panelLayout == "Horizontal" then
			local row = frame(body, {name = "Row", colorKey = "surface", size = UDim2.new(0, 0, 0, 0), z = 4})
			row.AutomaticSize = Enum.AutomaticSize.XY
			row.LayoutOrder = order
			rnd(row, 8)
			hoverable(row)
			pad(row, 10, 10, 6, 6)
			inst("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 2)}, row)
			local top = lbl(row, {text = label or "", size = 11, colorKey = accentKey or "sub", sz = UDim2.new(0, 0, 0, 14), z = 5, xa = Enum.TextXAlignment.Center})
			top.AutomaticSize = Enum.AutomaticSize.X
			top.LayoutOrder = 1
			local bottom = lbl(row, {text = "-", font = Enum.Font.BuilderSansBold, size = 14, colorKey = valueColorKey or "text",
				sz = UDim2.new(0, 0, 0, 18), z = 5, xa = Enum.TextXAlignment.Center})
			bottom.AutomaticSize = Enum.AutomaticSize.X
			bottom.LayoutOrder = 2
			return {Instance = row, Set = textSetter(bottom), SetLabel = textSetter(top), Destroy = function() row:Destroy() end}
		end

		if style == "Vertical" then
			local row = frame(body, {name = "Row", colorKey = "surface", size = UDim2.new(1, 0, 0, 0), z = 4})
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.LayoutOrder = order
			rnd(row, 8)
			hoverable(row)
			accentTick(row, 6)
			local stack = frame(row, {name = "Stack", trans = 1, size = UDim2.new(1, 0, 0, 0), z = 5})
			stack.AutomaticSize = Enum.AutomaticSize.Y
			pad(stack, 10, 10, 6, 6)
			inst("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2)}, stack)
			local top = lbl(stack, {text = label or "", size = 11, colorKey = accentKey or "sub", sz = UDim2.new(1, 0, 0, 14), z = 6})
			top.LayoutOrder = 1
			local bottom = lbl(stack, {text = "-", font = Enum.Font.BuilderSansBold, size = 14, colorKey = valueColorKey or "text", sz = UDim2.new(1, 0, 0, 18), z = 6})
			bottom.LayoutOrder = 2
			bottom.TextTruncate = Enum.TextTruncate.AtEnd
			return {Instance = row, Set = textSetter(bottom), SetLabel = textSetter(top), Destroy = function() row:Destroy() end}
		end

		local row = frame(body, {name = "Row", colorKey = "surface", size = UDim2.new(1, 0, 0, 24), z = 4})
		row.LayoutOrder = order
		rnd(row, 8)
		hoverable(row)
		accentTick(row, 4)
		local left = lbl(row, {text = label or "", size = 12, colorKey = accentKey or "sub", sz = UDim2.new(0.45, -8, 1, 0), pos = UDim2.new(0, 10, 0, 0)})
		local right = lbl(row, {text = "-", font = Enum.Font.BuilderSansBold, size = 12, colorKey = valueColorKey,
			sz = UDim2.new(0.55, -10, 1, 0), pos = UDim2.new(0.45, 0, 0, 0), xa = Enum.TextXAlignment.Right})
		right.TextTruncate = Enum.TextTruncate.AtEnd
		return {Instance = row, Set = textSetter(right), SetLabel = textSetter(left), Destroy = function() row:Destroy() end}
	end

	function Panel:AddHeader(text, accentKey)
		order += 1
		if panelLayout == "Horizontal" then
			local row = frame(body, {name = "Head", trans = 1, size = UDim2.new(0, 0, 0, 0), z = 4})
			row.AutomaticSize = Enum.AutomaticSize.XY
			row.LayoutOrder = order
			local l = lbl(row, {text = text or "", font = Enum.Font.BuilderSansBold, size = 12, colorKey = accentKey or "white", sz = UDim2.new(0, 0, 0, 16), z = 5})
			l.AutomaticSize = Enum.AutomaticSize.X
			return {Instance = row, Set = textSetter(l), Destroy = function() row:Destroy() end}
		end
		local row = frame(body, {name = "Head", trans = 1, size = UDim2.new(1, 0, 0, 16), z = 4})
		row.LayoutOrder = order
		local l = lbl(row, {text = text or "", font = Enum.Font.BuilderSansBold, size = 12, colorKey = accentKey or "white",
			sz = UDim2.new(1, -4, 1, 0), pos = UDim2.new(0, 4, 0, 0)})
		return {Instance = row, Set = textSetter(l), Destroy = function() row:Destroy() end}
	end

	function Panel:AddSeparator()
		order += 1
		local sep
		if panelLayout == "Horizontal" then
			sep = frame(body, {name = "Sep", colorKey = "border", size = UDim2.new(0, 1, 0, 32), z = 4})
		else
			sep = frame(body, {name = "Sep", colorKey = "border", size = UDim2.new(1, 0, 0, 1), z = 4})
		end
		sep.LayoutOrder = order
		return sep
	end

	function Panel:AddButton(textOrOpts, callback)
		local opts = typeof(textOrOpts) == "table" and textOrOpts or {Text = textOrOpts, Callback = callback}
		order += 1
		local b = btn(body, {
			name = "Button", colorKey = "raised", tcKey = opts.AccentKey or "text",
			text = opts.Text or "Button", font = Enum.Font.BuilderSansBold, size = 12,
			sz = panelLayout == "Horizontal" and UDim2.new(0, 0, 0, 30) or UDim2.new(1, 0, 0, 28), z = 4,
		})
		b.LayoutOrder = order
		if panelLayout == "Horizontal" then
			b.AutomaticSize = Enum.AutomaticSize.X
			pad(b, 12, 12, 0, 0)
		end
		rnd(b, 8)
		brd(b, "border", 1)
		b.MouseEnter:Connect(function() b:SetAttribute("Hovered", true); tw(b, {BackgroundColor3 = K.border}, 0.12):Play() end)
		b.MouseLeave:Connect(function() b:SetAttribute("Hovered", nil); tw(b, {BackgroundColor3 = K.raised}, 0.12):Play() end)
		b.MouseButton1Click:Connect(function()
			if opts.Callback then task.spawn(safeCall, opts.Callback) end
		end)
		return {Instance = b, SetText = textSetter(b), Destroy = function() b:Destroy() end}
	end

	function Panel:AddToggle(textOrOpts, default, callback)
		local opts = typeof(textOrOpts) == "table" and textOrOpts or {Text = textOrOpts, Default = default, Callback = callback}
		local state = opts.Default == true
		order += 1
		local horizontal = panelLayout == "Horizontal"
		local row = btn(body, {name = "Toggle", colorKey = "surface", text = "",
			sz = horizontal and UDim2.new(0, 0, 0, 30) or UDim2.new(1, 0, 0, 28), z = 4})
		row.LayoutOrder = order
		rnd(row, 8)
		local text = lbl(row, {text = opts.Text or "Toggle", size = 12, colorKey = "sub",
			sz = horizontal and UDim2.new(0, 0, 1, 0) or UDim2.new(1, -52, 1, 0), pos = UDim2.new(0, 10, 0, 0), z = 5})
		text.TextTruncate = Enum.TextTruncate.AtEnd
		if horizontal then
			text.AutomaticSize = Enum.AutomaticSize.X
			text.Position = UDim2.new(0, 0, 0, 0)
			text.LayoutOrder = 1
			row.AutomaticSize = Enum.AutomaticSize.X
			pad(row, 10, 10, 0, 0)
			inst("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8)}, row)
		end
		local track = frame(row, {name = "Track", colorKey = "border", size = UDim2.new(0, 30, 0, 16),
			pos = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 5})
		if horizontal then
			track.Position = UDim2.new(0, 0, 0, 0)
			track.AnchorPoint = Vector2.zero
			track.LayoutOrder = 2
		end
		rnd(track, 99)
		local knob = frame(track, {name = "Knob", color = Color3.fromRGB(235, 235, 235), size = UDim2.new(0, 12, 0, 12),
			pos = UDim2.new(0, 2, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6})
		rnd(knob, 99)

		local function render(animate)
			local goal = state and K.white or K.border
			local knobPos = state and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
			if animate then
				tw(track, {BackgroundColor3 = goal}, 0.15):Play()
				tw(knob, {Position = knobPos}, 0.15):Play()
			else
				track.BackgroundColor3 = goal
				knob.Position = knobPos
			end
		end
		render(false)
		registerThemeUpdater(function() render(false) end, track, true)

		row.MouseEnter:Connect(function() tw(row, {BackgroundColor3 = K.border}, 0.12):Play() end)
		row.MouseLeave:Connect(function() tw(row, {BackgroundColor3 = K.surface}, 0.12):Play() end)

		local handle = {Instance = row}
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
	function Panel:Restore() sg.Enabled = true; setMinimized(false) end
	function Panel:ToggleMinimize() setMinimized(not minimized) end
	function Panel:IsMinimized() return minimized end
	function Panel:SetTitle(text) titleLbl.Text = tostring(text) end
	function Panel:SetVisible(on) sg.Enabled = on ~= false end
	function Panel:Destroy() sg:Destroy() end

	return Panel
end

return VantixUI
