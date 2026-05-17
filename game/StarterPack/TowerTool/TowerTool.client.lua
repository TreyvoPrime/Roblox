local tool = script.Parent
local player = game.Players.LocalPlayer
local mouse = player:GetMouse()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local placeEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaceTower")
local buildNodesFolder = workspace:WaitForChild("BuildNodes")

local function getBuildNode(target)
	if not target then
		return nil
	end
	local current = target
	while current and current ~= workspace do
		if current.Parent == buildNodesFolder then
			return current
		end
		current = current.Parent
	end
	return nil
end

tool.Activated:Connect(function()
	local node = getBuildNode(mouse.Target)
	if not node or node:GetAttribute("Occupied") == true then
		return
	end
	placeEvent:FireServer(node)
end)
