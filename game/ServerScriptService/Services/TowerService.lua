--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local TowerTypes = require(ReplicatedStorage.Shared.TowerTypes)

local TowerService = {}
TowerService.__index = TowerService

function TowerService.new(registry, rateLimiter)
	return setmetatable({
		registry = registry,
		rateLimiter = rateLimiter,
		towersFolder = Workspace:WaitForChild("Towers"),
		buildNodes = Workspace:WaitForChild("BuildNodes"),
		baseNodes = Workspace:WaitForChild("BaseNodes"),
	}, TowerService)
end

function TowerService:init(remotes)
	remotes.PlaceTower.OnServerEvent:Connect(function(player, nodeRef)
		self:onPlaceTower(player, nodeRef, false)
	end)
	remotes.PlaceBaseTower.OnServerEvent:Connect(function(player, nodeRef)
		self:onPlaceTower(player, nodeRef, true)
	end)
end

function TowerService:resolveNode(nodeRef: Instance, isBase: boolean): BasePart?
	if typeof(nodeRef) ~= "Instance" or not nodeRef:IsA("BasePart") then
		return nil
	end
	local folder = if isBase then self.baseNodes else self.buildNodes
	if not nodeRef:IsDescendantOf(folder) then
		return nil
	end
	return nodeRef
end

function TowerService:playerOwnsNode(player: Player, _node: BasePart): boolean
	return true -- extend with team/zone ownership if needed
end

function TowerService:createBillboard(tower: BasePart, title: string?)
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 50)
	billboard.StudsOffset = Vector3.new(0, 7, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = tower

	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Parent = billboard

	local function refresh()
		local troops = tower:GetAttribute("Troops") or 0
		local maxTroops = tower:GetAttribute("MaxTroops") or 0
		local kind = tower:GetAttribute("TowerKind") or "Normal"
		local prefix = if title then title else kind
		text.Text = `{prefix}\n{troops} / {maxTroops}`
	end

	refresh()
	tower:GetAttributeChangedSignal("Troops"):Connect(refresh)
	tower:GetAttributeChangedSignal("MaxTroops"):Connect(refresh)
	tower:GetAttributeChangedSignal("TowerKind"):Connect(refresh)
end

function TowerService:spawnTowerVisual(node: BasePart, isBase: boolean): BasePart
	local tower = Instance.new("Part")
	tower.Name = if isBase then "BaseTower" else "Tower"
	tower.Anchored = true
	tower.CanCollide = true
	tower.Size = if isBase then Vector3.new(6, 12, 6) else Vector3.new(4, 8, 4)
	tower.Position = node.Position + Vector3.new(0, tower.Size.Y / 2, 0)
	tower.Material = Enum.Material.Neon
	tower.Color = if isBase then Color3.fromRGB(0, 255, 100) else Color3.fromRGB(0, 170, 255)
	return tower
end

function TowerService:onPlaceTower(player: Player, nodeRef: Instance, isBase: boolean)
	local action = if isBase then "PlaceBaseTower" else "PlaceTower"
	local cooldown = GameConfig.REMOTE_COOLDOWNS[action] or 0.5
	if not self.rateLimiter:allow(player.UserId, action, cooldown) then
		return
	end

	local node = self:resolveNode(nodeRef, isBase)
	if not node or not self:playerOwnsNode(player, node) then
		return
	end
	if node:GetAttribute("Occupied") == true then
		return
	end

	if isBase then
		if self.registry.playerBaseId[player.UserId] then
			return
		end
	end

	local id = self.registry:allocateId()
	local tower = self:spawnTowerVisual(node, isBase)
	local kind = if isBase then TowerTypes.Kinds.Base else TowerTypes.Kinds.Normal
	local stats = TowerTypes.statsFor(kind, 0)
	local radius = if isBase then GameConfig.BASE_CONNECTION_RANGE else GameConfig.NORMAL_CONNECTION_RANGE
	local startTroops = if isBase then GameConfig.STARTING_TROOPS_BASE else GameConfig.STARTING_TROOPS_NORMAL

	tower:SetAttribute("TowerId", id)
	tower:SetAttribute("Owner", player.UserId)
	tower:SetAttribute("IsBaseTower", isBase)
	tower:SetAttribute("TowerKind", kind)
	tower:SetAttribute("UpgradeLevel", 0)
	tower:SetAttribute("ConnectionRadius", radius)
	tower:SetAttribute("Troops", startTroops)
	tower:SetAttribute("MaxTroops", stats.MaxTroops)

	self:createBillboard(tower, if isBase then "BASE" else nil)

	local record = {
		id = id,
		instance = tower,
		ownerId = player.UserId,
		kind = kind,
		level = 0,
		troops = startTroops,
		maxTroops = stats.MaxTroops,
		generationRate = stats.GenerationRate,
		transferMultiplier = stats.TransferMultiplier,
		defenseRating = stats.DefenseRating,
		connectionRadius = radius,
		isBase = isBase,
	}

	self.registry:registerTower(record)
	tower.Parent = self.towersFolder
	node:SetAttribute("Occupied", true)
	node:SetAttribute("OccupantTowerId", id)
end

function TowerService:applyStats(record)
	local stats = TowerTypes.statsFor(record.kind :: any, record.level)
	if record.isBase then
		stats = TowerTypes.statsFor(TowerTypes.Kinds.Base, record.level)
	end
	record.maxTroops = stats.MaxTroops
	record.generationRate = stats.GenerationRate
	record.transferMultiplier = stats.TransferMultiplier
	record.defenseRating = stats.DefenseRating
	record.instance:SetAttribute("MaxTroops", record.maxTroops)
	record.instance:SetAttribute("TowerKind", record.kind)
	record.instance:SetAttribute("UpgradeLevel", record.level)
	if record.troops > record.maxTroops then
		record.troops = record.maxTroops
	end
	self.registry:syncAttributes(record)
end

return TowerService
