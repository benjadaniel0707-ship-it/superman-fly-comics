-- Superman Fly v2 — editado con el pack "Flying Superhero Superman Animation Pack"
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local WS = game:GetService("Workspace")

local UNLOAD_KEY = "__SupermanFlyV2_Unload"
if _G[UNLOAD_KEY] then pcall(_G[UNLOAD_KEY]); _G[UNLOAD_KEY] = nil end

-- === PACK DE ANIMACIÓN ===
local ANIM = {
    idle = 105615965391929,
    fly  = { 102395666091912, 73293817715118, 114894735088933 },
    names = { "RUN", "SWIM", "FALL" },
}
local flyIdx = 1
local pitches = { -90, -45, 0 }
local pitchIdx = 1

local plr = Players.LocalPlayer
local char = plr.Character or plr.CharacterAdded:Wait()
local hum = char:WaitForChild("Humanoid")
local hrp = char:WaitForChild("HumanoidRootPart")
local origGrav = WS.Gravity

local flying, boosting, waiting = false, false, false
local speed = 50
local toggleKey = Enum.KeyCode.X
local move = {f=0, b=0, l=0, r=0}
local curCF, curVel = nil, Vector3.new()
local lerpC = 0.1
local bobFreq, bobAmp = 1, 0.5
local fConns, gConns = {}, {}
local animTrack
local closed = false

local function setNoclip(on)
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.CanCollide = not on end
    end
end

local function playAnim(id, t, sp)
    if animTrack then animTrack:Stop(0.1); animTrack = nil end
    local an = char:FindFirstChild("Animate"); if an then an.Disabled = true end
    for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do tr:Stop() end
    local a = Instance.new("Animation"); a.AnimationId = "rbxassetid://"..id
    animTrack = hum:LoadAnimation(a)
    animTrack.Priority = Enum.AnimationPriority.Action4
    animTrack.Looped = true
    animTrack:Play()
    animTrack.TimePosition = t or 0
    animTrack:AdjustSpeed(sp or 1)
end

local function stopAnim()
    if animTrack then animTrack:Stop(0.1); animTrack = nil end
    local an = char:FindFirstChild("Animate"); if an then an.Disabled = false end
    for _, tr in ipairs(hum:GetPlayingAnimationTracks()) do tr:Stop() end
end

local function new(c, p, par)
    local o = Instance.new(c)
    for k, v in pairs(p) do o[k] = v end
    o.Parent = par
    return o
end

--------------------------------------------------
-- GUI
--------------------------------------------------
local CoreGui
pcall(function() CoreGui = game:GetService("CoreGui") end)
local guiParent = CoreGui or plr:WaitForChild("PlayerGui")
local existing = guiParent:FindFirstChild("FlyGui")
if existing then existing:Destroy() end

local gui = new("ScreenGui", {Name="FlyGui", ResetOnSpawn=false}, guiParent)

local mainCore = new("Frame", {
    Name = "MainCore",
    Size = UDim2.new(0,220,0,200),
    Position = UDim2.new(0.5,-110,0.5,-100),
    BackgroundColor3 = Color3.fromRGB(10,10,20),
    BorderSizePixel = 0,
    Active = true
}, gui)
new("UICorner", {CornerRadius=UDim.new(0,12)}, mainCore)
new("UIGradient", {Color=ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0,255,255)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120,0,255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0,255,150))
}), Rotation=45}, mainCore)
new("UIStroke", {Thickness=2, Color=Color3.fromRGB(0,255,255), ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, mainCore)

new("TextLabel", {Size=UDim2.new(1,0,0,40), BackgroundTransparency=1, Text="SUPERMAN FLY v2", Font=Enum.Font.GothamBlack, TextSize=22, TextColor3=Color3.new(1,1,1)}, mainCore)

local toggleBtn = new("TextButton", {Size=UDim2.new(0.9,0,0,30), Position=UDim2.new(0.05,0,0,45), BackgroundColor3=Color3.fromRGB(255,40,100), Text="FLY: OFF", Font=Enum.Font.GothamBold, TextSize=20, TextColor3=Color3.new(1,1,1), BorderSizePixel=0}, mainCore)
new("UICorner", {CornerRadius=UDim.new(0,10)}, toggleBtn)
new("UIStroke", {Thickness=1.5, Color=Color3.new(1,1,1)}, toggleBtn)

local speedFrame = new("Frame", {Size=UDim2.new(0,200,0,30), Position=UDim2.new(0,10,0,80), BackgroundTransparency=1}, mainCore)
local minusBtn = new("TextButton", {Size=UDim2.new(0,30,0,30), BackgroundColor3=Color3.fromRGB(25,25,40), Text="–", Font=Enum.Font.GothamBold, TextSize=24, TextColor3=Color3.new(1,1,1), BorderSizePixel=0}, speedFrame)
new("UICorner", {CornerRadius=UDim.new(0,8)}, minusBtn)
new("UIStroke", {Thickness=1, Color=Color3.fromRGB(0,255,255)}, minusBtn)

local speedBox = new("TextBox", {Size=UDim2.new(0,140,0,30), Position=UDim2.new(0,30,0,0), BackgroundColor3=Color3.fromRGB(25,25,40), Text=tostring(speed), Font=Enum.Font.GothamBold, TextSize=20, TextColor3=Color3.new(1,1,1), ClearTextOnFocus=false, BorderSizePixel=0, TextScaled=true}, speedFrame)
new("UICorner", {CornerRadius=UDim.new(0,8)}, speedBox)
new("UIStroke", {Thickness=1, Color=Color3.fromRGB(0,255,255)}, speedBox)

local plusBtn = new("TextButton", {Size=UDim2.new(0,30,0,30), Position=UDim2.new(0,170,0,0), BackgroundColor3=Color3.fromRGB(25,25,40), Text="+", Font=Enum.Font.GothamBold, TextSize=24, TextColor3=Color3.new(1,1,1), BorderSizePixel=0}, speedFrame)
new("UICorner", {CornerRadius=UDim.new(0,8)}, plusBtn)
new("UIStroke", {Thickness=1, Color=Color3.fromRGB(0,255,255)}, plusBtn)

local keyBtn = new("TextButton", {Size=UDim2.new(0.9,0,0,30), Position=UDim2.new(0.05,0,0,120), BackgroundColor3=Color3.fromRGB(25,25,40), Text="KEYBIND: "..toggleKey.Name, Font=Enum.Font.GothamBold, TextSize=20, TextColor3=Color3.new(1,1,1), BorderSizePixel=0}, mainCore)
new("UICorner", {CornerRadius=UDim.new(0,8)}, keyBtn)
new("UIStroke", {Thickness=1, Color=Color3.fromRGB(0,255,255)}, keyBtn)

-- Botones de animación e inclinación
local animBtn = new("TextButton", {Size=UDim2.new(0.44,0,0,28), Position=UDim2.new(0.05,0,0,158), BackgroundColor3=Color3.fromRGB(25,25,40), Text="ANIM: "..ANIM.names[flyIdx], Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Color3.new(1,1,1), BorderSizePixel=0}, mainCore)
new("UICorner", {CornerRadius=UDim.new(0,8)}, animBtn)
new("UIStroke", {Thickness=1, Color=Color3.fromRGB(0,255,255)}, animBtn)

local tiltBtn = new("TextButton", {Size=UDim2.new(0.44,0,0,28), Position=UDim2.new(0.51,0,0,158), BackgroundColor3=Color3.fromRGB(25,25,40), Text="INCL: "..pitches[pitchIdx].."°", Font=Enum.Font.GothamBold, TextSize=13, TextColor3=Color3.new(1,1,1), BorderSizePixel=0}, mainCore)
new("UICorner", {CornerRadius=UDim.new(0,8)}, tiltBtn)
new("UIStroke", {Thickness=1, Color=Color3.fromRGB(0,255,255)}, tiltBtn)

local closeBtn = new("TextButton", {Size=UDim2.new(0,30,0,30), Position=UDim2.new(1,-35,0,5), BackgroundColor3=Color3.fromRGB(255,40,80), Text="X", Font=Enum.Font.GothamBold, TextSize=20, TextColor3=Color3.new(1,1,1), BorderSizePixel=0}, mainCore)
new("UICorner", {CornerRadius=UDim.new(0,8)}, closeBtn)
new("UIStroke", {Thickness=1.5, Color=Color3.new(1,1,1)}, closeBtn)

--------------------------------------------------
-- Drag
--------------------------------------------------
local dragging, dragPos, dragStart
mainCore.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true; dragPos = mainCore.Position; dragStart = i.Position
    end
end)
mainCore.InputChanged:Connect(function(i)
    if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragStart
        mainCore.Position = UDim2.new(dragPos.X.Scale, dragPos.X.Offset+d.X, dragPos.Y.Scale, dragPos.Y.Offset+d.Y)
    end
end)
table.insert(gConns, UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end))

--------------------------------------------------
-- Speed & Keybind UI
--------------------------------------------------
speedBox.FocusLost:Connect(function()
    local n = tonumber(speedBox.Text)
    if n then speed = n else speedBox.Text = tostring(speed) end
end)
plusBtn.MouseButton1Click:Connect(function() speed = speed + 5; speedBox.Text = tostring(speed) end)
minusBtn.MouseButton1Click:Connect(function() speed = math.max(0, speed - 5); speedBox.Text = tostring(speed) end)
keyBtn.MouseButton1Click:Connect(function()
    waiting = true; keyBtn.Text = "PRESS ANY KEY..."; keyBtn.BackgroundColor3 = Color3.fromRGB(75,255,75)
end)

animBtn.MouseButton1Click:Connect(function()
    flyIdx = flyIdx % #ANIM.fly + 1
    animBtn.Text = "ANIM: "..ANIM.names[flyIdx]
    if flying then playAnim(move.f > 0 and ANIM.fly[flyIdx] or ANIM.idle, 0, 1) end
end)

tiltBtn.MouseButton1Click:Connect(function()
    pitchIdx = pitchIdx % #pitches + 1
    tiltBtn.Text = "INCL: "..pitches[pitchIdx].."°"
end)

--------------------------------------------------
-- Boost (Left click)
--------------------------------------------------
table.insert(gConns, UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.UserInputType == Enum.UserInputType.MouseButton1 and flying and not boosting then
        boosting = true; speed = speed * 1.3; speedBox.Text = tostring(speed)
    end
end))
table.insert(gConns, UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 and boosting then
        speed = speed / 1.3; speedBox.Text = tostring(speed); boosting = false
    end
end))

--------------------------------------------------
-- Flight
--------------------------------------------------
local function stopFlight()
    flying = false
    toggleBtn.Text = "FLY: OFF"
    TS:Create(toggleBtn, TweenInfo.new(0.3), {BackgroundColor3=Color3.fromRGB(255,40,100)}):Play()
    WS.Gravity = origGrav
    hum.PlatformStand = false
    setNoclip(false)
    stopAnim()
    if hrp:FindFirstChild("FlyGyro") then hrp.FlyGyro:Destroy() end
    if hrp:FindFirstChild("FlyVelocity") then hrp.FlyVelocity:Destroy() end
    for _, c in ipairs(fConns) do if c.Connected then c:Disconnect() end end
    fConns = {}
    move = {f=0, b=0, l=0, r=0}
    if boosting then speed = speed / 1.3; speedBox.Text = tostring(speed); boosting = false end
end

local function startFlight()
    flying = true
    toggleBtn.Text = "FLY: ON"
    TS:Create(toggleBtn, TweenInfo.new(0.3), {BackgroundColor3=Color3.fromRGB(75,255,75)}):Play()
    WS.Gravity = 0
    hum.PlatformStand = true
    setNoclip(true)
    playAnim(ANIM.idle, 0, 1)

    local gyro = Instance.new("BodyGyro")
    gyro.Name = "FlyGyro"; gyro.Parent = hrp
    gyro.P = 90000; gyro.MaxTorque = Vector3.new(9e9,9e9,9e9); gyro.CFrame = hrp.CFrame

    local bv = Instance.new("BodyVelocity")
    bv.Name = "FlyVelocity"; bv.Parent = hrp
    bv.MaxForce = Vector3.new(9e9,9e9,9e9); bv.Velocity = Vector3.new(0,0.1,0)

    curVel = Vector3.new()

    table.insert(fConns, RS.RenderStepped:Connect(function()
        local cam = WS.CurrentCamera
        setNoclip(true)
        local f = move.f - move.b
        local s = move.r - move.l
        local iv = (cam.CFrame.LookVector * f) + (cam.CFrame.RightVector * s)
        if f ~= 0 then iv = iv + Vector3.new(0, 0.2*f, 0) end
        local bob = math.sin(tick() * bobFreq) * bobAmp
        local dv = iv.Magnitude > 0 and iv.Unit * speed or Vector3.new(0, bob, 0)
        curVel = curVel:Lerp(dv, 0.1)
        bv.Velocity = curVel
        local p = pitches[pitchIdx]
        local dcf = f > 0 and cam.CFrame * CFrame.Angles(math.rad(p), 0, 0)
                         or cam.CFrame * CFrame.Angles(math.rad((p/2)*f), 0, 0)
        curCF = curCF and curCF:Lerp(dcf, lerpC) or dcf
        gyro.CFrame = curCF
    end))

    local function flyAnim()
        playAnim(move.f > 0 and ANIM.fly[flyIdx] or ANIM.idle, 0, 1)
    end

    local function onBegan(i, gp)
        if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local k = i.KeyCode
        if k == Enum.KeyCode.W then move.f = 1; flyAnim()
        elseif k == Enum.KeyCode.S then move.b = 1; flyAnim()
        elseif k == Enum.KeyCode.A then move.l = 1; if move.f > 0 then flyAnim() end
        elseif k == Enum.KeyCode.D then move.r = 1; if move.f > 0 then flyAnim() end
        end
    end
    local function onEnded(i)
        if i.UserInputType ~= Enum.UserInputType.Keyboard then return end
        local k = i.KeyCode
        if k == Enum.KeyCode.W then move.f = 0; flyAnim()
        elseif k == Enum.KeyCode.S then move.b = 0; flyAnim()
        elseif k == Enum.KeyCode.A then move.l = 0; if move.f > 0 then flyAnim() end
        elseif k == Enum.KeyCode.D then move.r = 0; if move.f > 0 then flyAnim() end
        end
    end
    table.insert(fConns, UIS.InputBegan:Connect(onBegan))
    table.insert(fConns, UIS.InputEnded:Connect(onEnded))
end

local function toggleFlight()
    if flying then stopFlight() else startFlight() end
end

--------------------------------------------------
-- Keybind
--------------------------------------------------
local ignoredKeys = {Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift, Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl,
    Enum.KeyCode.LeftAlt, Enum.KeyCode.RightAlt, Enum.KeyCode.LeftSuper, Enum.KeyCode.RightSuper, Enum.KeyCode.Unknown}

table.insert(gConns, UIS.InputBegan:Connect(function(i, gp)
    if gp or i.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if waiting then
        for _, k in ipairs(ignoredKeys) do if i.KeyCode == k then return end end
        waiting = false; toggleKey = i.KeyCode
        keyBtn.Text = "KEYBIND: "..toggleKey.Name
        keyBtn.BackgroundColor3 = Color3.fromRGB(25,25,40)
    elseif i.KeyCode == toggleKey then
        toggleFlight()
    end
end))

toggleBtn.MouseButton1Click:Connect(toggleFlight)

--------------------------------------------------
-- Respawn
--------------------------------------------------
table.insert(gConns, plr.CharacterAdded:Connect(function(nc)
    char = nc
    hum = nc:WaitForChild("Humanoid")
    hrp = nc:WaitForChild("HumanoidRootPart")
    if flying then stopFlight() end
end))

--------------------------------------------------
-- Cleanup
--------------------------------------------------
local function cleanup()
    if closed then return end
    closed = true
    if flying then stopFlight() end
    for _, c in ipairs(gConns) do if c.Connected then c:Disconnect() end end
    for _, c in ipairs(fConns) do if c.Connected then c:Disconnect() end end
    fConns, gConns = {}, {}
    if gui then gui:Destroy() end
    if _G[UNLOAD_KEY] == cleanup then _G[UNLOAD_KEY] = nil end
end

_G[UNLOAD_KEY] = cleanup
closeBtn.MouseButton1Click:Connect(function() cleanup(); pcall(function() script:Destroy() end) end)
