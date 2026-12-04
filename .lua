-- LocalScript en StarterPlayer > StarterPlayerScripts
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer

-- ScreenGui por encima de todo lo del juego
local gui = Instance.new("ScreenGui")
gui.Name = "PanelHabilidades"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Función para arrastrar (mouse y táctil)
local function hacerArrastrable(objeto, areaDeAgarre)
	areaDeAgarre = areaDeAgarre or objeto
	local arrastrando, inicioInput, inicioPos

	areaDeAgarre.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			arrastrando = true
			inicioInput = input.Position
			inicioPos = objeto.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					arrastrando = false
				end
			end)
		end
	end)

	UIS.InputChanged:Connect(function(input)
		if arrastrando and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - inicioInput
			objeto.Position = UDim2.new(
				inicioPos.X.Scale, inicioPos.X.Offset + delta.X,
				inicioPos.Y.Scale, inicioPos.Y.Offset + delta.Y
			)
		end
	end)
end

local function redondear(obj, radio)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radio)
	c.Parent = obj
end

-- Ventana principal
local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 240, 0, 170)
frame.Position = UDim2.new(0.5, -120, 0.4, 0)
frame.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
frame.BorderSizePixel = 0
frame.Parent = gui
redondear(frame, 10)

-- Barra superior (zona para arrastrar)
local barra = Instance.new("Frame")
barra.Size = UDim2.new(1, 0, 0, 34)
barra.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
barra.BorderSizePixel = 0
barra.Parent = frame
redondear(barra, 10)

local titulo = Instance.new("TextLabel")
titulo.Size = UDim2.new(1, -80, 1, 0)
titulo.Position = UDim2.new(0, 10, 0, 0)
titulo.BackgroundTransparency = 1
titulo.Text = "Habilidades"
titulo.TextColor3 = Color3.new(1, 1, 1)
titulo.Font = Enum.Font.GothamBold
titulo.TextSize = 16
titulo.TextXAlignment = Enum.TextXAlignment.Left
titulo.Parent = barra

local function botonBarra(texto, offsetX, color)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0, 26, 0, 26)
	b.Position = UDim2.new(1, offsetX, 0, 4)
	b.BackgroundColor3 = color
	b.Text = texto
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.Parent = barra
	redondear(b, 6)
	return b
end

local btnCerrar = botonBarra("X", -32, Color3.fromRGB(200, 60, 60))
local btnMin = botonBarra("-", -62, Color3.fromRGB(90, 90, 120))

-- Botones de habilidades
local function botonAccion(texto, y)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, -24, 0, 42)
	b.Position = UDim2.new(0, 12, 0, y)
	b.BackgroundColor3 = Color3.fromRGB(60, 120, 220)
	b.Text = texto
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.Parent = frame
	redondear(b, 8)
	return b
end

local btnVelocidad = botonAccion("Velocidad", 48)
local btnSalto = botonAccion("Salto", 100)

-- Círculo flotante (minimizado)
local circulo = Instance.new("TextButton")
circulo.Size = UDim2.new(0, 56, 0,
