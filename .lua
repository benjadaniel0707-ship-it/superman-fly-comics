--=====================================================================
--  MENÚ DE VUELO ESTILO SUPERMAN  ·  DELTA EXECUTOR
--  + Animaciones del bundle "Superman Hero of Steel" (190121791298532)
--  Ejecuta con Execute. Se reengancha solo al respawnear.
--  E = encender vuelo · Q = apagar vuelo · G = pack de animaciones.
--=====================================================================

if not game:IsLoaded() then game.Loaded:Wait() end

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService     = game:GetService("TweenService")
local HttpService      = game:GetService("HttpService")
local AssetService     = game:GetService("AssetService")

--// anti-duplicado
if getgenv and getgenv().FlyCleanup then pcall(getgenv().FlyCleanup) end

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	BaseSpeed  = 120,
	TurboSpeed = 300,
	Accel      = 9,
	Turn       = 16,
	FovBoost   = 15,
}

---------------------------------------------------------------------
-- PACK DE ANIMACIONES (Superman Hero of Steel)
---------------------------------------------------------------------
local BUNDLE_ID = 190121791298532

-- Qué animación del bundle se usa en cada situación de vuelo.
-- Valores posibles: Idle, Walk, Run, Jump, Fall, Climb, Swim
-- Cámbialos si alguna pose no te gusta.
local PACK = {
	Hover   = "Idle",   -- quieto en el aire
	Forward = "Fall",   -- volando hacia adelante
	Turbo   = "Run",    -- turbo (Ctrl / botón »)
	Back    = "Walk",   -- hacia atrás
	Side    = "Swim",   -- de lado
	Up      = "Jump",   -- subiendo
	Down    = "Fall",   -- bajando
}

-- OPCIONAL: si el bundle no se resuelve solo, pega aquí los IDs de animación
-- a mano, por ejemplo: Idle = "rbxassetid://1234567890"
local MANUAL_IDS = {
	Idle = "", Walk = "", Run = "", Jump = "", Fall = "", Climb = "", Swim = "",
}

local packIds      = {}     -- Nombre -> AnimationId
local packTracks   = {}     -- Nombre -> AnimationTrack
local currentPack  = nil
local packEnabled  = true
local heroicOn     = false

local function classify(name)
	name = tostring(name):lower()
	for _, k in ipairs({ "idle", "walk", "run", "jump", "fall", "climb", "swim" }) do
		if name:find(k, 1, true) then return k:sub(1, 1):upper() .. k:sub(2) end
	end
end

local function getBundleItems()
	local ok, d = pcall(function() return AssetService:GetBundleDetailsAsync(BUNDLE_ID) end)
	if ok and d and d.Items then return d.Items end

	local req = (syn and syn.request) or request or http_request
	if req then
		local ok2, res = pcall(function()
			return req({ Url = "https://catalog.roblox.com/v1/bundles/" .. BUNDLE_ID .. "/details", Method = "GET" })
		end)
		if ok2 and res and res.Body then
			local ok3, j = pcall(function() return HttpService:JSONDecode(res.Body) end)
			if ok3 and j and j.items then return j.items end
		end
	end
end

local function animIdFromAsset(id)
	local ok, objs = pcall(function() return game:GetObjects("rbxassetid://" .. id) end)
	if ok and objs and objs[1] then
		local root = objs[1]
		local a = root:IsA("Animation") and root or root:FindFirstChildWhichIsA("Animation", true)
		if a and a.AnimationId ~= "" then return a.AnimationId end
	end
	return "rbxassetid://" .. id
end

local toggleFly
local refreshSwitch = function() end
local flyEnabled, activeMode = false, 1
local tracks, currentTrack = {}, nil
local lv, ao, trail, attA, attB, loopConn
local baseFov = 70
local held = { W = false, A = false, S = false, D = false, Up = false, Down = false, Turbo = false }

local function getRoot() local ch = player.Character return ch and ch:FindFirstChild("HumanoidRootPart") end
local function getHum() local ch = player.Character return ch and ch:FindFirstChildOfClass("Humanoid") end

local function loadPackTracks()
	local hum = getHum()
	if not hum then return end
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
	if not animator then return end
	for name, id in pairs(packIds) do
		if not packTracks[name] and id ~= "" then
			local ok, t = pcall(function()
				local a = Instance.new("Animation")
				a.AnimationId = id
				local tr = animator:LoadAnimation(a)
				tr.Priority = Enum.AnimationPriority.Action4
				tr.Looped = true
				return tr
			end)
			if ok and t then packTracks[name] = t end
		end
	end
end

-- Resuelve los IDs del bundle en segundo plano (no congela el menú)
task.spawn(function()
	if getgenv and getgenv().__HeroOfSteelIds then
		for k, v in pairs(getgenv().__HeroOfSteelIds) do packIds[k] = v end
	else
		local items = getBundleItems()
		if items then
			for _, it in ipairs(items) do
				local id   = it.Id or it.id
				local name = it.Name or it.name
				local typ  = it.Type or it.type
				if id and typ ~= "UserOutfit" then
					local key = classify(name)
					if key and not packIds[key] then
						packIds[key] = animIdFromAsset(id)
					elseif not key then
						warn("[Pack] Item sin clasificar: " .. tostring(name))
					end
				end
			end
		else
			warn("[Pack] No pude leer el bundle. Pega los IDs a mano en MANUAL_IDS.")
		end
		if getgenv then getgenv().__HeroOfSteelIds = packIds end
	end
	for k, v in pairs(MANUAL_IDS) do if v ~= "" then packIds[k] = v end end
	if flyEnabled then loadPackTracks() end
end)

local function setPackState(state)
	if not flyEnabled then return end
	local key = PACK[state]
	local t = packEnabled and not heroicOn and not currentTrack and packTracks[key] or nil
	if t == currentPack then return end
	if currentPack then currentPack:Stop(0.2) end
	currentPack = t
	if t then t:Play(0.2) end
end

local function stopPack()
	for _, t in pairs(packTracks) do pcall(function() t:Stop(0.1) end) end
	packTracks, currentPack = {}, nil
end

---------------------------------------------------------------------
-- EMOTE PUNCH (catálogo 86556958399307) - solo animación visual
---------------------------------------------------------------------
local PUNCH_ASSET = 86556958399307
local PUNCH_MANUAL_ID = ""   -- opcional: "rbxassetid://..." si no se resuelve solo
local punchId, punchTrack, punchHum = nil, nil, nil

task.spawn(function()
	if PUNCH_MANUAL_ID ~= "" then punchId = PUNCH_MANUAL_ID
	else punchId = animIdFromAsset(PUNCH_ASSET) end
end)

local function playPunch()
	local hum = getHum()
	if not hum or not punchId then return end
	if not punchTrack or punchHum ~= hum then
		local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
		if not animator then return end
		local ok, t = pcall(function()
			local a = Instance.new("Animation")
			a.AnimationId = punchId
			local tr = animator:LoadAnimation(a)
			tr.Priority = Enum.AnimationPriority.Action4
			tr.Looped = false
			return tr
		end)
		if not ok or not t then return end
		punchTrack, punchHum = t, hum
	end
	punchTrack:Play(0.1)
end

---------------------------------------------------------------------
-- IMPULSO HEROICO (animación Superman Flying, catálogo 93285279409034)
---------------------------------------------------------------------
local HEROIC_ASSET     = 93285279409034
local HEROIC_MANUAL_ID = ""   -- opcional: "rbxassetid://..." si no se resuelve solo
local HEROIC_MULT      = 2    -- cuánto más rápido vuelas con el impulso
local heroicId, heroicTrack, heroicHum = nil, nil, nil

task.spawn(function()
	if HEROIC_MANUAL_ID ~= "" then heroicId = HEROIC_MANUAL_ID
	else heroicId = animIdFromAsset(HEROIC_ASSET) end
end)

local function ensureHeroic()
	local hum = getHum()
	if not hum or not heroicId then return nil end
	if heroicTrack and heroicHum == hum then return heroicTrack end
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
	if not animator then return nil end
	local ok, t = pcall(function()
		local a = Instance.new("Animation")
		a.AnimationId = heroicId
		local tr = animator:LoadAnimation(a)
		tr.Priority = Enum.AnimationPriority.Action4
		tr.Looped = true
		return tr
	end)
	if ok and t then heroicTrack, heroicHum = t, hum return t end
end

local function setHeroicPlaying(want)
	pcall(function()
		if want then
			local t = ensureHeroic()
			if t and not t.IsPlaying then t:Play(0.2) end
		elseif heroicTrack and heroicTrack.IsPlaying then
			heroicTrack:Stop(0.2)
		end
	end)
end

---------------------------------------------------------------------
-- MODOS
---------------------------------------------------------------------
local MODES = {
	{ Name = "SUPERMAN", Pitch = -90, Roll = 0,  Anim = "", Desc = "Recto, cabeza al frente" },
	{ Name = "IRON MAN", Pitch = -70, Roll = 0,  Anim = "", Desc = "Inclinado, brazo al frente" },
	{ Name = "NINJA",    Pitch = -55, Roll = 0,  Anim = "", Desc = "Carrera aérea" },
	{ Name = "GLIDE",    Pitch = -28, Roll = 0,  Anim = "", Desc = "Planeo suave" },
	{ Name = "JETPACK",  Pitch = 0,   Roll = 0,  Anim = "", Desc = "Vertical (respeta la pose del pack)" },
	{ Name = "BARREL",   Pitch = -90, Roll = 0,  Anim = "", Spin = true, Desc = "Giro de barril" },
}

local function new(c, p, parent)
	local o = Instance.new(c)
	for k, v in pairs(p) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end
local function corner(i, r) new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i) end
local function stroke(i, c, t, tr) new("UIStroke", { Color = c, Thickness = t or 1, Transparency = tr or 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i) end

---------------------------------------------------------------------
-- INTERFAZ
---------------------------------------------------------------------
local gui = new("ScreenGui", {
	Name = "FlyMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local toggleBtn = new("TextButton", {
	Size = UDim2.fromOffset(150, 44), Position = UDim2.new(0.5, -75, 1, -70),
	BackgroundColor3 = Color3.fromRGB(12, 16, 28), BackgroundTransparency = 0.15,
	Text = "VUELO  [E/Q]", Font = Enum.Font.GothamBold, TextSize = 15,
	TextColor3 = Color3.fromRGB(120, 200, 255), AutoButtonColor = false,
}, gui)
corner(toggleBtn, 10) stroke(toggleBtn, Color3.fromRGB(60, 140, 255), 1.5, 0.3)

local panel = new("Frame", {
	Size = UDim2.fromOffset(320, 470), Position = UDim2.new(0.5, -160, 0.5, -235),
	BackgroundColor3 = Color3.fromRGB(10, 13, 22), BackgroundTransparency = 0.06, Visible = false,
}, gui)
corner(panel, 14) stroke(panel, Color3.fromRGB(50, 120, 230), 1.5, 0.2)

new("TextLabel", {
	Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1,
	Text = "MODOS DE VUELO", Font = Enum.Font.GothamBlack, TextSize = 18,
	TextColor3 = Color3.fromRGB(235, 245, 255),
}, panel)

local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -40, 0, 8),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = "X",
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1),
	AutoButtonColor = false,
}, panel)
corner(closeBtn, 8)

local list = new("ScrollingFrame", {
	Size = UDim2.new(1, -28, 1, -150), Position = UDim2.fromOffset(14, 50),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
	ScrollBarImageColor3 = Color3.fromRGB(60, 140, 255), CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)

local modeButtons = {}
local function refreshButtons()
	for i, b in ipairs(modeButtons) do
		local on = (i == activeMode)
		TweenService:Create(b, TweenInfo.new(0.15), {
			BackgroundColor3 = on and Color3.fromRGB(35, 95, 190) or Color3.fromRGB(18, 23, 36),
		}):Play()
		b.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(150, 165, 190)
	end
end

for i, m in ipairs(MODES) do
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 52), Position = UDim2.fromOffset(0, (i - 1) * 58),
		BackgroundColor3 = Color3.fromRGB(18, 23, 36), Text = "", AutoButtonColor = false,
	}, list)
	corner(b, 10)
	new("TextLabel", {
		Size = UDim2.new(1, -16, 0, 20), Position = UDim2.fromOffset(12, 8),
		BackgroundTransparency = 1, Text = i .. ". " .. m.Name, Font = Enum.Font.GothamBold,
		TextSize = 14, TextColor3 = Color3.fromRGB(230, 240, 255), TextXAlignment = Enum.TextXAlignment.Left,
	}, b)
	new("TextLabel", {
		Size = UDim2.new(1, -16, 0, 16), Position = UDim2.fromOffset(12, 28),
		BackgroundTransparency = 1, Text = m.Desc, Font = Enum.Font.Gotham, TextSize = 11,
		TextColor3 = Color3.fromRGB(120, 135, 160), TextXAlignment = Enum.TextXAlignment.Left,
	}, b)
	modeButtons[i] = b
end

-- Fila de velocidad + estela + pack
local bar = new("Frame", {
	Size = UDim2.new(1, -28, 0, 38), Position = UDim2.new(0, 14, 1, -96),
	BackgroundColor3 = Color3.fromRGB(16, 21, 34), BackgroundTransparency = 0.1,
}, panel)
corner(bar, 9)

local function mkBtn(txt, x, parent, cb)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(38, 26), Position = UDim2.fromOffset(x, 6),
		BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = txt, Font = Enum.Font.GothamBold,
		TextSize = 15, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
	}, parent)
	corner(b, 6)
	b.MouseButton1Click:Connect(cb)
	return b
end


local trailOn = true
local trailBtn = mkBtn("ESTELA", 6, bar, function() end)
trailBtn.Size = UDim2.fromOffset(136, 26)
trailBtn.TextSize = 12
trailBtn.TextColor3 = Color3.fromRGB(120, 255, 170)
trailBtn.MouseButton1Click:Connect(function()
	trailOn = not trailOn
	trailBtn.TextColor3 = trailOn and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 110, 110)
	if trail then trail.Enabled = trailOn end
end)

local packBtn = mkBtn("PACK", 150, bar, function() end)
packBtn.Size = UDim2.fromOffset(136, 26)
packBtn.TextSize = 12
packBtn.TextColor3 = Color3.fromRGB(120, 255, 170)
local function togglePack()
	packEnabled = not packEnabled
	packBtn.TextColor3 = packEnabled and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 110, 110)
	if not packEnabled and currentPack then currentPack:Stop(0.2) currentPack = nil end
end
packBtn.MouseButton1Click:Connect(togglePack)

new("TextLabel", {
	Size = UDim2.new(1, -28, 0, 34), Position = UDim2.new(0, 14, 1, -50),
	BackgroundTransparency = 1, Text = "WASD / pad  ·  Ctrl turbo  ·  E on  ·  Q off  ·  R punch  ·  G pack  ·  F menú",
	Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = Color3.fromRGB(110, 125, 150), TextWrapped = true,
}, panel)


---------------------------------------------------------------------
-- MENÚ RÁPIDO: ON/OFF + VELOCIDAD (hasta 0.5 = lo más lento)
---------------------------------------------------------------------
local earlyConns = {}
local MINSPD, MAXSPD = 0.5, 500

local ctrl = new("Frame", {
	Size = UDim2.fromOffset(260, 192), Position = UDim2.new(0.5, -130, 0, 56),
	BackgroundColor3 = Color3.fromRGB(10, 13, 22), BackgroundTransparency = 0.1,
}, gui)
corner(ctrl, 12) stroke(ctrl, Color3.fromRGB(50, 120, 230), 1.5, 0.25)

-- cabecera: título + minimizar/abrir + cerrar
new("TextLabel", {
	Size = UDim2.fromOffset(120, 26), Position = UDim2.fromOffset(12, 0),
	BackgroundTransparency = 1, Text = "FLY MENU", Font = Enum.Font.GothamBold, TextSize = 12,
	TextColor3 = Color3.fromRGB(140, 170, 210), TextXAlignment = Enum.TextXAlignment.Left,
}, ctrl)

local minBtn = new("TextButton", {
	Size = UDim2.fromOffset(26, 20), Position = UDim2.fromOffset(196, 3),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = "-", Font = Enum.Font.GothamBold,
	TextSize = 16, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
}, ctrl)
corner(minBtn, 6)

local xBtn = new("TextButton", {
	Size = UDim2.fromOffset(26, 20), Position = UDim2.fromOffset(228, 3),
	BackgroundColor3 = Color3.fromRGB(150, 40, 40), Text = "X", Font = Enum.Font.GothamBold,
	TextSize = 13, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
}, ctrl)
corner(xBtn, 6)

local body = new("Frame", {
	Size = UDim2.new(1, 0, 1, -26), Position = UDim2.fromOffset(0, 26), BackgroundTransparency = 1,
}, ctrl)

local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	ctrl.Size = UDim2.fromOffset(260, minimized and 26 or 192)
	minBtn.Text = minimized and "+" or "-"
end)
xBtn.MouseButton1Click:Connect(function()
	if getgenv and getgenv().FlyCleanup then getgenv().FlyCleanup() else gui:Destroy() end
end)

local onBtn = new("TextButton", {
	Size = UDim2.fromOffset(116, 32), Position = UDim2.fromOffset(10, 8),
	BackgroundColor3 = Color3.fromRGB(25, 45, 35), Text = "ON  [E]",
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
}, body)
corner(onBtn, 8)

local offBtn = new("TextButton", {
	Size = UDim2.fromOffset(116, 32), Position = UDim2.fromOffset(134, 8),
	BackgroundColor3 = Color3.fromRGB(150, 40, 40), Text = "OFF  [Q]",
	Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
}, body)
corner(offBtn, 8)

refreshSwitch = function()
	onBtn.BackgroundColor3  = flyEnabled and Color3.fromRGB(30, 140, 80) or Color3.fromRGB(25, 45, 35)
	offBtn.BackgroundColor3 = flyEnabled and Color3.fromRGB(60, 30, 30) or Color3.fromRGB(150, 40, 40)
end
onBtn.MouseButton1Click:Connect(function() if not flyEnabled then toggleFly() end end)
offBtn.MouseButton1Click:Connect(function() if flyEnabled then toggleFly() end end)

local speedLabel = new("TextLabel", {
	Size = UDim2.fromOffset(240, 18), Position = UDim2.fromOffset(10, 46),
	BackgroundTransparency = 1, Text = "VELOCIDAD: 120", Font = Enum.Font.GothamBold,
	TextSize = 12, TextColor3 = Color3.fromRGB(140, 210, 255),
}, body)

local track = new("TextButton", {
	Size = UDim2.fromOffset(168, 8), Position = UDim2.fromOffset(46, 77),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = "", AutoButtonColor = false,
}, body)
corner(track, 4)
local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(60, 140, 255) }, track)
corner(fill, 4)
local knob = new("Frame", {
	Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, -8, 0.5, -8),
	BackgroundColor3 = Color3.fromRGB(235, 245, 255),
}, track)
corner(knob, 8)

local sliderT = math.log(CONFIG.BaseSpeed / MINSPD) / math.log(MAXSPD / MINSPD)
local function setSpeedT(t)
	t = math.clamp(t, 0, 1)
	sliderT = t
	local v = MINSPD * (MAXSPD / MINSPD) ^ t
	v = v < 10 and math.floor(v * 10 + 0.5) / 10 or math.floor(v + 0.5)
	CONFIG.BaseSpeed = math.max(MINSPD, v)
	CONFIG.TurboSpeed = CONFIG.BaseSpeed * 2.5
	speedLabel.Text = "VELOCIDAD: " .. CONFIG.BaseSpeed .. (CONFIG.BaseSpeed <= MINSPD and "  (mínima)" or "")
	fill.Size = UDim2.fromScale(t, 1)
	knob.Position = UDim2.new(t, -8, 0.5, -8)
end

local function stepBtn(txt, x, delta)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(30, 26), Position = UDim2.fromOffset(x, 68),
		BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = txt, Font = Enum.Font.GothamBold,
		TextSize = 16, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
	}, body)
	corner(b, 6)
	b.MouseButton1Click:Connect(function() setSpeedT(sliderT + delta) end)
end
stepBtn("-", 8, -0.01)
stepBtn("+", 222, 0.01)

local dragging = false
local function dragTo(x)
	local w = track.AbsoluteSize.X
	if w > 0 then setSpeedT((x - track.AbsolutePosition.X) / w) end
end
track.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragTo(i.Position.X)
	end
end)
table.insert(earlyConns, UserInputService.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		dragTo(i.Position.X)
	end
end))
table.insert(earlyConns, UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))
setSpeedT(sliderT)

local punchBtn = new("TextButton", {
	Size = UDim2.fromOffset(240, 26), Position = UDim2.fromOffset(10, 102),
	BackgroundColor3 = Color3.fromRGB(40, 60, 110), Text = "PUNCH  [R]",
	Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false,
}, body)
corner(punchBtn, 8)
punchBtn.MouseButton1Click:Connect(playPunch)

local heroicBtn = new("TextButton", {
	Size = UDim2.fromOffset(240, 26), Position = UDim2.fromOffset(10, 132),
	BackgroundColor3 = Color3.fromRGB(30, 40, 60), Text = "[   ]  Impulso heroico",
	Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Color3.fromRGB(200, 215, 235), AutoButtonColor = false,
}, body)
corner(heroicBtn, 8)
heroicBtn.MouseButton1Click:Connect(function()
	heroicOn = not heroicOn
	heroicBtn.Text = heroicOn and "[ X ]  Impulso heroico" or "[   ]  Impulso heroico"
	heroicBtn.BackgroundColor3 = heroicOn and Color3.fromRGB(35, 95, 190) or Color3.fromRGB(30, 40, 60)
	heroicBtn.TextColor3 = heroicOn and Color3.new(1, 1, 1) or Color3.fromRGB(200, 215, 235)
	if not heroicOn then setHeroicPlaying(false) end
end)

-- Controles táctiles
local touch = new("Frame", {
	Size = UDim2.fromOffset(180, 180), Position = UDim2.new(0, 20, 1, -230),
	BackgroundTransparency = 1, Visible = UserInputService.TouchEnabled,
}, gui)

local function touchBtn(txt, pos, key)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(54, 54), Position = pos,
		BackgroundColor3 = Color3.fromRGB(20, 30, 50), BackgroundTransparency = 0.25,
		Text = txt, Font = Enum.Font.GothamBold, TextSize = 20,
		TextColor3 = Color3.fromRGB(160, 210, 255), AutoButtonColor = false,
	}, touch)
	corner(b, 12) stroke(b, Color3.fromRGB(60, 140, 255), 1.5, 0.4)
	b.MouseButton1Down:Connect(function() held[key] = true end)
	b.MouseButton1Up:Connect(function() held[key] = false end)
	b.MouseLeave:Connect(function() held[key] = false end)
	return b
end

touchBtn("▲", UDim2.fromOffset(63, 0), "W")
touchBtn("◀", UDim2.fromOffset(0, 63), "A")
touchBtn("▼", UDim2.fromOffset(63, 126), "S")
touchBtn("▶", UDim2.fromOffset(126, 63), "D")

local side = new("Frame", {
	Size = UDim2.fromOffset(60, 180), Position = UDim2.new(1, -80, 1, -230),
	BackgroundTransparency = 1, Visible = UserInputService.TouchEnabled,
}, gui)

local function sideBtn(txt, y, key)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(58, 54), Position = UDim2.fromOffset(0, y),
		BackgroundColor3 = Color3.fromRGB(20, 30, 50), BackgroundTransparency = 0.25,
		Text = txt, Font = Enum.Font.GothamBold, TextSize = 18,
		TextColor3 = Color3.fromRGB(160, 210, 255), AutoButtonColor = false,
	}, side)
	corner(b, 12) stroke(b, Color3.fromRGB(60, 140, 255), 1.5, 0.4)
	b.MouseButton1Down:Connect(function() held[key] = true end)
	b.MouseButton1Up:Connect(function() held[key] = false end)
	b.MouseLeave:Connect(function() held[key] = false end)
end

sideBtn("↑", 0, "Up")
sideBtn("↓", 63, "Down")
sideBtn("»", 126, "Turbo")

---------------------------------------------------------------------
-- VUELO
---------------------------------------------------------------------
local function stopTrack()
	if currentTrack then currentTrack:Stop(0.15) currentTrack = nil end
end

local function setMode(i)
	if not MODES[i] then return end
	activeMode = i
	stopTrack()
	if tracks[i] then tracks[i]:Play(0.2) currentTrack = tracks[i] end
	refreshButtons()
end

local function activate()
	local root, hum = getRoot(), getHum()
	if not root or not hum or flyEnabled then return end
	flyEnabled = true
	refreshSwitch()

	hum.AutoRotate = false
	hum:ChangeState(Enum.HumanoidStateType.Physics)
	baseFov = workspace.CurrentCamera.FieldOfView
	TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.4), { FieldOfView = baseFov + CONFIG.FovBoost }):Play()

	local a1 = new("Attachment", { Name = "FlyAttach" }, root)
	lv = new("LinearVelocity", {
		Attachment0 = a1, VelocityConstraintMode = Enum.VelocityConstraintMode.Vector,
		MaxForce = math.huge, VectorVelocity = Vector3.zero,
	}, root)

	local a2 = new("Attachment", { Name = "FlyOrient" }, root)
	ao = new("AlignOrientation", {
		Attachment0 = a2, Mode = Enum.OrientationAlignmentMode.OneAttachment,
		MaxTorque = 1e6, Responsiveness = 35, CFrame = root.CFrame.Rotation,
	}, root)

	attA = new("Attachment", { Position = Vector3.new(0.7, 0.4, 0) }, root)
	attB = new("Attachment", { Position = Vector3.new(-0.7, -0.4, 0) }, root)
	trail = new("Trail", {
		Attachment0 = attA, Attachment1 = attB, Lifetime = 0.45, MinLength = 0.1,
		LightEmission = 1, Enabled = trailOn,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(90, 180, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(30, 90, 220)),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1),
		}),
	}, root)

	-- animaciones propias de cada modo (opcional)
	tracks = {}
	local animator = hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 3)
	if animator then
		for i, m in ipairs(MODES) do
			if m.Anim ~= "" then
				local ok, t = pcall(function()
					local a = Instance.new("Animation")
					a.AnimationId = m.Anim
					local tr = animator:LoadAnimation(a)
					tr.Priority = Enum.AnimationPriority.Action4
					tr.Looped = true
					return tr
				end)
				tracks[i] = ok and t or nil
			end
		end
	end
	setMode(activeMode)

	-- pack Hero of Steel
	packTracks, currentPack = {}, nil
	task.spawn(loadPackTracks)

	loopConn = RunService.Heartbeat:Connect(function(dt)
		local r, h = getRoot(), getHum()
		if not r or not h or not flyEnabled then return end
		if h:GetState() ~= Enum.HumanoidStateType.Physics then
			h:ChangeState(Enum.HumanoidStateType.Physics)
		end

		local cam = workspace.CurrentCamera
		local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
		local dir = Vector3.zero
		if held.W then dir += look end
		if held.S then dir -= look end
		if held.D then dir += right end
		if held.A then dir -= right end
		if held.Up then dir += Vector3.yAxis end
		if held.Down then dir -= Vector3.yAxis end

		local speed = held.Turbo and CONFIG.TurboSpeed or CONFIG.BaseSpeed
		if heroicOn then speed = speed * HEROIC_MULT end
		local target = dir.Magnitude > 0 and dir.Unit * speed or Vector3.zero
		lv.VectorVelocity = lv.VectorVelocity:Lerp(target, math.clamp(CONFIG.Accel * dt, 0, 1))

		-- elegir animación del pack según hacia dónde vuelas
		local state = "Hover"
		if dir.Magnitude > 0.05 then
			if held.Turbo and held.W then state = "Turbo"
			elseif held.W then state = "Forward"
			elseif held.S then state = "Back"
			elseif held.A or held.D then state = "Side"
			elseif held.Up then state = "Up"
			elseif held.Down then state = "Down"
			else state = "Forward" end
		end
		setPackState(state)
		setHeroicPlaying(heroicOn)

		local m = MODES[activeMode]
		local roll = m.Roll + (m.Spin and (tick() * 400) % 360 or 0)
		local face = dir.Magnitude > 0.05 and dir.Unit or lv.VectorVelocity.Unit
		if face.Magnitude > 0.05 then
			local goal = CFrame.lookAt(Vector3.zero, face) * CFrame.Angles(math.rad(m.Pitch), 0, math.rad(roll))
			ao.CFrame = ao.CFrame:Lerp(goal, math.clamp(CONFIG.Turn * dt, 0, 1))
		end
	end)
end

local function deactivate()
	if not flyEnabled then return end
	flyEnabled = false
	refreshSwitch()
	if loopConn then loopConn:Disconnect() loopConn = nil end
	stopTrack() tracks = {}
	stopPack()
	setHeroicPlaying(false)
	if lv then lv:Destroy() lv = nil end
	if ao then ao:Destroy() ao = nil end
	if trail then trail:Destroy() trail = nil end
	if attA then attA:Destroy() end
	if attB then attB:Destroy() end

	local h, r = getHum(), getRoot()
	if h then h.AutoRotate = true h:ChangeState(Enum.HumanoidStateType.Freefall) end
	if r then
		for _, n in ipairs({ "FlyAttach", "FlyOrient" }) do
			local a = r:FindFirstChild(n)
			if a then a:Destroy() end
		end
	end
	if workspace.CurrentCamera then
		TweenService:Create(workspace.CurrentCamera, TweenInfo.new(0.35), { FieldOfView = baseFov }):Play()
	end
end

toggleFly = function()
	if flyEnabled then deactivate() else activate() end
end

---------------------------------------------------------------------
-- CONEXIONES
---------------------------------------------------------------------
closeBtn.MouseButton1Click:Connect(function() panel.Visible = false end)
toggleBtn.MouseButton1Click:Connect(toggleFly)

for i, b in ipairs(modeButtons) do
	b.MouseButton1Click:Connect(function()
		if flyEnabled then setMode(i) else activeMode = i refreshButtons() end
	end)
end

refreshButtons()

local map = {
	[Enum.KeyCode.W] = "W", [Enum.KeyCode.A] = "A", [Enum.KeyCode.S] = "S", [Enum.KeyCode.D] = "D",
	[Enum.KeyCode.Space] = "Up", [Enum.KeyCode.LeftShift] = "Down", [Enum.KeyCode.LeftControl] = "Turbo",
}

local uiConns = {}
table.insert(uiConns, UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.E then
		if not flyEnabled then toggleFly() end
	elseif input.KeyCode == Enum.KeyCode.Q then
		if flyEnabled then toggleFly() end
	elseif input.KeyCode == Enum.KeyCode.F then
		panel.Visible = not panel.Visible
	elseif input.KeyCode == Enum.KeyCode.G then
		togglePack()
	elseif input.KeyCode == Enum.KeyCode.R then
		playPunch()
	elseif map[input.KeyCode] then
		held[map[input.KeyCode]] = true
	else
		local n = tonumber(input.KeyCode.Name:match("^%d$") or "")
		if n and MODES[n] then
			if flyEnabled then setMode(n) else activeMode = n refreshButtons() end
		end
	end
end))

table.insert(uiConns, UserInputService.InputEnded:Connect(function(input)
	if map[input.KeyCode] then held[map[input.KeyCode]] = false end
end))

local charConns = {}
table.insert(charConns, player.CharacterAdded:Connect(function()
	deactivate()
	for k in pairs(held) do held[k] = false end
end))
table.insert(charConns, player.CharacterRemoving:Connect(deactivate))

---------------------------------------------------------------------
-- LIMPIEZA GLOBAL
---------------------------------------------------------------------
getgenv().FlyCleanup = function()
	pcall(deactivate)
	for _, c in ipairs(uiConns) do c:Disconnect() end
	for _, c in ipairs(charConns) do c:Disconnect() end
	for _, c in ipairs(earlyConns) do c:Disconnect() end
	if gui then gui:Destroy() end
	getgenv().FlyCleanup = nil
end
