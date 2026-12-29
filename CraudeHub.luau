local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local ORANGE = Color3.fromRGB(255, 115, 0)
local WHITE = Color3.fromRGB(255, 255, 255)
local DARK = Color3.fromRGB(40, 40, 45)
local SOFT = Color3.fromRGB(240, 240, 242)

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

local FLY_SPEED = 60
local VERTICAL_SPEED = 40
local JOY_MAX = 42
local walkSpeed = 16
local jumpPower = 50
local flying = false
local noclip = false
local infiniteJump = false
local fullBright = false
local savedLighting = nil
local minimized = false
local closed = false
local joystickVector = Vector2.zero
local activeTouch = nil
local upHeld = false
local downHeld = false
local dragging = false
local dragInput = nil
local dragStartPos = Vector2.zero
local panelStartOffset = Vector2.new(20, 90)
local originalCollide = {}
local connections = {}

local function track(signal, fn)
	table.insert(connections, signal:Connect(fn))
end

local function setFlying(state)
	if not humanoid or not rootPart then return end
	flying = state
	humanoid.PlatformStand = state
	if not state then
		rootPart.AssemblyLinearVelocity = Vector3.zero
	end
end

local function setNoclip(state)
	noclip = state
	if not state then
		for part, value in pairs(originalCollide) do
			if part.Parent then
				part.CanCollide = value
			end
		end
		table.clear(originalCollide)
	end
end

local function setWalkSpeed(value)
	walkSpeed = math.clamp(value, 1, 500)
	if humanoid then
		humanoid.WalkSpeed = walkSpeed
	end
end

local function setJumpPower(value)
	jumpPower = math.clamp(value, 0, 500)
	if humanoid then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = jumpPower
	end
end

local function setGravity(value)
	workspace.Gravity = math.clamp(value, 0, 1000)
end

local function setFullBright(state)
	fullBright = state
	if state then
		if not savedLighting then
			savedLighting = {
				ClockTime = Lighting.ClockTime,
				Brightness = Lighting.Brightness,
				Ambient = Lighting.Ambient,
				OutdoorAmbient = Lighting.OutdoorAmbient,
				Technology = Lighting.Technology,
				ExposureCompensation = Lighting.ExposureCompensation,
				FogEnd = Lighting.FogEnd,
				GlobalShadows = Lighting.GlobalShadows,
			}
		end
		Lighting.ClockTime = 14
		Lighting.Brightness = 2
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
		pcall(function()
			Lighting.Technology = Enum.Technology.Voxel
		end)
		Lighting.ExposureCompensation = 0.35
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
	elseif savedLighting then
		for key, value in pairs(savedLighting) do
			pcall(function()
				Lighting[key] = value
			end)
		end
		savedLighting = nil
	end
end

local function bindCharacter(newCharacter)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid")
	rootPart = character:WaitForChild("HumanoidRootPart")
	table.clear(originalCollide)
	humanoid.WalkSpeed = walkSpeed
	humanoid.UseJumpPower = true
	humanoid.JumpPower = jumpPower
	if flying then
		humanoid.PlatformStand = true
	end
end

local function updateFly()
	if closed or not flying or not rootPart then return end
	local camera = workspace.CurrentCamera
	if not camera then return end

	local look = camera.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude > 0 then
		forward = forward.Unit
	end
	local right = forward:Cross(Vector3.new(0, 1, 0))

	local move = Vector3.zero
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += forward end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= forward end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += right end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= right end
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) or upHeld then move += Vector3.new(0, 1, 0) end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.C) or downHeld then move -= Vector3.new(0, 1, 0) end

	if joystickVector.Magnitude > 0.05 then
		move += forward * (-joystickVector.Y) + right * joystickVector.X
	end

	if move.Magnitude > 0 then
		move = move.Unit
	end

	rootPart.AssemblyLinearVelocity = Vector3.new(
		move.X * FLY_SPEED,
		move.Y * VERTICAL_SPEED,
		move.Z * FLY_SPEED
	)
end

local loadingGui = Instance.new("ScreenGui")
loadingGui.Name = "CraudeHubLoading"
loadingGui.ResetOnSpawn = false
loadingGui.DisplayOrder = 100
loadingGui.Parent = player:WaitForChild("PlayerGui")

local loadingDim = Instance.new("Frame")
loadingDim.Size = UDim2.fromScale(1, 1)
loadingDim.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
loadingDim.BackgroundTransparency = 0.35
loadingDim.BorderSizePixel = 0
loadingDim.Parent = loadingGui

local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Parent = Lighting

local function makeClaudeMark(parent, diameter)
	local holder = Instance.new("Frame")
	holder.Size = UDim2.fromOffset(diameter, diameter)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	local spokes = 10
	for i = 1, spokes do
		local degrees = (i - 1) * (360 / spokes)
		local angle = math.rad(degrees)
		local offset = diameter * 0.24
		local spoke = Instance.new("Frame")
		spoke.Size = UDim2.fromOffset(diameter * 0.09, diameter * 0.32)
		spoke.Position = UDim2.new(0.5, math.sin(angle) * offset, 0.5, -math.cos(angle) * offset)
		spoke.AnchorPoint = Vector2.new(0.5, 0.5)
		spoke.BackgroundColor3 = ORANGE
		spoke.BorderSizePixel = 0
		spoke.Rotation = degrees
		spoke.Parent = holder
		Instance.new("UICorner", spoke).CornerRadius = UDim.new(1, 0)
	end

	local face = Instance.new("Frame")
	face.Size = UDim2.fromOffset(diameter * 0.30, diameter * 0.30)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.BackgroundColor3 = WHITE
	face.BorderSizePixel = 0
	face.Parent = holder
	Instance.new("UICorner", face).CornerRadius = UDim.new(1, 0)

	for _, x in ipairs({ -0.055, 0.055 }) do
		local eye = Instance.new("Frame")
		eye.Size = UDim2.fromOffset(diameter * 0.04, diameter * 0.10)
		eye.Position = UDim2.new(0.5 + x, 0, 0.5, 0)
		eye.AnchorPoint = Vector2.new(0.5, 0.5)
		eye.BackgroundColor3 = ORANGE
		eye.BorderSizePixel = 0
		eye.Parent = face
		Instance.new("UICorner", eye).CornerRadius = UDim.new(1, 0)
	end

	return holder
end

local mark = makeClaudeMark(loadingGui, 130)
mark.Position = UDim2.new(0.5, 0, 0.5, -45)
mark.AnchorPoint = Vector2.new(0.5, 0.5)

local loadingTitle = Instance.new("TextLabel")
loadingTitle.Size = UDim2.new(0, 300, 0, 36)
loadingTitle.Position = UDim2.new(0.5, 0, 0.5, 50)
loadingTitle.AnchorPoint = Vector2.new(0.5, 0.5)
loadingTitle.BackgroundTransparency = 1
loadingTitle.TextColor3 = WHITE
loadingTitle.Text = "Craude Hub"
loadingTitle.Font = Enum.Font.GothamBold
loadingTitle.TextSize = 26
loadingTitle.Parent = loadingGui

local loadingSub = Instance.new("TextLabel")
loadingSub.Size = UDim2.new(0, 300, 0, 24)
loadingSub.Position = UDim2.new(0.5, 0, 0.5, 84)
loadingSub.AnchorPoint = Vector2.new(0.5, 0.5)
loadingSub.BackgroundTransparency = 1
loadingSub.TextColor3 = ORANGE
loadingSub.Text = "Carregando..."
loadingSub.Font = Enum.Font.Gotham
loadingSub.TextSize = 15
loadingSub.Parent = loadingGui

local barBg = Instance.new("Frame")
barBg.Size = UDim2.fromOffset(240, 6)
barBg.Position = UDim2.new(0.5, 0, 0.5, 112)
barBg.AnchorPoint = Vector2.new(0.5, 0.5)
barBg.BackgroundColor3 = Color3.fromRGB(70, 70, 78)
barBg.BorderSizePixel = 0
barBg.Parent = loadingGui
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromOffset(0, 6)
barFill.BackgroundColor3 = ORANGE
barFill.BorderSizePixel = 0
barFill.Parent = barBg
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

local gui = Instance.new("ScreenGui")
gui.Name = "CraudeHub"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(240, 380)
panel.Position = UDim2.new(0, panelStartOffset.X, 0, panelStartOffset.Y)
panel.BackgroundColor3 = WHITE
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundColor3 = ORANGE
header.BorderSizePixel = 0
header.Active = true
header.Parent = panel
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 12)

local headerCover = Instance.new("Frame")
headerCover.Size = UDim2.new(1, 0, 0, 12)
headerCover.Position = UDim2.new(0, 0, 1, -12)
headerCover.BackgroundColor3 = ORANGE
headerCover.BorderSizePixel = 0
headerCover.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -96, 1, 0)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.TextColor3 = WHITE
title.Text = "Craude Hub"
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local function makeHeaderButton(symbol, x, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(30, 28)
	button.Position = UDim2.fromOffset(x, 6)
	button.BackgroundColor3 = WHITE
	button.BackgroundTransparency = 0.12
	button.TextColor3 = WHITE
	button.Text = symbol
	button.Font = Enum.Font.GothamBold
	button.TextSize = 18
	button.Parent = header
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
	button.MouseButton1Click:Connect(callback)
	return button
end

local content = Instance.new("Frame")
content.Size = UDim2.new(1, 0, 1, -40)
content.Position = UDim2.new(0, 0, 0, 40)
content.BackgroundTransparency = 1
content.Parent = panel

local function makeButton(text, y, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -24, 0, 32)
	button.Position = UDim2.fromOffset(12, y)
	button.BackgroundColor3 = SOFT
	button.TextColor3 = DARK
	button.Text = text
	button.Font = Enum.Font.GothamSemibold
	button.TextSize = 14
	button.Parent = content
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 8)
	button.MouseButton1Click:Connect(callback)
	return button
end

local function styleToggle(button, label, state)
	button.BackgroundColor3 = state and ORANGE or SOFT
	button.TextColor3 = state and WHITE or DARK
	button.Text = label .. (state and "ON" or "OFF")
end

local function makeField(label, y, default, callback)
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(0, 100, 0, 26)
	textLabel.Position = UDim2.fromOffset(12, y)
	textLabel.BackgroundTransparency = 1
	textLabel.TextColor3 = DARK
	textLabel.Text = label
	textLabel.Font = Enum.Font.Gotham
	textLabel.TextSize = 13
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	textLabel.Parent = content

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0, 100, 0, 26)
	box.Position = UDim2.fromOffset(128, y)
	box.BackgroundColor3 = SOFT
	box.TextColor3 = DARK
	box.Text = tostring(default)
	box.Font = Enum.Font.Gotham
	box.TextSize = 13
	box.Parent = content
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	box.FocusLost:Connect(function(enterPressed)
		if closed then return end
		if not enterPressed then return end
		local value = tonumber(box.Text)
		if value then
			callback(value)
			box.Text = tostring(value)
		else
			box.Text = tostring(default)
		end
	end)
end

local flyButton = makeButton("Fly [F]: OFF", 12, function()
	setFlying(not flying)
	styleToggle(flyButton, "Fly [F]: ", flying)
	updateTouchVisibility()
end)

local noclipButton = makeButton("Noclip [N]: OFF", 52, function()
	setNoclip(not noclip)
	styleToggle(noclipButton, "Noclip [N]: ", noclip)
end)

local jumpButton = makeButton("Infinite Jump [J]: OFF", 92, function()
	infiniteJump = not infiniteJump
	styleToggle(jumpButton, "Infinite Jump [J]: ", infiniteJump)
end)

local brightButton = makeButton("Full Bright [B]: OFF", 132, function()
	setFullBright(not fullBright)
	styleToggle(brightButton, "Full Bright [B]: ", fullBright)
end)

makeField("WalkSpeed", 180, 16, setWalkSpeed)
makeField("JumpPower", 214, 50, setJumpPower)
makeField("Gravity", 248, workspace.Gravity, setGravity)

makeButton("Reset", 292, function()
	setFlying(false)
	setNoclip(false)
	infiniteJump = false
	setFullBright(false)
	setWalkSpeed(16)
	setJumpPower(50)
	setGravity(196.2)
	styleToggle(flyButton, "Fly [F]: ", false)
	styleToggle(noclipButton, "Noclip [N]: ", false)
	styleToggle(jumpButton, "Infinite Jump [J]: ", false)
	styleToggle(brightButton, "Full Bright [B]: ", false)
	updateTouchVisibility()
end)

local miniButton = Instance.new("TextButton")
miniButton.Size = UDim2.fromOffset(54, 54)
miniButton.Position = UDim2.fromOffset(20, 90)
miniButton.BackgroundColor3 = WHITE
miniButton.Text = ""
miniButton.BorderSizePixel = 0
miniButton.Visible = false
miniButton.Parent = gui
Instance.new("UICorner", miniButton).CornerRadius = UDim.new(0, 12)
local miniMark = makeClaudeMark(miniButton, 40)
miniMark.Position = UDim2.fromScale(0.5, 0.5)
miniMark.AnchorPoint = Vector2.new(0.5, 0.5)

local setMinimized
local minimizeButton = makeHeaderButton("—", 176, function()
	setMinimized(not minimized)
end)

setMinimized = function(state)
	minimized = state
	panel.Visible = not state
	miniButton.Visible = state
	minimizeButton.Text = "—"
	dragging = false
	dragInput = nil
	if state then
		activeTouch = nil
		joystickVector = Vector2.zero
		upHeld = false
		downHeld = false
	end
	updateTouchVisibility()
end

miniButton.MouseButton1Click:Connect(function()
	if closed then return end
	setMinimized(false)
end)

makeHeaderButton("×", 208, function()
	closed = true
	setFlying(false)
	setNoclip(false)
	joystickVector = Vector2.zero
	upHeld = false
	downHeld = false
	for _, connection in ipairs(connections) do
		connection:Disconnect()
	end
	table.clear(connections)
	gui:Destroy()
end)

local function updateDrag(position)
	local delta = position - dragStartPos
	local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
	local x = math.clamp(panelStartOffset.X + delta.X, 0, math.max(0, viewport.X - panel.Size.X.Offset))
	local y = math.clamp(panelStartOffset.Y + delta.Y, 0, math.max(0, viewport.Y - panel.AbsoluteSize.Y))
	panel.Position = UDim2.new(0, x, 0, y)
end

header.InputBegan:Connect(function(input)
	if closed or minimized then return end
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	local localX = input.Position.X - header.AbsolutePosition.X
	if localX > 170 then return end
	dragging = true
	dragInput = input
	dragStartPos = input.Position
	panelStartOffset = Vector2.new(panel.Position.X.Offset, panel.Position.Y.Offset)
end)

track(UserInputService.InputChanged, function(input)
	if dragging and input == dragInput then
		updateDrag(input.Position)
	end
end)

track(UserInputService.InputEnded, function(input)
	if input == dragInput then
		dragging = false
		dragInput = nil
	end
end)

local stickBase = Instance.new("Frame")
stickBase.Size = UDim2.fromOffset(120, 120)
stickBase.Position = UDim2.new(0, 20, 1, -140)
stickBase.BackgroundColor3 = WHITE
stickBase.BackgroundTransparency = 0.35
stickBase.BorderSizePixel = 0
stickBase.Active = true
stickBase.Visible = false
stickBase.Parent = gui
Instance.new("UICorner", stickBase).CornerRadius = UDim.new(1, 0)

local knob = Instance.new("Frame")
knob.Size = UDim2.fromOffset(48, 48)
knob.Position = UDim2.fromOffset(36, 36)
knob.BackgroundColor3 = ORANGE
knob.BorderSizePixel = 0
knob.Active = false
knob.Parent = stickBase
Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

local function inStick(position)
	local center = stickBase.AbsolutePosition + stickBase.AbsoluteSize / 2
	local radius = stickBase.AbsoluteSize.X / 2 + 40
	return (position - center).Magnitude <= radius
end

local function updateStickFromPosition(position)
	local center = stickBase.AbsolutePosition + stickBase.AbsoluteSize / 2
	local delta = position - center
	if delta.Magnitude > JOY_MAX then
		delta = delta.Unit * JOY_MAX
	end
	knob.Position = UDim2.fromOffset(60 + delta.X - 24, 60 + delta.Y - 24)
	if delta.Magnitude < 6 then
		joystickVector = Vector2.zero
	else
		joystickVector = delta / JOY_MAX
	end
end

local function endStick(input)
	if input ~= activeTouch then return end
	activeTouch = nil
	joystickVector = Vector2.zero
	knob.Position = UDim2.fromOffset(36, 36)
end

local function beginStick(input)
	if closed or not flying or minimized or not gui.Enabled or not stickBase.Visible then return end
	if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	if activeTouch == nil and inStick(input.Position) then
		activeTouch = input
		updateStickFromPosition(input.Position)
	end
end

stickBase.InputBegan:Connect(beginStick)
track(UserInputService.InputBegan, beginStick)

stickBase.InputChanged:Connect(function(input)
	if input == activeTouch then
		updateStickFromPosition(input.Position)
	end
end)

track(UserInputService.InputChanged, function(input)
	if closed then return end
	if input == activeTouch then
		if input.UserInputState == Enum.UserInputState.End then
			endStick(input)
		else
			updateStickFromPosition(input.Position)
		end
	end
end)

stickBase.InputEnded:Connect(endStick)
track(UserInputService.InputEnded, endStick)

local function makeHoldButton(text, position, onChange)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(56, 56)
	button.Position = position
	button.BackgroundColor3 = WHITE
	button.BackgroundTransparency = 0.2
	button.TextColor3 = ORANGE
	button.Text = text
	button.Font = Enum.Font.GothamBold
	button.TextSize = 22
	button.Visible = false
	button.Parent = gui
	Instance.new("UICorner", button).CornerRadius = UDim.new(1, 0)

	local held = false
	local function setHeld(state)
		if held == state then return end
		held = state
		button.BackgroundColor3 = state and ORANGE or WHITE
		button.TextColor3 = state and WHITE or ORANGE
		onChange(state)
	end

	button.InputBegan:Connect(function(input)
		if closed then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			setHeld(true)
		end
	end)
	button.InputEnded:Connect(function(input)
		if closed then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			setHeld(false)
		end
	end)

	return button
end

local upButton = makeHoldButton("▲", UDim2.new(1, -76, 1, -130), function(state) upHeld = state end)
local downButton = makeHoldButton("▼", UDim2.new(1, -76, 1, -66), function(state) downHeld = state end)

function updateTouchVisibility()
	local show = flying and not minimized and not closed
	stickBase.Visible = show
	upButton.Visible = show
	downButton.Visible = show
	if not show then
		activeTouch = nil
		joystickVector = Vector2.zero
		upHeld = false
		downHeld = false
		knob.Position = UDim2.fromOffset(36, 36)
	end
end

track(UserInputService.InputBegan, function(input, gameProcessed)
	if closed or gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.F then
		setFlying(not flying)
		styleToggle(flyButton, "Fly [F]: ", flying)
		updateTouchVisibility()
	elseif input.KeyCode == Enum.KeyCode.N then
		setNoclip(not noclip)
		styleToggle(noclipButton, "Noclip [N]: ", noclip)
	elseif input.KeyCode == Enum.KeyCode.J then
		infiniteJump = not infiniteJump
		styleToggle(jumpButton, "Infinite Jump [J]: ", infiniteJump)
	elseif input.KeyCode == Enum.KeyCode.B then
		setFullBright(not fullBright)
		styleToggle(brightButton, "Full Bright [B]: ", fullBright)
	elseif input.KeyCode == Enum.KeyCode.G then
		gui.Enabled = not gui.Enabled
	end
end)

track(UserInputService.JumpRequest, function()
	if closed then return end
	if infiniteJump and humanoid and humanoid.Health > 0 and not flying then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

track(RunService.Stepped, function()
	if closed or not noclip or not character then return end
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			if originalCollide[part] == nil then
				originalCollide[part] = part.CanCollide
			end
			part.CanCollide = false
		end
	end
end)

track(player.CharacterAdded, bindCharacter)
track(RunService.RenderStepped, updateFly)

TweenService:Create(blur, TweenInfo.new(1.3, Enum.EasingStyle.Quad), { Size = 24 }):Play()
TweenService:Create(barFill, TweenInfo.new(1.6, Enum.EasingStyle.Quad), { Size = UDim2.fromOffset(240, 6) }):Play()

local spinConnection = RunService.RenderStepped:Connect(function(dt)
	mark.Rotation = (mark.Rotation + dt * 90) % 360
end)

task.wait(1.8)
spinConnection:Disconnect()

TweenService:Create(blur, TweenInfo.new(0.5), { Size = 0 }):Play()
for _, obj in ipairs(loadingGui:GetDescendants()) do
	if obj:IsA("Frame") then
		TweenService:Create(obj, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	elseif obj:IsA("TextLabel") then
		TweenService:Create(obj, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
	end
end
task.wait(0.5)
blur:Destroy()
loadingGui:Destroy()
gui.Enabled = true
