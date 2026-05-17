--!strict

local CleanupService = {}
CleanupService.__index = CleanupService

function CleanupService.new(registry, connectionService)
	return setmetatable({
		registry = registry,
		connectionService = connectionService,
	}, CleanupService)
end

function CleanupService:init(towersFolder: Folder)
	towersFolder.ChildRemoved:Connect(function(child)
		if not child:IsA("BasePart") then
			return
		end
		local id = child:GetAttribute("TowerId")
		if typeof(id) ~= "number" then
			return
		end
		self:removeTower(id)
	end)
end

function CleanupService:removeTower(towerId: number)
	local toRemove = {}
	for key, conn in self.registry.connections do
		if conn.fromId == towerId or conn.toId == towerId then
			table.insert(toRemove, key)
		end
	end
	for _, key in toRemove do
		self.connectionService:destroyConnection(key)
	end
	self.registry:unregisterTower(towerId)
end

return CleanupService
