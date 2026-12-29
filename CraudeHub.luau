local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local rootPart = character:WaitForChild("HumanoidRootPart")

local FLY_SPEED = 60
local VERTICAL_SPEED = 40
local JOY_RADIUS = 45
local walkSpeed = 16
local jumpPower = 50
local flying = false
local noclip = false
local infiniteJump = false
local joystickVector = Vector2.zero
local activeTouch = nil
local upHeld = false
local downHeld = false
local originalCollide = {}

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
	if not flying or not rootPart then return end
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

local gui = Instance.new("ScreenGui")
gui.Name = "CraudeHub"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(240, 330)
panel.Position = UDim2.fromOffset(20, 90)
panel.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -24, 0, 30)
title.Position = UDim2.fromOffset(12, 10)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.fromRGB(235, 238, 245)
title.Text = "Craude Hub"
title.Font = Enum.Font.GothamBold
title.TextSize = 17
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local function makeButton(text, y, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -24, 0, 32)
	button.Position = UDim2.fromOffset(12, y)
	button.BackgroundColor3 = Color3.fromRGB(55, 60, 78)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = text
	button.Font = Enum.Font.GothamSemibold
	button.TextSize = 14
	button.Parent = panel
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 6)
	button.MouseButton1Click:Connect(callback)
	return button
end

local function makeField(label, y, default, callback)
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(0, 100, 0, 26)
	textLabel.Position = UDim2.fromOffset(12, y)
	textLabel.BackgroundTransparency = 1
	textLabel.TextColor3 = Color3.fromRGB(200, 205, 220)
	textLabel.Text = label
	textLabel.Font = Enum.Font.Gotham
	textLabel.TextSize = 13
	textLabel.TextXAlignment = Enum.TextXAlignment.Left
	textLabel.Parent = panel

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(0, 100, 0, 26)
	box.Position = UDim2.fromOffset(128, y)
	box.BackgroundColor3 = Color3.fromRGB(45, 48, 60)
	box.TextColor3 = Color3.new(1, 1, 1)
	box.Text = tostring(default)
	box.Font = Enum.Font.Gotham
	box.TextSize = 13
	box.Parent = panel
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	box.FocusLost:Connect(function(enterPressed)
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

local flyButton = makeButton("Fly [F]: OFF", 48, function()
	setFlying(not flying)
	flyButton.Text = "Fly [F]: " .. (flying and "ON" or "OFF")
	updateTouchVisibility()
end)

local noclipButton = makeButton("Noclip [N]: OFF", 88, function()
	setNoclip(not noclip)
	noclipButton.Text = "Noclip [N]: " .. (noclip and "ON" or "OFF")
end)

local jumpButton = makeButton("Infinite Jump [J]: OFF", 128, function()
	infiniteJump = not infiniteJump
	jumpButton.Text = "Infinite Jump [J]: " .. (infiniteJump and "ON" or "OFF")
end)

makeField("WalkSpeed", 176, 16, setWalkSpeed)
makeField("JumpPower", 210, 50, setJumpPower)
makeField("Gravity", 244, workspace.Gravity, setGravity)

makeButton("Reset", 286, function()
	setFlying(false)
	setNoclip(false)
	infiniteJump = false
	setWalkSpeed(16)
	setJumpPower(50)
	setGravity(196.2)
	flyButton.Text = "Fly [F]: OFF"
	noclipButton.Text = "Noclip [N]: OFF"
	jumpButton.Text = "Infinite Jump [J]: OFF"
	updateTouchVisibility()
end)

local stickBase = Instance.new("Frame")
stickBase.Size = UDim2.fromOffset(110, 110)
stickBase.Position = UDim2.new(0, 20, 1, -130)
stickBase.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
stickBase.BackgroundTransparency = 0.45
stickBase.BorderSizePixel = 0
stickBase.Active = true
stickBase.Visible = false
stickBase.Parent = gui
Instance.new("UICorner", stickBase).CornerRadius = UDim.new(1, 0)

local knob = Instance.new("Frame")
knob.Size = UDim2.fromOffset(44, 44)
knob.Position = UDim2.fromOffset(33, 33)
knob.BackgroundColor3 = Color3.fromRGB(120, 160, 240)
knob.BorderSizePixel = 0
knob.Parent = stickBase
Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

local function updateStick(input)
	local center = stickBase.AbsolutePosition + stickBase.AbsoluteSize / 2
	local delta = input.Position - center
	if delta.Magnitude > JOY_RADIUS then
		delta = delta.Unit * JOY_RADIUS
	end
	knob.Position = UDim2.fromOffset(55 + delta.X - 22, 55 + delta.Y - 22)
	if delta.Magnitude < 6 then
		joystickVector = Vector2.zero
	else
		joystickVector = delta / JOY_RADIUS
	end
end

stickBase.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		if activeTouch == nil then
			activeTouch = input
			updateStick(input)
		end
	end
end)

stickBase.InputChanged:Connect(function(input)
	if input == activeTouch then
		updateStick(input)
	end
end)

local function endStick(input)
	if input ~= activeTouch then return end
	activeTouch = nil
	joystickVector = Vector2.zero
	knob.Position = UDim2.fromOffset(33, 33)
end

stickBase.InputEnded:Connect(endStick)

local function makeHoldButton(text, position, onChange)
	local button = Instance.new("TextButton")
	button.Size = UDim2.fromOffset(56, 56)
	button.Position = position
	button.BackgroundColor3 = Color3.fromRGB(55, 60, 78)
	button.BackgroundTransparency = 0.2
	button.TextColor3 = Color3.new(1, 1, 1)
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
		button.BackgroundColor3 = state and Color3.fromRGB(80, 140, 220) or Color3.fromRGB(55, 60, 78)
		onChange(state)
	end

	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			setHeld(true)
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			setHeld(false)
		end
	end)

	return button
end

local upButton = makeHoldButton("▲", UDim2.new(1, -76, 1, -130), function(state) upHeld = state end)
local downButton = makeHoldButton("▼", UDim2.new(1, -76, 1, -66), function(state) downHeld = state end)

function updateTouchVisibility()
	stickBase.Visible = flying
	upButton.Visible = flying
	downButton.Visible = flying
	if not flying then
		activeTouch = nil
		joystickVector = Vector2.zero
		upHeld = false
		downHeld = false
		knob.Position = UDim2.fromOffset(33, 33)
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.F then
		setFlying(not flying)
		flyButton.Text = "Fly [F]: " .. (flying and "ON" or "OFF")
		updateTouchVisibility()
	elseif input.KeyCode == Enum.KeyCode.N then
		setNoclip(not noclip)
		noclipButton.Text = "Noclip [N]: " .. (noclip and "ON" or "OFF")
	elseif input.KeyCode == Enum.KeyCode.J then
		infiniteJump = not infiniteJump
		jumpButton.Text = "Infinite Jump [J]: " .. (infiniteJump and "ON" or "OFF")
	elseif input.KeyCode == Enum.KeyCode.G then
		gui.Enabled = not gui.Enabled
	end
end)

UserInputService.JumpRequest:Connect(function()
	if infiniteJump and humanoid and humanoid.Health > 0 and not flying then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end)

RunService.Stepped:Connect(function()
	if not noclip or not character then return end
	for _, part in ipairs(character:GetDescendants()) do
		if part:IsA("BasePart") then
			if originalCollide[part] == nil then
				originalCollide[part] = part.CanCollide
			end
			part.CanCollide = false
		end
	end
end)

player.CharacterAdded:Connect(bindCharacter)
RunService.RenderStepped:Connect(updateFly)
