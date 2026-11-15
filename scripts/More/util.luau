--!strict

local Util = {}
local proximitySortInterval = 10
local proximitySortTimer = 0
local proximitySortNeedsRefresh = true
local proximitySortActive = false
local proximityRanks: { [string]: number } = {}

function Util.getSessions()
	-- Used in 912321 scenarios so i added it here
	return getAllGameData and getAllGameData() or (getGameData and { getGameData() } or {})
end

function Util.findPlayerById(playerId, preferredSessionIndex)
	if not playerId then
		return nil
	end

	local sessions = Util.getSessions()
	if preferredSessionIndex and sessions[preferredSessionIndex] and sessions[preferredSessionIndex].getPlayerById then
		local player = sessions[preferredSessionIndex]:getPlayerById(playerId)
		if player then
			return player
		end
	end

	for _, session in ipairs(sessions) do
		if session and session.getPlayerById then
			local player = session:getPlayerById(playerId)
			if player then
				return player
			end
		end
	end

	return nil
end

function Util.getPlayers()
	local players = {}
	for sessionIndex, session in ipairs(Util.getSessions()) do
		if session and session.players then
			for _, playerInfo in ipairs(session.players) do
				if playerInfo and playerInfo.playerId then
					local player = session.getPlayerById and session:getPlayerById(playerInfo.playerId) or playerInfo
					if player and player.playerName then
						table.insert(players, {
							id = playerInfo.playerId,
							sessionIndex = sessionIndex,
							name = player.playerName,
							object = player,
						})
					end
				end
			end
		end
	end
	return players
end

function Util.sortPlayers(players, sortBy, ownerName, ownerId)
	local normalizedOwnerName = string.lower(ownerName or "")
	if sortBy == "Proximity" then
		if not proximitySortActive then
			proximitySortActive = true
			proximitySortTimer = 0
			proximitySortNeedsRefresh = true
		end
	else
		proximitySortActive = false
		proximitySortTimer = 0
		proximitySortNeedsRefresh = true
	end

	local function getPlayerKey(player): string?
		if player.id == nil then
			return nil
		end
		return tostring(player.sessionIndex or "") .. ":" .. tostring(player.id)
	end

	if sortBy == "Proximity" then
		local function getDistanceSquared(player)
			local object = player.object or player
			local position = (object.head and object.head.position)
				or (object.root and object.root.position)
				or (object.transform and object.transform.position)
			if not position then
				return math.huge
			end
			local offset = position - camera.position
			return offset:dot(offset)
		end

		if proximitySortNeedsRefresh then
			table.sort(players, function(firstPlayer, secondPlayer)
				local firstDistance = getDistanceSquared(firstPlayer)
				local secondDistance = getDistanceSquared(secondPlayer)
				if firstDistance ~= secondDistance then
					return firstDistance < secondDistance
				end
				return string.lower(firstPlayer.name or "") < string.lower(secondPlayer.name or "")
			end)

			proximityRanks = {}
			for index, player in ipairs(players) do
				local key = getPlayerKey(player)
				if key then
					proximityRanks[key] = index
				end
			end
			proximitySortNeedsRefresh = false
		end

		local nextRank = 0
		for _, rank in pairs(proximityRanks) do
			nextRank = math.max(nextRank, rank)
		end
		for _, player in ipairs(players) do
			local key = getPlayerKey(player)
			if key and proximityRanks[key] == nil then
				nextRank += 1
				proximityRanks[key] = nextRank
			end
		end
	end

	table.sort(players, function(firstPlayer, secondPlayer)
		local firstIsOwner = (ownerId ~= nil and firstPlayer.id == ownerId)
			or (normalizedOwnerName ~= "" and string.lower(firstPlayer.name or "") == normalizedOwnerName)
		local secondIsOwner = (ownerId ~= nil and secondPlayer.id == ownerId)
			or (normalizedOwnerName ~= "" and string.lower(secondPlayer.name or "") == normalizedOwnerName)
		if firstIsOwner ~= secondIsOwner then
			return firstIsOwner
		end

		if sortBy == "Proximity" then
			local firstRank = proximityRanks[getPlayerKey(firstPlayer) or ""] or math.huge
			local secondRank = proximityRanks[getPlayerKey(secondPlayer) or ""] or math.huge
			if firstRank ~= secondRank then
				return firstRank < secondRank
			end
		end

		return string.lower(firstPlayer.name or "") < string.lower(secondPlayer.name or "")
	end)
	return players
end

function Util.tick(dt: number)
	if not proximitySortActive then
		return
	end

	proximitySortTimer += dt
	if proximitySortTimer >= proximitySortInterval then
		proximitySortTimer %= proximitySortInterval
		proximitySortNeedsRefresh = true
	end
end

function Util.saveConfigIfAvailable()
	if saveConfig then
		saveConfig()
	end
end

function Util.projectVectorOntoPlane(vec: Vec3, normal: Vec3)
	-- Removes only the part pointing into the plane normal
	local normalizedNormal = normal:getSafeNormal()
	local dot1 = vec:dot(normalizedNormal)
	local proj = normalizedNormal * dot1
	local answer = vec - proj
	return answer
end

function Util.xor(a, b)
	return (a and not b) or (not a and b)
end

function Util.setSmoothing(smoothing: boolean, Inputs)
	if smoothing then
		camera.positionSmoothing = 0.15
		camera.rotationSmoothing = 0.02
		camera.fieldOfViewSmoothing = 0.15
		if Inputs and Inputs.lookSmoothness ~= nil then
			Inputs.lookSmoothness = 0.7
		end
	else
		camera.positionSmoothing = 0.02
		camera.rotationSmoothing = 0.02
		camera.fieldOfViewSmoothing = 0.05
		if Inputs and Inputs.lookSmoothness ~= nil then
			Inputs.lookSmoothness = 0
		end
	end
end

function Util.clearAxisSmoothing(Inputs)
	-- I hated this bug so i just forced playercam when turned off to constantly toggle on off aaand it works lmfao
	if camera then
		camera.positionSmoothing = 0.02
		camera.rotationSmoothing = 0.02
		camera.fieldOfViewSmoothing = 0.05
	end
	if Inputs and Inputs.lookSmoothness ~= nil then
		Inputs.lookSmoothness = 0
	end
	Util.setSmoothing(true, Inputs)
	Util.setSmoothing(false, Inputs)
	Util.setSmoothing(false, Inputs)
end

function Util.autoFocusCenter()
	local maxAutoFocusDistance = 1000000
	local hit =
		camera:castRay(camera.position, camera.position + camera.rotation:getForwardVector() * maxAutoFocusDistance)
	if hit.successful then
		local distanceToHit = Vec3.distance(camera.position, hit.position)
		postProcessSettings.depthOfFieldFocalDistance = distanceToHit
	end
end

return Util
