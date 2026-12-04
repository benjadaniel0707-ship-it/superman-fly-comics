local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- CONFIG
local FLY_BUNDLE = 19301911367966
local LAND_BUNDLE = 105110321655892
local SPEED = 70
local LAND_SLOT = "idle" -- qué animación del pack Hero Landing se usa al aterrizar
-- IDs manuales (opcional): si algo no carga, pon aquí el ID, ej: flyIdle = 123456
local OVERRIDE = { flyIdle = nil, flyRun = nil, land = nil }
-- Controles por modo
local KEYS = {
    pc    = { on = Enum.KeyCode.Zero, off = Enum.KeyCode.E },
    mando = { on = Enum.KeyCode.Nine, off = Enum.KeyCode.ButtonB },
}

if _G.SupermanFlyCleanup then pcall(_G.SupermanFlyCleanup) end

local mode = (UIS.GamepadEnabled and not UIS.KeyboardEnabled) and "mando" or "pc"
local ready = false

-- ========== GUI (aparece primero) ==========
local parent = (gethui and gethui()) or game:GetService("CoreGui")
if parent:FindFirstChild("SupermanFly") then parent.SupermanFly:Destroy() end
local gui = Instance.new("ScreenGui", parent)
gui.Name = "SupermanFly"
gui.ResetOnSpawn = false

local menu = Instance.new("Frame", gui)
menu.Size = UDim2.new(0, 210, 0, 132)
menu.Position = UDim2.new(0.02, 0, 0.4, 0)
menu.BackgroundColor3 = Color3.fromRGB(20, 30, 60)
menu.BorderSizePixel = 0
menu.Active = true
menu.Draggable = true
Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel", menu)
title.Size = UDim2.new(1, -70, 0, 28)
title.Position = UDim2.new(0, 10, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Supermanbenyi"
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 220, 60)
title.Font = Enum.Font.GothamBold
title.TextSize = 14

local function smallBtn(text, xOffset, color)
    local b = Instance.new("TextButton", menu)
    b.Size = UDim2.new(0, 26, 0, 22)
    b.Position = UDim2.new(1, xOffset, 0, 4)
    b.BackgroundColor3 = color
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 16
    b.BorderSizePixel = 0
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end
local minBtn = smallBtn("-", -58, Color3.fromRGB(70, 80, 120))
local closeBtn = smallBtn("X", -30, Color3.fromRGB(190, 40, 50))

-- Pestañas PC / Mando
local function tabBtn(text, x)
    local b = Instance.new("TextButton", menu)
    b.Size = UDim2.new(0.5, -15, 0, 24)
    b.Position = UDim2.new(x, x == 0 and 10 or 5, 0, 32)
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 13
    b.BorderSizePixel = 0
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
    return b
end
local pcTab = tabBtn("PC", 0)
local mandoTab = tabBtn("Mando", 0.5)

local btn = Instance.new("TextButton", menu)
btn.Size = UDim2.new(1, -20, 0, 38)
btn.Position = UDim2.new(0, 10, 0, 62)
btn.Text = "Fly: OFF"
btn.BackgroundColor3 = Color3.fromRGB(30, 70, 160)
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBold
btn.TextSize = 16
btn.BorderSizePixel = 0
Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

local hint = Instance.new("TextLabel", menu)
hint.Size = UDim2.new(1, 0, 0, 20)
hint.Position = UDim2.new(0, 0, 0, 106)
hint.BackgroundTransparency = 1
hint.TextColor3 = Color3.fromRGB(170, 180, 220)
hint.Font = Enum.Font.Gotham
hint.TextSize = 12

local function keyName(k)
    local names = { Zero = "0", Nine = "9" }
    return names[k.Name] or (k.Name:gsub("Button", ""))
end

local function refreshUI()
    local on = Color3.fromRGB(200, 30, 40)
    local off = Color3.fromRGB(55, 65, 100)
    pcTab.BackgroundColor3 = (mode == "pc") and on or off
    mandoTab.BackgroundColor3 = (mode == "mando") and on or off
    if not ready then
        hint.Text = "Cargando animaciones..."
    else
        local k = KEYS[mode]
        hint.Text = keyName(k.on) .. " = volar   |   " .. keyName(k.off) .. " = apagar"
    end
end
refreshUI()

pcTab.MouseButton1Click:Connect(function() mode = "pc" refreshUI() end)
mandoTab.MouseButton1Click:Connect(function() mode = "mando" refreshUI() end)

-- Logo flotante "S" (menú minimizado)
local logo = Instance.new("TextButton", gui)
logo.Size = UDim2.new(0, 50, 0, 50)
logo.Visible = false
logo.Text = "S"
logo.BackgroundColor3 = Color3.fromRGB(200, 30, 40)
logo.TextColor3 = Color3.fromRGB(255, 220, 60)
logo.Font = Enum.Font.GothamBlack
logo.TextSize = 30
logo.BorderSizePixel = 0
logo.Active = true
logo.Draggable = true
Instance.new("UICorner", logo).CornerRadius = UDim.new(1, 0)
local stroke = Instance.new("UIStroke", logo)
stroke.Color = Color3.fromRGB(255, 220, 60)
stroke.Thickness = 2

minBtn.MouseButton1Click:Connect(function()
    logo.Position = menu.Position
    menu.Visible = false
    logo.Visible = true
end)
logo.MouseButton1Click:Connect(function()
    menu.Position = logo.Position
    logo.Visible = false
    menu.Visible = true
end)

-- ========== Animaciones ==========
local ids = {}
local tracks, current = {}, nil

local function loadTracks(char)
    tracks, current = {}, nil
    local hum = char:WaitForChild("Humanoid")
    local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
    for name, id in pairs(ids) do
        if id then
            local a = Instance.new("Animation")
            a.AnimationId = "rbxassetid://" .. id
            local ok, t = pcall(function() return animator:LoadAnimation(a) end)
            if ok and t then
                t.Priority = Enum.AnimationPriority.Action4
                t.Looped = true
                tracks[name] = t
            end
        end
    end
end

local function play(name)
    if current == name then return end
    if current and tracks[current] then tracks[current]:Stop(0.2) end
    current = name
    if name and tracks[name] then tracks[name]:Play(0.2) end
end

-- ========== Lectura de movimiento (3 fuentes) ==========
local controls
pcall(function() controls = require(player.PlayerScripts.PlayerModule):GetControls() end)

local function getMove(hum)
    local cf = camera.CFrame

    -- 1) Control module de Roblox (joystick / teclado / mando)
    if controls then
        local ok, v = pcall(function() return controls:GetMoveVector() end)
        if ok and v and (v.X ~= 0 or v.Z ~= 0) then
            return cf.RightVector * v.X + cf.LookVector * (-v.Z)
        end
    end

    -- 2) MoveDirection del humanoide
    local md = hum.MoveDirection
    if md.Magnitude > 0.05 then
        local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
        local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
        if look.Magnitude > 0.01 then look = look.Unit end
        if right.Magnitude > 0.01 then right = right.Unit end
        return cf.LookVector * md:Dot(look) + cf.RightVector * md:Dot(right)
    end

    -- 3) Teclas WASD
    local x, z = 0, 0
    if UIS:IsKeyDown(Enum.KeyCode.W) then z = z - 1 end
    if UIS:IsKeyDown(Enum.KeyCode.S) then z = z + 1 end
    if UIS:IsKeyDown(Enum.KeyCode.A) then x = x - 1 end
    if UIS:IsKeyDown(Enum.KeyCode.D) then x = x + 1 end
    return cf.RightVector * x + cf.LookVector * (-z)
end

-- ========== Vuelo ==========
local flying, landed = false, false
local bv, bg, conn, landConn, charConn, inputConn
local startTime = 0

local function cleanFly()
    if conn then conn:Disconnect() conn = nil end
    if bv then bv:Destroy() bv = nil end
    if bg then bg:Destroy() bg = nil end
end

local function restoreHum()
    local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if hum then hum.AutoRotate = true end
end

local function landNow()
    flying, landed = false, true
    cleanFly()
    restoreHum()
    btn.Text = "Fly: OFF"
    play("land")
end

local function stopFly()
    flying = false
    cleanFly()
    restoreHum()
    btn.Text = "Fly: OFF"
    play(nil)
end

local function startFly()
    if flying then return end
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) then return end
    flying, landed = true, false
    startTime = tick()
    btn.Text = "Fly: ON"
    hum.AutoRotate = false

    -- pequeño impulso para despegar del suelo
    hrp.CFrame = hrp.CFrame + Vector3.new(0, 3, 0)

    bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp
    bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    bg.P = 9e4
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }

    conn = RunService.RenderStepped:Connect(function()
        local ok, err = pcall(function()
            if not hrp.Parent then stopFly() return end
            local dir = getMove(hum)
            local moving = dir.Magnitude > 0.1
            local vel = moving and dir.Unit * SPEED or Vector3.zero

            if bv then bv.Velocity = vel end
            hrp.AssemblyLinearVelocity = vel

            local cf = camera.CFrame
            local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
            if bg and flat.Magnitude > 0.01 then
                bg.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat)
            end

            play(moving and "flyRun" or "flyIdle")

            -- aterrizaje automático al bajar cerca del suelo
            if tick() - startTime > 1.5 and vel.Y < -1 then
                local dist = hum.HipHeight + hrp.Size.Y / 2 + 2
                if workspace:Raycast(hrp.Position, Vector3.new(0, -dist, 0), params) then
                    landNow()
                end
            end
        end)
        if not ok then warn("[Supermanbenyi] error:", err) end
    end)
end

btn.MouseButton1Click:Connect(function()
    if flying then stopFly() else startFly() end
end)

-- Teclas según el modo elegido (PC o Mando)
inputConn = UIS.InputBegan:Connect(function(input, gp)
    if gp and input.UserInputType ~= Enum.UserInputType.Gamepad1 then return end
    local k = KEYS[mode]
    if input.KeyCode == k.on then
        startFly()
    elseif input.KeyCode == k.off then
        if flying then stopFly() end
    end
end)

-- Salir de la pose de aterrizaje al moverte
landConn = RunService.Heartbeat:Connect(function()
    if landed and not flying then
        local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if hum and hum.MoveDirection.Magnitude > 0.1 then
            landed = false
            play(nil)
        end
    end
end)

-- Respawn
local function onChar(char)
    flying, landed = false, false
    cleanFly()
    btn.Text = "Fly: OFF"
    if ready then task.spawn(loadTracks, char) end
end
charConn = player.CharacterAdded:Connect(onChar)

-- Cerrar todo
_G.SupermanFlyCleanup = function()
    pcall(stopFly)
    if landConn then landConn:Disconnect() end
    if charConn then charConn:Disconnect() end
    if inputConn then inputConn:Disconnect() end
    gui:Destroy()
end
closeBtn.MouseButton1Click:Connect(function()
    _G.SupermanFlyCleanup()
end)

-- ========== Buscar animaciones en segundo plano ==========
task.spawn(function()
    local function fetch(url)
        local ok, res = pcall(function() return game:HttpGet(url) end)
        if ok and res and #res > 0 then return res end
        local req = request or http_request or (syn and syn.request)
        if req then
            local ok2, r = pcall(req, { Url = url, Method = "GET" })
            if ok2 and r and r.Body then return r.Body end
        end
    end

    local function getItems(bundleId)
        local body = fetch("https://catalog.roblox.com/v1/bundles/" .. bundleId .. "/details")
        if not body then return {} end
        local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
        if not ok or not data or not data.items then return {} end
        local items = {}
        for _, it in ipairs(data.items) do
            if it.type == "Asset" then table.insert(items, it) end
        end
        return items
    end

    local function find(items, key)
        for _, it in ipairs(items) do
            if it.name:lower():find(key, 1, true) then return it end
        end
    end

    local flyItems, landItems = getItems(FLY_BUNDLE), getItems(LAND_BUNDLE)
    for _, it in ipairs(flyItems) do print("[FLY]", it.id, it.name) end
    for _, it in ipairs(landItems) do print("[LAND]", it.id, it.name) end

    local idle = find(flyItems, "idle")
    local run = find(flyItems, "run") or find(flyItems, "walk")
    local land = find(landItems, LAND_SLOT) or landItems[1]

    ids.flyIdle = OVERRIDE.flyIdle or (idle and idle.id)
    ids.flyRun = OVERRIDE.flyRun or (run and run.id)
    ids.land = OVERRIDE.land or (land and land.id)
    ready = true

    if not gui.Parent then return end
    if player.Character then loadTracks(player.Character) end
    refreshUI()
end)
