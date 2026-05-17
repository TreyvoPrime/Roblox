--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local TowerTypes = require(ReplicatedStorage.Shared.TowerTypes)

local UpgradeService = {}
UpgradeService.__index = UpgradeService

local VALID_UPGRADES = {
	Defense = TowerTypes.Kinds.Defense,
	Generator = TowerTypes.Kinds.Generator,
	Attack = TowerTypes.Kinds.Attack,
}

function UpgradeService.new(registry, economy, towerService, rateLimiter)
	return setmetatable({
		registry = registry,
		economy = economy,
		towerService = towerService,
		rateLimiter = rateLimiter,
	}, UpgradeService)
end

function UpgradeService:init(remotes)
	remotes.UpgradeTower.OnServerEvent:Connect(function(player, towerId, upgradeName)
		self:onUpgrade(player, towerId, upgradeName)
	end)
end

function UpgradeService:onUpgrade(player: Player, towerId: any, upgradeName: any)
	if not self.rateLimiter:allow(player.UserId, "UpgradeTower", GameConfig.REMOTE_COOLDOWNS.UpgradeTower) then
		return
	end
	if typeof(towerId) ~= "number" or typeof(upgradeName) ~= "string" then
		return
	end

	local targetKind = VALID_UPGRADES[upgradeName]
	if not targetKind then
		return
	end

	local record = self.registry:getTower(towerId)
	if not record then
		return
	end
	if record.ownerId ~= player.UserId then
		return
	end
	if record.isBase then
		return -- base stays base; branch from normal towers
	end
	if record.level >= GameConfig.MAX_UPGRADE_LEVEL then
		return
	end

	-- First upgrade picks branch; later upgrades stay on same branch.
	if record.kind == TowerTypes.Kinds.Normal then
		record.kind = targetKind
	elseif record.kind ~= targetKind then
		return
	end

	local nextLevel = record.level + 1
	local costs = GameConfig.UPGRADE_COSTS[upgradeName]
	if not costs or not costs[nextLevel] then
		return
	end
	local cost = costs[nextLevel]
	if not self.economy:canAfford(player, cost) then
		return
	end
	if not self.economy:spend(player, cost) then
		return
	end

	record.level = nextLevel
	self.towerService:applyStats(record)
	self.registry:syncAttributes(record)
end

return UpgradeService
