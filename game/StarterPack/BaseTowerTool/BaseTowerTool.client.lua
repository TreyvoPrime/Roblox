local tool = script.Parent
local player = game.Players.LocalPlayer
local mouse = player:GetMouse()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local placeBaseEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PlaceBaseTower")
local baseNodesFolder = workspace:WaitForChild("BaseNodes")

local function getBaseNode(target)
	if not target then
		return nil
	end
	local current = target
	while current and current ~= workspace do
		if current.Parent == baseNodesFolder then
			return current
		end
		current = current.Parent
	end
	return nil
end

tool.Activated:Connect(function()
	local node = getBaseNode(mouse.Target)
	if not node or node:GetAttribute("Occupied") == true then
		return
	end
	placeBaseEvent:FireServer(node)
end)
