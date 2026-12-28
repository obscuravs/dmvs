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

local obscuraaimState = {
	AutoShoot = false,
	AutoShootFull = false,
	AutoEquip = false,
	AutoZone = "Head",
	SilentAim = false,
	SilentPOV = false,
	ShowPOV = false,
	POVSize = 120,
	SilentZone = "Head",
}
local AIM_HITBOX_SIZE = 28
local function obscuraaimWantsHitbox()
	return obscuraaimState.AutoShootFull and obscuraaimState.AutoZone == "Invisible Hitbox"
end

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
local Aim = MainTab:SubTab("Aim")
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
	local aimHitbox = obscuraaimWantsHitbox()
	if not (hitboxEnabled or aimHitbox) or not isInMatch() then
		clearHitboxes()
		return
	end
	local size = aimHitbox and AIM_HITBOX_SIZE or hitboxSize
	local invisible = aimHitbox or hitboxInvisible
	local sizeVector = Vector3.new(size, size, size)
	local transparency = invisible and 1 or HITBOX_TRANSPARENCY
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
					root.Size, root.Transparency, root.Color = sizeVector, transparency, HITBOX_COLOR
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

do
	local env = (getgenv and getgenv()) or _G
	if env.__ObscuraAimCleanup then
		pcall(env.__ObscuraAimCleanup)
	end

	local SAFE_ZONES = {
		{ Center = Vector3.new(-320.5, 280.82, 16), Radius = 500 },
		{ Center = Vector3.new(1564.14, -155.45, 40.04), Radius = 300 },
	}
	local AUTO_ZONES = { "Head", "Torso", "Full Body", "Invisible Hitbox" }
	local SILENT_ZONES = { "Head", "Torso", "Full Body" }
	local POV_COLORS = {
		Color3.fromRGB(60, 50, 90), Color3.fromRGB(201, 178, 255), Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(155, 109, 255), Color3.fromRGB(60, 50, 90),
	}

	local function inLobby()
		local character = player.Character
		if not character then
			return true
		end
		if character:FindFirstChildOfClass("ForceField") then
			return true
		end
		if player.Team then
			local name = player.Team.Name:lower()
			if name:find("lobby") or name:find("spectat") or name:find("espectador") or name:find("menu") or name:find("dead") then
				return true
			end
		end
		local root = character:FindFirstChild("HumanoidRootPart")
		if root then
			for _, zone in ipairs(SAFE_ZONES) do
				if (root.Position - zone.Center).Magnitude <= zone.Radius then
					return true
				end
			end
		end
		return false
	end

	local function enemyValid(other)
		if not isTarget(other) then
			return false
		end
		return not other.Character:FindFirstChildOfClass("ForceField")
	end

	local function validTarget(target)
		if typeof(target) ~= "Instance" or not target:IsA("BasePart") or not target.Parent then
			return false
		end
		local character = target:FindFirstAncestorOfClass("Model")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.Health > 0
	end

	local stablePositions = setmetatable({}, { __mode = "k" })
	local function stablePosition(part)
		local position = part.Position
		local now = os.clock()
		local entry = stablePositions[part]
		if entry and (position - entry.Position).Magnitude > 150 and now - entry.Time < 1 then
			return entry.Position
		end
		stablePositions[part] = { Position = position, Time = now }
		return position
	end

	local function isPistol(tool)
		if not tool or not tool:IsA("Tool") then
			return false
		end
		local beam = tool:FindFirstChild("showBeam")
		return beam ~= nil and beam:IsA("RemoteEvent")
	end

	local function isKnife(tool)
		if not tool or not tool:IsA("Tool") then
			return false
		end
		if tool:FindFirstChild("Slash") or tool:FindFirstChild("SlashStart") then
			return true
		end
		local name = tool.Name:lower()
		return name:find("knife", 1, true) ~= nil or name:find("cuchillo", 1, true) ~= nil or name:find("dagger", 1, true) ~= nil
	end

	local aimTargets = { Auto = nil, Silent = nil }
	local autoFireUntil = 0
	local autoAimPoint, autoAimPart, autoAimTime = nil, nil, 0

	local function clearAimTargets()
		aimTargets.Auto = nil
		aimTargets.Silent = nil
		autoFireUntil = 0
		autoAimPoint, autoAimPart = nil, nil
	end

	local function obscuraaimSetTarget(source, target)
		aimTargets[source] = validTarget(target) and target or nil
	end

	local function obscuraaimActive()
		return obscuraaimState.AutoShoot or obscuraaimState.AutoShootFull or obscuraaimState.SilentAim or obscuraaimState.SilentPOV
	end

	local function selectedAimTarget()
		local now = os.clock()
		local autoActive = obscuraaimState.AutoShoot or obscuraaimState.AutoShootFull
		if autoActive and now <= autoFireUntil and validTarget(aimTargets.Auto) then
			return aimTargets.Auto
		end
		if (obscuraaimState.SilentAim or obscuraaimState.SilentPOV) and validTarget(aimTargets.Silent) then
			return aimTargets.Silent
		end
		if autoActive and validTarget(aimTargets.Auto) then
			return aimTargets.Auto
		end
		return nil
	end

	local mouse = player:GetMouse()
	local isMadium = false
	do
		local identify = type(getexecutorname) == "function" and getexecutorname or identifyexecutor
		if type(identify) == "function" then
			local ok, name = pcall(identify)
			isMadium = ok and tostring(name):lower():find("madium", 1, true) ~= nil or false
		end
	end

	local directCalls = {}
	pcall(function() directCalls.Raycast = workspace.Raycast end)
	pcall(function() directCalls.FindPartOnRay = workspace.FindPartOnRay end)
	pcall(function() directCalls.FindPartOnRayWithIgnoreList = workspace.FindPartOnRayWithIgnoreList end)
	pcall(function() directCalls.FindPartOnRayWithWhitelist = workspace.FindPartOnRayWithWhitelist end)

	local hooks = {
		Enabled = false,
		Metatable = nil,
		IndexHook = nil,
		NamecallHook = nil,
		OriginalIndex = nil,
		OriginalNamecall = nil,
		WasReadonly = true,
		Resolving = false,
	}

	local function shotOrigin()
		local camera = workspace.CurrentCamera
		local cameraOrigin = camera and camera.CFrame.Position
		local char = player.Character
		local head = char and char:FindFirstChild("Head")
		if cameraOrigin and head and (cameraOrigin - head.Position).Magnitude <= 1.75 then
			return cameraOrigin
		end
		local tool = char and char:FindFirstChildOfClass("Tool")
		local handle = tool and tool:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			return handle.Position
		end
		if head then
			return head.Position
		end
		return cameraOrigin
	end

	local function likelyWeaponOrigin(origin)
		if typeof(origin) ~= "Vector3" then
			return false
		end
		local camera = workspace.CurrentCamera
		if camera and (origin - camera.CFrame.Position).Magnitude <= 3 then
			return true
		end
		local char = player.Character
		if not char then
			return false
		end
		local tool = char:FindFirstChildOfClass("Tool")
		local handle = tool and tool:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") and (origin - handle.Position).Magnitude <= 18 then
			return true
		end
		local head = char:FindFirstChild("Head")
		return head ~= nil and (origin - head.Position).Magnitude <= 8
	end

	local function aimPoint()
		if not hooks.Enabled or not obscuraaimActive() or inLobby() then
			return nil
		end
		local char = player.Character
		local equipped = char and char:FindFirstChildOfClass("Tool")
		if not equipped then
			return nil
		end
		if not (isPistol(equipped) or (obscuraaimState.AutoShootFull and not isKnife(equipped))) then
			return nil
		end
		local target = selectedAimTarget()
		if not target then
			return nil
		end
		if autoAimPoint and target == autoAimPart and os.clock() - autoAimTime < 0.5 then
			return autoAimPoint, target
		end
		return stablePosition(target), target
	end

	local function obscuraaimRestoreHooks()
		hooks.Enabled = false
		local mt = hooks.Metatable
		if not mt or type(setreadonly) ~= "function" then
			return
		end
		local ok = pcall(setreadonly, mt, false)
		if not ok then
			return
		end
		pcall(function()
			if mt.__index == hooks.IndexHook then
				mt.__index = hooks.OriginalIndex
			end
			if hooks.NamecallHook and mt.__namecall == hooks.NamecallHook then
				mt.__namecall = hooks.OriginalNamecall
			end
		end)
		pcall(setreadonly, mt, hooks.WasReadonly)
		if mt.__index ~= hooks.IndexHook and (not hooks.NamecallHook or mt.__namecall ~= hooks.NamecallHook) then
			hooks.Metatable = nil
			hooks.IndexHook = nil
			hooks.NamecallHook = nil
		end
	end

	local function obscuraaimInstallHooks()
		if hooks.Metatable then
			hooks.Enabled = hooks.Metatable.__index == hooks.IndexHook
			return hooks.Enabled
		end
		if type(getrawmetatable) ~= "function" or type(setreadonly) ~= "function" then
			return false
		end
		local ok, mt = pcall(getrawmetatable, isMadium and game or mouse)
		if not ok or not mt then
			return false
		end
		local originalIndex, originalNamecall = mt.__index, mt.__namecall
		if type(originalIndex) ~= "function" and type(originalIndex) ~= "table" then
			return false
		end
		local wasReadonly = true
		if type(isreadonly) == "function" then
			local success, readonly = pcall(isreadonly, mt)
			if success and type(readonly) == "boolean" then
				wasReadonly = readonly
			end
		end
		local function lookup(self, key)
			if type(originalIndex) == "function" then
				return originalIndex(self, key)
			end
			return originalIndex[key]
		end
		local indexHook = function(self, key)
			if hooks.Enabled and self == mouse
				and (key == "Hit" or key == "Target" or key == "UnitRay" or (isMadium and key == "TargetSurface"))
				and (isMadium or type(checkcaller) ~= "function" or not checkcaller()) then
				local success, point, target = pcall(aimPoint)
				if success and point and target then
					if key == "Target" then
						return target
					end
					if key == "TargetSurface" then
						return Enum.NormalId.Front
					end
					if key == "Hit" then
						if isMadium then
							return CFrame.new(point)
						end
						local origin = shotOrigin()
						local direction = origin and point - origin
						if direction and direction.Magnitude > 0.001 then
							return CFrame.lookAt(point, point + direction.Unit)
						end
						return CFrame.new(point)
					end
					local originalRay = lookup(self, key)
					local origin = typeof(originalRay) == "Ray" and originalRay.Origin or nil
					if not origin then
						local camera = workspace.CurrentCamera
						origin = camera and camera.CFrame.Position or shotOrigin()
					end
					local direction = origin and point - origin
					if direction and direction.Magnitude > 0.001 then
						return Ray.new(origin, direction.Unit)
					end
				end
			end
			return lookup(self, key)
		end
		local namecallHook
		if not isMadium and type(originalNamecall) == "function" and type(getnamecallmethod) == "function" and type(checkcaller) == "function" then
			namecallHook = function(self, ...)
				if not hooks.Enabled or checkcaller() then
					return originalNamecall(self, ...)
				end
				if self == workspace and not hooks.Resolving then
					local method = getnamecallmethod()
					local direct = method and directCalls[method]
					if direct then
						local args = table.pack(...)
						local origin, length
						if method == "Raycast" then
							if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
								origin, length = args[1], args[2].Magnitude
							end
						elseif typeof(args[1]) == "Ray" then
							origin, length = args[1].Origin, args[1].Direction.Magnitude
						end
						if origin and length and length >= 50 and likelyWeaponOrigin(origin) then
							hooks.Resolving = true
							local success, point = pcall(aimPoint)
							hooks.Resolving = false
							if success and point then
								local toward = point - origin
								if toward.Magnitude > 0.001 then
									if method == "Raycast" then
										args[2] = toward.Unit * length
									else
										args[1] = Ray.new(origin, toward.Unit * length)
									end
								end
							end
						end
						return direct(self, table.unpack(args, 1, args.n))
					end
				end
				return originalNamecall(self, ...)
			end
		end
		local installed = false
		if pcall(setreadonly, mt, false) then
			installed = pcall(function()
				mt.__index = indexHook
				if namecallHook then
					mt.__namecall = namecallHook
				end
			end)
			if not installed then
				pcall(function()
					if mt.__index == indexHook then
						mt.__index = originalIndex
					end
					if namecallHook and mt.__namecall == namecallHook then
						mt.__namecall = originalNamecall
					end
				end)
			end
			pcall(setreadonly, mt, wasReadonly)
		end
		if not installed then
			return false
		end
		hooks.Metatable = mt
		hooks.OriginalIndex = originalIndex
		hooks.OriginalNamecall = originalNamecall
		hooks.IndexHook = indexHook
		hooks.NamecallHook = namecallHook
		hooks.WasReadonly = wasReadonly
		hooks.Enabled = true
		return true
	end

	local function preciseScan(char, params, headPos, myPos)
		local list = {}
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and enemyValid(other) then
				local root = other.Character:FindFirstChild("HumanoidRootPart")
				list[#list + 1] = {
					Character = other.Character,
					Distance = root and (root.Position - myPos).Magnitude or math.huge,
				}
			end
		end
		table.sort(list, function(a, b)
			return a.Distance < b.Distance
		end)
		local budget = 96
		local bestPart, bestDistance = nil, math.huge
		local function check(part)
			if not part or not part:IsA("BasePart") then
				return
			end
			local position = stablePosition(part)
			local shift = position - part.Position
			local distance = (position - myPos).Magnitude
			if distance >= bestDistance then
				return
			end
			local half = part.Size.Y / 2.1
			local cframe = part.CFrame
			local function visible(point)
				if budget <= 0 then
					return false
				end
				budget -= 1
				return not workspace:Raycast(headPos, point - headPos, params)
			end
			if visible(position) or visible(cframe * Vector3.new(0, half, 0) + shift) or visible(cframe * Vector3.new(0, -half, 0) + shift) then
				bestDistance = distance
				bestPart = part
			end
		end
		for _, candidate in ipairs(list) do
			if budget <= 0 then
				break
			end
			local character = candidate.Character
			if character.Parent then
				params.FilterDescendantsInstances = { char, character }
				local zone = obscuraaimState.AutoZone
				if zone == "Full Body" then
					for _, part in ipairs(character:GetChildren()) do
						if budget <= 0 then
							break
						end
						if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
							check(part)
						end
					end
				elseif zone == "Head" then
					check(character:FindFirstChild("Head"))
				else
					for _, name in ipairs({ "UpperTorso", "Torso", "HumanoidRootPart" }) do
						if budget <= 0 then
							break
						end
						check(character:FindFirstChild(name))
					end
				end
			end
		end
		return bestPart
	end

	local function fullScan(char, params, headPos, myPos)
		local zone = obscuraaimState.AutoZone
		local bestPart, bestDistance = nil, math.huge
		local hitboxPart, hitboxDistance, hitboxPoint = nil, math.huge, nil
		local function process(part)
			local position = stablePosition(part)
			local distance = (position - myPos).Magnitude
			if distance >= bestDistance then
				return
			end
			local size = part.Size
			local offsets = { Vector3.zero, Vector3.new(0, size.Y / 2.1, 0), Vector3.new(0, -size.Y / 2.1, 0) }
			for _, offset in ipairs(offsets) do
				local direction = (part.CFrame * offset) - part.Position + position - headPos
				if not workspace:Raycast(headPos, direction, params) then
					bestDistance = distance
					bestPart = part
					return
				end
			end
		end
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and enemyValid(other) then
				local enemy = other.Character
				params.FilterDescendantsInstances = { char, enemy }
				if zone == "Invisible Hitbox" then
					local root = enemy:FindFirstChild("HumanoidRootPart")
					if root then
						local half = root.Size / 2
						local relative = root.CFrame:PointToObjectSpace(headPos)
						local inside = root.Size.X >= 20 and math.abs(relative.X) < half.X and math.abs(relative.Y) < half.Y and math.abs(relative.Z) < half.Z
						if inside then
							for _, name in ipairs({ "Head", "UpperTorso", "Torso" }) do
								local part = enemy:FindFirstChild(name)
								if part and part:IsA("BasePart") then
									process(part)
								end
							end
						elseif root.Size.X >= 20 then
							local distance = (root.Position - myPos).Magnitude
							if distance < hitboxDistance then
								local cframe = root.CFrame
								local h = half - Vector3.new(0.5, 0.5, 0.5)
								local points = {
									root.Position,
									cframe * Vector3.new(h.X, 0, 0), cframe * Vector3.new(-h.X, 0, 0),
									cframe * Vector3.new(0, h.Y, 0), cframe * Vector3.new(0, -h.Y, 0),
									cframe * Vector3.new(0, 0, h.Z), cframe * Vector3.new(0, 0, -h.Z),
								}
								for _, point in ipairs(points) do
									if not workspace:Raycast(headPos, point - headPos, params) then
										hitboxDistance = distance
										hitboxPart = root
										hitboxPoint = point
										break
									end
								end
							end
						else
							process(root)
						end
					end
				elseif zone == "Full Body" then
					for _, part in ipairs(enemy:GetChildren()) do
						if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
							process(part)
						end
					end
				elseif zone == "Head" then
					local head = enemy:FindFirstChild("Head")
					if head and head:IsA("BasePart") then
						process(head)
					end
				else
					for _, name in ipairs({ "UpperTorso", "Torso", "HumanoidRootPart" }) do
						local part = enemy:FindFirstChild(name)
						if part and part:IsA("BasePart") then
							process(part)
						end
					end
				end
			end
		end
		if not bestPart and hitboxPart then
			return hitboxPart, hitboxPoint
		end
		return bestPart, nil
	end

	local function autoLoop()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		while obscuraaimState.AutoShoot or obscuraaimState.AutoShootFull do
			task.wait(0.03)
			if not (obscuraaimState.AutoShoot or obscuraaimState.AutoShootFull) then
				break
			end
			if hooks.Enabled and not inLobby() then
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local weapon = char and char:FindFirstChildOfClass("Tool")
				local usable = weapon and weapon:FindFirstChild("Handle") and (
					(obscuraaimState.AutoShootFull and not isKnife(weapon)) or (not obscuraaimState.AutoShootFull and isPistol(weapon))
				)
				if root and usable then
					local head = char:FindFirstChild("Head")
					local myPos = root.Position
					local headPos = head and head.Position or myPos
					autoAimPoint = nil
					local part, point
					if obscuraaimState.AutoShootFull then
						part, point = fullScan(char, params, headPos, myPos)
					else
						part = preciseScan(char, params, headPos, myPos)
					end
					if part then
						autoFireUntil = os.clock() + 0.35
						obscuraaimSetTarget("Auto", part)
						if point then
							autoAimPoint, autoAimPart, autoAimTime = point, part, os.clock()
						end
						pcall(function()
							weapon:Activate()
							task.delay(0.05, function()
								if weapon.Parent == char then
									weapon:Deactivate()
								end
							end)
						end)
						task.wait(0.1)
					else
						obscuraaimSetTarget("Auto", nil)
					end
				else
					obscuraaimSetTarget("Auto", nil)
				end
			end
		end
		obscuraaimSetTarget("Auto", nil)
	end

	local function silentZoneParts(enemy)
		local parts = {}
		local zone = obscuraaimState.SilentZone
		local names
		if zone == "Head" then
			names = { "Head" }
		elseif zone == "Torso" then
			names = { "UpperTorso", "Torso", "HumanoidRootPart" }
		end
		if names then
			for _, name in ipairs(names) do
				local part = enemy:FindFirstChild(name)
				if part and part:IsA("BasePart") then
					parts[#parts + 1] = part
				end
			end
		else
			for _, part in ipairs(enemy:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					parts[#parts + 1] = part
				end
			end
		end
		return parts
	end

	local function silentScan()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local camera = workspace.CurrentCamera
		if not root or not camera then
			return nil
		end
		local myPos = root.Position
		local head = char:FindFirstChild("Head")
		local headPos = head and head.Position or myPos
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local center = camera.ViewportSize / 2
		local bestPart, bestScore = nil, math.huge
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and enemyValid(other) then
				local enemy = other.Character
				params.FilterDescendantsInstances = { char, enemy }
				for _, part in ipairs(silentZoneParts(enemy)) do
					local score
					if obscuraaimState.SilentPOV then
						local screen, onScreen = camera:WorldToViewportPoint(part.Position)
						local offset = (Vector2.new(screen.X, screen.Y) - center).Magnitude
						if onScreen and offset <= obscuraaimState.POVSize then
							score = offset
						end
					elseif obscuraaimState.SilentAim then
						score = (part.Position - myPos).Magnitude
					end
					if score and score < bestScore and not workspace:Raycast(headPos, part.Position - headPos, params) then
						bestScore = score
						bestPart = part
					end
				end
			end
		end
		return bestPart
	end

	local function silentLoop()
		while obscuraaimState.SilentAim or obscuraaimState.SilentPOV do
			task.wait(0.1)
			if not (obscuraaimState.SilentAim or obscuraaimState.SilentPOV) then
				break
			end
			local ok, result = pcall(function()
				if inLobby() then
					return nil
				end
				return silentScan()
			end)
			if ok then
				obscuraaimSetTarget("Silent", result)
			else
				obscuraaimSetTarget("Silent", nil)
				warn("[Obscura] Silent Aim: " .. tostring(result))
			end
		end
		obscuraaimSetTarget("Silent", nil)
	end

	local lastShot = -math.huge
	local shotTracked = setmetatable({}, { __mode = "k" })

	local function findPistol()
		local char = player.Character
		if char then
			for _, tool in ipairs(char:GetChildren()) do
				if isPistol(tool) then
					return tool
				end
			end
		end
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack then
			for _, tool in ipairs(backpack:GetChildren()) do
				if isPistol(tool) then
					return tool
				end
			end
		end
		return nil
	end

	local function enemyVisibleFrom(origin, char)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and enemyValid(other) then
				local enemy = other.Character
				params.FilterDescendantsInstances = { char, enemy }
				local probes = 0
				for _, name in ipairs({ "Head", "UpperTorso", "Torso", "HumanoidRootPart", "LeftFoot", "RightFoot", "Left Leg", "Right Leg" }) do
					local part = enemy:FindFirstChild(name)
					if part and part:IsA("BasePart") then
						probes += 1
						if not workspace:Raycast(origin, part.Position - origin, params) then
							return true
						end
						if probes >= 4 then
							break
						end
					end
				end
			end
		end
		return false
	end

	local function equipLoop()
		while obscuraaimState.AutoEquip do
			task.wait(0.03)
			if not obscuraaimState.AutoEquip then
				break
			end
			local tracked = findPistol()
			if tracked and not shotTracked[tracked] then
				shotTracked[tracked] = true
				pcall(function()
					tracked.Activated:Connect(function()
						lastShot = os.clock()
					end)
				end)
			end
			if not inLobby() and isInMatch() and os.clock() - lastShot >= 2.55 then
				local char = player.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if hum and root and hum.Health > 0 then
					local head = char:FindFirstChild("Head")
					local origin = head and head.Position or root.Position
					if enemyVisibleFrom(origin, char) then
						local weapon = findPistol()
						if weapon then
							if weapon.Parent ~= char then
								for _ = 1, 4 do
									pcall(function()
										hum:EquipTool(weapon)
									end)
									task.wait(0.04)
									if weapon.Parent == char then
										break
									end
								end
							end
							task.wait(0.25)
							if not obscuraaimState.AutoEquip then
								break
							end
							char = player.Character
							hum = char and char:FindFirstChildOfClass("Humanoid")
							if char and hum then
								pcall(function()
									hum:UnequipTools()
								end)
							end
							task.wait(1.2)
						end
					end
				end
			end
		end
	end

	local povRing, povConnection

	local function povColor()
		local t = ((os.clock() * 120) % 360) / 360 * 4
		local i = math.floor(t)
		return POV_COLORS[i + 1]:Lerp(POV_COLORS[math.min(i + 2, 5)], t - i)
	end

	local function ensurePOVRing()
		if povConnection or not Drawing then
			return
		end
		povRing = Drawing.new("Circle")
		povRing.Filled = false
		povRing.Thickness = 1
		povRing.Visible = false
		povConnection = RunService.RenderStepped:Connect(function()
			local camera = workspace.CurrentCamera
			if not obscuraaimState.ShowPOV or not camera then
				povRing.Visible = false
				return
			end
			povRing.Position = camera.ViewportSize / 2
			povRing.Radius = obscuraaimState.POVSize
			povRing.Color = povColor()
			povRing.Visible = true
		end)
	end

	local workerState = { Auto = false, Silent = false, Equip = false }

	local function startAutoWorker()
		if workerState.Auto then
			return
		end
		workerState.Auto = true
		task.spawn(function()
			autoLoop()
			workerState.Auto = false
		end)
	end

	local function startSilentWorker()
		if workerState.Silent then
			return
		end
		workerState.Silent = true
		task.spawn(function()
			silentLoop()
			workerState.Silent = false
		end)
	end

	local function startEquipWorker()
		if workerState.Equip then
			return
		end
		workerState.Equip = true
		task.spawn(function()
			equipLoop()
			workerState.Equip = false
		end)
	end

	local function obscuraaimRefresh()
		if obscuraaimActive() then
			obscuraaimInstallHooks()
		else
			clearAimTargets()
			obscuraaimRestoreHooks()
		end
		if obscuraaimState.AutoShoot or obscuraaimState.AutoShootFull then
			startAutoWorker()
		end
		if obscuraaimState.SilentAim or obscuraaimState.SilentPOV then
			startSilentWorker()
		end
		if obscuraaimState.AutoEquip then
			startEquipWorker()
		end
	end

	local function obscuraaimShutdown()
		obscuraaimState.AutoShoot = false
		obscuraaimState.AutoShootFull = false
		obscuraaimState.AutoEquip = false
		obscuraaimState.SilentAim = false
		obscuraaimState.SilentPOV = false
		obscuraaimState.ShowPOV = false
		clearAimTargets()
		obscuraaimRestoreHooks()
		if povConnection then
			povConnection:Disconnect()
			povConnection = nil
		end
		if povRing then
			povRing:Remove()
			povRing = nil
		end
	end

	Session.StopAim = obscuraaimShutdown
	env.__ObscuraAimCleanup = obscuraaimShutdown

	local function zonePicker(title, options, key)
		local index = 1
		local display = Aim:Note({ Title = title, Text = options[index] })
		Aim:Button({
			Title = "Change " .. title,
			Text = "Next",
			Callback = function()
				index = index % #options + 1
				obscuraaimState[key] = options[index]
				display:SetText(options[index])
			end,
		})
	end

	Aim:Section({ Title = "Auto Shoot", Icon = "crosshair" })
	Aim:Toggle({
		Title = "Auto Shoot",
		Value = false,
		Callback = function(value)
			obscuraaimState.AutoShoot = value == true
			obscuraaimRefresh()
		end,
	})
	Aim:Toggle({
		Title = "Auto Shoot Full",
		Value = false,
		Callback = function(value)
			obscuraaimState.AutoShootFull = value == true
			obscuraaimRefresh()
		end,
	})
	Aim:Toggle({
		Title = "Auto Equip",
		Value = false,
		Callback = function(value)
			obscuraaimState.AutoEquip = value == true
			obscuraaimRefresh()
		end,
	})
	zonePicker("Auto Zone", AUTO_ZONES, "AutoZone")

	Aim:Section({ Title = "Silent Aim", Icon = "target" })
	Aim:Toggle({
		Title = "Silent Aim",
		Value = false,
		Callback = function(value)
			obscuraaimState.SilentAim = value == true
			obscuraaimRefresh()
		end,
	})
	Aim:Toggle({
		Title = "Silent Aim POV",
		Value = false,
		Callback = function(value)
			obscuraaimState.SilentPOV = value == true
			obscuraaimRefresh()
		end,
	})
	Aim:Toggle({
		Title = "Show POV",
		Value = false,
		Callback = function(value)
			obscuraaimState.ShowPOV = value == true
			if obscuraaimState.ShowPOV then
				ensurePOVRing()
			end
		end,
	})
	Aim:Slider({
		Title = "POV Size",
		Min = 10, Max = 800, Step = 1,
		Value = obscuraaimState.POVSize,
		Flag = "Aim/POVSize",
		Callback = function(value)
			obscuraaimState.POVSize = tonumber(value) or obscuraaimState.POVSize
		end,
	})
	zonePicker("Silent Zone", SILENT_ZONES, "SilentZone")
end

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
	Session.StopAim()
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
