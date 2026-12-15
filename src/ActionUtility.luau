-- ==========================================
-- SHADOW-GTR | ActionUtility.luau
-- ==========================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	return
end

local Config = {
	HighJumpPower = 110,
	HighJumpEnabled = true,
	TeleportDistance = 25,
	AutoClickerEnabled = false,
	AutoClickerInterval = 0.08,
	Keys = {
		HighJump = Enum.KeyCode.G,
		Teleport = Enum.KeyCode.T,
		AutoClicker = Enum.KeyCode.R
	}
}

local function getHumanoidAndRoot()
	local character = LocalPlayer.Character
	if not character then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	return humanoid, root
end

local function doHighJump()
	if not Config.HighJumpEnabled then
		return
	end
	local humanoid, root = getHumanoidAndRoot()
	if humanoid and root and humanoid.Health > 0 then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = Config.HighJumpPower
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		root.AssemblyLinearVelocity = Vector3.new(
			root.AssemblyLinearVelocity.X,
			math.max(root.AssemblyLinearVelocity.Y, Config.HighJumpPower),
			root.AssemblyLinearVelocity.Z
		)
	end
end

local function doForwardTeleport()
	local humanoid, root = getHumanoidAndRoot()
	if humanoid and root and humanoid.Health > 0 then
		local lookDir = root.CFrame.LookVector
		local flatDir = Vector3.new(lookDir.X, 0, lookDir.Z)
		if flatDir.Magnitude > 0.001 then
			flatDir = flatDir.Unit
		else
			flatDir = Vector3.new(0, 0, -1)
		end
		root.CFrame = CFrame.new(root.Position + (flatDir * Config.TeleportDistance) + Vector3.new(0, 2, 0), root.Position + (flatDir * (Config.TeleportDistance + 1)) + Vector3.new(0, 2, 0))
	end
end

local function createHud()
	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return
	end

	local oldGui = playerGui:FindFirstChild("ShadowGtrActionHud")
	if oldGui then
		oldGui:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ShadowGtrActionHud"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local label = Instance.new("TextLabel")
	label.Name = "StatusLabel"
	label.Size = UDim2.fromOffset(310, 82)
	label.Position = UDim2.new(0, 16, 0.5, -41)
	label.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.fromRGB(240, 244, 248)
	label.TextSize = 14
	label.Font = Enum.Font.GothamMedium
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8)
	padding.PaddingBottom = UDim.new(0, 8)
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.Parent = label

	local function refreshText()
		local acState = Config.AutoClickerEnabled and "ON" or "OFF"
		label.Text = string.format(
			"SHADOW-GTR | ActionUtility\n[G] High Jump (%d)\n[T] Teleport (+%d)\n[R] AutoClicker: %s",
			Config.HighJumpPower,
			Config.TeleportDistance,
			acState
		)
	end

	refreshText()
	return refreshText
end

local refreshHud = createHud()

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.KeyCode == Config.Keys.HighJump then
		doHighJump()
	elseif input.KeyCode == Config.Keys.Teleport then
		doForwardTeleport()
	elseif input.KeyCode == Config.Keys.AutoClicker then
		Config.AutoClickerEnabled = not Config.AutoClickerEnabled
		if refreshHud then
			refreshHud()
		end
	end
end)

task.spawn(function()
	while true do
		if Config.AutoClickerEnabled then
			pcall(function()
				local mousePos = UserInputService:GetMouseLocation()
				local cam = workspace.CurrentCamera
				if cam then
					local ray = cam:ViewportPointToRay(mousePos.X, mousePos.Y)
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					if LocalPlayer.Character then
						params.FilterDescendantsInstances = { LocalPlayer.Character }
					end
					local result = workspace:Raycast(ray.Origin, ray.Direction * 500, params)
					if result and result.Instance then
						local clickDetector = result.Instance:FindFirstChildOfClass("ClickDetector")
							or (result.Instance.Parent and result.Instance.Parent:FindFirstChildOfClass("ClickDetector"))
						if clickDetector and fireclickdetector then
							fireclickdetector(clickDetector)
						end
					end
				end
			end)
		end
		task.wait(Config.AutoClickerInterval)
	end
end)

RunService.Heartbeat:Connect(function()
	if not LocalPlayer:FindFirstChildOfClass("PlayerGui"):FindFirstChild("ShadowGtrActionHud") and refreshHud then
		refreshHud()
	end
end)

print("[ActionUtility] SHADOW-GTR נטען בהצלחה!")
