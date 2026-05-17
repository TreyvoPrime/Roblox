--!strict

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local SelectionController = {}

local upgradeGui: ScreenGui? = nil
local upgradeRemote: RemoteEvent? = nil
local towersFolder: Folder

local function destroyUpgradeGui()
	if upgradeGui then
		upgradeGui:Destroy()
		upgradeGui = nil
	end
end

local function getTowerFromTarget(target: Instance?): BasePart?
	if not target then
		return nil
	end
	local current: Instance? = target
	while current and current ~= Workspace do
		if current.Parent == towersFolder and current:IsA("BasePart") then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function isToolEquipped(): boolean
	local player = Players.LocalPlayer
	local character = player.Character
	if not character then
		return false
	end
	for _, child in character:GetChildren() do
		if child:IsA("Tool") then
			return true
		end
	end
	return false
end

local function buildUpgradeGui(player: Player, tower: BasePart)
	destroyUpgradeGui()

	local owner = tower:GetAttribute("Owner")
	if owner ~= player.UserId then
		return
	end
	if tower:GetAttribute("IsBaseTower") == true then
		return
	end

	local towerId = tower:GetAttribute("TowerId")
	if typeof(towerId) ~= "number" then
		return
	end

	local kind = tower:GetAttribute("TowerKind") or "Normal"
	local level = tower:GetAttribute("UpgradeLevel") or 0

	local gui = Instance.new("ScreenGui")
	gui.Name = "TowerUpgradeGui"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	upgradeGui = gui

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(280, 220)
	frame.Position = UDim2.new(1, -300, 0.5, -110)
	frame.BackgroundColor3 = Color3.fromRGB(25, 28, 35)
	frame.BorderSizePixel = 0
	frame.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 36)
	title.Position = UDim2.fromOffset(8, 8)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextSize = 18
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Text = `Tower #{towerId} ({kind}) Lv.{level}`
	title.Parent = frame

	local function makeButton(label: string, y: number, upgradeName: string)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -24, 0, 40)
		btn.Position = UDim2.fromOffset(12, y)
		btn.BackgroundColor3 = Color3.fromRGB(45, 100, 200)
		btn.Font = Enum.Font.GothamSemibold
		btn.TextSize = 16
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Text = label
		btn.Parent = frame

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 8)
		btnCorner.Parent = btn

		btn.MouseButton1Click:Connect(function()
			if upgradeRemote then
				upgradeRemote:FireServer(towerId, upgradeName)
			end
			task.delay(0.15, function()
				if tower.Parent then
					buildUpgradeGui(player, tower)
				end
			end)
		end)
	end

	local costs = GameConfig.UPGRADE_COSTS
	local nextLevel = math.min(level + 1, GameConfig.MAX_UPGRADE_LEVEL)

	makeButton(`Defense Lv.{nextLevel} ({costs.Defense[nextLevel] or "MAX"} coins)`, 52, "Defense")
	makeButton(`Generator Lv.{nextLevel} ({costs.Generator[nextLevel] or "MAX"} coins)`, 98, "Generator")
	makeButton(`Attack Lv.{nextLevel} ({costs.Attack[nextLevel] or "MAX"} coins)`, 144, "Attack")

	local close = Instance.new("TextButton")
	close.Size = UDim2.fromOffset(80, 28)
	close.Position = UDim2.new(1, -92, 1, -36)
	close.BackgroundColor3 = Color3.fromRGB(60, 60, 65)
	close.Text = "Close"
	close.Font = Enum.Font.Gotham
	close.TextSize = 14
	close.TextColor3 = Color3.new(1, 1, 1)
	close.Parent = frame

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 6)
	closeCorner.Parent = close

	close.MouseButton1Click:Connect(destroyUpgradeGui)
end

function SelectionController.init(remotes: Folder, player: Player)
	upgradeRemote = remotes:WaitForChild("UpgradeTower") :: RemoteEvent
	towersFolder = Workspace:WaitForChild("Towers") :: Folder

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if isToolEquipped() then
			return
		end

		local mouse = player:GetMouse()
		local tower = getTowerFromTarget(mouse.Target)
		if tower then
			buildUpgradeGui(player, tower)
		else
			destroyUpgradeGui()
		end
	end)
end

return SelectionController
