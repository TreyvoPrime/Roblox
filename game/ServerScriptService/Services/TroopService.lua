--!strict
--[[
	Single simulation loop: generation + one dispatch per connection per interval.
	Visual troops are server-owned; arrival completes the transfer (no double credit).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)
local TowerTypes = require(ReplicatedStorage.Shared.TowerTypes)

local TroopService = {}
TroopService.__index = TroopService

function TroopService.new(registry)
	local visuals = Workspace:FindFirstChild("TroopVisuals")
	if not visuals then
		visuals = Instance.new("Folder")
		visuals.Name = "TroopVisuals"
		visuals.Parent = Workspace
	end

	return setmetatable({
		registry = registry,
		visualsFolder = visuals,
		genAccumulator = 0,
		running = false,
	}, TroopService)
end

function TroopService:init()
	if self.running then
		return
	end
	self.running = true
	task.spawn(function()
		self:runLoop()
	end)
end

function TroopService:runLoop()
	while self.running do
		local dt = GameConfig.TICK_INTERVAL
		self:tick(dt)
		task.wait(dt)
	end
end

function TroopService:tick(dt: number)
	self.genAccumulator += dt
	if self.genAccumulator >= GameConfig.GENERATION_INTERVAL then
		self.genAccumulator = 0
		self:generateTroops()
	end
	self:dispatchTroops()
end

function TroopService:generateTroops()
	for _, record in self.registry.towers do
		if record.generationRate <= 0 then
			continue
		end
		if record.troops >= record.maxTroops then
			continue
		end
		local add = math.max(1, math.floor(record.generationRate))
		record.troops = math.min(record.maxTroops, record.troops + add)
		self.registry:syncAttributes(record)
	end
end

function TroopService:canDispatch(conn): boolean
	local from = self.registry:getTower(conn.fromId)
	local to = self.registry:getTower(conn.toId)
	if not from or not to then
		return false
	end

	local now = os.clock()
	local interval = GameConfig.TRANSFER_INTERVAL / math.max(from.transferMultiplier, 0.1)
	if now - conn.lastDispatch < interval then
		return false
	end

	if from.troops <= GameConfig.MIN_SOURCE_TROOPS then
		return false
	end
	if to.troops >= to.maxTroops then
		return false
	end

	-- Cap in-flight per connection to prevent spam / memory blowup.
	if conn.inTransit >= 3 then
		return false
	end

	return true
end

function TroopService:dispatchTroops()
	local now = os.clock()
	for _, conn in self.registry.connections do
		if not self:canDispatch(conn) then
			continue
		end

		local from = self.registry:getTower(conn.fromId) :: any
		local to = self.registry:getTower(conn.toId) :: any

		from.troops -= 1
		conn.inTransit += 1
		conn.lastDispatch = now
		self.registry:syncAttributes(from)

		self:spawnVisualTroop(conn, from, to)
	end
end

function TroopService:bezierPoint(t: number, p0: Vector3, p1: Vector3, p2: Vector3): Vector3
	local u = 1 - t
	return u * u * p0 + 2 * u * t * p1 + t * t * p2
end

function TroopService:spawnVisualTroop(conn, from, to)
	local fromPos = from.instance.Position + Vector3.new(0, from.instance.Size.Y / 2, 0)
	local toPos = to.instance.Position + Vector3.new(0, to.instance.Size.Y / 2, 0)
	local mid = (fromPos + toPos) / 2 + Vector3.new(0, GameConfig.BEAM_CURVE * 8, 0)

	local distance = (toPos - fromPos).Magnitude
	local travelTime = math.max(0.2, distance / GameConfig.TROOP_VISUAL_SPEED)

	local sphere = Instance.new("Part")
	sphere.Name = "Troop"
	sphere.Shape = Enum.PartType.Ball
	sphere.Size = GameConfig.TROOP_VISUAL_SIZE
	sphere.Material = Enum.Material.Neon
	sphere.Color = Color3.fromRGB(255, 230, 80)
	sphere.Anchored = true
	sphere.CanCollide = false
	sphere.CanQuery = false
	sphere.CanTouch = false
	sphere.CFrame = CFrame.new(fromPos)
	sphere:SetAttribute("ConnectionId", conn.id)
	sphere:SetAttribute("FromId", conn.fromId)
	sphere:SetAttribute("ToId", conn.toId)
	sphere.Parent = self.visualsFolder

	-- Proxy NumberValue drives position along curve (easy to swap for animated models later).
	local alpha = Instance.new("NumberValue")
	alpha.Value = 0
	alpha.Parent = sphere

	local connRef = conn
	local registry = self.registry

	alpha.Changed:Connect(function()
		local t = math.clamp(alpha.Value, 0, 1)
		sphere.CFrame = CFrame.new(self:bezierPoint(t, fromPos, mid, toPos))
	end)

	local tween = TweenService:Create(alpha, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), { Value = 1 })
	tween:Play()

	tween.Completed:Connect(function()
		local dest = registry:getTower(connRef.toId)
		if dest then
			if dest.troops < dest.maxTroops then
				dest.troops += 1
				registry:syncAttributes(dest)
			else
				-- Destination filled while in flight: refund source.
				local src = registry:getTower(connRef.fromId)
				if src then
					src.troops = math.min(src.maxTroops, src.troops + 1)
					registry:syncAttributes(src)
				end
			end
		end

		connRef.inTransit = math.max(0, connRef.inTransit - 1)
		sphere:Destroy()
	end)
end

return TroopService
