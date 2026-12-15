-- ==========================================
-- SHADOW-GTR | ActionUtility.luau
-- ==========================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
	return
end

local Config = {
	HighJumpPower = 120,
	TeleportHeightOffset = 3,
	AutoClickerEnabled = false,
	AutoClickerInterval = 0.10, -- 100 מאיות השנייה
	Keys = {
		HighJump = Enum.KeyCode.G,
		TeleportRandomPlayer = Enum.KeyCode.T,
		AutoClicker = Enum.KeyCode.R
	}
}

local function getCharacterParts(player)
	local char = player and player.Character
	if not char then
		return nil, nil
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	return humanoid, root
end

-- [G] הפיכת הקפיצה לגבוהה וביצוע קפיצה
local function triggerHighJump()
	local humanoid, root = getCharacterParts(LocalPlayer)
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end

	humanoid.UseJumpPower = true
	humanoid.JumpPower = Config.HighJumpPower
	humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	root.AssemblyLinearVelocity = Vector3.new(
		root.AssemblyLinearVelocity.X,
		math.max(root.AssemblyLinearVelocity.Y, Config.HighJumpPower),
		root.AssemblyLinearVelocity.Z
	)
end

-- [T] שיגור לשחקן רנדומלי בשרת
local function teleportToRandomPlayer()
	local myHumanoid, myRoot = getCharacterParts(LocalPlayer)
	if not myHumanoid or not myRoot or myHumanoid.Health <= 0 then
		return
	end

	local candidates = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local targetHumanoid, targetRoot = getCharacterParts(plr)
			if targetHumanoid and targetRoot and targetHumanoid.Health > 0 then
				table.insert(candidates, targetRoot)
			end
		end
	end

	if #candidates == 0 then
		warn("[ActionUtility] אין שחקנים אחרים זמינים לשיגור כרגע")
		return
	end

	local chosenRoot = candidates[math.random(1, #candidates)]
	local targetPos = chosenRoot.Position + Vector3.new(0, Config.TeleportHeightOffset, 0)
	myRoot.CFrame = CFrame.new(targetPos, targetPos + chosenRoot.CFrame.LookVector)
end

-- [R] קליק בודד (עכבר + ClickDetector אם קיים תחת הסמן)
local function performSingleClick()
	pcall(function()
		local mousePos = UserInputService:GetMouseLocation()
		if VirtualInputManager then
			VirtualInputManager:SendMouseButtonEvent(mousePos.X, mousePos.Y, 0, true, game, 1)
			VirtualInputManager:SendMouseButtonEvent(mousePos.X, mousePos.Y, 0, false, game, 1)
		end

		local cam = workspace.CurrentCamera
		if cam and fireclickdetector then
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
				if clickDetector then
					fireclickdetector(clickDetector)
				end
			end
		end
	end)
end

local function createHud()
	local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not playerGui then
		return nil
	end

	local existing = playerGui:FindFirstChild("ShadowGtrActionHud")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "ShadowGtrActionHud"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	local label = Instance.new("TextLabel")
	label.Name = "StatusLabel"
	label.Size = UDim2.fromOffset(320, 88)
	label.Position = UDim2.new(0, 16, 0.5, -44)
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

	local function refreshHud()
		local stateText = Config.AutoClickerEnabled and "ON (100ms)" or "OFF"
		label.Text = string.format(
			"SHADOW-GTR | ActionUtility\n[G] High Jump (%d)\n[T] TP Random Player\n[R] AutoClicker: %s",
			Config.HighJumpPower,
			stateText
		)
	end

	refreshHud()
	return refreshHud
end

local refreshHud = createHud()

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end

	if input.KeyCode == Config.Keys.HighJump then
		pcall(triggerHighJump)
	elseif input.KeyCode == Config.Keys.TeleportRandomPlayer then
		pcall(teleportToRandomPlayer)
	elseif input.KeyCode == Config.Keys.AutoClicker then
		Config.AutoClickerEnabled = not Config.AutoClickerEnabled
		if refreshHud then
			pcall(refreshHud)
		end
	end
end)

task.spawn(function()
	while true do
		if Config.AutoClickerEnabled then
			performSingleClick()
		end
		task.wait(Config.AutoClickerInterval)
	end
end)

print("[ActionUtility] מוכן: G קפיצה גבוהה | T שחקן רנדומלי | R אוטוקליקר 100ms")
