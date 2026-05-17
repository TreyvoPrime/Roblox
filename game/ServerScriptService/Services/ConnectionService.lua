--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Shared.GameConfig)

local ConnectionService = {}
ConnectionService.__index = ConnectionService

function ConnectionService.new(registry, rateLimiter, economy)
	local connectionsFolder = Workspace:FindFirstChild("Connections")
	if not connectionsFolder then
		connectionsFolder = Instance.new("Folder")
		connectionsFolder.Name = "Connections"
		connectionsFolder.Parent = Workspace
	end

	return setmetatable({
		registry = registry,
		rateLimiter = rateLimiter,
		economy = economy,
		connectionsFolder = connectionsFolder,
		towersFolder = Workspace:WaitForChild("Towers"),
	}, ConnectionService)
end

function ConnectionService:init(remotes)
	remotes.CreateConnection.OnServerEvent:Connect(function(player, fromId, toId)
		self:onCreateConnection(player, fromId, toId)
	end)
end

function ConnectionService:getTowerPart(id: number): BasePart?
	local record = self.registry:getTower(id)
	return if record then record.instance else nil
end

function ConnectionService:withinRange(fromPart: BasePart, toPart: BasePart): boolean
	local radius = fromPart:GetAttribute("ConnectionRadius") or GameConfig.MAX_CONNECTION_RANGE
	return (fromPart.Position - toPart.Position).Magnitude <= radius
end

function ConnectionService:playerCanConnect(player: Player, fromId: number, toId: number): boolean
	local fromRecord = self.registry:getTower(fromId)
	local toRecord = self.registry:getTower(toId)
	if not fromRecord or not toRecord then
		return false
	end
	-- Owner must control the source tower (troops flow out from owned tower).
	if fromRecord.ownerId ~= player.UserId then
		return false
	end
	return true
end

function ConnectionService:createBeam(fromPart: BasePart, toPart: BasePart): Beam
	local a0 = fromPart:FindFirstChild("TopAttachment") :: Attachment?
	if not a0 then
		a0 = Instance.new("Attachment")
		a0.Name = "TopAttachment"
		a0.Position = Vector3.new(0, fromPart.Size.Y / 2, 0)
		a0.Parent = fromPart
	end

	local a1 = toPart:FindFirstChild("TopAttachment") :: Attachment?
	if not a1 then
		a1 = Instance.new("Attachment")
		a1.Name = "TopAttachment"
		a1.Position = Vector3.new(0, toPart.Size.Y / 2, 0)
		a1.Parent = toPart
	end

	local beam = Instance.new("Beam")
	beam.Name = "ConnectionBeam"
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = GameConfig.BEAM_WIDTH
	beam.Width1 = GameConfig.BEAM_WIDTH
	beam.FaceCamera = true
	beam.CurveSize0 = GameConfig.BEAM_CURVE
	beam.CurveSize1 = GameConfig.BEAM_CURVE
	beam.Color = ColorSequence.new(Color3.fromRGB(0, 220, 255))
	beam.LightEmission = 0.6
	beam.Transparency = NumberSequence.new(0.15)
	return beam
end

function ConnectionService:onCreateConnection(player: Player, fromId: any, toId: any)
	if not self.rateLimiter:allow(player.UserId, "CreateConnection", GameConfig.REMOTE_COOLDOWNS.CreateConnection) then
		return
	end

	if typeof(fromId) ~= "number" or typeof(toId) ~= "number" then
		return
	end
	if fromId == toId then
		return
	end
	if not self:playerCanConnect(player, fromId, toId) then
		return
	end
	if self.registry:hasConnection(fromId, toId) then
		return
	end
	-- Prevent ping-pong duplicate flow on the same edge.
	if self.registry:reverseConnection(fromId, toId) then
		return
	end

	local fromPart = self:getTowerPart(fromId)
	local toPart = self:getTowerPart(toId)
	if not fromPart or not toPart then
		return
	end
	if not self:withinRange(fromPart, toPart) then
		return
	end

	local key = self.registry:connectionKey(fromId, toId)
	local folder = Instance.new("Folder")
	folder.Name = "Connection"
	folder:SetAttribute("ConnectionId", key)
	folder:SetAttribute("From", fromId)
	folder:SetAttribute("To", toId)
	folder:SetAttribute("Owner", player.UserId)

	local beam = self:createBeam(fromPart, toPart)
	beam.Parent = folder
	folder.Parent = self.connectionsFolder

	self.registry.connections[key] = {
		id = key,
		fromId = fromId,
		toId = toId,
		ownerId = player.UserId,
		beam = beam,
		folder = folder,
		lastDispatch = 0,
		inTransit = 0,
	}

	if self.economy then
		self.economy:add(player, 8)
	end
end

function ConnectionService:destroyConnection(key: string)
	local conn = self.registry.connections[key]
	if not conn then
		return
	end
	if conn.folder then
		conn.folder:Destroy()
	end
	self.registry.connections[key] = nil
end

return ConnectionService

