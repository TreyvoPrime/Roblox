--!strict

local RateLimiter = {}
RateLimiter.__index = RateLimiter

function RateLimiter.new()
	return setmetatable({
		lastAction = {} :: { [number]: { [string]: number } },
	}, RateLimiter)
end

function RateLimiter:allow(userId: number, action: string, cooldown: number): boolean
	local now = os.clock()
	local userMap = self.lastAction[userId]
	if not userMap then
		userMap = {}
		self.lastAction[userId] = userMap
	end
	local last = userMap[action] or 0
	if now - last < cooldown then
		return false
	end
	userMap[action] = now
	return true
end

function RateLimiter:clearUser(userId: number)
	self.lastAction[userId] = nil
end

return RateLimiter
