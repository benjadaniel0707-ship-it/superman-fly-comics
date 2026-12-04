-- Fly + animación random (Delta X)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Limpiar GUI anterior
local function getParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and ui then return ui end
    local ok2, core = pcall(function() return game:GetService("CoreGui") end)
    if ok2 and core then return core end
    return player:WaitForChild("PlayerGui")
end
local parent = getParent()
if parent:FindFirstChild("FlyRandomGui") then parent.FlyRandomGui:Destroy() end

-- Animaciones R15 (idle/fall de packs oficiales)
local anims = {
    {"Levitación", 616006778},
    {"Astronauta", 891617961},
    {"Ninja", 656115606},
    {"Cartoony", 742637151},
    {"Robot", 616087089},
    {"Mago", 707829716},
    {"Juguete", 782846423},
    {"Zombie", 616158929},
    {"Bubbly", 910001910},
    {"Caballero", 657600338},
    {"Hombre lobo", 1083189019},
    {"Vampiro", 1083443587},
    {"Anciano", 845396048},
}

local flying, speed = false, 60
local up, down = false, false
local bv, bg, conn, currentTrack
local controls

pcall(function()
    local ps = player:FindFirstChild("PlayerScripts")
    local pm = ps and ps:FindFirstChild("PlayerModule")
    if pm then controls = require(pm):GetControls() end
end)

-- GUI
local gui = Instance.new("ScreenGui")
gui.Name = "FlyRandomGui"
gui.ResetOnSpawn = false
gui.Parent = parent

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 190, 0, 280)
frame.Position = UDim2.new(0.02, 0, 0.25, 0)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "✈ Fly Random"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = frame

local animLabel = Instance.new("TextLabel")
animLabel.Size = UDim2.new(1, 0, 0, 20)
animLabel.Position = UDim2.new(0, 0, 0, 28)
animLabel.BackgroundTransparency = 1
animLabel.Text = "Anim: ninguna"
animLabel.TextColor3 = Color3.fromRGB(170, 170, 255)
animLabel.Font = Enum.Font.Gotham
animLabel.TextSize = 13
animLabel.Parent = frame

local function makeButton(text, x, y, w)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, w, 0, 36)
    b.Position = UDim2.new(0, x, 0, y)
    b.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
    b.Text = text
    b.TextColor3 = Color3.new(1, 1, 1)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 14
    b.BorderSizePixel = 0
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    return b
end

local flyBtn   = makeButton("Volar: OFF", 10, 55, 170)
local randBtn  = makeButton("🎲 Animación random", 10, 98, 170)
local upBtn    = makeButton("⬆ Subir", 10, 141, 82)
local downBtn  = makeButton("⬇ Bajar", 98, 141, 82)
local spdMinus = makeButton("Vel -", 10, 184, 82)
local spdPlus  = makeButton("Vel +", 98, 184, 82)
local spdLabel = Instance.new("TextLabel")
spdLabel.Size = UDim2.new(1, 0, 0, 24)
spdLabel.Position = UDim2.new(0, 0, 0, 226)
spdLabel.BackgroundTransparency = 1
spdLabel.Text = "Velocidad: " .. speed
spdLabel.TextColor3 = Color3.new(1, 1, 1)
spdLabel.Font = Enum.Font.Gotham
spdLabel.TextSize = 13
spdLabel.Parent = frame

local closeBtn = makeButton("Cerrar", 10, 245, 170)
closeBtn.Size = UDim2.new(0, 170, 0, 26)
closeBtn.TextSize = 12

-- Animación random
local function stopAnim()
    if currentTrack then
        pcall(function() currentTrack:Stop() currentTrack:Destroy() end)
        currentTrack = nil
    end
end

local function playRandomAnim()
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
    stopAnim()
    for _ = 1, 8 do
        local pick = anims[math.random(#anims)]
        local a = Instance.new("Animation")
        a.AnimationId = "rbxassetid://" .. pick[2]
        local ok, track = pcall(function() return animator:LoadAnimation(a) end)
        if ok and track then
            track.Priority = Enum.AnimationPriority.Action4
            track.Looped = true
            track:Play()
            task.wait(0.25)
            if track.Length > 0 then
                currentTrack = track
                animLabel.Text = "Anim: " .. pick[1]
                return
            end
            track:Stop()
        end
    end
    animLabel.Text = "Anim: no cargó (¿R6?)"
end

-- Vuelo
local function getMove(hum)
    if controls then
        local ok, v = pcall(function() return controls:GetMoveVector() end)
        if ok and v then return v end
    end
    local l = camera.CFrame:VectorToObjectSpace(hum.MoveDirection)
    return Vector3.new(l.X, 0, l.Z)
end

local function stopFly()
    flying = false
    flyBtn.Text = "Volar: OFF"
    if conn then conn:Disconnect() conn = nil end
    if bv then bv:Destroy() bv = nil end
    if bg then bg:Destroy() bg = nil end
    stopAnim()
    animLabel.Text = "Anim: ninguna"
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = false end
end

local function startFly()
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (hrp and hum) then return end
    flying = true
    flyBtn.Text = "Volar: ON"
    hum.PlatformStand = true

    bv = Instance.new("BodyVelocity")
    bv.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    bv.Velocity = Vector3.zero
    bv.Parent = hrp

    bg = Instance.new("BodyGyro")
    bg.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    bg.P = 9e4
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    task.spawn(playRandomAnim)

    conn = RunService.RenderStepped:Connect(function()
        if not (hrp and hrp.Parent) then stopFly() return end
        local cf = camera.CFrame
        local mv = getMove(hum)
        local dir = cf.RightVector * mv.X + cf.LookVector * (-mv.Z)
        if up then dir = dir + Vector3.new(0, 1, 0) end
        if down then dir = dir - Vector3.new(0, 1, 0) end
        bv.Velocity = dir.Magnitude > 0 and dir.Unit * speed or Vector3.zero
        bg.CFrame = cf
    end)
end

local function toggleFly()
    if flying then stopFly() else startFly() end
end

-- Botones
flyBtn.MouseButton1Click:Connect(toggleFly)
randBtn.MouseButton1Click:Connect(function() if flying then task.spawn(playRandomAnim) end end)
upBtn.MouseButton1Down:Connect(function() up = true end)
upBtn.MouseButton1Up:Connect(function() up = false end)
upBtn.MouseLeave:Connect(function() up = false end)
downBtn.MouseButton1Down:Connect(function() down = true end)
downBtn.MouseButton1Up:Connect(function() down = false end)
downBtn.MouseLeave:Connect(function() down = false end)
spdPlus.MouseButton1Click:Connect(function()
    speed = math.min(speed + 10, 300)
    spdLabel.Text = "Velocidad: " .. speed
end)
spdMinus.MouseButton1Click:Connect(function()
    speed = math.max(speed - 10, 10)
    spdLabel.Text = "Velocidad: " .. speed
end)
closeBtn.MouseButton1Click:Connect(function()
    stopFly()
    gui:Destroy()
end)

-- Atajos PC
UIS.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.F then toggleFly()
    elseif input.KeyCode == Enum.KeyCode.R and flying then task.spawn(playRandomAnim)
    elseif input.KeyCode == Enum.KeyCode.E then up = true
    elseif input.KeyCode == Enum.KeyCode.Q then down = true end
end)
UIS.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.E then up = false
    elseif input.KeyCode == Enum.KeyCode.Q then down = false end
end)

player.CharacterAdded:Connect(function()
    flying = false
    flyBtn.Text = "Volar: OFF"
    if conn then conn:Disconnect() conn = nil end
    currentTrack = nil
end)
