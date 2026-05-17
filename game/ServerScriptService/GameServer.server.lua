--!strict
--[[
	Bootstraps services and Remotes. Replace legacy ServerScriptService scripts with this file only.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local servicesFolder = ServerScriptService:WaitForChild("Services")

local TowerRegistry = require(servicesFolder.TowerRegistry)
local RateLimiter = require(servicesFolder.RateLimiter)
local EconomyService = require(servicesFolder.EconomyService)
local TowerService = require(servicesFolder.TowerService)
local ConnectionService = require(servicesFolder.ConnectionService)
local TroopService = require(servicesFolder.TroopService)
local UpgradeService = require(servicesFolder.UpgradeService)
local CleanupService = require(servicesFolder.CleanupService)

local function ensureRemotes(): { [string]: RemoteEvent }
	local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotesFolder then
		remotesFolder = Instance.new("Folder")
		remotesFolder.Name = "Remotes"
		remotesFolder.Parent = ReplicatedStorage
	end

	local names = { "PlaceTower", "PlaceBaseTower", "CreateConnection", "UpgradeTower", "TowerSelected" }
	local remotes = {} :: { [string]: RemoteEvent }

	for _, name in names do
		local existing = remotesFolder:FindFirstChild(name)
		if existing and existing:IsA("RemoteEvent") then
			remotes[name] = existing
		else
			local ev = Instance.new("RemoteEvent")
			ev.Name = name
			ev.Parent = remotesFolder
			remotes[name] = ev
		end
	end

	return remotes
end

local remotes = ensureRemotes()

local registry = TowerRegistry.new()
local rateLimiter = RateLimiter.new()
local economy = EconomyService.new()
local towerService = TowerService.new(registry, rateLimiter)
local connectionService = ConnectionService.new(registry, rateLimiter, economy)
local troopService = TroopService.new(registry)
local upgradeService = UpgradeService.new(registry, economy, towerService, rateLimiter)
local cleanupService = CleanupService.new(registry, connectionService)

local Workspace = game:GetService("Workspace")

economy:init()
towerService:init(remotes)
connectionService:init(remotes)
upgradeService:init(remotes)
troopService:init()
cleanupService:init(Workspace:WaitForChild("Towers"))

print("[GameServer] Tower connection game online (single TroopService loop)")
