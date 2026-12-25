local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer

local LIB_URL = "https://raw.githubusercontent.com/obscuravs/Window/refs/heads/main/obscura.lua"
local LOGO_URL = "https://raw.githubusercontent.com/obscuravs/Window/refs/heads/main/logo.png"
local DISCORD_LINK = "https://discord.gg/3Eyam42gNQ"
local DISCORD_IMAGE = "rbxthumb://type=Asset&id=114452675067716&w=420&h=420"

local HITBOX_COLOR = Color3.fromRGB(18, 38, 105)
local HITBOX_TRANSPARENCY = 0.6
local ESP_FILL_COLOR = Color3.fromRGB(70, 110, 200)
local ESP_OUTLINE_COLOR = Color3.fromRGB(135, 170, 240)
local ESP_FILL_TRANSPARENCY = 0.75
local ESP_OUTLINE_TRANSPARENCY = 0.2

local source = game:HttpGet(LIB_URL)
for spanish, english in pairs({
	["Minimizar"] = "Minimize", ["Maximizar"] = "Maximize", ["Cerrar"] = "Close",
	["Cancelar"] = "Cancel", ["¿Deseas cerrar la interfaz?"] = "Do you want to close the interface?",
	["Amigos"] = "Friends", ["Seguidores"] = "Followers", ["Siguiendo"] = "Following",
	["No se pudo cargar"] = "Could not load",
}) do
	local pattern = ('"' .. spanish .. '"'):gsub("%p", "%%%0")
	source = source:gsub(pattern, '"' .. english .. '"')
end
local Library = loadstring(source)()

local Session = {}
function Session.Connect(signal, callback)
	return signal:Connect(callback)
end
function Session.Spawn(callback, ...)
	return task.spawn(callback, ...)
end

local hitboxEnabled, hitboxInvisible, hitboxSize = false, false, 32.5

local ADMIN_NAMES = { lobos2346 = true }
local rosterSnapshot, rosterInGame, rosterTime = {}, false, -math.huge

local function refreshRoster()
	if os.clock() - rosterTime < 0.2 then
		return rosterSnapshot
	end
	rosterTime = os.clock()
	local gui = player:FindFirstChild("PlayerGui")
	local main = gui and gui:FindFirstChild("Main")
	local frame = main and main:FindFirstChild("MainGameFrame")
	local score = frame and frame:FindFirstChild("IngameScore")
	local snapshot = {}
	for folderName, team in pairs({ TeamRed = "Red", TeamBlue = "Blue" }) do
		local folder = score and score:FindFirstChild(folderName)
		if folder then
			for _, entry in ipairs(folder:GetChildren()) do
				if entry:IsA("GuiObject") then
					snapshot[string.lower(entry.Name)] = team
				end
			end
		end
	end
	rosterSnapshot = snapshot
	rosterInGame = snapshot[string.lower(player.Name)] ~= nil
	return snapshot
end

local function isInSameGame(other)
	local roster = refreshRoster()
	if not rosterInGame or not roster[string.lower(other.Name)] then
		return false
	end
	local myGame, theirGame = player:GetAttribute("Game"), other:GetAttribute("Game")
	if theirGame ~= nil and theirGame ~= "" and myGame ~= theirGame then
		return false
	end
	local myMatch, theirMatch = player:GetAttribute("MatchId"), other:GetAttribute("MatchId")
	if myMatch ~= nil and myMatch ~= "" and theirMatch ~= nil and theirMatch ~= "" and myMatch ~= theirMatch then
		return false
	end
	return true
end

local function resolveTeam(target)
	local roster = refreshRoster()
	local team = roster[string.lower(target.Name)] or roster[string.lower(target.DisplayName)]
	if team then return team end
	local attribute = target:GetAttribute("Team") or target:GetAttribute("team")
	if attribute ~= nil and tostring(attribute) ~= "" then
		return tostring(attribute)
	end
	if target.Team then return target.Team.Name end
	local color = target.TeamColor
	if color and color.Name ~= "White" and color.Name ~= "Medium stone grey" then
		return "Color:" .. color.Name
	end
	return nil
end

local function isTarget(other)
	if not other or other == player or other.Parent ~= Players or not other.Character then
		return false
	end
	if ADMIN_NAMES[string.lower(other.Name)] or not isInSameGame(other) then
		return false
	end
	local humanoid = other.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health < 99 then
		return false
	end
	local myTeam, theirTeam = resolveTeam(player), resolveTeam(other)
	if myTeam ~= nil and theirTeam ~= nil then
		return myTeam ~= theirTeam
	end
	return true
end

local function isTeammate(other)
	local humanoid = other.Character and other.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 or not isInSameGame(other) then
		return false
	end
	local myTeam = resolveTeam(player)
	return myTeam ~= nil and myTeam == resolveTeam(other)
end

local function isInMatch()
	if not player.Character then return false end
	refreshRoster()
	return rosterInGame
end

local Window = Library:CreateWindow({
	Author = "By 7.dui, sanoxx",
	FloatBackground = LOGO_URL,
	FloatTransparency = 0,
	Systems = false,
})

Library.LoadImageId(LOGO_URL, function()
	local root = gethui and gethui() or game:GetService("CoreGui")
	local gui = root:FindFirstChild("ObscuraUI")
	local floating = gui and gui:FindFirstChildOfClass("ImageButton")
	if not floating then return end
	for _, child in ipairs(floating:GetChildren()) do
		if child:IsA("ImageLabel") or child:IsA("TextLabel") then
			child.Visible = false
		end
	end
end)

local MainTab = Window:Tab({ Title = "Main Combat", Icon = "swords" })
local ExtraTab = Window:Tab({ Title = "Extra Scripts", Icon = "square-code" })
local CreatorsTab = Window:Tab({ Title = "Creators", Icon = "crown" })

local Profile = MainTab:SubTab("Home")
local Esp = MainTab:SubTab("Visual")
local Hitbox = MainTab:SubTab("Hitbox")
local Invisible = MainTab:SubTab("Invisible")
local Movement = MainTab:SubTab("Cheats")
local Developers = CreatorsTab:SubTab("View Creators")
local Graphics = ExtraTab:SubTab("Graphics")

Profile:Section({ Title = "Information", Icon = "user" })
local GAME_IMAGE = "rbxthumb://type=GameIcon&id=" .. game.GameId .. "&w=420&h=420"
Profile:Image({ Image = GAME_IMAGE, AspectRatio = 3 })
local gameName = Profile:Note({ Title = "Game Name", Text = "Loading..." })
Profile:Label({ Title = "Place ID", Value = tostring(game.PlaceId) })
local playerCount = Profile:Label({ Title = "Players", Value = "..." })

local executor = "Unknown"
pcall(function()
	local identify = identifyexecutor or getexecutorname
	local name = identify()
	if name then executor = tostring(name) end
end)
Profile:Label({ Title = "Executor", Value = executor })
local localTime = Profile:Label({ Title = "Local Time", Value = os.date("%I:%M:%S %p") })

Profile:Section({ Title = "Discord", Icon = "message-circle" })
Profile:Image({ Image = DISCORD_IMAGE, AspectRatio = 3 })
for _, object in ipairs(Profile.scroll:GetDescendants()) do
	if object:IsA("ImageLabel") and (object.Image == DISCORD_IMAGE or object.Image == GAME_IMAGE) then
		object.ScaleType = Enum.ScaleType.Fit
		object.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
		object.BackgroundTransparency = 0
	end
end
Profile:Button({
	Title = "discord.gg/3Eyam42gNQ",
	Text = "Copy",
	Callback = function()
		local copy = setclipboard or toclipboard
		local ok = copy ~= nil and pcall(copy, DISCORD_LINK)
		Window:Notify({
			Title = ok and "Link copied" or "Could not copy",
			Content = "discord.gg/3Eyam42gNQ",
			Type = ok and "success" or "warning",
			Duration = 3,
		})
	end,
})

local developersBody = Developers:Section({ Title = "Developers", Icon = "users" }):_body()
local row = Instance.new("Frame")
row.Size = UDim2.new(1, 0, 0, 172)
row.BackgroundTransparency = 1
row.LayoutOrder = 1
row.Parent = developersBody

local function text(parent, value, y, height, size, font, color)
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(4, y)
	label.Size = UDim2.new(1, -8, 0, height)
	label.BackgroundTransparency = 1
	label.Font = font
	label.Text = value
	label.TextSize = size
	label.TextColor3 = color
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	label.Parent = parent
end

local function developer(side, name, role, url)
	local card = Instance.new("Frame")
	card.Position = UDim2.fromScale(side, 0)
	card.Size = UDim2.fromScale(0.5, 1)
	card.BackgroundTransparency = 1
	card.Parent = row

	local photo = Instance.new("ImageLabel")
	photo.AnchorPoint = Vector2.new(0.5, 0)
	photo.Position = UDim2.fromScale(0.5, 0)
	photo.Size = UDim2.fromOffset(110, 110)
	photo.BackgroundColor3 = Color3.fromRGB(32, 32, 35)
	photo.BorderSizePixel = 0
	photo.ScaleType = Enum.ScaleType.Crop
	photo.Parent = card
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = photo

	text(card, name, 116, 18, 14, Enum.Font.GothamBold, Color3.fromRGB(236, 237, 239))
	text(card, role, 136, 30, 12, Enum.Font.Gotham, Color3.fromRGB(162, 163, 168))

	Library.LoadImageId(url, function(id)
		photo.Image = id
	end)
end

developer(0, "7.dui", "Developer Obscura ae", "https://raw.githubusercontent.com/obscuravs/Window/refs/heads/main/fondo.png")
developer(0.5, "sanoxx", "Fundador de obscura ae", "https://raw.githubusercontent.com/sanoxk/obscura-ae/refs/heads/main/file_00000000bbf891f58be5409df1498cd6.webp")

local originals = setmetatable({}, { __mode = "k" })

local function restoreHitbox(part)
	local o = originals[part]
	if not o then return end
	originals[part] = nil
	if part.Parent then
		part.Size, part.Transparency, part.Color = o.Size, o.Transparency, o.Color
		part.CanCollide, part.Massless = o.CanCollide, o.Massless
	end
end

local function clearHitboxes()
	for part in pairs(originals) do
		restoreHitbox(part)
	end
end

local function updateHitboxes()
	if not hitboxEnabled or not isInMatch() then
		clearHitboxes()
		return
	end
	local size = Vector3.new(hitboxSize, hitboxSize, hitboxSize)
	local transparency = hitboxInvisible and 1 or HITBOX_TRANSPARENCY
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local character = other.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root then
				if isTarget(other) then
					originals[root] = originals[root] or {
						Size = root.Size, Transparency = root.Transparency, Color = root.Color,
						CanCollide = root.CanCollide, Massless = root.Massless,
					}
					root.Size, root.Transparency, root.Color = size, transparency, HITBOX_COLOR
					root.CanCollide = false
				else
					restoreHitbox(root)
				end
			end
		end
	end
end

RunService.Stepped:Connect(function()
	for part in pairs(originals) do
		if part.Parent and part.CanCollide then
			part.CanCollide = false
		end
	end
end)

Hitbox:Section({ Title = "Hitbox", Icon = "target" })
Hitbox:Toggle({
	Title = "Hitbox Expander",
	Value = false,
	Callback = function(value)
		hitboxEnabled = value == true
		if not hitboxEnabled then clearHitboxes() end
	end,
})
Hitbox:Toggle({
	Title = "Hitbox Invisible",
	Value = false,
	Callback = function(value)
		hitboxInvisible = value == true
	end,
})
Hitbox:Slider({
	Title = "Hitbox Size",
	Min = 1, Max = 40, Step = 0.5,
	Value = hitboxSize,
	Flag = "Hitbox/Tamano",
	Callback = function(value)
		hitboxSize = tonumber(value) or hitboxSize
	end,
})

local TEAM_COLOR = Color3.fromRGB(0, 255, 90)
local LINE_COLOR = Color3.fromRGB(135, 170, 240)
local LINE_THICKNESS = 2

local espGui = Instance.new("ScreenGui")
espGui.Name = "ObscuraESP"
espGui.IgnoreGuiInset = true
espGui.ResetOnSpawn = false
espGui.DisplayOrder = 998
espGui.Parent = gethui and gethui() or game:GetService("CoreGui")

local espStops = {}

local function enemyTargets()
	local list = {}
	if isInMatch() then
		for _, other in ipairs(Players:GetPlayers()) do
			if isTarget(other) then list[other] = other.Character end
		end
	end
	return list
end

local function teamTargets()
	local list = {}
	if isInMatch() then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and isTeammate(other) then list[other] = other.Character end
		end
	end
	return list
end

local function addEsp(title, getTargets, create, draw, destroy)
	local objects, connection = {}, nil
	local function clear()
		for other, object in pairs(objects) do
			destroy(object)
			objects[other] = nil
		end
	end
	local function stop()
		if connection then
			connection:Disconnect()
			connection = nil
		end
		clear()
	end
	espStops[#espStops + 1] = stop
	Esp:Toggle({
		Title = title,
		Value = false,
		Callback = function(value)
			stop()
			if value ~= true then return end
			connection = RunService.RenderStepped:Connect(function()
				local targets = getTargets()
				for other, object in pairs(objects) do
					if not targets[other] then
						destroy(object)
						objects[other] = nil
					end
				end
				for other, character in pairs(targets) do
					objects[other] = objects[other] or create()
					draw(objects[other], character)
				end
			end)
		end,
	})
end

local function newHighlight(fill, outline)
	return function()
		local highlight = Instance.new("Highlight")
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.FillColor = fill
		highlight.OutlineColor = outline
		highlight.FillTransparency = ESP_FILL_TRANSPARENCY
		highlight.OutlineTransparency = ESP_OUTLINE_TRANSPARENCY
		highlight.Parent = espGui
		return highlight
	end
end
local function drawHighlight(highlight, character)
	highlight.Adornee = character
end
local function destroyHighlight(highlight)
	highlight:Destroy()
end

local function newLines()
	local folder = Instance.new("Folder")
	folder.Parent = espGui
	return { folder = folder, lines = {} }
end
local function destroyLines(object)
	object.folder:Destroy()
end
local function hideLines(object)
	for _, line in pairs(object.lines) do
		line.Visible = false
	end
end
local function setLine(object, key, from, to)
	local camera = workspace.CurrentCamera
	local a, b = camera:WorldToViewportPoint(from), camera:WorldToViewportPoint(to)
	if a.Z <= 0 or b.Z <= 0 then return end
	local line = object.lines[key]
	if not line then
		line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.BorderSizePixel = 0
		line.BackgroundColor3 = LINE_COLOR
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Transparency = 0.5
		stroke.Parent = line
		line.Parent = object.folder
		object.lines[key] = line
	end
	local start, finish = Vector2.new(a.X, a.Y), Vector2.new(b.X, b.Y)
	local delta, middle = finish - start, (start + finish) / 2
	line.Position = UDim2.fromOffset(middle.X, middle.Y)
	line.Size = UDim2.fromOffset(delta.Magnitude, LINE_THICKNESS)
	line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
	line.Visible = true
end

local BOX_EDGES = {
	{ 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 }, { 1, 3 }, { 2, 4 },
	{ 5, 7 }, { 6, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
}
local BOX_SIZE, BOX_OFFSET = Vector3.new(4, 5.5, 2), Vector3.new(0, -0.25, 0)
local function drawBox(object, character)
	hideLines(object)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local corners = {}
	for x = -1, 1, 2 do
		for y = -1, 1, 2 do
			for z = -1, 1, 2 do
				corners[#corners + 1] = root.CFrame:PointToWorldSpace(BOX_OFFSET + BOX_SIZE / 2 * Vector3.new(x, y, z))
			end
		end
	end
	for i, edge in ipairs(BOX_EDGES) do
		setLine(object, i, corners[edge[1]], corners[edge[2]])
	end
end

local R15_BONES = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
	{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
	{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}
local function drawSkeleton(object, character)
	hideLines(object)
	local bones = character:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
	for i, bone in ipairs(bones) do
		local a, b = character:FindFirstChild(bone[1]), character:FindFirstChild(bone[2])
		if a and b then
			setLine(object, i, a.Position, b.Position)
		end
	end
end

Esp:Section({ Title = "Enemy ESP", Icon = "eye" })
addEsp("Enemy ESP", enemyTargets, newHighlight(ESP_FILL_COLOR, ESP_OUTLINE_COLOR), drawHighlight, destroyHighlight)
addEsp("3D Box", enemyTargets, newLines, drawBox, destroyLines)
addEsp("Skeleton", enemyTargets, newLines, drawSkeleton, destroyLines)
Esp:Section({ Title = "Team ESP", Icon = "users" })
addEsp("Teammate ESP", teamTargets, newHighlight(TEAM_COLOR, TEAM_COLOR), drawHighlight, destroyHighlight)

local obscuraSetInvisibleWorker, obscuraInvisRestore

local function getCharacterParts()
	local character = player.Character
	if not character then return nil, nil end
	return character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
end

local jumpPower, jumpSmooth = 45, 14
local jumpRequested, verticalVelocity = false, 0
local jumpMovementConnection, jumpRequestConnection

local function setInfiniteJump(enabled)
	if jumpMovementConnection then jumpMovementConnection:Disconnect() jumpMovementConnection = nil end
	if jumpRequestConnection then jumpRequestConnection:Disconnect() jumpRequestConnection = nil end
	jumpRequested, verticalVelocity = false, 0
	if not enabled then return end

	jumpRequestConnection = UserInputService.JumpRequest:Connect(function()
		jumpRequested = true
	end)
	jumpMovementConnection = RunService.Stepped:Connect(function(_, dt)
		local humanoid, root = getCharacterParts()
		if not humanoid or not root or humanoid.Health <= 0 then return end

		local holdingJump = UserInputService:IsKeyDown(Enum.KeyCode.Space) or humanoid.Jump
		if jumpRequested and not holdingJump then
			jumpRequested = false
		end

		local target = jumpRequested and jumpPower or 0
		verticalVelocity += (target - verticalVelocity) * (1 - math.exp(-jumpSmooth * dt))

		if verticalVelocity > 0.5 then
			root.CFrame += Vector3.new(0, verticalVelocity * dt, 0)
			local velocity = root.AssemblyLinearVelocity
			if velocity.Y < 0 then
				root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z)
			end
		end
	end)
end

player.CharacterAdded:Connect(function()
	jumpRequested, verticalVelocity = false, 0
end)

local SPEED, MAX_VALUE, MAX_DT, FIXED_DT = 28.7, 45, 0.1, 1 / 120
local SPEED_ACCEL, SPEED_BRAKE, SPEED_DT = 16, 22, 1 / 350
local speedConn, noclipStepConn, flyConn
local speedVel = Vector3.zero
local noclipSaved = setmetatable({}, { __mode = "k" })
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true

local movementRemote
task.spawn(function()
	movementRemote = ReplicatedStorage:WaitForChild("MovementState", 3)
end)
local function notify(kind, on)
	if movementRemote then
		movementRemote:FireServer(kind, on)
	end
end

local function makeAccumulator(fn, step)
	step = step or FIXED_DT
	local maxSteps = math.floor(MAX_DT / step) + 1
	local acc = 0
	return function(dt)
		acc = math.min(acc + dt, MAX_DT)
		local n = 0
		while acc >= step and n < maxSteps do
			acc = acc - step
			n = n + 1
			fn(step)
		end
	end
end

local function getChar()
	local c = player.Character
	if not c then
		return
	end

	return c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function getChar()
	local c = player.Character
	if not c then
		return
	end

	return c:FindFirstChildOfClass("Humanoid"), c:FindFirstChild("HumanoidRootPart")
end

local function slideStep(root, step)
	local len = step.Magnitude
	if len < 0.0001 then
		return step
	end

	wallParams.FilterDescendantsInstances = { root.Parent }
	local hit = workspace:Raycast(root.Position, step.Unit * (len + 1.6), wallParams)
	if hit and hit.Normal.Y < 0.7 then
		local into = step:Dot(hit.Normal)
		if into < 0 then
			return step - hit.Normal * into
		end
	end

	return step
end

local function SetSpeed(state)
	if speedConn then
		speedConn:Disconnect()
		speedConn = nil
	end

	speedVel = Vector3.zero
	if not state then
		return
	end

	local tick = makeAccumulator(function(dt)
		local hum, root = getChar()
		if not hum or not root or hum.Health <= 0 or flyConn or hum.Sit then
			speedVel = Vector3.zero
			return
		end

		local extra = math.max(SPEED - hum.WalkSpeed, 0)
		local target = hum.MoveDirection * extra
		local moving = target.Magnitude > 0.01
		local rate = moving and SPEED_ACCEL or SPEED_BRAKE
		speedVel = speedVel:Lerp(target, 1 - math.exp(-rate * dt))
		if speedVel.Magnitude < 0.05 then
			if not moving then
				speedVel = Vector3.zero
			end

			return
		end

		root.CFrame = root.CFrame + slideStep(root, speedVel * dt)
	end, SPEED_DT)
	speedConn = Session.Connect(RunService.Stepped, function(_, dt)
		if obscuraInvisRestore then
			obscuraInvisRestore()
		end
		tick(dt)
	end)
end

local function restoreNoclipCollisions()
	for part, value in pairs(noclipSaved) do
		if part.Parent then
			pcall(function()
				part.CanCollide = value
			end)
		end

		noclipSaved[part] = nil
	end
end

local function SetNoclip(state)
	if noclipStepConn then
		noclipStepConn:Disconnect()
		noclipStepConn = nil
	end

	restoreNoclipCollisions()
	if not state then
		return
	end

	local noclipCache, noclipCacheChar, noclipCacheTime = {}, nil, 0
	noclipStepConn = Session.Connect(RunService.Stepped, function()
		local char = player.Character
		if not char then
			return
		end

		local now = os.clock()
		if char ~= noclipCacheChar or now - noclipCacheTime >= 1 then
			noclipCacheChar = char
			noclipCacheTime = now
			table.clear(noclipCache)
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") then
					noclipCache[#noclipCache + 1] = part
				end
			end
		end

		for _, part in ipairs(noclipCache) do
			if part.Parent and part.CanCollide then
				if noclipSaved[part] == nil then
					noclipSaved[part] = true
				end

				part.CanCollide = false
			end
		end
	end)
end

Movement:Section({ Title = "Speed", Icon = "zap" })
Movement:Toggle({
	Title = "Speed",
	Value = false,
	Callback = function(state)
		SetSpeed(state)
		notify("Speed", state)
	end,
})
Movement:Slider({
	Title = "Speed adjust",
	Min = 0, Max = MAX_VALUE, Step = 1,
	Value = 29,
	Callback = function(value)
		SPEED = math.clamp(tonumber(value) or SPEED, 0, MAX_VALUE)
	end,
})
Movement:Section({ Title = "Movement", Icon = "move" })
Movement:Toggle({
	Title = "Infinite Jump",
	Value = false,
	Callback = function(state)
		setInfiniteJump(state)
		notify("Jump", state)
	end,
})
Movement:Section({ Title = "Collision", Icon = "shield" })
Movement:Toggle({ Title = "Noclip", Value = false, Callback = SetNoclip })

local INVIS_HEIGHT = 380
local HttpService = game:GetService("HttpService")
function Session.Bind(name, priority, callback)
	RunService:BindToRenderStep(name, priority, callback)
end
function Session.Unbind(name)
	RunService:UnbindFromRenderStep(name)
end
local obscuraInvisSettleUntil = 0

do
	local invisState = {
		Enabled = false,
		Session = 0,
		Character = nil,
		Root = nil,
		Humanoid = nil,
		Pending = nil,
		OriginalTransparency = {},
		HeartbeatConnection = nil,
		SteppedConnection = nil,
		DescendantConnection = nil,
		CharacterAddedConnection = nil,
		CharacterRemovingConnection = nil,
		RenderBound = false
	}
	local invisRenderName = "ObscuraVisibilityRestore_" .. HttpService:GenerateGUID(false)

	local function isAlive(character)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.Health > 0
	end

	local function restorePosition()
		local pending = invisState.Pending
		invisState.Pending = nil
		if not pending then
			return
		end

		if pending.Root.Parent then
			pending.Root.CFrame = pending.CFrame
		end

		if pending.Humanoid.Parent then
			pending.Humanoid.CameraOffset = pending.CameraOffset
		end
	end

	local function modifyPart(part)
		if not part:IsA("BasePart") or part.Transparency ~= 0 then
			return
		end

		local original = invisState.OriginalTransparency
		if original[part] ~= nil then
			return
		end

		original[part] = part.Transparency
		part.Transparency = 0.5
	end

	local function restoreTransparency()
		if invisState.DescendantConnection then
			invisState.DescendantConnection:Disconnect()
			invisState.DescendantConnection = nil
		end

		for part, transparency in pairs(invisState.OriginalTransparency) do
			if part.Parent and part.Transparency == 0.5 then
				part.Transparency = transparency
			end

			invisState.OriginalTransparency[part] = nil
		end
	end

	local function stopCharacter()
		if invisState.HeartbeatConnection then
			invisState.HeartbeatConnection:Disconnect()
			invisState.HeartbeatConnection = nil
		end

		if invisState.SteppedConnection then
			invisState.SteppedConnection:Disconnect()
			invisState.SteppedConnection = nil
		end

		if invisState.RenderBound then
			pcall(function()
				Session.Unbind(invisRenderName)
			end)
			invisState.RenderBound = false
		end

		restorePosition()
		restoreTransparency()
		invisState.Character = nil
		invisState.Root = nil
		invisState.Humanoid = nil
	end

	obscuraInvisRestore = restorePosition

	local function updatePosition()
		if not invisState.Enabled or invisState.Pending then
			return
		end

		local root, humanoid = invisState.Root, invisState.Humanoid
		if not root or not humanoid or not root.Parent or not humanoid.Parent
			or player.Character ~= invisState.Character or not isAlive(invisState.Character) or root.Anchored then
			return
		end

		local originalCFrame = root.CFrame
		local displacedCFrame = originalCFrame + Vector3.new(0, INVIS_HEIGHT, 0)
		invisState.Pending = {
			Root = root,
			Humanoid = humanoid,
			CFrame = originalCFrame,
			CameraOffset = humanoid.CameraOffset
		}
		root.CFrame = displacedCFrame
		humanoid.CameraOffset = displacedCFrame:ToObjectSpace(CFrame.new(originalCFrame.Position)).Position
	end

	local function bindCharacter(character, session)
		Session.Spawn(function()
			local root = character:FindFirstChild("HumanoidRootPart") or character:WaitForChild("HumanoidRootPart", 5)
			local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5)
			if not invisState.Enabled or session ~= invisState.Session or player.Character ~= character
				or not root or not humanoid or not isAlive(character) then
				return
			end

			invisState.Character = character
			invisState.Root = root
			invisState.Humanoid = humanoid
			for _, descendant in ipairs(character:GetDescendants()) do
				modifyPart(descendant)
			end

			invisState.DescendantConnection = Session.Connect(character.DescendantAdded, function(descendant)
				if invisState.Enabled and invisState.Character == character then
					modifyPart(descendant)
				end
			end)

			local ok = pcall(function()
				Session.Bind(invisRenderName, Enum.RenderPriority.Camera.Value - 1, restorePosition)
			end)
			if not ok then
				stopCharacter()
				return
			end

			invisState.RenderBound = true
			invisState.SteppedConnection = Session.Connect(RunService.Stepped, restorePosition)
			invisState.HeartbeatConnection = Session.Connect(RunService.Heartbeat, updatePosition)
		end)
	end

	obscuraSetInvisibleWorker = function(enabled)
		enabled = enabled == true
		if invisState.Enabled == enabled then
			return
		end

		invisState.Enabled = enabled
		invisState.Session += 1
		stopCharacter()
		if enabled then
			invisState.CharacterAddedConnection = Session.Connect(player.CharacterAdded, function(character)
				invisState.Session += 1
				stopCharacter()
				bindCharacter(character, invisState.Session)
			end)
			invisState.CharacterRemovingConnection = Session.Connect(player.CharacterRemoving, function(character)
				if invisState.Character == character then
					invisState.Session += 1
					stopCharacter()
				end
			end)
			if player.Character then
				bindCharacter(player.Character, invisState.Session)
			end
		else
			obscuraInvisSettleUntil = os.clock() + 0.45
			if invisState.CharacterAddedConnection then
				invisState.CharacterAddedConnection:Disconnect()
				invisState.CharacterAddedConnection = nil
			end

			if invisState.CharacterRemovingConnection then
				invisState.CharacterRemovingConnection:Disconnect()
				invisState.CharacterRemovingConnection = nil
			end
		end
	end
end

Invisible:Section({ Title = "Invisible", Icon = "ghost" })
Invisible:Toggle({ Title = "Invisible", Value = false, Callback = obscuraSetInvisibleWorker })

local stopGraphics
do
	local Lighting = game:GetService("Lighting")
	local ANIME_PROPS = {
		ClockTime = 16.4,
		Brightness = 2.2,
		ExposureCompensation = 0.05,
		Ambient = Color3.fromRGB(125, 120, 155),
		OutdoorAmbient = Color3.fromRGB(160, 160, 190),
		ColorShift_Top = Color3.fromRGB(255, 214, 180),
		ColorShift_Bottom = Color3.fromRGB(120, 140, 220),
		GlobalShadows = false,
	}
	local enabled, glow, session = false, false, 0
	local savedProps, disabledEffects, hiddenAtmospheres = {}, {}, {}
	local color, atmosphere, bloom

	local function apply()
		for name, value in pairs(ANIME_PROPS) do
			if Lighting[name] ~= value then
				Lighting[name] = value
			end
		end
		for _, child in ipairs(Lighting:GetChildren()) do
			if child:IsA("PostEffect") and child ~= color and child ~= bloom and child.Enabled then
				disabledEffects[child] = true
				child.Enabled = false
			elseif child:IsA("Atmosphere") and child ~= atmosphere then
				hiddenAtmospheres[child] = true
				child.Parent = nil
			end
		end
		bloom.Enabled = glow
	end

	stopGraphics = function()
		if not enabled then return end
		enabled = false
		session += 1
		color:Destroy()
		atmosphere:Destroy()
		bloom:Destroy()
		for name, value in pairs(savedProps) do
			Lighting[name] = value
		end
		for effect in pairs(disabledEffects) do
			effect.Enabled = true
		end
		for object in pairs(hiddenAtmospheres) do
			object.Parent = Lighting
		end
		table.clear(savedProps)
		table.clear(disabledEffects)
		table.clear(hiddenAtmospheres)
	end

	local function startGraphics()
		if enabled then return end
		enabled = true
		session += 1
		local current = session
		for name in pairs(ANIME_PROPS) do
			savedProps[name] = Lighting[name]
		end

		color = Instance.new("ColorCorrectionEffect")
		color.Saturation = 0.28
		color.Contrast = 0.12
		color.Brightness = 0.02
		color.TintColor = Color3.fromRGB(255, 246, 240)
		color.Parent = Lighting

		atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.27
		atmosphere.Offset = 0.2
		atmosphere.Color = Color3.fromRGB(188, 210, 255)
		atmosphere.Decay = Color3.fromRGB(255, 176, 190)
		atmosphere.Glare = 0.15
		atmosphere.Haze = 1.4
		atmosphere.Parent = Lighting

		bloom = Instance.new("BloomEffect")
		bloom.Intensity = 0.35
		bloom.Size = 14
		bloom.Threshold = 1.6
		bloom.Parent = Lighting

		apply()
		task.spawn(function()
			while enabled and current == session do
				task.wait(2)
				if enabled and current == session then
					apply()
				end
			end
		end)
	end

	Graphics:Section({ Title = "Anime", Icon = "palette" })
	Graphics:Toggle({
		Title = "Anime Graphics",
		Value = false,
		Callback = function(value)
			if value == true then
				startGraphics()
			else
				stopGraphics()
			end
		end,
	})
	Graphics:Toggle({
		Title = "Soft Glow",
		Value = false,
		Callback = function(value)
			glow = value == true
			if enabled then
				bloom.Enabled = glow
			end
		end,
	})
end

task.spawn(function()
	while not Window.Destroyed do
		updateHitboxes()
		task.wait(0.2)
	end
	obscuraSetInvisibleWorker(false)
	clearHitboxes()
	SetSpeed(false)
	SetNoclip(false)
	setInfiniteJump(false)
	for _, stop in ipairs(espStops) do
		stop()
	end
	espGui:Destroy()
	stopGraphics()
end)

task.spawn(function()
	local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, game.PlaceId)
	gameName:SetText(ok and info.Name or "Not available")
end)

task.spawn(function()
	while not Window.Destroyed do
		playerCount:Set(#Players:GetPlayers() .. "/" .. Players.MaxPlayers)
		localTime:Set(os.date("%I:%M:%S %p"))
		task.wait(1)
	end
end)
