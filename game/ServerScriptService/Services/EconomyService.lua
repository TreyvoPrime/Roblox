--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local EconomyService = {}
EconomyService.__index = EconomyService

function EconomyService.new()
	return setmetatable({
		balances = {} :: { [number]: number },
	}, EconomyService)
end

function EconomyService:init()
	Players.PlayerAdded:Connect(function(player)
		self:onPlayerAdded(player)
	end)
	for _, player in Players:GetPlayers() do
		self:onPlayerAdded(player)
	end
end

function EconomyService:onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Value = GameConfig.STARTING_COINS
	coins.Parent = leaderstats

	self.balances[player.UserId] = GameConfig.STARTING_COINS
end

function EconomyService:getCoins(player: Player): number
	return self.balances[player.UserId] or 0
end

function EconomyService:setLeaderstat(player: Player, amount: number)
	self.balances[player.UserId] = amount
	local ls = player:FindFirstChild("leaderstats")
	local coins = ls and ls:FindFirstChild("Coins")
	if coins and coins:IsA("IntValue") then
		coins.Value = amount
	end
end

function EconomyService:canAfford(player: Player, cost: number): boolean
	return self:getCoins(player) >= cost
end

function EconomyService:spend(player: Player, cost: number): boolean
	if cost < 0 then
		return false
	end
	local current = self:getCoins(player)
	if current < cost then
		return false
	end
	self:setLeaderstat(player, current - cost)
	return true
end

function EconomyService:add(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	self:setLeaderstat(player, self:getCoins(player) + amount)
end

return EconomyService
