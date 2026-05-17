--!strict
--[[
	Authoritative in-memory registry. Instances mirror state; attributes are display-only.
]]

local TowerRegistry = {}
TowerRegistry.__index = TowerRegistry

export type TowerRecord = {
	id: number,
	instance: BasePart,
	ownerId: number,
	kind: string,
	level: number,
	troops: number,
	maxTroops: number,
	generationRate: number,
	transferMultiplier: number,
	defenseRating: number,
	connectionRadius: number,
	isBase: boolean,
}

export type ConnectionRecord = {
	id: string,
	fromId: number,
	toId: number,
	ownerId: number,
	beam: Beam?,
	folder: Folder,
	lastDispatch: number,
	inTransit: number,
}

function TowerRegistry.new()
	local self = setmetatable({
		towers = {} :: { [number]: TowerRecord },
		connections = {} :: { [string]: ConnectionRecord },
		playerBaseId = {} :: { [number]: number },
		nextTowerId = 1,
	}, TowerRegistry)
	return self
end

function TowerRegistry:allocateId(): number
	local id = self.nextTowerId
	self.nextTowerId += 1
	return id
end

function TowerRegistry:getTower(id: number): TowerRecord?
	return self.towers[id]
end

function TowerRegistry:getTowerByInstance(part: Instance): TowerRecord?
	local tid = part:GetAttribute("TowerId")
	if typeof(tid) ~= "number" then
		return nil
	end
	return self.towers[tid]
end

function TowerRegistry:registerTower(record: TowerRecord)
	self.towers[record.id] = record
	if record.isBase then
		self.playerBaseId[record.ownerId] = record.id
	end
end

function TowerRegistry:unregisterTower(id: number)
	local record = self.towers[id]
	if not record then
		return
	end
	self.towers[id] = nil
	if self.playerBaseId[record.ownerId] == id then
		self.playerBaseId[record.ownerId] = nil
	end
end

function TowerRegistry:connectionKey(fromId: number, toId: number): string
	return `{fromId}_{toId}`
end

function TowerRegistry:hasConnection(fromId: number, toId: number): boolean
	return self.connections[self:connectionKey(fromId, toId)] ~= nil
end

function TowerRegistry:reverseConnection(fromId: number, toId: number): boolean
	return self:hasConnection(toId, fromId)
end

function TowerRegistry:syncAttributes(record: TowerRecord)
	local inst = record.instance
	inst:SetAttribute("Troops", record.troops)
	inst:SetAttribute("MaxTroops", record.maxTroops)
	inst:SetAttribute("TowerKind", record.kind)
	inst:SetAttribute("UpgradeLevel", record.level)
end

return TowerRegistry
