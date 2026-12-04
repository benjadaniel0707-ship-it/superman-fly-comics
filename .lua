--[[
	Superman fly anims
	Basado en el script de coolcapidog (adaptado con GUI)

	CÓMO USARLO (Roblox Studio):
	1. Insertá un LocalScript dentro de StarterPlayer > StarterCharacterScripts
	2. Pegá todo este código
	3. Poné tus IDs de animación abajo (opcional)
	4. Dale a Play

	Controles:
	  Q = prender el vuelo
	  E = apagar el vuelo
]]

-- ================== CONFIGURACIÓN ==================
local KEY_ON  = Enum.KeyCode.Q
local KEY_OFF = Enum.KeyCode.E

local HoverAnimID = "rbxassetid://"   -- animación al flotar quieto
local FlyAnimID   = "rbxassetid://"   -- animación al volar en movimiento
local WindSoundEnabled = true

local Speed     = 100   -- velocidad inicial
local SPEED_MIN = 25
local SPEED_MAX = 500
local SPEED_STEP = 25
-- ===================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Character = script.Parent
local Humanoid = Character:WaitForChild("Humanoid")
local Root = Character:WaitForChild("HumanoidRootPart")
local Camera = workspace.CurrentCamera

-- ============ OBJETOS DE VUELO (creados por código) ============
local BodyVelocity = Instance.new("BodyVelocity")
BodyVelocity.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
BodyVelocity.Velocity = Vector3.zero

local BodyGyro = Instance.new("BodyGyro")
BodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
BodyGyro.P = 20000
BodyGyro.D = 500

local Sound1 = Instance.new("Sound")
Sound1.Name = "FlyWind"
Sound1.SoundId = "rbxassetid://3308152153"
Sound1.Looped = true
Sound1.Volume = WindSoundEnabled and 0.5 or 0
Sound1.Parent = Root

-- ============ ANIMACIONES (solo si pusiste un ID válido) ============
local function loadAnim(id)
	if not string.match(id, "%d+") then return nil end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local animator = Humanoid:FindFirstChildOfClass("Animator") or Humanoid:WaitForChild("Animator")
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	return ok and track or nil
end

local HoverTrack = loadAnim(HoverAnimID)
local FlyTrack = loadAnim(FlyAnimID)

local function play(track, ...)
	if track then track:Play(...) end
end
local function stop(track)
	if track then track:Stop() end
end

-- ============ ESTADO ============
local Flying = false
local Moving = false
local Destroyed = false
local connections = {}

local function getDirection()
	if Humanoid.MoveDirection == Vector3.zero then
		return Vector3.zero
	end
	local cf = Camera.CFrame
	local flat = CFrame.new(cf.Position, cf.Position + Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z))
	local dir = (cf * CFrame.new(flat:VectorToObjectSpace(Humanoid.MoveDirection))).Position - cf.Position
	if dir.Magnitude == 0 then return Vector3.zero end
	return dir.Unit
end

local function setMoving(value)
	if value == Moving then return end
	Moving = value
	if value then
		TweenService:Create(Camera, TweenInfo.new(0.5), {FieldOfView = 100}):Play()
		stop(HoverTrack)
		play(FlyTrack)
		Sound1:Play()
	else
		TweenService:Create(Camera, TweenInfo.new(0.5), {FieldOfView = 70}):Play()
		stop(FlyTrack)
		Sound1:Stop()
		play(HoverTrack)
	end
end

local statusLabel -- se define con la GUI

local function updateStatus()
	if not statusLabel then return end
	if Flying then
		statusLabel.Text = "Vuelo: ENCENDIDO"
		statusLabel.TextColor3 = Color3.fromRGB(90, 220, 120)
	else
		statusLabel.Text = "Vuelo: APAGADO"
		statusLabel.TextColor3 = Color3.fromRGB(230, 90, 90)
	end
end

local function setFlying(state)
	if Destroyed or state == Flying then return end
	Flying = state

	if state then
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, false)
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
		local running = Root:FindFirstChild("Running")
		if running then running.Volume = 0 end
		Humanoid:ChangeState(Enum.HumanoidStateType.Flying)
		BodyVelocity.Parent = Root
		BodyGyro.Parent = Root
		play(HoverTrack, 0.1, 1, 1)
	else
		setMoving(false)
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, true)
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
		Humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
		local running = Root:FindFirstChild("Running")
		if running then running.Volume = 0.65 end
		Humanoid:ChangeState(Enum.HumanoidStateType.Running)
		BodyVelocity.Velocity = Vector3.zero
		BodyVelocity.Parent = nil
		BodyGyro.Parent = nil
		stop(HoverTrack)
		stop(FlyTrack)
		Sound1:Stop()
	end
	updateStatus()
end

-- ============ GUI ============
local old = player.PlayerGui:FindFirstChild("SupermanFlyGui")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "SupermanFlyGui"
gui.ResetOnSpawn = true
gui.Parent = player:WaitForChild("PlayerGui")

local TITLE_H = 30
local FULL_SIZE = UDim2.new(0, 230, 0, 160)
local MIN_SIZE = UDim2.new(0, 230, 0, TITLE_H)

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = FULL_SIZE
main.Position = UDim2.new(0, 30, 0.5, -80)
main.BackgroundColor3 = Color3.fromRGB(25, 28, 40)
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local stroke = Instance.new("UIStroke", main)
stroke.Color = Color3.fromRGB(60, 120, 255)
stroke.Thickness = 2

-- Barra de título
local titleBar = Instance.new("Frame")
titleBar.Size = UDim2.new(1, 0, 0, TITLE_H)
titleBar.BackgroundColor3 = Color3.fromRGB(40, 90, 200)
titleBar.BorderSizePixel = 0
titleBar.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -70, 1, 0)
title.Position = UDim2.new(0, 10, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Superman fly anims"
title.TextColor3 = Color3.new(1, 1, 1)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = titleBar

local function makeButton(parent, text, size, pos, color)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.AutoButtonColor = true
	b.Parent = parent
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	return b
end

local minBtn = makeButton(titleBar, "-", UDim2.new(0, 26, 0, 22), UDim2.new(1, -62, 0, 4), Color3.fromRGB(70, 70, 90))
local closeBtn = makeButton(titleBar, "X", UDim2.new(0, 26, 0, 22), UDim2.new(1, -32, 0, 4), Color3.fromRGB(200, 50, 50))

-- Cuerpo
local body = Instance.new("Frame")
body.Size = UDim2.new(1, 0, 1, -TITLE_H)
body.Position = UDim2.new(0, 0, 0, TITLE_H)
body.BackgroundTransparency = 1
body.Parent = main

statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 0, 24)
statusLabel.Position = UDim2.new(0, 10, 0, 8)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 15
statusLabel.Parent = body

local speedTitle = Instance.new("TextLabel")
speedTitle.Size = UDim2.new(1, -20, 0, 18)
speedTitle.Position = UDim2.new(0, 10, 0, 38)
speedTitle.BackgroundTransparency = 1
speedTitle.Text = "Velocidad de vuelo"
speedTitle.TextColor3 = Color3.fromRGB(200, 200, 215)
speedTitle.Font = Enum.Font.Gotham
speedTitle.TextSize = 13
speedTitle.Parent = body

local speedDown = makeButton(body, "-", UDim2.new(0, 40, 0, 30), UDim2.new(0, 20, 0, 60), Color3.fromRGB(60, 100, 220))
local speedUp = makeButton(body, "+", UDim2.new(0, 40, 0, 30), UDim2.new(1, -60, 0, 60), Color3.fromRGB(60, 100, 220))

local speedLabel = Instance.new("TextLabel")
speedLabel.Size = UDim2.new(1, -140, 0, 30)
speedLabel.Position = UDim2.new(0, 70, 0, 60)
speedLabel.BackgroundTransparency = 1
speedLabel.Text = tostring(Speed)
speedLabel.TextColor3 = Color3.new(1, 1, 1)
speedLabel.Font = Enum.Font.GothamBold
speedLabel.TextSize = 18
speedLabel.Parent = body

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -20, 0, 20)
hint.Position = UDim2.new(0, 10, 0, 100)
hint.BackgroundTransparency = 1
hint.Text = "Q = prender   |   E = apagar"
hint.TextColor3 = Color3.fromRGB(150, 160, 190)
hint.Font = Enum.Font.Gotham
hint.TextSize = 12
hint.Parent = body

updateStatus()

-- ============ BOTONES ============
local minimized = false
minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	main.Size = minimized and MIN_SIZE or FULL_SIZE
	minBtn.Text = minimized and "+" or "-"
end)

speedDown.MouseButton1Click:Connect(function()
	Speed = math.max(SPEED_MIN, Speed - SPEED_STEP)
	speedLabel.Text = tostring(Speed)
end)

speedUp.MouseButton1Click:Connect(function()
	Speed = math.min(SPEED_MAX, Speed + SPEED_STEP)
	speedLabel.Text = tostring(Speed)
end)

closeBtn.MouseButton1Click:Connect(function()
	-- Apaga todo y elimina el menú
	setFlying(false)
	Destroyed = true
	for _, c in ipairs(connections) do
		c:Disconnect()
	end
	BodyVelocity:Destroy()
	BodyGyro:Destroy()
	Sound1:Destroy()
	gui:Destroy()
end)

-- ============ ARRASTRAR EL MENÚ DESDE LA BARRA DE TÍTULO ============
do
	local dragging, dragStart, startPos
	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

-- ============ TECLAS: Q prende, E apaga ============
table.insert(connections, UIS.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or Destroyed then return end
	if input.KeyCode == KEY_ON then
		setFlying(true)
	elseif input.KeyCode == KEY_OFF then
		setFlying(false)
	end
end))

-- ============ LOOP DE VUELO ============
table.insert(connections, RunService.RenderStepped:Connect(function()
	if Destroyed or not Flying then return end

	Humanoid:ChangeState(Enum.HumanoidStateType.Flying)
	BodyGyro.CFrame = Camera.CFrame

	local dir = getDirection()
	setMoving(dir ~= Vector3.zero)

	local target = dir * Speed
	BodyVelocity.Velocity = BodyVelocity.Velocity:Lerp(target, 0.2)
end))

-- Si el personaje muere, limpiar
Humanoid.Died:Connect(function()
	Destroyed = true
	for _, c in ipairs(connections) do
		c:Disconnect()
	end
	Camera.FieldOfView = 70
end)
