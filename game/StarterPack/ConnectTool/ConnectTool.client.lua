local tool = script.Parent
local player = game.Players.LocalPlayer
local mouse = player:GetMouse()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local connectEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CreateConnection")
local towersFolder = workspace:WaitForChild("Towers")

local firstTowerId: number? = nil

local function getTower(target)
	if not target then
		return nil
	end
	local current = target
	while current and current ~= workspace do
		if current.Parent == towersFolder then
			return current
		end
		current = current.Parent
	end
	return nil
end

tool.Activated:Connect(function()
	local tower = getTower(mouse.Target)
	if not tower then
		return
	end

	local towerId = tower:GetAttribute("TowerId")
	if typeof(towerId) ~= "number" then
		return
	end

	if not firstTowerId then
		firstTowerId = towerId
		return
	end

	-- First selected = source (flow out), second = destination.
	connectEvent:FireServer(firstTowerId, towerId)
	firstTowerId = nil
end)
