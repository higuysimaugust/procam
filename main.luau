--!strict
-- Hey and welcome to procam!
-- Procam is a massive script combining many many utilities and functionalities, and of course the code is MASSIVE
-- I'm gonna go through some basics and comment along the way so you can figure out this HELl of a mess sob emoji

-- Here are the paths:
-- main.luau - main script, contains loop, most of the GUI
-- /scripts/Cameras/axis.luau - playercam
-- /scripts/Cameras/replays.luau - bulk replay thingie tool

-- /scripts/Draw/gltf.luau - taken from modelviewer gltf decoding logic
-- /scripts/Draw/models.luau - most of the draw tab
-- /scripts/Draw/media.luau - frame and texture load helper
-- /scripts/Draw/text.luau - text helper with char widths and color stuff

-- /scripts/More/emotes.luau - emote tab gui helper. one of hte oldest parts of procam so its practically useless and most is in main
-- /scripts/More/inputs.luau - keybind remapping helper and some of the default controls
-- /scripts/More/util.luau - misc helper functions, smoothing,mtah, vector stuff, yada yada


local Inputs = require("scripts/More/inputs")
local Util = require("scripts/More/util")
local Emotes = require("scripts/More/emotes")
local Models = require("scripts/Draw/models")
local Axis = require("scripts/Cameras/axis")
local Replays = require("scripts/Cameras/replays")
local parseKeyStr = Inputs.parseKeyStr
local drawKeybindCombo = Inputs.drawKeybindCombo

config = config or {}

local moveSpeed = config.moveSpeed or 1600
local mouseSensitivity = config.mouseSensitivity or 3.6
local collisionEnabled = config.collisionEnabled
if collisionEnabled == nil then
	collisionEnabled = false
end
local collisionRadius = 100
local ballFollowDistance = config.ballFollowDistance or 300
local ballFollowCooldownDuration = config.ballFollowCooldown or 0.75
local ballFollowCooldownTimer = 0
local ballFollowMode = false
local ballFollowActionWasHovered = false
local ballFollowLastPosition: Vec3? = nil
local gravityChaser = gravity.upRotation
local gravityTarget = gravity.upRotation
local gravityRegionPosition = Vec3.new(-240.0, -5710.0, 0.0)
local gravityRegionRotation = Quat.fromEuler(0.0, -60.0, 0.0)
local gravityRegionHalfScale = Vec3.new(9700.0, 15015.0, 9700.0)
local gravityRegionTimer = 0
local gravityRegionRayDistance = 1000000
local tabTitleMode = config.tabTitleMode or "icon+name"
local showModelsTab = config.showModelsTab
if showModelsTab == nil then
	showModelsTab = true
end
local showReplayTab = config.showReplayTab
if showReplayTab == nil then
	showReplayTab = true
end
local homePageStyle = config.homePageStyle == "Compact" and "Compact" or "Default"
config.showAxisDebug = config.showAxisDebug ~= nil and config.showAxisDebug or false
Inputs.enableSpaceKeybind = config.enableSpaceKeybind ~= nil and config.enableSpaceKeybind or false
if config.alignToGravity == nil then
	config.alignToGravity = true
end
Inputs.alignToGravity = config.alignToGravity
if config.localMovementAxesDefault == nil then
	config.localMovementAxesDefault = true
end
Inputs.localMovementAxesDefault = config.localMovementAxesDefault
Inputs.speedAdjustmentRate = config.speedAdjustmentRate or Inputs.speedAdjustmentRate
Inputs.lookSmoothness = config.lookSmoothness or Inputs.lookSmoothness
Inputs.smoothing = config.smoothing ~= nil and config.smoothing or false
Inputs.playGoalExplosions = config.playGoalExplosions ~= nil and config.playGoalExplosions or false
Inputs.playScraprunSpinners = config.playScraprunSpinners ~= nil and config.playScraprunSpinners or false
if config.placeBallEnabled == nil then
	config.placeBallEnabled = true
end
Inputs.placeBallEnabled = config.placeBallEnabled
Inputs.ballScaleMultiplier = config.ballScaleMultiplier or Inputs.ballScaleMultiplier
if config.showNameTags == nil then
	config.showNameTags = camera.showNameTags
end
camera.showNameTags = config.showNameTags

local enableShowNameTagsKey = config.enableShowNameTagsKey ~= nil and config.enableShowNameTagsKey or false
local showNameTagsKeyStr = config.showNameTagsKeyStr or "I"

local enableAlignToGravityKey = config.enableAlignToGravityKey
if enableAlignToGravityKey == nil then
	enableAlignToGravityKey = true
end
local alignToGravityKeyStr = config.alignToGravityKeyStr or "SpaceBar"

local screenshotWidth = config.screenshotWidth or 1920
local screenshotHeight = config.screenshotHeight or 1080
local screenshotSuccessTimer = 0

local enableScreenshotKey = config.enableScreenshotKey
if enableScreenshotKey == nil then
	enableScreenshotKey = config.useF9Screenshot
	if enableScreenshotKey == nil then
		enableScreenshotKey = true
	end
end
local screenshotKeyStr = config.screenshotKeyStr or "F9"

local enableFreecamKey = config.enableFreecamKey ~= nil and config.enableFreecamKey or false
local freecamKeyStr = config.freecamKeyStr or "X"

local enablePlayercamKey = config.enablePlayercamKey ~= nil and config.enablePlayercamKey or false
local PlayercamKeyStr = config.PlayercamKeyStr or "U"

local enableEmoteToggleKey = config.enableEmoteToggleKey
if enableEmoteToggleKey == nil then
	enableEmoteToggleKey = config.toggleWinkEmote
	if enableEmoteToggleKey == nil then
		enableEmoteToggleKey = true
	end
end
local emoteToggleKeyStr = config.emoteToggleKeyStr or "L"
local emoteToggleId = config.emoteToggleId or 9

local enableTeleportKey = config.enableTeleportKey
if enableTeleportKey == nil then
	enableTeleportKey = config.enableSpaceKeybind
	if enableTeleportKey == nil then
		enableTeleportKey = true
	end
end
local teleportKeyStr = config.teleportKeyStr or "PageUp"
local teleportMapType = config.teleportMapType or "Orion"
local teleportName = config.teleportName or "Club District"

local enableDisconnectKey = config.enableDisconnectKey ~= nil and config.enableDisconnectKey or false
local disconnectKeyStr = config.disconnectKeyStr or "R"
local ownerName = config.ownerName or "Playername"
config.ownerName = ownerName
local playerlistSortBy = config.playerlistSortBy == "Proximity" and "Proximity" or "A to Z"
config.playerlistSortBy = playerlistSortBy

local joinServerFleets = {
	{ name = "Matchmaking", fleet = "Matchmaking" },
	{ name = "Rookies", fleet = "EA Calibration" },
	{ name = "Core", fleet = "Core" },
	{ name = "Ares", fleet = "ARES SHIP 4v4" },
	{ name = "Clubhouse", fleet = "Clubhouse" },
	{ name = "Creator Events", fleet = "Creator Events" },
	{ name = "Events", fleet = "Events" },
	{ name = "Freerunners", fleet = "Freerunners" },
	{ name = "Ghostship", fleet = "Ghostship" },
	{ name = "ODC", fleet = "ODC_Matches" },
	{ name = "Passers", fleet = "Passers Club" },
	{ name = "Sports", fleet = "Sports" },
	{ name = "Tournament", fleet = "Tournament Fleet" },
}
local maxJoinServerNumber = 20
local joinServerFleetName = config.joinServerFleet or joinServerFleets[1].name
local joinServerNumber = math.clamp(
	type(config.joinServerNumber) == "number" and config.joinServerNumber
		or tonumber(config.joinServerNumber or config.MatchmakingServerNumber or config.matchmakingServerNumber)
		or 0,
	0,
	maxJoinServerNumber
)
local showServerJoiner = config.showServerJoiner ~= false
local joinServerStatusMessage = ""
local autoPlayerLights = config.autoPlayerLights == true
local autoPlayerLightKey = config.autoPlayerLightKey ~= false
local autoPlayerLightBack = config.autoPlayerLightBack ~= false
local autoPlayerLightSide = config.autoPlayerLightSide ~= false

local emoteLabels = {
	[0] = { "None" },
	[1] = { "+" },
	[2] = { "-" },
	[3] = { "->", "-->" },
	[4] = { "<-", "<--" },
	[5] = { "^", "^^" },
	[6] = { "v", "vv" },
	[7] = { "o_o", "o_o.", "o_o;" },
	[8] = { "x_x", "x_X" },
	[9] = { "^-^", "^_-", "-_-" },
	[10] = { "<_<", ">_>" },
}

local emoteNames = {
	[0] = "None",
	[1] = "Affirmative",
	[2] = "Negative",
	[3] = "Left",
	[4] = "Right",
	[5] = "Up",
	[6] = "Down",
	[7] = "Wave",
	[8] = "XX",
	[9] = "Wink",
	[10] = "Suspicious",
}

local currentEmoteTimer = 0
local currentEmoteFrame = 1

camera.fieldOfView = 90

local function triggerScreenshot()
	Screenshot.takeScreenshot(screenshotWidth, screenshotHeight)
	screenshotSuccessTimer = 3.0
end

type CameraTransform = {
	position: Vec3,
	rotation: Quat,
	fieldOfView: number,
}

-- locations have been MOVED to this json. more info on that is inside the comment in the json
local locationJsonText = LuauFile.loadText("scripts/More/locations.json")
local decodedLocationData = nil
if locationJsonText ~= "" then
	local ok, result = pcall(LuauJson.parse, locationJsonText)
	if ok then
		decodedLocationData = result
	else
		print("Procam: could not parse scripts/More/locations.json: " .. tostring(result))
	end
end

local locationMaps = {}
if type(decodedLocationData) == "table" and type(decodedLocationData.maps) == "table" then
	locationMaps = decodedLocationData.maps
else
	print("Procam: locations.json must contain a top-level 'maps' object")
end

local startLocations: { [string]: { [string]: CameraTransform } } = {}
for mapType, mapData in pairs(locationMaps) do
	if type(mapType) == "string" and type(mapData) == "table" and type(mapData.locations) == "table" then
		local mapLocations: { [string]: CameraTransform } = {}
		for locationName, locationData in pairs(mapData.locations) do
			if type(locationName) == "string" and type(locationData) == "table" then
				local position = locationData.position
				local rotation = locationData.rotation
				local fieldOfView = tonumber(locationData.fieldOfView)
				if type(position) == "table" and type(rotation) == "table"
					and tonumber(position[1]) and tonumber(position[2]) and tonumber(position[3])
					and tonumber(rotation[1]) and tonumber(rotation[2]) and tonumber(rotation[3])
					and fieldOfView then
					mapLocations[locationName] = {
						position = Vec3.new(tonumber(position[1]), tonumber(position[2]), tonumber(position[3])),
						rotation = Quat.fromEuler(tonumber(rotation[1]), tonumber(rotation[2]), tonumber(rotation[3])),
						fieldOfView = fieldOfView,
					}
				else
					print("Procam: skipping invalid location '" .. locationName .. "' in " .. mapType)
				end
			end
		end
		startLocations[mapType] = mapLocations
	end
end

local function getLocationColumns(mapType: string)
	local mapData = locationMaps[mapType]
	if type(mapData) == "table" and type(mapData.columns) == "table" then
		return mapData.columns
	end
	return {}
end

local function detectMapType()
	-- thanks to witherr for letting me steal its code on this: basically, how do we detect what map (orion/shuttle/ares) we're on? gamemodes api! no one knwos about it but itsg enuineyl such a cool workarouind
	if not SpectatorGamemodes or not SpectatorGamemodes.listGamemodeIds then
		return "Orion"
	end

	local gamemodes = SpectatorGamemodes.listGamemodeIds()
	if #gamemodes == 0 then
		return "Shuttle"
	end

	for _, gamemode in ipairs(gamemodes) do
		if gamemode:find("scraprun") or gamemode:find("TKB_") then
			return "Orion"
		elseif gamemode:find("Gamma 0") or gamemode:find("Beta 0") or gamemode:find("Alpha 0") then
			return "Ares"
		end
	end

	return "Orion"
end

local function drawLocationCombo(comboId, selectedMapType, selectedName)
	if Gui.beginCombo(comboId, selectedName) then
		local function drawMapType(mapType)
			if Gui.collapsingHeader(mapType .. "##" .. comboId .. "_" .. mapType) then
				local firstGroup = true
				for columnIndex, groups in ipairs(getLocationColumns(mapType)) do
					if type(groups) == "table" then
						for _, group in ipairs(groups) do
							if not firstGroup then
								Gui.separator()
							end
							firstGroup = false

							if type(group) == "table" and type(group.labels) == "table" then
								for _, locationName in ipairs(group.labels) do
									local locationItemId = comboId .. "_" .. mapType .. "_" .. columnIndex .. "_" .. locationName
									if
									startLocations[mapType]
										and startLocations[mapType][locationName]
										and Gui.selectable(
											locationName .. "##" .. locationItemId,
											selectedMapType == mapType and selectedName == locationName
										)
									then
										selectedMapType = mapType
										selectedName = locationName
									end
								end
							end
						end
					end
				end
			end
		end

		drawMapType("Orion")
		drawMapType("Ares")
		drawMapType("Shuttle")

		Gui.endCombo()
	end
	return selectedMapType, selectedName
end

local defaultSpawnMapType = config.defaultSpawnMapType or "Orion"
local defaultSpawnName = config.defaultSpawnName or "Driftball District"
local startLocation = startLocations[defaultSpawnMapType] and startLocations[defaultSpawnMapType][defaultSpawnName]
if not startLocation then
	startLocation = startLocations.Orion and startLocations.Orion["Driftball District"]
end
if not startLocation then
	for _, mapLocations in pairs(startLocations) do
		for _, location in pairs(mapLocations) do
			startLocation = location
			break
		end
		if startLocation then
			break
		end
	end
end

local pendingGravitySnap = false
local pendingGravitySnapRotation: Quat? = nil

local defaultSpawnSearchText = ""
local playerSearchText = ""
local selectedPlayerTarget = nil
local playerMuteStates: { [string]: boolean } = {}
local muteActionFailedFor: string? = nil
local followSpectatorEnabled = false
local selectedSpectatorName = ""
local spectatorSearchText = ""
local spectatorList = {}
local debugLocationName = "New Location"
local showLocationWriter = config.showLocationWriter or false
local autoFocusKeybindEnabled = config.autoFocusKeybindEnabled ~= false
config.autoFocusKeybindEnabled = autoFocusKeybindEnabled
Inputs.autoFocusKeyKB = autoFocusKeybindEnabled and Input.Key.MiddleMouseButton or nil
Inputs.autoFocusKeyGP = autoFocusKeybindEnabled and Input.Gamepad.RightThumbstick or nil

local emoteCycling = config.emoteCycling ~= nil and config.emoteCycling or false
local lastEmoteCycleTime = 0
local emoteCycleInterval = config.emoteCycleInterval or 1.0
local timer = 0

local zDriftBallOutlineEnabled = config.zDriftBallOutlineEnabled or false
local zDriftBallSubdivision = math.clamp(config.zDriftBallSubdivision or 2, 2, 4)
local zDriftBallRadius = config.zDriftBallRadius or config.zDriftBallScale or 40
local zDriftBallThickness = config.zDriftBallThickness or 0.3
local zDriftBallMaxBalls = math.clamp(math.floor(config.zDriftBallMaxBalls or 1), 1, 20)
local savedZDriftBallColor = config.zDriftBallColor
local zDriftBallColor = savedZDriftBallColor
		and LinearColor.new(
			savedZDriftBallColor.r or 1,
			savedZDriftBallColor.g or 1,
			savedZDriftBallColor.b or 1,
			savedZDriftBallColor.a or 1
		)
	or LinearColor.new(1, 1, 1, 1)

local flipActive = false
local flipDirection = 1
local flipAxis = "pitch"
local flipTimer = 0
local flipDuration = 0.5
if config.barrelRollEnabled == nil then
	config.barrelRollEnabled = true
end
local barrelRollEnabled = config.barrelRollEnabled

local gravitySnapTimer = 0

-- these are for instantly doing a thing upon another thing. for somer eason i couldnt do it instantly, i need to do it 0.1s later or whaterver. shrug

local gravitySnapDelay = 0.1
local defaultSpawnGravitySnapDelay = 0.5
local pendingGravitySnapDelay = gravitySnapDelay
local nameTagsSyncTimer = 0.1

local nameTagsSyncPending = true

local function isInsideGravityRegion(position: Vec3): boolean
	local localPosition = gravityRegionRotation:inverse():rotateVector(position - gravityRegionPosition)
	return math.abs(localPosition.x) <= gravityRegionHalfScale.x
		and math.abs(localPosition.y) <= gravityRegionHalfScale.y
		and math.abs(localPosition.z) <= gravityRegionHalfScale.z
end

local function getRaycastGravityRotation(): Quat?
	-- only in zero g instead of using the gravity functionality which doesnt work in zero g (there arent gravity volumes added there) it just raycasts to nearest object. sometimes broken but oh well closest thing to world peace
	local currentUp = gravityChaser:getUpVector()
	if currentUp:length() <= 0 then
		currentUp = Vec3.upVector
	end

	local right = camera.rotation:getRightVector()
	local forward = camera.rotation:getForwardVector()
	local directions = {
		currentUp:getSafeNormal(),
		-currentUp:getSafeNormal(),
		right:getSafeNormal(),
		-right:getSafeNormal(),
		forward:getSafeNormal(),
		-forward:getSafeNormal(),
	}
	local nearestHit = nil
	local nearestDistance = math.huge

	for _, direction in ipairs(directions) do
		local hit = camera:castRay(camera.position, camera.position + direction * gravityRegionRayDistance)
		if hit.successful and hit.normal and hit.normal:length() > 0 then
			local distance = Vec3.distance(camera.position, hit.position)
			if distance < nearestDistance then
				nearestHit = hit
				nearestDistance = distance
			end
		end
	end

	if not nearestHit then
		return nil
	end

	local hitNormal = nearestHit.normal:getSafeNormal()
	local alignedForward = Util.projectVectorOntoPlane(camera.rotation:getForwardVector(), hitNormal):getSafeNormal()
	if alignedForward:length() <= 0 then
		alignedForward = Util.projectVectorOntoPlane(camera.rotation:getRightVector(), hitNormal):getSafeNormal()
	end
	if alignedForward:length() <= 0 then
		return nil
	end

	return Quat.fromXZ(alignedForward, hitNormal)
end

local function getNearestZDriftBalls(position: Vec3, maxBalls: number)
	local balls = {}
	local frames = getAllGameData and getAllGameData() or {}

	for _, frame in ipairs(frames) do
		if frame and frame.balls then
			for _, ball in ipairs(frame.balls) do
				if ball and ball.transform and ball.transform.position then
					local distance = Vec3.distance(position, ball.transform.position)
					table.insert(balls, { ball = ball, distance = distance })
				end
			end
		end
	end

	table.sort(balls, function(first, second)
		return first.distance < second.distance
	end)

	local nearestBalls = {}
	for index = 1, math.min(maxBalls, #balls) do
		table.insert(nearestBalls, balls[index].ball)
	end
	return nearestBalls
end

local function getNearestBall(position: Vec3)
	local frame = getGameData and getGameData()
	local balls = frame and frame.balls
	local nearestBall = nil
	local nearestIndex = 0
	local nearestDistance = math.huge
	if not balls then
		return nearestBall, nearestIndex, nearestDistance
	end

	for index, ball in ipairs(balls) do
		if ball and ball.transform and ball.transform.position then
			local distance = Vec3.distance(position, ball.transform.position)
			if distance < nearestDistance then
				nearestBall = ball
				nearestIndex = index
				nearestDistance = distance
			end
		end
	end

	return nearestBall, nearestIndex, nearestDistance
end

local function stopFollowingBall()
	ballFollowMode = false
	ballFollowLastPosition = nil
	Inputs.lookInputTarget = Vec3.zeroVector
	Inputs.rotEuler = (gravityChaser:inverse() * camera.rotation):euler()
end

local zDriftBallMeshCache = {}

local function normalizeZDriftBallPoint(point: Vec3): Vec3
	return point:getSafeNormal()
end

local function getZDriftBallMesh(subdivision: number)
	local cachedMesh = zDriftBallMeshCache[subdivision]
	if cachedMesh then
		return cachedMesh
	end

	local goldenRatio = (1 + math.sqrt(5)) / 2
	local baseVertices = {
		Vec3.new(-1, goldenRatio, 0),
		Vec3.new(1, goldenRatio, 0),
		Vec3.new(-1, -goldenRatio, 0),
		Vec3.new(1, -goldenRatio, 0),
		Vec3.new(0, -1, goldenRatio),
		Vec3.new(0, 1, goldenRatio),
		Vec3.new(0, -1, -goldenRatio),
		Vec3.new(0, 1, -goldenRatio),
		Vec3.new(goldenRatio, 0, -1),
		Vec3.new(goldenRatio, 0, 1),
		Vec3.new(-goldenRatio, 0, -1),
		Vec3.new(-goldenRatio, 0, 1),
	}
	local faces = {
		{ 6, 12, 1 },
		{ 6, 1, 2 },
		{ 6, 2, 10 },
		{ 6, 10, 5 },
		{ 6, 5, 12 },
		{ 7, 3, 11 },
		{ 7, 11, 8 },
		{ 7, 8, 9 },
		{ 7, 9, 4 },
		{ 7, 4, 3 },
		{ 1, 11, 12 },
		{ 1, 2, 8 },
		{ 2, 10, 9 },
		{ 10, 5, 4 },
		{ 5, 12, 3 },
		{ 11, 8, 1 },
		{ 8, 9, 2 },
		{ 9, 4, 10 },
		{ 4, 3, 5 },
		{ 3, 11, 12 },
	}

	local vertices = {}
	for _, vertex in ipairs(baseVertices) do
		table.insert(vertices, normalizeZDriftBallPoint(vertex))
	end

	for _ = 1, subdivision do
		local midpointCache = {}
		local nextFaces = {}

		local function getMidpointIndex(firstIndex: number, secondIndex: number): number
			local lowIndex = math.min(firstIndex, secondIndex)
			local highIndex = math.max(firstIndex, secondIndex)
			local key = tostring(lowIndex) .. ":" .. tostring(highIndex)
			if midpointCache[key] then
				return midpointCache[key]
			end

			local first = vertices[firstIndex]
			local second = vertices[secondIndex]
			local midpoint = normalizeZDriftBallPoint(
				Vec3.new((first.x + second.x) / 2, (first.y + second.y) / 2, (first.z + second.z) / 2)
			)
			table.insert(vertices, midpoint)
			local midpointIndex = #vertices
			midpointCache[key] = midpointIndex
			return midpointIndex
		end

		for _, face in ipairs(faces) do
			local firstMidpoint = getMidpointIndex(face[1], face[2])
			local secondMidpoint = getMidpointIndex(face[2], face[3])
			local thirdMidpoint = getMidpointIndex(face[3], face[1])
			table.insert(nextFaces, { face[1], firstMidpoint, thirdMidpoint })
			table.insert(nextFaces, { face[2], secondMidpoint, firstMidpoint })
			table.insert(nextFaces, { face[3], thirdMidpoint, secondMidpoint })
			table.insert(nextFaces, { firstMidpoint, secondMidpoint, thirdMidpoint })
		end

		faces = nextFaces
	end

	local edges = {}
	local edgeKeys = {}
	for _, face in ipairs(faces) do
		for edgeIndex = 1, 3 do
			local firstIndex = face[edgeIndex]
			local secondIndex = face[edgeIndex % 3 + 1]
			local lowIndex = math.min(firstIndex, secondIndex)
			local highIndex = math.max(firstIndex, secondIndex)
			local key = tostring(lowIndex) .. ":" .. tostring(highIndex)
			if not edgeKeys[key] then
				edgeKeys[key] = true
				table.insert(edges, { lowIndex, highIndex })
			end
		end
	end

	cachedMesh = { vertices = vertices, edges = edges }
	zDriftBallMeshCache[subdivision] = cachedMesh
	return cachedMesh
end

local function drawZDriftBallOutline()
	if not zDriftBallOutlineEnabled then
		return
	end

	local balls = getNearestZDriftBalls(camera.position, zDriftBallMaxBalls)
	if #balls == 0 then
		return
	end

	local mesh = getZDriftBallMesh(zDriftBallSubdivision)
	for _, ball in ipairs(balls) do
		local position = ball.transform.position
		for _, edge in ipairs(mesh.edges) do
			local first = mesh.vertices[edge[1]] * zDriftBallRadius
			local second = mesh.vertices[edge[2]] * zDriftBallRadius
			WorldDraw.drawLine(
				position + first,
				position + second,
				zDriftBallColor.r * 2,
				zDriftBallColor.g * 2,
				zDriftBallColor.b * 2,
				zDriftBallThickness,
				0
			)
		end
	end
end

local function snapToGravity(rotation: Quat?)
	if rotation then
		camera.rotation = rotation
	end

	local mapType = detectMapType()
	if mapType == "Orion" and isInsideGravityRegion(camera.position) then -- no zero g logic in ares ofc...
		gravityTarget = getRaycastGravityRotation() or gravity.upRotation
	else
		gravityTarget = gravity.upRotation
	end
	gravityChaser = gravityTarget
	local forward = camera.rotation:getForwardVector()
	local gravityUp = gravityChaser:rotateVector(Vec3.new(0, 0, 1))
	Inputs.rotEuler = (gravityChaser:inverse() * Quat.fromXZ(forward, gravityUp)):euler()
	Inputs.rotEuler.x = 0
end

local function goToLocation(transform: CameraTransform, snapDelay: number?)
	Inputs.rotEuler = transform.rotation:euler()
	Inputs.rotEuler.x = 0
	camera.position = transform.position
	camera.rotation = transform.rotation
	camera.fieldOfView = transform.fieldOfView
	pendingGravitySnap = true
	pendingGravitySnapRotation = transform.rotation
	gravitySnapTimer = 0
	pendingGravitySnapDelay = snapDelay or gravitySnapDelay
end

local function formatLocationLine(locationName: string, pos: Vec3, rot: Quat, fov: number): string
	local euler = rot:euler()
	return string.format(
		'		["%s"] = { position = Vec3.new(%.1f, %.1f, %.1f), rotation = Quat.fromEuler(%.1f, %.1f, %.1f), fieldOfView = %.1f },',
		locationName,
		pos.x,
		pos.y,
		pos.z,
		euler.x,
		euler.y,
		euler.z,
		fov
	)
end

local function getTabTitle(icon: string, name: string)
	if tabTitleMode == "name" then
		return name
	elseif tabTitleMode == "icon" then
		return icon
	end
	return icon .. "  " .. name
end

function onTransitionBegin(transitionInfo: Transition)
	if Inputs.firstTransition then
		transitionInfo.length = 10
		if startLocation then
			goToLocation(startLocation, defaultSpawnGravitySnapDelay)
		else
			print("Procam: no valid camera locations were loaded from scripts/More/locations.json")
		end
	else
		goToLocation({
			position = transitionInfo.startPosition,
			rotation = transitionInfo.startRotation,
			fieldOfView = transitionInfo.startFieldOfView,
		})
	end
	Inputs.firstTransition = false
	Util.setSmoothing(Inputs.smoothing, Inputs)
	Models.onTransitionBegin()
end

local serverName = "Offline"

do
	local ok, result = pcall(Network.getCurrentServer)
	if ok and type(result) == "string" and result ~= "" and result:lower() ~= "unknown" then
		serverName = result
	end
end

function onGui()
	local activeCam = "Procam"
	if Axis.isEnabled then
		activeCam = "Playercam"
	elseif ballFollowMode then
		activeCam = "Ball"
	end
	if followSpectatorEnabled then
		activeCam = "Spec Follow"
	end

	local serverPlayerCount = #Util.getPlayers()
	local serverGameData = getGameData and getGameData()
	local serverSpectatorCount = serverGameData and serverGameData.spectators and #serverGameData.spectators or 0
	local currentEmoteId = camera:getEmote() or 0
	local currentEmoteLabels = emoteLabels[currentEmoteId] or { "None" }
	local currentEmoteLabel = currentEmoteLabels[currentEmoteFrame] or currentEmoteLabels[1]

	Gui.beginChild("GuiStatusCamera", 125, 42, true)
	Gui.text(Icon.Camera)
	Gui.sameLine()
	Gui.textDisabled(activeCam)
	Gui.endChild()

	Gui.sameLine()

	Gui.beginChild("GuiStatusEmote", 90, 42, true)
	Gui.text(Icon.Smile)
	Gui.sameLine()
	Gui.textDisabled(currentEmoteLabel)
	Gui.endChild()

	Gui.sameLine()

	Gui.beginChild("GuiStatusServer", 180, 42, true)
	Gui.text(Icon.Server)
	Gui.sameLine()
	Gui.textDisabled(serverName)
	Gui.endChild()

	if serverName ~= "Offline" then
		Gui.sameLine()

		Gui.beginChild("GuiStatusStats", 130, 42, true)
		Gui.text(Icon.Users)
		Gui.sameLine()
		Gui.textDisabled(tostring(serverPlayerCount))
		Gui.sameLine()
		Gui.text(Icon.Eye)
		Gui.sameLine()
		Gui.textDisabled(tostring(serverSpectatorCount))
		Gui.endChild()
	end

	local ballFollowActionHovered = false
	local nearestBall, _, nearestBallDistance = getNearestBall(camera.position)
	if ballFollowMode or (nearestBall and nearestBallDistance <= ballFollowDistance) then
		Gui.sameLine()
		Gui.beginChild("GuiStatusBallFollow", 140, 42, true)
		if ballFollowMode then
			Gui.text(Icon.Circle)
			Gui.sameLine()
			Gui.textDisabled("Stop Follow")
			ballFollowActionHovered = Gui.isItemHovered()
			if ballFollowActionHovered and not ballFollowActionWasHovered and ballFollowCooldownTimer <= 0 then
				stopFollowingBall()
				ballFollowCooldownTimer = ballFollowCooldownDuration
			end
		elseif nearestBall then
			local cannotFollowBall = Axis.isEnabled
			if cannotFollowBall then
				Gui.beginDisabled()
			end
			Gui.text(Icon.CircleNotch)
			Gui.sameLine()
			Gui.textDisabled("Follow Ball")
			ballFollowActionHovered = Gui.isItemHovered()
			if ballFollowActionHovered and not ballFollowActionWasHovered and ballFollowCooldownTimer <= 0 and not cannotFollowBall then
				ballFollowMode = true
				ballFollowLastPosition = nearestBall.transform.position
				followSpectatorEnabled = false
				ballFollowCooldownTimer = ballFollowCooldownDuration
			end
			if cannotFollowBall then
				Gui.endDisabled()
			end
		end
		Gui.endChild()
	end
	ballFollowActionWasHovered = ballFollowActionHovered

	

	Gui.beginTabBar("FreecamTabs")

	if Gui.beginTabItem(getTabTitle(Icon.Home, "Home")) then
		Gui.separatorText("Quick Settings")

		local showNameTags = config.showNameTags
		if Axis.isEnabled then
			showNameTags = config.nameTagType ~= 2
		end
		local newShowNameTags = Gui.checkbox("Show name tags", showNameTags)
		if newShowNameTags ~= showNameTags then
			config.showNameTags = newShowNameTags
			if Axis.isEnabled then
				config.nameTagType = newShowNameTags and 0 or 2
			end
			camera.showNameTags = config.showNameTags
			if saveConfig then
				saveConfig()
			end
		end
		if Axis.isEnabled then
			Gui.beginDisabled()
		end
		local newAlignToGravity = Gui.checkbox("Automatically Align to Gravity", Inputs.alignToGravity)
		if Axis.isEnabled then
			Gui.endDisabled()
		end
		if newAlignToGravity ~= Inputs.alignToGravity then
			Inputs.alignToGravity = newAlignToGravity
			config.alignToGravity = newAlignToGravity
			if saveConfig then
				saveConfig()
			end
		end
		if detectMapType() == "Orion" and isInsideGravityRegion(camera.position) then
			Gui.sameLine()
			local zeroGHint = "Suggested to turn off while in Zero-G"
			if enableAlignToGravityKey and parseKeyStr(alignToGravityKeyStr) ~= nil then
				zeroGHint = zeroGHint .. ", use " .. alignToGravityKeyStr .. " to align to gravity"
			end
			Gui.textDisabled(zeroGHint)
		end
		if Axis.isEnabled then
			Gui.beginDisabled()
		end
		local newSmoothing = Gui.checkbox("Enable Smoothing##smoothingCheckbox", Inputs.smoothing)
		if Axis.isEnabled then
			Gui.endDisabled()
		end
		if newSmoothing ~= Inputs.smoothing then
			Inputs.smoothing = newSmoothing
			config.smoothing = newSmoothing
			Util.setSmoothing(Inputs.smoothing, Inputs)
			if saveConfig then
				saveConfig()
			end
		end
		if homePageStyle == "Default" then
			if Axis.isEnabled then
				Gui.beginDisabled()
			end
			local newLocalMovementAxes = Gui.checkbox("Use Local Movement Axes", Inputs.localMovementAxesDefault)
			if Axis.isEnabled then
				Gui.endDisabled()
			end
			if newLocalMovementAxes ~= Inputs.localMovementAxesDefault then
				Inputs.localMovementAxesDefault = newLocalMovementAxes
				config.localMovementAxesDefault = newLocalMovementAxes
				if saveConfig then
					saveConfig()
				end
			end
			Gui.setItemTooltip("Use Alt to switch between gravity and local movement axes")
		end

		Gui.separatorText("Emotes")

		Emotes.onGui()

		local currentEmoteId = camera:getEmote() or 0

		Gui.beginChild("homeCurrentEmote", 180, 70, true)
		Gui.text("Current Emote")

		local labels = emoteLabels[currentEmoteId] or { "None" }
		Gui.text(labels[currentEmoteFrame] or labels[1])

		Gui.endChild()
		Gui.sameLine()

		Gui.beginChild("homeEmoteCycling", 180, 70, true)
		Gui.text("Emote Cycling")
		if emoteCycling then
			local remaining = math.max(0, emoteCycleInterval - (timer - lastEmoteCycleTime))
			Gui.text(Icon.Sync .. "  " .. string.format("%.1f", remaining))
		else
			Gui.text("Disabled")
		end
		Gui.endChild()

		local newEmoteCycling = Gui.checkbox("Cycle Emotes", emoteCycling)
		if newEmoteCycling ~= emoteCycling then
			emoteCycling = newEmoteCycling
			config.emoteCycling = emoteCycling
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Enable cycling through emotes")

		if emoteCycling then
			Gui.sameLine()
			local newEmoteCycleInterval = Gui.sliderFloat("Cycle Rate (s)", emoteCycleInterval, 0.1, 5.0)
			if newEmoteCycleInterval ~= emoteCycleInterval then
				emoteCycleInterval = newEmoteCycleInterval
				config.emoteCycleInterval = emoteCycleInterval
				if saveConfig then
					saveConfig()
				end
			end
		end

		if homePageStyle == "Default" then
			Gui.separatorText("Movement")
			if Axis.isEnabled then
				Gui.beginDisabled()
			end

		local newMoveSpeed = Gui.sliderFloat("Move Speed", moveSpeed, Inputs.minMoveSpeed, Inputs.maxMoveSpeed)
		if newMoveSpeed ~= moveSpeed then
			moveSpeed = newMoveSpeed
			config.moveSpeed = newMoveSpeed
			if saveConfig then
				saveConfig()
			end
		end
		local newMouseSensitivity = Gui.sliderFloat("Mouse Sensitivity", mouseSensitivity, 0, 10)
		if newMouseSensitivity ~= mouseSensitivity then
			mouseSensitivity = newMouseSensitivity
			config.mouseSensitivity = newMouseSensitivity
			if saveConfig then
				saveConfig()
			end
		end
		local newSpeedAdjustmentRate = Gui.sliderFloat("Speed Acceleration", Inputs.speedAdjustmentRate, 0, 5)
		if newSpeedAdjustmentRate ~= Inputs.speedAdjustmentRate then
			Inputs.speedAdjustmentRate = newSpeedAdjustmentRate
			config.speedAdjustmentRate = newSpeedAdjustmentRate
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("How fast the speed adjustment buttons affect the camera speed")

		if not Inputs.smoothing then
			Gui.beginDisabled()
		end
		local newLookSmoothness = Gui.sliderFloat("Smoothness", Inputs.lookSmoothness, 0, 1)
		if not Inputs.smoothing then
			Gui.endDisabled()
		end
		if newLookSmoothness ~= Inputs.lookSmoothness then
			Inputs.lookSmoothness = newLookSmoothness
			config.lookSmoothness = newLookSmoothness
			if saveConfig then
				saveConfig()
			end
		end
			if Axis.isEnabled then
				Gui.endDisabled()
			end

			Gui.separatorText("Camera Controls")

		camera.position = Gui.dragFloat3("Position", camera.position, 10, -100000, 100000)
		local newRot = Gui.dragFloat3("Rotation", Inputs.rotEuler, 1, -180, 180)
		Gui.sameLine()
		Gui.textDisabled("roll, pitch, yaw")
		if Gui.isItemActive() then
			gravityChaser = gravity.upRotation
			Inputs.rotEuler = newRot
			camera.rotation = Quat.fromEuler(Inputs.rotEuler.x, Inputs.rotEuler.y, Inputs.rotEuler.z)
		end
			local displayedFov = Axis.isEnabled and config.fov or camera.fieldOfView
			local minFov = Axis.isEnabled and 80 or Inputs.minFov
			local maxFov = Axis.isEnabled and 130 or Inputs.maxFov
			local newFieldOfView = Gui.sliderFloat("Field of View", displayedFov, minFov, maxFov)
			if newFieldOfView ~= displayedFov then
				if Axis.isEnabled then
					config.fov = newFieldOfView
					camera.fieldOfView = newFieldOfView
					if saveConfig then
						saveConfig()
					end
				else
					camera.fieldOfView = newFieldOfView
				end
			end
		end

		Gui.newLine()

		local screenshotsOpen = homePageStyle == "Compact"
		if screenshotsOpen then
			Gui.separatorText("Screenshots")
		else
			screenshotsOpen = Gui.collapsingHeader("Screenshots")
		end
		if screenshotsOpen then
			local presetMap = {
				["1K"] = {
					["16:9"] = { 1920, 1080 },
					["9:16"] = { 1080, 1920 },
					["4:3"] = { 1440, 1080 },
					["Ultrawide"] = { 2560, 1080 },
				},
				["2K"] = {
					["16:9"] = { 2560, 1440 },
					["9:16"] = { 1440, 2560 },
					["4:3"] = { 1920, 1440 },
					["Ultrawide"] = { 3440, 1440 },
				},
				["4K"] = {
					["16:9"] = { 3840, 2160 },
					["9:16"] = { 2160, 3840 },
					["4:3"] = { 2880, 2160 },
					["Ultrawide"] = { 5120, 2160 },
				},
			}

			local activeQuality, activeAspect
			for qKey, qAspects in pairs(presetMap) do
				for aKey, res in pairs(qAspects) do
					if screenshotWidth == res[1] and screenshotHeight == res[2] then
						activeQuality = qKey
						activeAspect = aKey
						break
					end
				end
			end

			local targetQuality = activeQuality or "4K"
			local targetAspect = activeAspect or "16:9"

			local function drawOption(label, isActive, onClick)
				if isActive then
					Gui.beginDisabled()
					Gui.button(label)
					Gui.endDisabled()
				else
					if Gui.buttonColored(LinearColor.new(0, 0, 0, 0), label) then
						onClick()
					end
				end
			end

			local qualityList = { "1K", "2K", "4K" }
			for i, q in ipairs(qualityList) do
				if i > 1 then
					Gui.sameLine()
				end
				drawOption(q, activeQuality == q, function()
					local res = presetMap[q][targetAspect]
					screenshotWidth, screenshotHeight = res[1], res[2]
					config.screenshotWidth, config.screenshotHeight = screenshotWidth, screenshotHeight
					if saveConfig then
						saveConfig()
					end
				end)
			end

			Gui.sameLine()
			Gui.textDisabled("|")
			Gui.sameLine()

			local aspectList = { "16:9", "9:16", "4:3", "Ultrawide" }
			for i, a in ipairs(aspectList) do
				if i > 1 then
					Gui.sameLine()
				end
				drawOption(a, activeAspect == a, function()
					local res = presetMap[targetQuality][a]
					screenshotWidth, screenshotHeight = res[1], res[2]
					config.screenshotWidth, config.screenshotHeight = screenshotWidth, screenshotHeight
					if saveConfig then
						saveConfig()
					end
				end)
			end

			local currentRes = Vec2.new(screenshotWidth, screenshotHeight)
			local newRes = Gui.dragFloat2("Resolution", currentRes, 10, 100, 7680)
			Gui.sameLine()
			Gui.textDisabled("in pixels")
			local newWidth = math.floor(newRes.x + 0.5)
			local newHeight = math.clamp(math.floor(newRes.y + 0.5), 100, 4320)
			if newWidth ~= screenshotWidth or newHeight ~= screenshotHeight then
				screenshotWidth = newWidth
				screenshotHeight = newHeight
				config.screenshotWidth = screenshotWidth
				config.screenshotHeight = screenshotHeight
				if saveConfig then
					saveConfig()
				end
			end

			Gui.separator()

			if Gui.button(Icon.Camera .. "  Take Screenshot") then
				triggerScreenshot()
			end

			if screenshotSuccessTimer > 0 then
				Gui.sameLine()
				Gui.text("Screenshot saved to .../Documents/Another-Axiom/A2/Screenshots")
			end
		end

		local locationsOpen = homePageStyle == "Compact"
		if locationsOpen then
			Gui.newLine()
			Gui.separatorText("Locations")
		else
			locationsOpen = Gui.collapsingHeader("Locations")
		end
		if locationsOpen then
			local currentMapType = detectMapType()

			if Gui.beginCombo("##SpawnLocationCombo", defaultSpawnName) then
				Gui.setNextItemWidth(300)
				defaultSpawnSearchText =
					Gui.inputText(Icon.Search .. "  Search##DefaultSpawnSearch", defaultSpawnSearchText)
				local search = string.lower(defaultSpawnSearchText)

				Gui.beginTabBar("DefaultSpawnMapTabs")

				if Gui.beginTabItem("Orion") then
					local firstGroup = true
					for _, groups in ipairs(getLocationColumns("Orion")) do
						for _, group in ipairs(groups) do
							if not firstGroup then
								Gui.separator()
							end
							firstGroup = false

							for _, locName in ipairs(group.labels) do
								if
									startLocations.Orion
									and startLocations.Orion[locName]
									and (search == "" or string.find(string.lower(locName), search, 1, true))
								then
									if Gui.selectable(locName, defaultSpawnName == locName) then
										defaultSpawnMapType = "Orion"
										defaultSpawnName = locName
										config.defaultSpawnMapType = defaultSpawnMapType
										config.defaultSpawnName = defaultSpawnName
										if saveConfig then
											saveConfig()
										end
									end
								end
							end
						end
					end
					Gui.endTabItem()
				end

				if Gui.beginTabItem("Ares") then
					local firstGroup = true

					for _, groups in ipairs(getLocationColumns("Ares")) do
						for _, group in ipairs(groups) do
							if not firstGroup then
								Gui.separator()
							end
							firstGroup = false

							for _, locName in ipairs(group.labels) do
								if
									startLocations.Ares
									and startLocations.Ares[locName]
									and (search == "" or string.find(string.lower(locName), search, 1, true))
								then
									if Gui.selectable(locName, defaultSpawnName == locName) then
										defaultSpawnMapType = "Ares"
										defaultSpawnName = locName
										config.defaultSpawnMapType = defaultSpawnMapType
										config.defaultSpawnName = defaultSpawnName
										if saveConfig then
											saveConfig()
										end
									end
								end
							end
						end
					end
					Gui.endTabItem()
				end

				if Gui.beginTabItem("Shuttle") then
					if
						startLocations.Shuttle
						and startLocations.Shuttle["Shuttle"]
						and (search == "" or string.find("shuttle", search, 1, true))
					then
						if Gui.selectable("Shuttle##tp", defaultSpawnName == "Shuttle") then
							defaultSpawnMapType = "Shuttle"
							defaultSpawnName = "Shuttle"
							config.defaultSpawnMapType = defaultSpawnMapType
							config.defaultSpawnName = defaultSpawnName
							if saveConfig then
								saveConfig()
							end
						end
					end
					Gui.endTabItem()
				end

				Gui.endTabBar()

				Gui.endCombo()
			end

			Gui.sameLine()
			Gui.text("Default Spawn")

			local locationMapType = startLocations[currentMapType] and currentMapType or "Orion"
			local locationColumns = getLocationColumns(locationMapType)
			Gui.beginHorizontal("location_columns")
			for columnIndex, groups in ipairs(locationColumns) do
				local columnWidth = #locationColumns == 1 and 605 or 300
				local columnHeight = locationMapType == "Ares" and 300 or 350
				Gui.beginChild("location_column_" .. locationMapType .. "_" .. tostring(columnIndex), columnWidth, columnHeight, true)
				for groupIndex, group in ipairs(groups) do
					if groupIndex > 1 then
						Gui.separator()
					end
					for _, label in ipairs(group.labels) do
						local location = startLocations[locationMapType] and startLocations[locationMapType][label]
						if location and Gui.selectable(label, false) then
							goToLocation(location)
						end
					end
				end
				Gui.endChild()
			end
			Gui.endHorizontal()
		end

		if showLocationWriter then
			if Gui.collapsingHeader("Location Writer##debugLocationWriter") then
				Gui.textDisabled("Debug tool to make more locations")

				Gui.setNextItemWidth(300)
				debugLocationName = Gui.inputText("##LocationNameInput", debugLocationName)
				Gui.sameLine()
				Gui.textDisabled("Location name")

				if Gui.button("Send to logs##captureLocation") then
					local line =
						formatLocationLine(debugLocationName, camera.position, camera.rotation, camera.fieldOfView)
					print(line)
				end
			end
		end

		Gui.newLine()

		Gui.endTabItem()
	end

	if Gui.beginTabItem(getTabTitle(Icon.Video or Icon.Camera or "", "Playercam")) then
		Axis.onGui()
		Gui.endTabItem()
	end

	if Gui.beginTabItem(getTabTitle(Icon.Cog, "Settings")) then
		Gui.beginTabBar("SettingsTabs")
		if Gui.beginTabItem(Icon.Gamepad .. "  Controls") then
			Gui.separatorText("Controls")
			if Gui.beginTable("ControlsTable", 3) then
				Gui.tableSetupColumn("Action", 0, 0.4)
				Gui.tableSetupColumn("Keyboard & Mouse", 0, 0.3)
				Gui.tableSetupColumn("Controller", 0, 0.3)
				Gui.tableHeadersRow()

				local function addRow(action, keyboard, controller)
					Gui.tableNextRow()
					Gui.tableNextColumn()
					Gui.text(action)
					Gui.tableNextColumn()
					Gui.textDisabled(keyboard or "")
					Gui.tableNextColumn()
					Gui.textDisabled(controller or "")
				end

				addRow("Move", "WASD", "Left Stick")
				addRow("Fly Up or Down", "Q / E", "Triggers")
				addRow("Speed Up", "Left Shift", "Right Shoulder")
				addRow("Slow Down", "Left Control", "Left Shoulder")
				addRow("Pan", "Mouse", "Right Stick")
				addRow("Roll", "Hold Right Click", "D-Pad Left and Right")
				addRow("Reset Roll", "Middle Mouse Click", "Left Stick Click")
				addRow("Frontflip", "Arrow Up", "Y / Face Up")
				addRow("Backflip", "Arrow Down", "A / Face Down")
				addRow("Toggle Smoothing", "Caps Lock", "B / Face Right")
				addRow("Toggle Freecam/Playercam", "--", "X / Face Left")
				addRow("Zoom", "Scrollwheel", "D-Pad Up and Down")

				Gui.endTable()
			end

		Gui.separatorText("Keybinds")
		Gui.textDisabled("Select a keyboard, mouse, or controller keybind.")

		enableShowNameTagsKey = Gui.checkbox(Icon.Eye .. "  Toggle name tags", enableShowNameTagsKey)
		if enableShowNameTagsKey ~= config.enableShowNameTagsKey then
			config.enableShowNameTagsKey = enableShowNameTagsKey
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Toggles player name tags")
		Gui.sameLine()
		if not enableShowNameTagsKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(180)
		local newShowNameTagsKey = drawKeybindCombo("##ShowNameTagsKeyInput", showNameTagsKeyStr)
		if newShowNameTagsKey ~= showNameTagsKeyStr then
			showNameTagsKeyStr = newShowNameTagsKey
			config.showNameTagsKeyStr = showNameTagsKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if not enableShowNameTagsKey then
			Gui.endDisabled()
		end
		if parseKeyStr(showNameTagsKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid key")
		end
	
		enableAlignToGravityKey = Gui.checkbox(Icon.ArrowDown .. "  Align to gravity", enableAlignToGravityKey)
		if enableAlignToGravityKey ~= config.enableAlignToGravityKey then
			config.enableAlignToGravityKey = enableAlignToGravityKey
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Aligns the camera to gravity using a keybind. Disable it to use Spacebar for Replay.")
		Gui.sameLine()
		if not enableAlignToGravityKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(180)
		local newAlignToGravityKey = drawKeybindCombo("##AlignToGravityKeyInput", alignToGravityKeyStr)
		if newAlignToGravityKey ~= alignToGravityKeyStr then
			alignToGravityKeyStr = newAlignToGravityKey
			config.alignToGravityKeyStr = alignToGravityKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if not enableAlignToGravityKey then
			Gui.endDisabled()
		end
		if parseKeyStr(alignToGravityKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid key")
		end

		enableScreenshotKey = Gui.checkbox(Icon.Camera .. "  Screenshot", enableScreenshotKey)
		if enableScreenshotKey ~= config.enableScreenshotKey then
			config.enableScreenshotKey = enableScreenshotKey
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Takes a screenshot, check Home Tab for Settings")
		Gui.sameLine()
		if not enableScreenshotKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(200)
		local newScreenshotKey = drawKeybindCombo("##ShotKeyInput", screenshotKeyStr)
		if newScreenshotKey ~= screenshotKeyStr then
			screenshotKeyStr = newScreenshotKey
			config.screenshotKeyStr = screenshotKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if not enableScreenshotKey then
			Gui.endDisabled()
		end
		if parseKeyStr(screenshotKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid key")
		end

		enableDisconnectKey = Gui.checkbox(Icon.SignOutAlt .. "  Disconnect", enableDisconnectKey)
		Gui.setItemTooltip("Quits to Main Menu")
		Gui.sameLine()
		if not enableDisconnectKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(200)
		local newDisconnectKey = drawKeybindCombo("##DisconnectKeyInput", disconnectKeyStr)
		if newDisconnectKey ~= disconnectKeyStr then
			disconnectKeyStr = newDisconnectKey
			config.disconnectKeyStr = disconnectKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if enableDisconnectKey ~= config.enableDisconnectKey then
			config.enableDisconnectKey = enableDisconnectKey
			if saveConfig then
				saveConfig()
			end
		end
		if not enableDisconnectKey then
			Gui.endDisabled()
		end
		if parseKeyStr(disconnectKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid text")
		end

		enableFreecamKey = Gui.checkbox(Icon.CameraRetro .. "  Freecam##EnableFree", enableFreecamKey)
		if enableFreecamKey ~= config.enableFreecamKey then
			config.enableFreecamKey = enableFreecamKey
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Sets camera to Freecam")
		Gui.sameLine()
		if not enableFreecamKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(200)
		local newFreecamKey = drawKeybindCombo("##FreeKeyInput", freecamKeyStr)
		if newFreecamKey ~= freecamKeyStr then
			freecamKeyStr = newFreecamKey
			config.freecamKeyStr = freecamKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if not enableFreecamKey then
			Gui.endDisabled()
		end
		if parseKeyStr(freecamKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid key")
		end

		enablePlayercamKey = Gui.checkbox(Icon.User .. "  Playercam##EnableHand", enablePlayercamKey)
		Gui.setItemTooltip("Sets camera to Playercam")
		if enablePlayercamKey ~= config.enablePlayercamKey then
			config.enablePlayercamKey = enablePlayercamKey
			if saveConfig then
				saveConfig()
			end
		end
		Gui.sameLine()
		if not enablePlayercamKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(200)
		local newPlayercamKey = drawKeybindCombo("##HandKeyInput", PlayercamKeyStr)
		if newPlayercamKey ~= PlayercamKeyStr then
			PlayercamKeyStr = newPlayercamKey
			config.PlayercamKeyStr = PlayercamKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if not enablePlayercamKey then
			Gui.endDisabled()
		end
		if parseKeyStr(PlayercamKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid key")
		end

		enableEmoteToggleKey = Gui.checkbox(Icon.Smile .. "  Toggle emote##EnableEmoteToggle", enableEmoteToggleKey)
		Gui.setItemTooltip("Use a keybind to toggle from Default emote to a selected emote. Fun for quick emoting")
		Gui.sameLine()
		if not enableEmoteToggleKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(100)
		local newEmoteToggleKey = drawKeybindCombo("##EmoteToggleKeyInput", emoteToggleKeyStr)
		if newEmoteToggleKey ~= emoteToggleKeyStr then
			emoteToggleKeyStr = newEmoteToggleKey
			config.emoteToggleKeyStr = emoteToggleKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if enableEmoteToggleKey ~= config.enableEmoteToggleKey then
			config.enableEmoteToggleKey = enableEmoteToggleKey
			if saveConfig then
				saveConfig()
			end
		end
		if parseKeyStr(emoteToggleKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid key")
		end

		Gui.sameLine()
		Gui.setNextItemWidth(200)
		local emoteToggleLabel = emoteNames[emoteToggleId] or emoteNames[9]
		if Gui.beginCombo("Emote", emoteToggleLabel) then
			for id = 0, 10 do
				local label = emoteNames[id]
				if Gui.selectable(label, emoteToggleId == id) then
					emoteToggleId = id
					config.emoteToggleId = emoteToggleId
					if saveConfig then
						saveConfig()
					end
				end
			end
			Gui.endCombo()
		end
		if not enableEmoteToggleKey then
			Gui.endDisabled()
		end

		enableTeleportKey = Gui.checkbox(Icon.LocationArrow .. "  Teleport to location##EnableTeleport", enableTeleportKey)
		Gui.setItemTooltip("Teleport to a set location")
		Gui.sameLine()
		if not enableTeleportKey then
			Gui.beginDisabled()
		end
		Gui.setNextItemWidth(100)
		local newTeleportKey = drawKeybindCombo("##TeleportKeyInput", teleportKeyStr)
		if newTeleportKey ~= teleportKeyStr then
			teleportKeyStr = newTeleportKey
			config.teleportKeyStr = teleportKeyStr
			if saveConfig then
				saveConfig()
			end
		end
		if enableTeleportKey ~= config.enableTeleportKey then
			config.enableTeleportKey = enableTeleportKey
			if saveConfig then
				saveConfig()
			end
		end
		if parseKeyStr(teleportKeyStr) == nil then
			Gui.sameLine()
			Gui.textDisabled("Invalid key")
		end

		Gui.sameLine()
		Gui.setNextItemWidth(200)
		local newTeleportMapType, newTeleportName = drawLocationCombo("Location", teleportMapType, teleportName)
		if newTeleportMapType ~= teleportMapType or newTeleportName ~= teleportName then
			teleportMapType = newTeleportMapType
			teleportName = newTeleportName
			config.teleportMapType = teleportMapType
			config.teleportName = teleportName
			if saveConfig then
				saveConfig()
			end
		end
		if not enableTeleportKey then
			Gui.endDisabled()
		end

		Gui.newLine()
		local newAutoFocusKeybindEnabled = Gui.checkbox("Auto-focus keybind", autoFocusKeybindEnabled)
		if newAutoFocusKeybindEnabled ~= autoFocusKeybindEnabled then
			autoFocusKeybindEnabled = newAutoFocusKeybindEnabled
			config.autoFocusKeybindEnabled = autoFocusKeybindEnabled
			Inputs.autoFocusKeyKB = autoFocusKeybindEnabled and Input.Key.MiddleMouseButton or nil
			Inputs.autoFocusKeyGP = autoFocusKeybindEnabled and Input.Gamepad.RightThumbstick or nil
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Press Middle Mouse Button or Right Thumbstick to auto-focus (Depth of Field)")

		local newBarrelRollEnabled = Gui.checkbox("Arrow-key barrel rolls", barrelRollEnabled)
		if newBarrelRollEnabled ~= barrelRollEnabled then
			barrelRollEnabled = newBarrelRollEnabled
			config.barrelRollEnabled = barrelRollEnabled
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("If enabled, pressing Arrow Left or Arrow Right will do a barrel roll")

		Gui.endTabItem()
		end

		if Gui.beginTabItem(Icon.Brush .. "  Customization") then
		Gui.separatorText("Customization")

		local newShowModelsTab = Gui.checkbox("Show Draw tab", showModelsTab)
		if newShowModelsTab ~= showModelsTab then
			showModelsTab = newShowModelsTab
			config.showModelsTab = showModelsTab
			if saveConfig then
				saveConfig()
			end
		end

		local newShowReplayTab = Gui.checkbox("Show Replays tab", showReplayTab)
		if newShowReplayTab ~= showReplayTab then
			showReplayTab = newShowReplayTab
			config.showReplayTab = showReplayTab
			if saveConfig then
				saveConfig()
			end
		end

		local homePageStyleLabel = homePageStyle == "Compact" and "Compact" or "Default"
		if Gui.beginCombo("Home Page Style", homePageStyleLabel) then
			if Gui.selectable("Default", homePageStyle == "Default") then
				homePageStyle = "Default"
				config.homePageStyle = homePageStyle
				if saveConfig then
					saveConfig()
				end
			end
			if Gui.selectable("Compact", homePageStyle == "Compact") then
				homePageStyle = "Compact"
				config.homePageStyle = homePageStyle
				if saveConfig then
					saveConfig()
				end
			end
			Gui.endCombo()
		end

		Gui.setItemTooltip("Compact mode hides some settings in the Home tab")

		local tabTitleModeLabel = "Icon + name"
		if tabTitleMode == "name" then
			tabTitleModeLabel = "Name"
		elseif tabTitleMode == "icon" then
			tabTitleModeLabel = "Icon"
		end

		if Gui.beginCombo("Tab Style", tabTitleModeLabel) then
			if Gui.selectable("Icon + name", tabTitleMode == "icon+name") then
				tabTitleMode = "icon+name"
				config.tabTitleMode = tabTitleMode
				if saveConfig then
					saveConfig()
				end
			end
			if Gui.selectable("Name", tabTitleMode == "name") then
				tabTitleMode = "name"
				config.tabTitleMode = tabTitleMode
				if saveConfig then
					saveConfig()
				end
			end
			if Gui.selectable("Icon", tabTitleMode == "icon") then
				tabTitleMode = "icon"
				config.tabTitleMode = tabTitleMode
				if saveConfig then
					saveConfig()
				end
			end
			Gui.endCombo()
		end

		Gui.setItemTooltip("Changes how tab names are displayed")

		Gui.newLine()

		Gui.separatorText("Owner")
		Gui.textDisabled("Set yourself as the owner to appear first in player lists and Playercam!")

		local newOwnerName = Gui.inputText("Owner", ownerName)
		if newOwnerName ~= ownerName then
			ownerName = newOwnerName
			config.ownerName = ownerName
			config.ownerId = nil
			config.currentPlayerId = nil
			if saveConfig then
				saveConfig()
			end
		end

		Gui.setItemTooltip("Instantly sets you as Owner + Following in Playercam. Also shows your name first in player lists.")

		if Gui.beginCombo("Playerlist sort by", playerlistSortBy) then
			for _, sortOption in ipairs({ "A to Z", "Proximity" }) do
				if Gui.selectable(sortOption, playerlistSortBy == sortOption) then
					playerlistSortBy = sortOption
					config.playerlistSortBy = playerlistSortBy
					if saveConfig then
						saveConfig()
					end
				end
			end
			Gui.endCombo()
		end
		Gui.setItemTooltip("Sort players after the owner by name or distance from the camera")

		Gui.newLine()
		Gui.separatorText("Other")
		local newCollisionEnabled = Gui.checkbox("Enable Collisions", collisionEnabled)
		if newCollisionEnabled ~= collisionEnabled then
			collisionEnabled = newCollisionEnabled
			config.collisionEnabled = collisionEnabled
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Fun setting to mess around with collisions")

		local newScraprunSpinners = Gui.checkbox("Scraprun spinners", Inputs.playScraprunSpinners)
		if newScraprunSpinners ~= Inputs.playScraprunSpinners then
			Inputs.playScraprunSpinners = newScraprunSpinners
			config.playScraprunSpinners = newScraprunSpinners
			spectatorDebug.scrapRunSpinners = Inputs.playScraprunSpinners
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Scraprun spinners go brr")

		Gui.newLine()
		Gui.separatorText("Debug")

		local newShowAxisDebug = Gui.checkbox("Show Playercam debug tab", config.showAxisDebug)
		if newShowAxisDebug ~= config.showAxisDebug then
			config.showAxisDebug = newShowAxisDebug
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Adds Debug tab in Playercam")

		local newShowLocationWriter = Gui.checkbox("Show Location Writer##debugShowLocationWriter", showLocationWriter)
		if newShowLocationWriter ~= showLocationWriter then
			showLocationWriter = newShowLocationWriter
			config.showLocationWriter = showLocationWriter
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Debug tool for me to add locations")

		local newShowServerJoiner = Gui.checkbox("Show Server Joiner", showServerJoiner)
		if newShowServerJoiner ~= showServerJoiner then
			showServerJoiner = newShowServerJoiner
			config.showServerJoiner = showServerJoiner
			if saveConfig then
				saveConfig()
			end
		end

		local newAutoPlayerLights = Gui.checkbox("Auto player lights", autoPlayerLights)
		if newAutoPlayerLights ~= autoPlayerLights then
			autoPlayerLights = newAutoPlayerLights
			config.autoPlayerLights = autoPlayerLights
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Automatically add selected player lights when joining a server")

		if autoPlayerLights then
			Gui.textDisabled("This can significantly impact performance!! It renders lights for EVERYONE in the server!")

			local newAutoPlayerLightKey = Gui.checkbox("Key light##autoPlayerLightKey", autoPlayerLightKey)
			if newAutoPlayerLightKey ~= autoPlayerLightKey then
				autoPlayerLightKey = newAutoPlayerLightKey
				config.autoPlayerLightKey = autoPlayerLightKey
				if saveConfig then
					saveConfig()
				end
			end

			local newAutoPlayerLightBack = Gui.checkbox("Back light##autoPlayerLightBack", autoPlayerLightBack)
			if newAutoPlayerLightBack ~= autoPlayerLightBack then
				autoPlayerLightBack = newAutoPlayerLightBack
				config.autoPlayerLightBack = autoPlayerLightBack
				if saveConfig then
					saveConfig()
				end
			end

			local newAutoPlayerLightSide = Gui.checkbox("Side light##autoPlayerLightSide", autoPlayerLightSide)
			if newAutoPlayerLightSide ~= autoPlayerLightSide then
				autoPlayerLightSide = newAutoPlayerLightSide
				config.autoPlayerLightSide = autoPlayerLightSide
				if saveConfig then
					saveConfig()
				end
			end
		end

		Gui.endTabItem()
		end

		if Gui.beginTabItem(Icon.Circle .. "  Ball") then
		Gui.separatorText("Ball")

		local newBallFollowDistance = Gui.sliderFloat("Ball follow distance", ballFollowDistance, 50, 2000)
		if newBallFollowDistance ~= ballFollowDistance then
			ballFollowDistance = newBallFollowDistance
			config.ballFollowDistance = ballFollowDistance
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("How close the camera must be to a ball before Follow Ball appears")

		local newBallFollowCooldown = Gui.sliderFloat("Ball follow cooldown", ballFollowCooldownDuration, 0.1, 3.0)
		if newBallFollowCooldown ~= ballFollowCooldownDuration then
			ballFollowCooldownDuration = newBallFollowCooldown
			config.ballFollowCooldown = ballFollowCooldownDuration
			if saveConfig then
				saveConfig()
			end
		end
		Gui.setItemTooltip("Time to wait after toggling Ball mode before it can be toggled again")

		local newBallScaleMultiplier = Gui.sliderFloat("Ball scale multiplier", Inputs.ballScaleMultiplier, 0, 10)
		if newBallScaleMultiplier ~= Inputs.ballScaleMultiplier then
			Inputs.ballScaleMultiplier = newBallScaleMultiplier
			config.ballScaleMultiplier = newBallScaleMultiplier
			spectatorDebug.replayBallScaleMultiplier = Inputs.ballScaleMultiplier
			if saveConfig then
				saveConfig()
			end
		end

		Gui.setItemTooltip("Adjusts the size of the ball in replays")

		local newPlaceBallEnabled = Gui.checkbox("'Place Ball' visuals", Inputs.placeBallEnabled)
		if newPlaceBallEnabled ~= Inputs.placeBallEnabled then
			Inputs.placeBallEnabled = newPlaceBallEnabled
			config.placeBallEnabled = newPlaceBallEnabled
			spectatorDebug.placeBallHereVisuals = Inputs.placeBallEnabled
			if saveConfig then
				saveConfig()
			end
		end

		Gui.setItemTooltip("Enables or disables the Place Ball visuals in Driftball")

		local newGoalExplosions = Gui.checkbox("Goal explosions", Inputs.playGoalExplosions)
		if newGoalExplosions ~= Inputs.playGoalExplosions then
			Inputs.playGoalExplosions = newGoalExplosions
			config.playGoalExplosions = newGoalExplosions
			spectatorDebug.goalExplosions = Inputs.playGoalExplosions
			if saveConfig then
				saveConfig()
			end
		end

		Gui.setItemTooltip("Enables or disables goal explosions in replays. Broken? I think")

		local newZDriftBallOutlineEnabled = Gui.checkbox("Z-Drift ball outline", zDriftBallOutlineEnabled)
		if newZDriftBallOutlineEnabled ~= zDriftBallOutlineEnabled then
			zDriftBallOutlineEnabled = newZDriftBallOutlineEnabled
			config.zDriftBallOutlineEnabled = zDriftBallOutlineEnabled
			if saveConfig then
				saveConfig()
			end
		end

		Gui.setItemTooltip("Custom-drawn Z-Drift ball outline since spec still doesn't have it")

		if zDriftBallOutlineEnabled then
			Gui.sameLine()
			if Gui.button(Icon.Sync .. "  Reset to default") then
				zDriftBallSubdivision = 2
				zDriftBallRadius = 40
				zDriftBallThickness = 0.3
				zDriftBallMaxBalls = 1
				zDriftBallColor = LinearColor.new(1, 1, 1, 1)

				config.zDriftBallSubdivision = 2
				config.zDriftBallRadius = 40
				config.zDriftBallThickness = 0.3
				config.zDriftBallMaxBalls = 1
				config.zDriftBallColor = { r = 1, g = 1, b = 1, a = 1 }

				if saveConfig then
					saveConfig()
				end
			end

			local newZDriftBallSubdivision = Gui.sliderInt("Detail", zDriftBallSubdivision, 2, 4)
			if newZDriftBallSubdivision ~= zDriftBallSubdivision then
				zDriftBallSubdivision = newZDriftBallSubdivision
				config.zDriftBallSubdivision = zDriftBallSubdivision
				if saveConfig then
					saveConfig()
				end
			end

			local newZDriftBallRadius = Gui.sliderFloat("Outline size", zDriftBallRadius, 30, 60)
			if newZDriftBallRadius ~= zDriftBallRadius then
				zDriftBallRadius = newZDriftBallRadius
				config.zDriftBallRadius = zDriftBallRadius
				if saveConfig then
					saveConfig()
				end
			end

			local newZDriftBallThickness = Gui.sliderFloat("Line thickness", zDriftBallThickness, 0.01, 0.8)
			if newZDriftBallThickness ~= zDriftBallThickness then
				zDriftBallThickness = newZDriftBallThickness
				config.zDriftBallThickness = zDriftBallThickness
				if saveConfig then
					saveConfig()
				end
			end

			local newZDriftBallMaxBalls = Gui.sliderInt("Max balls to use outline on", zDriftBallMaxBalls, 1, 20)
			if newZDriftBallMaxBalls ~= zDriftBallMaxBalls then
				zDriftBallMaxBalls = newZDriftBallMaxBalls
				config.zDriftBallMaxBalls = zDriftBallMaxBalls
				if saveConfig then
					saveConfig()
				end
			end

			local newZDriftBallColor = Gui.colorEdit("Color", zDriftBallColor)
			if
				newZDriftBallColor.r ~= zDriftBallColor.r
				or newZDriftBallColor.g ~= zDriftBallColor.g
				or newZDriftBallColor.b ~= zDriftBallColor.b
				or newZDriftBallColor.a ~= zDriftBallColor.a
			then
				zDriftBallColor = newZDriftBallColor
				config.zDriftBallColor = {
					r = zDriftBallColor.r,
					g = zDriftBallColor.g,
					b = zDriftBallColor.b,
					a = zDriftBallColor.a,
				}
				if saveConfig then
					saveConfig()
				end
			end
		end

		Gui.endTabItem()
		end
		Gui.endTabBar()

		Gui.endTabItem()
	end

	if Gui.beginTabItem(getTabTitle(Icon.Users, "Players")) then
		local players = {}
		local sessions = getAllGameData and getAllGameData() or (getGameData and { getGameData() } or {})

		for i = 1, #sessions do
			local session = sessions[i]
			if session and session.players then
				for j = 1, #session.players do
					local pInfo = session.players[j]
					if pInfo and pInfo.playerId then
						local p = session.getPlayerById and session:getPlayerById(pInfo.playerId) or pInfo
						if p and p.playerName then
							table.insert(
								players,
								{ id = pInfo.playerId, sessionIndex = i, name = p.playerName, object = p }
							)
						end
					end
				end
			end
		end

		Util.sortPlayers(players, playerlistSortBy, ownerName, config.ownerId)

		local gameData = getGameData()
		local spectatorList = (gameData and gameData.spectators) and gameData.spectators or {}

		local selectedPlayerObj = nil
		if selectedPlayerTarget then
			for _, p in ipairs(players) do
				if p.id == selectedPlayerTarget.id and p.sessionIndex == selectedPlayerTarget.sessionIndex then
					selectedPlayerObj = p.object
					break
				end
			end
		end

		local selectedSpectator = nil
		if selectedSpectatorName ~= "" then
			for _, spec in ipairs(spectatorList) do
				local name = spec.playerName or ("Spectator #" .. spec.playerId)
				if name == selectedSpectatorName then
					selectedSpectator = spec
					break
				end
			end
		end

		Gui.beginChild("playerCountBox", 140, 70, true)
		Gui.textDisabled(Icon.Users .. "  Players")
		Gui.text(tostring(#players))
		Gui.endChild()

		Gui.sameLine()

		Gui.beginChild("spectatorCountBox", 140, 70, true)
		Gui.textDisabled(Icon.Eye .. "  Spectators")
		Gui.text(tostring(#spectatorList))
		Gui.endChild()

		Gui.sameLine()

		Gui.beginChild("targetStatusBox", 200, 70, true)
		Gui.textDisabled(Icon.ChevronRight .. "  Spectator Target")
		Gui.text(selectedSpectatorName ~= "" and selectedSpectatorName or "None")
		if followSpectatorEnabled then
			Gui.sameLine()
			Gui.textDisabled("(Following)")
		end
		Gui.endChild()

		Gui.newLine()

		Gui.separatorText(Icon.Users .. "  Players (" .. tostring(#players) .. ")")
		Gui.indent()
		playerSearchText = Gui.inputText(Icon.Search .. "  Search Players", playerSearchText)

		if Gui.beginListBox("##PlayersList") then
			for i, p in ipairs(players) do
				Gui.pushId(tostring(i))
				if
					playerSearchText == ""
					or string.find(string.lower(p.name), string.lower(playerSearchText), 1, true)
				then
					local isSelected = selectedPlayerTarget ~= nil
						and p.id == selectedPlayerTarget.id
						and p.sessionIndex == selectedPlayerTarget.sessionIndex

					if Gui.selectable(p.name, isSelected) then
						selectedPlayerTarget = { id = p.id, sessionIndex = p.sessionIndex }
					end
				end
				Gui.popId()
			end
			Gui.endListBox()
		end

		if selectedPlayerObj then
			local isFollowingSelectedPlayer = Axis.isEnabled and config.currentPlayerId == selectedPlayerTarget.id

			if Gui.button(Icon.LocationArrow .. "  Teleport") then
				local targetPos = (selectedPlayerObj.head and selectedPlayerObj.head.position)
					or (selectedPlayerObj.root and selectedPlayerObj.root.position)
					or (selectedPlayerObj.transform and selectedPlayerObj.transform.position)
				if targetPos then
					camera.position = targetPos
				end
			end

			Gui.sameLine()

			local followLabel = isFollowingSelectedPlayer and (Icon.Pause .. "  Stop Following")
				or (Icon.Play .. "  Start Following")
			if Gui.button(followLabel) then
				if isFollowingSelectedPlayer then
					config.currentPlayerId = nil
				else
					config.followBestScraprunPlayer = false
					config.currentPlayerId = selectedPlayerTarget.id
				end
				if saveConfig then
					saveConfig()
				end

				if not isFollowingSelectedPlayer and not Axis.isEnabled then
					Axis.isEnabled = true
				end
				if isFollowingSelectedPlayer then
					Axis.isEnabled = false
					Axis.onUnload()
				else
					Axis.onLoad()
				end
			end

			Gui.sameLine()
			local isPlayerMuted = playerMuteStates[selectedPlayerObj.playerName] == true
			local muteButtonLabel = isPlayerMuted and (Icon.VolumeMute .. "  Unmute") or (Icon.VolumeUp .. "  Mute")
			if Gui.button(muteButtonLabel) then
				local shouldMute = not isPlayerMuted
				if Settings.mutePlayerByName(selectedPlayerObj.playerName, shouldMute) then
					playerMuteStates[selectedPlayerObj.playerName] = shouldMute
					muteActionFailedFor = nil
				else
					muteActionFailedFor = selectedPlayerObj.playerName
				end
			end
			if muteActionFailedFor == selectedPlayerObj.playerName then
				Gui.sameLine()
				Gui.textDisabled("Player not found")
			end
		else
			Gui.textDisabled("Select a player above to interact.")
		end
		Gui.unindent()
		Gui.newLine()

		Gui.separatorText(Icon.Eye .. "  Spectators (" .. tostring(#spectatorList) .. ")")
		Gui.indent()
		spectatorSearchText = Gui.inputText(Icon.Search .. "  Search Spectators", spectatorSearchText)

		if Gui.beginListBox("##SpectatorsList") then
			for _, spec in ipairs(spectatorList) do
				local name = spec.playerName or ("Spectator #" .. spec.playerId)
				if
					spectatorSearchText == ""
					or string.find(string.lower(name), string.lower(spectatorSearchText), 1, true)
				then
					if Gui.selectable(name, selectedSpectatorName == name) then
						selectedSpectatorName = name
					end
				end
			end
			Gui.endListBox()
		end

		if selectedSpectator then
			Gui.beginHorizontal("SpecActions")
			if Gui.button(Icon.LocationArrow .. "  Teleport") then
				local targetPos = (selectedSpectator.transform and selectedSpectator.transform.position)
					or (selectedSpectator.root and selectedSpectator.root.position)
				if targetPos then
					camera.position = targetPos
				end
			end

			local followText = followSpectatorEnabled and (Icon.Pause .. " Stop Following")
				or (Icon.Play .. "  Start Following")
			if Gui.button(followText) then
				followSpectatorEnabled = not followSpectatorEnabled
			end
			Gui.endHorizontal()
		else
			Gui.textDisabled("Select a spectator above to interact.")
		end
		Gui.unindent()
		Gui.newLine()

		if showServerJoiner and Gui.collapsingHeader("Join Server") then
			local joinServerFleetRows = {
				{ "Rookies", "Core", "Clubhouse", "Freerunners" },
				{ "Matchmaking", "Ares", "ODC", "Passers" },
				{ "Creator Events", "Events", "Ghostship", "Sports" },
			}
			for rowIndex, fleetRow in ipairs(joinServerFleetRows) do
				for columnIndex, fleetName in ipairs(fleetRow) do
					local fleetOption = nil
					for _, option in ipairs(joinServerFleets) do
						if option.name == fleetName then
							fleetOption = option
							break
						end
					end

					if fleetOption then
						if columnIndex > 1 then
							Gui.sameLine()
						end
						Gui.pushId("join_fleet_" .. fleetName)
						local isSelectedFleet = joinServerFleetName == fleetName
						local clicked = false
						if isSelectedFleet then
							Gui.beginDisabled()
							clicked = Gui.button(fleetName)
							Gui.endDisabled()
						else
							clicked = Gui.button(fleetName)
						end
						if clicked and not isSelectedFleet then
							joinServerFleetName = fleetName
							config.joinServerFleet = joinServerFleetName
							if saveConfig then
								saveConfig()
							end
						end
						Gui.popId()
					end
				end
			end

			Gui.newLine()
			local selectedJoinFleet = joinServerFleets[1]
			for _, fleetOption in ipairs(joinServerFleets) do
				if fleetOption.name == joinServerFleetName then
					selectedJoinFleet = fleetOption
					break
				end
			end

			local newJoinServerNumber = Gui.sliderInt("Server Number", joinServerNumber, 0, maxJoinServerNumber)
			if newJoinServerNumber ~= joinServerNumber then
				joinServerNumber = newJoinServerNumber
				config.joinServerNumber = joinServerNumber
				if saveConfig then
					saveConfig()
				end
			end

			local stationName = selectedJoinFleet.fleet
			if joinServerNumber > 0 then
				stationName ..= "_" .. tostring(joinServerNumber)
			end
			if Gui.button(Icon.SignInAlt .. "  Join " .. stationName) then
				local connected = Network.connectToServer(stationName)
				joinServerStatusMessage = connected and ("Joining...")
					or ("No such server")
			end
			if joinServerStatusMessage ~= "" then
				Gui.sameLine()
				Gui.text(joinServerStatusMessage)
			end
		end

		Gui.endTabItem()
	end

	if showReplayTab and Gui.beginTabItem(getTabTitle(Icon.Play, "Replays")) then
		Replays.onGui()
		Gui.endTabItem()
	end

	if showModelsTab and Gui.beginTabItem(getTabTitle(Icon.VectorSquare, "Draw")) then
		Gui.beginTabBar("DrawSubTabs")

		if Gui.beginTabItem(Icon.Shapes .. "  Models") then
			Models.onModelsGui()
			Gui.endTabItem()
		end

		if Gui.beginTabItem(Icon.Image .. "  Images & GIFs") then
			Models.onImagesGui()
			Gui.endTabItem()
		end

		if Gui.beginTabItem(Icon.Font .. "  Text") then
			Models.onTextGui()
			Gui.endTabItem()
		end

		if Gui.beginTabItem(Icon.Lightbulb .. "  Lights") then
			Models.onLightsGui()
			Gui.endTabItem()
		end

		Gui.endTabBar()
		Gui.endTabItem()
	end

	Gui.endTabBar()
end

function tick(dt)
	Util.tick(dt)
	ballFollowCooldownTimer = math.max(0, ballFollowCooldownTimer - dt)

	if enablePlayercamKey then
		local keyEnum = parseKeyStr(PlayercamKeyStr)
		if keyEnum and Input.getKeyDown(keyEnum) and not Axis.isEnabled then
			Axis.isEnabled = true
			Axis.onLoad()
		end
	end

	if Input.getKeyDown(Inputs.toggleCameraGp) then
		if Axis.isEnabled then
			Axis.isEnabled = false
			Axis.onUnload()
			Util.clearAxisSmoothing(Inputs)
		else
			Axis.isEnabled = true
			Axis.onLoad()
		end
	end

	if Axis.isEnabled and ballFollowMode then
		ballFollowMode = false
		ballFollowLastPosition = nil
	end

	if ballFollowMode then
		local ball = getNearestBall(ballFollowLastPosition or camera.position)
		if not ball or not ball.transform or not ball.transform.position then
			stopFollowingBall()
		else
			camera.position = ball.transform.position
			if ball.transform.rotation then
				camera.rotation = ball.transform.rotation
			end
			ballFollowLastPosition = ball.transform.position
			Inputs.rotEuler = (gravityChaser:inverse() * camera.rotation):euler()
			Inputs.lookInputTarget = Vec3.zeroVector
			return
		end
	end

	if nameTagsSyncPending then
		nameTagsSyncTimer -= dt
		if nameTagsSyncTimer <= 0 then
			camera.showNameTags = config.showNameTags
			nameTagsSyncPending = false
		end
	end

	if
		enableShowNameTagsKey
		and parseKeyStr(showNameTagsKeyStr)
		and Input.getKeyDown(parseKeyStr(showNameTagsKeyStr))
	then
		config.showNameTags = not config.showNameTags
		if Axis.isEnabled then
			config.nameTagType = config.showNameTags and 0 or 2
		end
		camera.showNameTags = config.showNameTags
		if saveConfig then
			saveConfig()
		end
	end

	if Replays and Replays.tick then
		Replays.tick(dt)
	end

	if pendingGravitySnap then
		gravitySnapTimer += dt
		if gravitySnapTimer >= pendingGravitySnapDelay and not nameTagsSyncPending then
			snapToGravity(pendingGravitySnapRotation)
			pendingGravitySnap = false
			pendingGravitySnapRotation = nil
			gravitySnapTimer = 0
		end
	end

	Models.tick(dt)
	drawZDriftBallOutline()
	if autoFocusKeybindEnabled
		and (Input.getKey(Inputs.autoFocusKeyKB) or Input.getKey(Inputs.autoFocusKeyGP))
	then
		Util.autoFocusCenter()
	end
	timer = timer + dt

	local mapType = detectMapType()
	local insideGravityRegion = isInsideGravityRegion(camera.position)
	if mapType == "Orion" and insideGravityRegion then
		if Inputs.alignToGravity then
			gravityRegionTimer += dt
			if gravityRegionTimer >= 1 then
				gravityTarget = getRaycastGravityRotation() or gravity.upRotation
				gravityRegionTimer = 0
			end
		end
	else
		gravityRegionTimer = 0
		gravityTarget = gravity.upRotation
	end

	if screenshotSuccessTimer > 0 then
		screenshotSuccessTimer = math.max(0, screenshotSuccessTimer - dt)
	end

	if enableScreenshotKey then
		local keyEnum = parseKeyStr(screenshotKeyStr)
		if keyEnum and Input.getKeyDown(keyEnum) then
			triggerScreenshot()
		end
	end

	if enableDisconnectKey == true then
		local keyEnum = parseKeyStr(disconnectKeyStr)
		if keyEnum and Input.getKeyDown(keyEnum) then
			Network.disconnectFromServer()
		end
	end

	if enableFreecamKey then
		local keyEnum = parseKeyStr(freecamKeyStr)
		if keyEnum and Input.getKeyDown(keyEnum) then
			if Axis.isEnabled then
				Axis.isEnabled = false
				Axis.onUnload()
				Util.clearAxisSmoothing(Inputs)
			end
		end
	end

	currentEmoteTimer += dt

	if currentEmoteTimer >= 0.5 then
		currentEmoteTimer -= 0.5

		local currentEmoteId = camera:getEmote() or 0
		local labels = emoteLabels[currentEmoteId] or { "None" }

		currentEmoteFrame += 1

		if currentEmoteFrame > #labels then
			currentEmoteFrame = 1
		end
	end

	if emoteCycling and timer - lastEmoteCycleTime > emoteCycleInterval then
		local currentId = camera:getEmote() or 0
		local nextId = (currentId + 1) % 11
		camera:setEmote(nextId)
		lastEmoteCycleTime = timer
	end

	Axis.checkOwnerAutoEnable()

	if Axis.isEnabled then
		Axis.tick(dt)
		return
	end

	local forward = camera.rotation:getForwardVector()
	local currentGravityDirection = gravityChaser:getUpVector()
	local gravityForward = Util.projectVectorOntoPlane(forward, currentGravityDirection):getSafeNormal()
	local right = camera.rotation:getRightVector()
	local up = camera.rotation:getUpVector()
	local useLocalMovementAxes =
		Util.xor(Inputs.localMovementAxesDefault, Input.getKey(Inputs.gravityAlignedMovementModifier))

	if Input.getKey(Inputs.fastKey) or Input.getKey(Input.Gamepad.RightShoulder) then
		moveSpeed *= (1 + Inputs.speedAdjustmentRate * dt)
		if moveSpeed < Inputs.minMoveSpeed then
			moveSpeed = Inputs.minMoveSpeed
		end
		if moveSpeed > Inputs.maxMoveSpeed then
			moveSpeed = Inputs.maxMoveSpeed
		end
	elseif Input.getKey(Inputs.slowKey) or Input.getKey(Input.Gamepad.LeftShoulder) then
		moveSpeed *= (1 - Inputs.speedAdjustmentRate * dt)
		if moveSpeed > Inputs.maxMoveSpeed then
			moveSpeed = Inputs.maxMoveSpeed
		end
	end

	if Input.getKeyDown(Inputs.toggleSmoothingKey) or Input.getKeyDown(Inputs.toggleSmoothingGp) then
		Inputs.smoothing = not Inputs.smoothing
		Util.setSmoothing(Inputs.smoothing, Inputs)
	end

	if enableTeleportKey then
		local keyEnum = parseKeyStr(teleportKeyStr)
		if keyEnum and Input.getKeyDown(keyEnum) then
			local teleportLocation = startLocations[teleportMapType] and startLocations[teleportMapType][teleportName]
			if teleportLocation then
				goToLocation(teleportLocation)
			end
		end
	end

	if enableEmoteToggleKey then
		local keyEnum = parseKeyStr(emoteToggleKeyStr)
		if keyEnum and Input.getKeyDown(keyEnum) then
			local currentEmote = camera:getEmote()
			camera:setEmote(currentEmote == emoteToggleId and 0 or emoteToggleId)
		end
	end

	if (Input.getKeyDown(Input.Key.Up) or Input.getKeyDown(Inputs.frontflipGp)) and not flipActive then
		flipActive = true
		flipDirection = 1
		flipAxis = "pitch"
		flipTimer = 0
	elseif (Input.getKeyDown(Input.Key.Down) or Input.getKeyDown(Inputs.backflipGp)) and not flipActive then
		flipActive = true
		flipDirection = -1
		flipAxis = "pitch"
		flipTimer = 0
	elseif barrelRollEnabled and Input.getKeyDown(Input.Key.Left) and not flipActive then
		flipActive = true
		flipDirection = -1
		flipAxis = "roll"
		flipTimer = 0
	elseif barrelRollEnabled and Input.getKeyDown(Input.Key.Right) and not flipActive then
		flipActive = true
		flipDirection = 1
		flipAxis = "roll"
		flipTimer = 0
	end

	local currentFlipOffset = 0
	if flipActive then
		flipTimer = flipTimer + dt
		local progress = flipTimer / flipDuration
		if progress >= 1 then
			progress = 1
			flipActive = false
		end
		currentFlipOffset = progress * 360 * flipDirection
	end

	camera.fieldOfView -= Input.getAnalog(Input.Key.MouseWheelAxis) * Inputs.zoomSpeedKb
	if Input.getKey(Inputs.zoomInGp) then
		camera.fieldOfView -= Inputs.zoomSpeedGp
	elseif Input.getKey(Inputs.zoomOutGp) then
		camera.fieldOfView += Inputs.zoomSpeedGp
	end

	camera.fieldOfView = math.clamp(camera.fieldOfView, Inputs.minFov, Inputs.maxFov)

	local input = Vec3.zeroVector
	if Input.getKey(Inputs.forwardKey) then
		if useLocalMovementAxes then
			input += forward
		else
			input += gravityForward
		end
	end
	if Input.getKey(Inputs.backwardKey) then
		if useLocalMovementAxes then
			input -= forward
		else
			input -= gravityForward
		end
	end
	if Input.getKey(Inputs.rightKey) then
		input += right
	end
	if Input.getKey(Inputs.leftKey) then
		input -= right
	end
	if Input.getKey(Inputs.upKey) then
		if useLocalMovementAxes then
			input += up
		else
			input += currentGravityDirection
		end
	end
	if Input.getKey(Inputs.downKey) then
		if useLocalMovementAxes then
			input -= up
		else
			input -= currentGravityDirection
		end
	end

	input += right * Input.getAnalog(Input.Gamepad.LeftX)
	input += forward * Input.getAnalog(Input.Gamepad.LeftY)
	input += up * Input.getAnalog(Input.Gamepad.RightTriggerAxis)
	input -= up * Input.getAnalog(Input.Gamepad.LeftTriggerAxis)

	if Input.getKeyDown(Input.Key.MiddleMouseButton) or Input.getKeyDown(Inputs.resetRollGp) then
		Inputs.rotEuler.x = 0
		Inputs.lookInputTarget.x = 0
	end

	local adjustedRotSpeed = Inputs.fovRotSpeedMultiplier * (camera.fieldOfView - 90) / 90 + Inputs.rotSpeed
	local adjustedMouseSensitivity = Inputs.fovRotSpeedMultiplier * (camera.fieldOfView - 90) / 90 + mouseSensitivity
	local adjustedLookSmoothness = 1 - (1 - Inputs.lookSmoothness) ^ 3
	local lookInputTargetDelta = Vec3.zeroVector

	local mouse = Input.getMouseDelta()
	local rollAngle = -Inputs.rotEuler.x * math.pi / 180.0
	if mouse and mouse.x then
		if Input.getKey(Inputs.rollMouseEnable) then
			lookInputTargetDelta.x += mouse.x * mouseSensitivity / 2.0
		else
			lookInputTargetDelta.z += mouse.x * adjustedMouseSensitivity
			lookInputTargetDelta.y += mouse.y * adjustedMouseSensitivity
		end
	end

	if Input.getKey(Inputs.rollRightGp) then
		lookInputTargetDelta.x += Inputs.rotSpeed * dt / 2
	elseif Input.getKey(Inputs.rollLeftGp) then
		lookInputTargetDelta.x -= Inputs.rotSpeed * dt / 2
	end
	lookInputTargetDelta.z += Input.getAnalog(Input.Gamepad.RightX) * adjustedRotSpeed * dt
	lookInputTargetDelta.y += Input.getAnalog(Input.Gamepad.RightY) * adjustedRotSpeed * dt

	local rollAdjustedInput = Vec3.new(
		lookInputTargetDelta.x,
		lookInputTargetDelta.y * math.cos(rollAngle) + lookInputTargetDelta.z * math.sin(rollAngle),
		lookInputTargetDelta.z * math.cos(rollAngle) - lookInputTargetDelta.y * math.sin(rollAngle)
	)
	Inputs.lookInputTarget += rollAdjustedInput
	local nextLookDiff = Inputs.lookInputTarget * math.min((1 - adjustedLookSmoothness) * dt * 60, 1)

	if Inputs.alignToGravity then
		if gravityChaser ~= gravityTarget and (insideGravityRegion or gravity.strength ~= 0) then
			local inputTotal = nextLookDiff:length()
			local nextGravityChaser = Quat.slerp(
				gravityChaser,
				gravityTarget,
				(inputTotal * Inputs.gravityChaseSpeed + Inputs.gravitySlowChaseSpeed) * dt
			)
			local nextRotation = nextGravityChaser:inverse()
				* Quat.fromXZ(forward, nextGravityChaser:rotateVector(Vec3.new(0, 0, 1)))
			Inputs.rotEuler = nextRotation:euler() + Vec3.new(Inputs.rotEuler.x, 0, 0)
			gravityChaser = nextGravityChaser
		end
	end
	local configuredAlignToGravityKey = enableAlignToGravityKey and parseKeyStr(alignToGravityKeyStr) or nil
	if enableAlignToGravityKey and configuredAlignToGravityKey and Input.getKeyDown(configuredAlignToGravityKey) then
		snapToGravity()
	end

	Inputs.rotEuler += nextLookDiff
	Inputs.lookInputTarget -= nextLookDiff

	if Inputs.rotEuler.y > 89.9 then
		Inputs.rotEuler.y = 89.9
	end
	if Inputs.rotEuler.y < -89.9 then
		Inputs.rotEuler.y = -89.9
	end

	if
		Input.getKeyUp(Inputs.rollMouseEnable)
		or Input.getKeyUp(Inputs.rollRightGp)
		or Input.getKeyUp(Inputs.rollLeftGp)
	then
		local clampedRoll = math.abs(Inputs.rotEuler.x) % 360
		if clampedRoll <= Inputs.rollResetTolerance then
			Inputs.rotEuler.x = 0
			Inputs.lookInputTarget.x = 0
		end
	end

	local movement = input * moveSpeed * dt
	if collisionEnabled and movement:length() > 0.01 then
	-- yo w witherr now we have castsphere instead of castray which was super ugly
		local hit = camera:castSphere(
			camera.position,
			camera.position + movement,
			collisionRadius
		)
		if hit.successful then
			movement -= hit.normal * movement:dot(hit.normal)
		end
	end
	camera.position += movement
	camera.rotation = gravityChaser
		* Quat.fromEuler(
			-- Don't question it. Putting it into brackets was the best weay to do it and if you complain with that you're getting BAANNED
			Inputs.rotEuler.x + (flipAxis == "roll" and currentFlipOffset or 0),
			Inputs.rotEuler.y + (flipAxis == "pitch" and currentFlipOffset or 0),
			Inputs.rotEuler.z
		)
	local gameData = getGameData()
	if gameData and gameData.spectators then
		spectatorList = gameData.spectators
	else
		spectatorList = {}
	end

	local selectedSpectator = nil
	if selectedSpectatorName ~= "" then
		for _, spec in ipairs(spectatorList) do
			local name = spec.playerName or ("Spectator #" .. spec.playerId)
			if name == selectedSpectatorName then
				selectedSpectator = spec
				break
			end
		end
	end

	if followSpectatorEnabled and selectedSpectator then
		local targetPos = selectedSpectator.transform.position
		local targetRot = selectedSpectator.transform.rotation
		camera.position = targetPos
		camera.rotation = targetRot
		Inputs.rotEuler = camera.rotation:euler()
	end
end

function onMessageReceived(message)
	if message.messageType == "setTransform" then
		goToLocation({
			position = message.position,
			rotation = message.rotation,
			fieldOfView = message.fieldOfView,
		})
	elseif message.messageType == "lookAt" then
		camera:lookAt(message.target, message.upVector)
		Inputs.rotEuler = camera.rotation:euler()
	end
end