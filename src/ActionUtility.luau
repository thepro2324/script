-- ==========================================
-- CONFIG - הגדרות ראשיות
-- ==========================================
local Config = {
	JumpKey = Enum.KeyCode.G,
	TeleportKey = Enum.KeyCode.T,
	AutoClickKey = Enum.KeyCode.R,

	HighJumpPower = 120,
	DefaultJumpPower = 50,
	HighJumpHeight = 25,
	DefaultJumpHeight = 7.2,

	BackDistance = 3.5,
	TeleportCooldown = 0.25,

	ClickInterval = 0.03,
	MaxClicksPerSecond = 35,
	PauseClickWhenUnfocused = true
}
-- ==========================================

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
if not player then
	return
end

local playerGui = player:WaitForChild("PlayerGui", 15)
if not playerGui then
	return
end

if getgenv and type(getgenv()._ActionUtilityCleanup) == "function" then
	pcall(getgenv()._ActionUtilityCleanup)
end

local oldGui = playerGui:FindFirstChild("ActionUtilityGui")
if oldGui then
	oldGui:Destroy()
end

local connections = {}
local running = true

local gui = Instance.new("ScreenGui")
gui.Name = "ActionUtilityGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
gui.Parent = playerGui

local function createLabel(text, yScale)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0, 240, 0, 32)
	lbl.Position = UDim2.new(0.5, -120, yScale, 0)
	lbl.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 13
	lbl.Text = text
	lbl.Parent = gui
	return lbl
end

local jumpStatusLabel = createLabel("G = קפיצה גבוהה: כבוי", 0.14)
local tpStatusLabel = createLabel("T = שיגור מאחורי הגב", 0.19)
local clickStatusLabel = createLabel("R = אוטו-קליק (" .. math.floor(Config.ClickInterval * 1000) .. "ms): כבוי", 0.24)

local jumpEnabled = false
local autoClickEnabled = false
local targetIndex = 1
local lastTeleportTime = 0
local windowFocused = true

table.insert(connections, UserInputService.WindowFocusReleased:Connect(function()
	windowFocused = false
end))

table.insert(connections, UserInputService.WindowFocused:Connect(function()
	windowFocused = true
end))

local function applyJump()
	pcall(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then
			return
		end

		if humanoid.UseJumpPower then
			humanoid.JumpPower = jumpEnabled and Config.HighJumpPower or Config.DefaultJumpPower
		else
			humanoid.JumpHeight = jumpEnabled and Config.HighJumpHeight or Config.DefaultJumpHeight
		end
	end)
end

table.insert(connections, player.CharacterAdded:Connect(function()
	task.wait(0.25)
	if running and jumpEnabled then
		applyJump()
	end
end))

local function getNextTargetPlayer()
	local candidates = {}
	for _, otherPlayer in ipairs(Players:GetPlayers()) do
		if otherPlayer ~= player and otherPlayer.Character then
			local root = otherPlayer.Character:FindFirstChild("HumanoidRootPart")
			local hum = otherPlayer.Character:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				table.insert(candidates, otherPlayer)
			end
		end
	end

	if #candidates == 0 then
		return nil
	end

	if targetIndex > #candidates then
		targetIndex = 1
	end

	local chosen = candidates[targetIndex]
	targetIndex += 1
	return chosen
end

local function doAutoClick()
	pcall(function()
		if type(mouse1click) == "function" then
			mouse1click()
		else
			VirtualUser:CaptureController()
			VirtualUser:ClickButton1(Vector2.new(0, 0))
		end
	end)
end

local clickAccumulator = 0
local safeInterval = math.max(Config.ClickInterval, 1 / math.max(Config.MaxClicksPerSecond, 1))

table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	if not running or not autoClickEnabled then
		return
	end
	if Config.PauseClickWhenUnfocused and not windowFocused then
		return
	end

	clickAccumulator += math.min(dt, 0.1)
	if clickAccumulator >= safeInterval then
		clickAccumulator = 0
		doAutoClick()
	end
end))

table.insert(connections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if not running or gameProcessed then
		return
	end

	if input.KeyCode == Config.JumpKey then
		jumpEnabled = not jumpEnabled
		jumpStatusLabel.Text = jumpEnabled and "G = קפיצה גבוהה: פעיל" or "G = קפיצה גבוהה: כבוי"
		jumpStatusLabel.BackgroundColor3 = jumpEnabled and Color3.fromRGB(30, 120, 220) or Color3.fromRGB(30, 30, 40)
		applyJump()

	elseif input.KeyCode == Config.TeleportKey then
		local now = os.clock()
		if now - lastTeleportTime < Config.TeleportCooldown then
			return
		end
		lastTeleportTime = now

		pcall(function()
			local myChar = player.Character
			local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
			local target = getNextTargetPlayer()

			if myRoot and target and target.Character then
				local targetRoot = target.Character:FindFirstChild("HumanoidRootPart")
				if targetRoot then
					myRoot.AssemblyLinearVelocity = Vector3.zero
					myRoot.AssemblyAngularVelocity = Vector3.zero

					local behindPos = targetRoot.Position + (targetRoot.CFrame.LookVector * -Config.BackDistance)
					local _, yRot, _ = targetRoot.CFrame:ToOrientation()
					myRoot.CFrame = CFrame.new(behindPos) * CFrame.Angles(0, yRot, 0)
					tpStatusLabel.Text = "שוגר מאחורי הגב של: " .. target.Name
					return
				end
			end

			tpStatusLabel.Text = "אין שחקן זמין לשיגור"
		end)

	elseif input.KeyCode == Config.AutoClickKey then
		autoClickEnabled = not autoClickEnabled
		clickAccumulator = 0
		local msText = math.floor(safeInterval * 1000) .. "ms"
		clickStatusLabel.Text = autoClickEnabled and ("R = אוטו-קליק (" .. msText .. "): פעיל") or ("R = אוטו-קליק (" .. msText .. "): כבוי")
		clickStatusLabel.BackgroundColor3 = autoClickEnabled and Color3.fromRGB(180, 60, 40) or Color3.fromRGB(30, 30, 40)
	end
end))

local function cleanup()
	running = false
	autoClickEnabled = false
	for _, conn in ipairs(connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(connections)
	if gui then
		pcall(function()
			gui:Destroy()
		end)
	end
end

if getgenv then
	getgenv()._ActionUtilityCleanup = cleanup
end

print("[ActionUtility] נטען בהצלחה!")
