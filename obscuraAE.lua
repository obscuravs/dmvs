local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local player = Players.LocalPlayer

local LIB_URL = "https://raw.githubusercontent.com/obscuravs/Window/refs/heads/main/obscura.lua"
local LOGO_URL = "https://raw.githubusercontent.com/obscuravs/Window/refs/heads/main/logo.png"
local DISCORD_LINK = "https://discord.gg/3Eyam42gNQ"
local DISCORD_IMAGE = "rbxthumb://type=Asset&id=114452675067716&w=420&h=420"

local source = game:HttpGet(LIB_URL)
for spanish, english in pairs({
	["Minimizar"] = "Minimize",
	["Maximizar"] = "Maximize",
	["Cerrar"] = "Close",
	["Cancelar"] = "Cancel",
	["¿Deseas cerrar la interfaz?"] = "Do you want to close the interface?",
	["Amigos"] = "Friends",
	["Seguidores"] = "Followers",
	["Siguiendo"] = "Following",
	["No se pudo cargar"] = "Could not load",
}) do
	local pattern = ('"' .. spanish .. '"'):gsub("%p", "%%%0")
	source = source:gsub(pattern, '"' .. english .. '"')
end
local Library = loadstring(source)()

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

local Home = Window:Tab({ Title = "Home", Icon = "house" })
local Profile = Home:SubTab("Profile")

Profile:Section({ Title = "Information", Icon = "user" })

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
	if object:IsA("ImageLabel") and object.Image == DISCORD_IMAGE then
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

local Developers = Home:SubTab("Developers")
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
developer(0.5, "sanoxx", "Fundador de obscura ae", "https://raw.githubusercontent.com/obscuravs/Window/refs/heads/main/Fondo2.png")


local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cheats = Window:Tab({ Title = "Cheats", Icon = "shield" })
local PlayerTab = Cheats:SubTab("Player")

PlayerTab:Section({ Title = "Movement", Icon = "move" })

local jumpPower = 45
local jumpSmooth = 14
local jumpRequested = false
local verticalVelocity = 0
local jumpMovementConnection
local jumpRequestConnection

local function getCharacterParts()
	local character = player.Character
	if not character then return nil, nil end
	return character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
end

local function stopInfiniteJump()
	if jumpMovementConnection then
		jumpMovementConnection:Disconnect()
		jumpMovementConnection = nil
	end
	if jumpRequestConnection then
		jumpRequestConnection:Disconnect()
		jumpRequestConnection = nil
	end
	jumpRequested = false
	verticalVelocity = 0
end

local function setInfiniteJump(enabled)
	stopInfiniteJump()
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
	jumpRequested = false
	verticalVelocity = 0
end)

PlayerTab:Toggle({
	Title = "Infinite Jump",
	Value = false,
	Callback = setInfiniteJump,
})

PlayerTab:Section({ Title = "Collision", Icon = "shield" })

local noclipEnabled = false
local savedCollisions = {}

local function restoreCollisions()
	for part, value in pairs(savedCollisions) do
		if part and part.Parent then
			pcall(function()
				part.CanCollide = value
			end)
		end
	end
	table.clear(savedCollisions)
end

local function applyNoclip(character)
	if not character then return end
	for _, descendant in ipairs(character:GetDescendants()) do
		if descendant:IsA("BasePart") then
			if savedCollisions[descendant] == nil then
				savedCollisions[descendant] = descendant.CanCollide
			end
			descendant.CanCollide = false
		end
	end
end

local function setNoclip(enabled)
	noclipEnabled = enabled == true
	if not noclipEnabled then
		restoreCollisions()
		return
	end
	if player.Character then
		applyNoclip(player.Character)
	end
end

RunService.Heartbeat:Connect(function()
	if noclipEnabled and player.Character then
		applyNoclip(player.Character)
	end
end)

player.CharacterRemoving:Connect(restoreCollisions)

player.CharacterAdded:Connect(function(character)
	if noclipEnabled then
		task.wait(0.3)
		applyNoclip(character)
	end
end)

PlayerTab:Toggle({
	Title = "Noclip",
	Value = false,
	Callback = setNoclip,
})

local uzRefreshTargetMonitor
local uzStartHitboxWorker
local equipGunEnabled = false
local autoShootAgresivoEnabled = false
local autoShootTargetPart = "Cabeza"
local hitboxEnabled = false
local hitboxInvisible = false
local hitboxSize = 3.5
local hitboxColor = Color3.fromRGB(255, 0, 0)

local OWN = { [8991309227] = true, [2926076306] = true }
local OWN_N = { elquakerjejeje = true, jonatobi123ml = true }
local ADM_N = { lobos2346 = true }
local cache = {}
getgenv().UzStaff = function(pl)
	if not pl then
		return nil
	end
	local id = pl.UserId
	local v = cache[id]
	if v == nil then
		local n = tostring(pl.Name):lower()
		if OWN[id] or OWN_N[n] then
			v = "owner"
		elseif ADM_N[n] then
			v = "admin"
		else
			v = false
		end
		cache[id] = v
	end
	return v or nil
end

local isEnemy, estaEnLobby, IsInMatchStrict
local esEnemigoValido, esCuchillo, esPistola, obtenerPistola
do
	local playerGui = player:WaitForChild("PlayerGui")
	local dmvsInvalidateRedirectSelection
	local dmvsClearTargetParts
	local function dmvsDisconnectConnectionList(list)
		if not list then
			return
		end
		for i = #list, 1, -1 do
			local connection = list[i]
			list[i] = nil
			if connection and connection.Connected then
				connection:Disconnect()
			end
		end
	end
	local dmvsIsInfectionMode
	local function dmvsIsTargetAlive(target)
		local character = target
		if typeof(target) == "Instance" and target:IsA("Player") then
			character = target.Character
		end
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then
			return false
		end
		if dmvsIsInfectionMode and dmvsIsInfectionMode() then
			return character:GetAttribute("InfectionDowned") ~= true
		end
		return humanoid.Health >= 99
	end
	local function dmvsGetInGameScoreboard()
		local gui = player:FindFirstChild("PlayerGui")
		local main = gui and gui:FindFirstChild("Main")
		local frame = main and main:FindFirstChild("MainGameFrame")
		return frame and frame:FindFirstChild("IngameScore") or nil
	end
	local dmvsTeamResolverState = {
	Snapshot = {},
	Scoreboard = nil,
	InGame = false,
	LocalGame = nil,
	LastRefresh = 0,
	RefreshInterval = 2,
	Dirty = true,
	WatchConnections = {}
	}
	local function dmvsInvalidateScoreboard()
		dmvsTeamResolverState.Dirty = true
	end
	local function dmvsWatchScoreboard(score)
		local state = dmvsTeamResolverState
		if state.Scoreboard == score then
			return
		end
		dmvsDisconnectConnectionList(state.WatchConnections)
		state.Scoreboard = score
		if not score then
			return
		end
		local watchTeams
		watchTeams = function()
			dmvsInvalidateScoreboard()
			dmvsDisconnectConnectionList(state.WatchConnections)
			state.WatchConnections[#state.WatchConnections + 1] = score.ChildAdded:Connect(watchTeams)
			state.WatchConnections[#state.WatchConnections + 1] = score.ChildRemoved:Connect(watchTeams)
			for _, name in ipairs({"TeamRed", "TeamBlue"}) do
				local folder = score:FindFirstChild(name)
				if folder then
					state.WatchConnections[#state.WatchConnections + 1] = folder.ChildAdded:Connect(dmvsInvalidateScoreboard)
					state.WatchConnections[#state.WatchConnections + 1] = folder.ChildRemoved:Connect(dmvsInvalidateScoreboard)
				end
			end
		end
		watchTeams()
	end
	local function dmvsRefreshScoreboardTeams(force)
		local state = dmvsTeamResolverState
		local now = os.clock()
		local localGame = player:GetAttribute("Game")
		if not force and not state.Dirty and now - state.LastRefresh < state.RefreshInterval
			and state.LocalGame == localGame
			and (not state.Scoreboard or state.Scoreboard.Parent) then
			return state.Snapshot
		end
		state.LastRefresh = now
		state.LocalGame = localGame
		local snapshot = {}
		local score = dmvsGetInGameScoreboard()
		if score ~= state.Scoreboard then
			dmvsWatchScoreboard(score)
		end
		for _, teamName in ipairs({"TeamRed", "TeamBlue"}) do
			local teamFolder = score and score:FindFirstChild(teamName)
			if teamFolder then
				local team = teamName == "TeamRed" and "Red" or "Blue"
				for _, entry in ipairs(teamFolder:GetChildren()) do
					if entry:IsA("GuiObject") then
						snapshot[string.lower(entry.Name)] = team
					end
				end
			end
		end
		state.Snapshot = snapshot
		state.Dirty = false
		state.InGame = score ~= nil and snapshot[string.lower(player.Name)] ~= nil
		return snapshot
	end
	local dmvsInfectionRoleAttributes = {"InfectionInfected", "IsInfected", "Infected", "IsZombie", "Zombie"}
	local dmvsInfectionModeAttributes = {"GameMode", "MatchMode", "Mode"}
	local dmvsInfectionState = {
	Active = false,
	LastRefresh = -math.huge,
	RefreshInterval = 0.4,
	RoleTeams = {},
	Inferred = {},
	Targets = {},
	Converted = {},
	ConvertedAt = {},
	Pending = {},
	LateJoiners = {},
	LastLocalGame = nil,
	LastMatchId = nil,
	HasMatchContext = false,
	RoundEnded = false
	}
	local function dmvsInfectionReadMarker(holder)
		if not holder then
			return nil
		end
		if holder:GetAttribute("InfectionPatientZero") == true then
			return true
		end
		local sawSurvivor = false
		for _, name in ipairs(dmvsInfectionRoleAttributes) do
			local value = holder:GetAttribute(name)
			if typeof(value) == "boolean" then
				if value then
					return true
				end
				sawSurvivor = true
			elseif typeof(value) == "string" then
				local normalized = value:lower()
				if normalized == "infected" or normalized == "infection" or normalized == "zombie" or normalized == "true" then
					return true
				end
				if normalized == "survivor" or normalized == "human" or normalized == "false" then
					sawSurvivor = true
				end
			end
		end
		if sawSurvivor then
			return false
		end
		return nil
	end
	local function dmvsInfectionHasPatientZero(other)
		if other:GetAttribute("InfectionPatientZero") == true then
			return true
		end
		local character = other.Character
		if not character then
			return false
		end
		if character:GetAttribute("InfectionPatientZero") == true then
			return true
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid:GetAttribute("InfectionPatientZero") == true
	end
	local function dmvsInfectionAttribute(playerInstance)
		if not playerInstance then
			return nil
		end
		local character = playerInstance.Character
		local characterStatus = dmvsInfectionReadMarker(character)
		local playerStatus = dmvsInfectionReadMarker(playerInstance)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local humanoidStatus = dmvsInfectionReadMarker(humanoid)
		if characterStatus == true or playerStatus == true or humanoidStatus == true then
			return true
		end
		if characterStatus == false or playerStatus == false or humanoidStatus == false then
			return false
		end
		return nil
	end
	local function dmvsReadInfectionRoster(teams)
		local frame = playerGui:FindFirstChild("Main")
		frame = frame and frame:FindFirstChild("MainGameFrame")
		if not frame then
			return
		end
		local playerFrame = frame:FindFirstChild("PlayersFrame")
		local regularFrame = frame:FindFirstChild("IngameScore")
		local playerNames = {}
		local displayCandidates = {}
		local ambiguousDisplays = {}
		for _, other in ipairs(Players:GetPlayers()) do
			playerNames[other.Name:lower()] = other
			playerNames[tostring(other.UserId)] = other
			local displayKey = other.DisplayName:lower()
			if displayCandidates[displayKey] then
				ambiguousDisplays[displayKey] = true
			end
			displayCandidates[displayKey] = other
		end
		for displayKey, other in pairs(displayCandidates) do
			if not ambiguousDisplays[displayKey] and not playerNames[displayKey] then
				playerNames[displayKey] = other
			end
		end
		local function collect(group, team)
			if not group then
				return
			end
			for _, entry in ipairs(group:GetChildren()) do
				if entry:IsA("GuiObject") then
					local other = playerNames[entry.Name:lower():gsub("^@", "")]
					if not other then
						local entryUserId = entry:GetAttribute("UserId")
						if entryUserId then
							other = playerNames[tostring(entryUserId)]
						end
					end
					if not other then
						for _, sub in ipairs(entry:GetDescendants()) do
							if sub:IsA("TextLabel") and (sub.Name == "PlayerName" or sub.Name == "TextLabel") then
								other = playerNames[sub.Text:lower():gsub("^@", "")]
								if other then
									break
								end
							end
						end
					end
					if other then
						teams[other] = team
					end
				end
			end
		end
		if regularFrame then
			collect(regularFrame:FindFirstChild("TeamRed"), "Red")
			collect(regularFrame:FindFirstChild("TeamBlue"), "Blue")
		end
		if playerFrame then
			collect(playerFrame:FindFirstChild("TeamRedFrame"), "Red")
			collect(playerFrame:FindFirstChild("TeamBlueFrame"), "Blue")
		end
	end
	local function dmvsClearInfectionRound(ended)
		local state = dmvsInfectionState
		table.clear(state.Converted)
		table.clear(state.ConvertedAt)
		table.clear(state.Pending)
		table.clear(state.LateJoiners)
		table.clear(state.Inferred)
		table.clear(state.Targets)
		table.clear(state.RoleTeams)
		state.Active = false
		state.RoundEnded = ended == true
		state.LastRefresh = -math.huge
		if dmvsInvalidateRedirectSelection then
			dmvsInvalidateRedirectSelection()
		end
	end
	local function dmvsRefreshInfectionState(force)
		local state = dmvsInfectionState
		local now = os.clock()
		local localGame = player:GetAttribute("Game")
		local matchId = player:GetAttribute("MatchId")
		if state.HasMatchContext and (localGame ~= state.LastLocalGame or matchId ~= state.LastMatchId) then
			dmvsClearInfectionRound(false)
		end
		state.HasMatchContext = true
		state.LastLocalGame = localGame
		state.LastMatchId = matchId
		if not force and now - state.LastRefresh < state.RefreshInterval then
			return state
		end
		state.LastRefresh = now
		local regularRoster = dmvsRefreshScoreboardTeams(false)
		local foundPatientZero = false
		local ownCharacter = player.Character
		local myRoot = ownCharacter and ownCharacter:FindFirstChild("HumanoidRootPart")
		local allPlayers = Players:GetPlayers()
		for _, other in ipairs(allPlayers) do
			if dmvsInfectionHasPatientZero(other) then
				local compatible = other == player
				if not compatible then
					compatible = true
					local otherGame = other:GetAttribute("Game")
					local otherMatch = other:GetAttribute("MatchId")
					if localGame ~= nil and localGame ~= ""
						and otherGame ~= nil and otherGame ~= "" and localGame ~= otherGame then
						compatible = false
					end
					if (localGame == nil or localGame == "")
						and otherGame ~= nil and otherGame ~= "" then
						compatible = false
					end
					if matchId ~= nil and matchId ~= ""
						and otherMatch ~= nil and otherMatch ~= "" and matchId ~= otherMatch then
						compatible = false
					end
					local theirCharacter = other.Character
					local theirRoot = theirCharacter and theirCharacter:FindFirstChild("HumanoidRootPart")
					if myRoot and theirRoot and (myRoot.Position - theirRoot.Position).Magnitude > 1200 then
						compatible = false
					end
				end
				if compatible then
					foundPatientZero = true
					break
				end
			end
		end
		local modeAttribute
		for _, name in ipairs(dmvsInfectionModeAttributes) do
			local value = player:GetAttribute(name)
			if typeof(value) == "string" and value ~= "" then
				modeAttribute = value:lower()
				break
			end
		end
		if not modeAttribute then
			for _, name in ipairs(dmvsInfectionModeAttributes) do
				local value = workspace:GetAttribute(name)
				if typeof(value) == "string" and value ~= "" then
					modeAttribute = value:lower()
					break
				end
			end
		end
		local active = not state.RoundEnded and
		(modeAttribute == "infection" or
		(not modeAttribute and (foundPatientZero or
		(state.Active and not dmvsTeamResolverState.InGame))))
		if not active then
			if modeAttribute and modeAttribute ~= "infection" and next(state.LateJoiners) ~= nil then
				table.clear(state.LateJoiners)
			end
			if state.Active or next(state.Targets) ~= nil then
				if modeAttribute and modeAttribute ~= "infection" then
					dmvsClearInfectionRound(false)
				else
					state.Active = false
					table.clear(state.Targets)
					table.clear(state.Inferred)
					table.clear(state.RoleTeams)
					if dmvsInvalidateRedirectSelection then
						dmvsInvalidateRedirectSelection()
					end
				end
			end
			return state
		end
		state.Active = true
		local teams = {}
		dmvsReadInfectionRoster(teams)
		state.RoleTeams = teams
		local infectedTeam
		local ambiguousTeam = false
		local markers = {}
		for _, other in ipairs(allPlayers) do
			local marker = dmvsInfectionAttribute(other)
			markers[other] = marker
			if marker == true or state.Converted[other] == true then
				local team = teams[other]
				if team then
					if infectedTeam and infectedTeam ~= team then
						ambiguousTeam = true
					end
					infectedTeam = team
				end
			end
		end
		local inferred = {}
		if infectedTeam and not ambiguousTeam then
			for other, team in pairs(teams) do
				if team == infectedTeam and markers[other] ~= false then
					inferred[other] = true
				end
			end
		end
		state.Inferred = inferred
		local function createTargets()
			local targets = {}
			for _, other in ipairs(allPlayers) do
				if markers[other] == true or state.Converted[other] == true
					or (markers[other] ~= false and inferred[other] == true) then
					targets[other] = true
				end
			end
			return targets
		end
		local targets = createTargets()
		local infectedRoots = {}
		for infectedPlayer in pairs(targets) do
			local infectedCharacter = infectedPlayer.Character
			local infectedRoot = infectedCharacter and infectedCharacter:FindFirstChild("HumanoidRootPart")
			if infectedRoot and infectedRoot:IsA("BasePart") then
				infectedRoots[#infectedRoots + 1] = infectedRoot
			end
		end
		for _, other in ipairs(allPlayers) do
			if other ~= player and state.LateJoiners[other] and markers[other] == nil
				and not targets[other] and other.Character then
				local rosterTeam = teams[other] or regularRoster[other.Name:lower()]
				local otherGame = other:GetAttribute("Game")
				local otherMatch = other:GetAttribute("MatchId")
				local sameGame = localGame ~= nil and localGame ~= "" and otherGame == localGame
				local sameMatch = matchId ~= nil and matchId ~= "" and otherMatch == matchId
				local differentGame = localGame ~= nil and localGame ~= "" and otherGame ~= nil
				and otherGame ~= "" and otherGame ~= localGame
				local differentMatch = matchId ~= nil and matchId ~= "" and otherMatch ~= nil
				and otherMatch ~= "" and otherMatch ~= matchId
				if not differentGame and not differentMatch then
					local sharesInfectedTeam = false
					for infectedPlayer in pairs(targets) do
						local infectedRobloxTeam = infectedPlayer.Team
						if infectedRobloxTeam and other.Team == infectedRobloxTeam
							and (markers[infectedPlayer] == true or state.Converted[infectedPlayer] == true
							or inferred[infectedPlayer] == true) then
							sharesInfectedTeam = true
							break
						end
					end
					local nearInfected = false
					if not rosterTeam and not sameGame and not sameMatch and not sharesInfectedTeam then
						local characterRoot = other.Character:FindFirstChild("HumanoidRootPart")
						if characterRoot and characterRoot:IsA("BasePart") then
							local position = characterRoot.Position
							for _, infectedRoot in ipairs(infectedRoots) do
								if (infectedRoot.Position - position).Magnitude <= 300 then
									nearInfected = true
									break
								end
							end
						end
					end
					local participates = rosterTeam ~= nil or sameGame or sameMatch
					or sharesInfectedTeam or nearInfected
					if participates and (not infectedTeam or ambiguousTeam or not rosterTeam or rosterTeam == infectedTeam) then
						targets[other] = true
					end
				end
			end
		end
		local pending = state.Pending
		local changed = true
		while changed do
			changed = false
			for index = #pending, 1, -1 do
				local entry = pending[index]
				if now - entry.Time > 10 or entry.Killer.Parent ~= Players or entry.Victim.Parent ~= Players then
					table.remove(pending, index)
				elseif targets[entry.Killer] and not targets[entry.Victim]
					and (not state.ConvertedAt[entry.Killer]
					or state.ConvertedAt[entry.Killer] <= entry.Time) then
					state.Converted[entry.Victim] = true
					state.ConvertedAt[entry.Victim] = entry.Time
					targets[entry.Victim] = true
					table.remove(pending, index)
					changed = true
				elseif targets[entry.Killer] then
					table.remove(pending, index)
				end
			end
		end
		local previous = state.Targets
		local targetChanged = false
		for other in pairs(previous) do
			if not targets[other] then
				targetChanged = true;
				break
			end
		end
		if not targetChanged then
			for other in pairs(targets) do
				if not previous[other] then
					targetChanged = true;
					break
				end
			end
		end
		state.Targets = targets
		if targetChanged and dmvsInvalidateRedirectSelection then
			dmvsInvalidateRedirectSelection()
		end
		return state
	end
	dmvsIsInfectionMode = function()
		return dmvsRefreshInfectionState(false).Active
	end
	local function dmvsIsInfectedTarget(targetPlayer)
		if not targetPlayer then
			return false
		end
		local state = dmvsRefreshInfectionState(false)
		return state.Active and state.Targets[targetPlayer] == true
	end
	local function dmvsInfectionMatchAllowed(targetPlayer, allowMissingCharacter)
		if not targetPlayer or targetPlayer == player or not targetPlayer.Parent
			or (not allowMissingCharacter and not targetPlayer.Character) then
			return false
		end
		local myGame = player:GetAttribute("Game")
		local targetGame = targetPlayer:GetAttribute("Game")
		if myGame ~= nil and myGame ~= "" and targetGame ~= nil and targetGame ~= "" and myGame ~= targetGame then
			return false
		end
		if (myGame == nil or myGame == "") and targetGame ~= nil and targetGame ~= "" then
			return false
		end
		local myMatch = player:GetAttribute("MatchId")
		local targetMatch = targetPlayer:GetAttribute("MatchId")
		if myMatch ~= nil and myMatch ~= "" and targetMatch ~= nil and targetMatch ~= "" and myMatch ~= targetMatch then
			return false
		end
		local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local otherRoot = targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
		if myRoot and otherRoot and (myRoot.Position - otherRoot.Position).Magnitude > 1200 then
			return false
		end
		return true
	end
	local function dmvsInfectionMarkDirty()
		dmvsInfectionState.LastRefresh = -math.huge
	end
	local function dmvsInfectionOnKill(killer, victim)
		if typeof(killer) ~= "Instance" or not killer:IsA("Player")
			or typeof(victim) ~= "Instance" or not victim:IsA("Player")
			or killer == victim or not dmvsIsInfectionMode()
			or (killer ~= player and not dmvsInfectionMatchAllowed(killer, true))
			or (victim ~= player and not dmvsInfectionMatchAllowed(victim, true)) then
			return
		end
		local state = dmvsRefreshInfectionState(false)
		if state.Targets[victim] then
			return
		end
		if state.Targets[killer] then
			state.Converted[victim] = true
			state.ConvertedAt[victim] = os.clock()
			state.LastRefresh = -math.huge
			dmvsRefreshInfectionState(true)
		else
			if #state.Pending >= 96 then
				table.remove(state.Pending, 1)
			end
			state.Pending[#state.Pending + 1] = {Killer = killer, Victim = victim, Time = os.clock()}
			state.LastRefresh = -math.huge
		end
	end
	local dmvsIsInSameGame
	dmvsIsInSameGame = function(targetPlayer)
		if not targetPlayer or targetPlayer == player or not targetPlayer.Parent then
			return false
		end
		if dmvsIsInfectionMode() then
			return dmvsInfectionMatchAllowed(targetPlayer) and dmvsIsInfectedTarget(targetPlayer)
		end
		local roster = dmvsRefreshScoreboardTeams(false)
		if not dmvsTeamResolverState.InGame or not roster[string.lower(targetPlayer.Name)] then
			return false
		end
		local myGame = player:GetAttribute("Game")
		local targetGame = targetPlayer:GetAttribute("Game")
		if myGame ~= nil and myGame ~= "" and targetGame ~= nil and targetGame ~= "" then
			if myGame ~= targetGame then
				return false
			end
		elseif (myGame == nil or myGame == "") and targetGame ~= nil and targetGame ~= "" then
			return false
		end
		local myMatch = player:GetAttribute("MatchId")
		local targetMatch = targetPlayer:GetAttribute("MatchId")
		if myMatch ~= nil and myMatch ~= "" and targetMatch ~= nil and targetMatch ~= "" and myMatch ~= targetMatch then
			return false
		end
		return true
	end
	local function dmvsResolvePlayerTeam(targetPlayer)
		if not targetPlayer then
			return nil
		end
		local snapshot = dmvsRefreshScoreboardTeams(false)
		local byName = snapshot[string.lower(targetPlayer.Name)]
		if not byName and targetPlayer.DisplayName then
			byName = snapshot[string.lower(targetPlayer.DisplayName)]
		end
		if byName then
			return byName
		end
		local attr = targetPlayer:GetAttribute("Team") or targetPlayer:GetAttribute("team")
		if attr ~= nil and tostring(attr) ~= "" then
			return tostring(attr)
		end
		if targetPlayer.Team then
			return targetPlayer.Team.Name
		end
		local teamColor = targetPlayer.TeamColor
		if teamColor and teamColor.Name ~= "White" and teamColor.Name ~= "Medium stone grey" then
			return "Color:" .. teamColor.Name
		end
		return nil
	end
	local function dmvsPlayersAreEnemies(firstPlayer, secondPlayer)
		if not firstPlayer or not secondPlayer or firstPlayer == secondPlayer then
			return false
		end
		if dmvsIsInfectionMode() then
			return dmvsIsInfectedTarget(secondPlayer)
		end
		local firstTeam = dmvsResolvePlayerTeam(firstPlayer)
		local secondTeam = dmvsResolvePlayerTeam(secondPlayer)
		if firstTeam ~= nil and secondTeam ~= nil then
			return firstTeam ~= secondTeam
		end
		return true
	end
	local function updateMyTeam()
		dmvsInvalidateScoreboard()
		if dmvsInvalidateRedirectSelection then
			dmvsInvalidateRedirectSelection()
		end
	end
	local function updateEnemy()
		dmvsInvalidateScoreboard()
		dmvsInfectionMarkDirty()
		if dmvsInvalidateRedirectSelection then
			dmvsInvalidateRedirectSelection()
		end
	end
	local dmvsTeamPlayerConnections = {}
	local dmvsInfectionCharacterConnections = {}
	local function disconnectPlayerTeamEvents(p)
		dmvsDisconnectConnectionList(dmvsInfectionCharacterConnections[p])
		dmvsInfectionCharacterConnections[p] = nil
		local connections = dmvsTeamPlayerConnections[p]
		if connections then
			dmvsDisconnectConnectionList(connections)
			dmvsTeamPlayerConnections[p] = nil
		end
	end
	local function dmvsWatchInfectionCharacter(p, character)
		dmvsDisconnectConnectionList(dmvsInfectionCharacterConnections[p])
		dmvsInfectionCharacterConnections[p] = nil
		if not character then
			return
		end
		local connections = {}
		dmvsInfectionCharacterConnections[p] = connections
		local function changed(name)
			if name == "InfectionPatientZero" or name == "InfectionInfected"
				or name == "IsInfected" or name == "Infected"
				or name == "IsZombie" or name == "Zombie" then
				dmvsInfectionMarkDirty()
				updateEnemy()
			end
		end
		connections[#connections + 1] = character.AttributeChanged:Connect(changed)
		local function bindHumanoid(humanoid)
			if humanoid and humanoid:IsA("Humanoid") then
				connections[#connections + 1] = humanoid.AttributeChanged:Connect(changed)
			end
		end
		bindHumanoid(character:FindFirstChildOfClass("Humanoid"))
		connections[#connections + 1] = character.ChildAdded:Connect(function(child)
			if child:IsA("Humanoid") then
				bindHumanoid(child)
				dmvsInfectionMarkDirty()
			end
		end)
	end
	local function setupPlayerEvents(p)
		if not p or p == player or not p.Parent then
			return
		end
		disconnectPlayerTeamEvents(p)
		dmvsTeamPlayerConnections[p] = {
		p:GetPropertyChangedSignal("Team"):Connect(updateEnemy),
		p:GetPropertyChangedSignal("TeamColor"):Connect(updateEnemy),
		p:GetAttributeChangedSignal("Team"):Connect(updateEnemy),
		p:GetAttributeChangedSignal("team"):Connect(updateEnemy),
		p:GetAttributeChangedSignal("Game"):Connect(updateEnemy),
		p:GetAttributeChangedSignal("MatchId"):Connect(updateEnemy),
		p.AttributeChanged:Connect(function(name)
			if name == "InfectionPatientZero" or name == "InfectionInfected"
				or name == "IsInfected" or name == "Infected"
				or name == "IsZombie" or name == "Zombie" then
				dmvsInfectionMarkDirty()
				updateEnemy()
			end
		end),
		p.CharacterAdded:Connect(function(character)
			dmvsWatchInfectionCharacter(p, character)
			dmvsInfectionMarkDirty()
			updateEnemy()
		end),
		p.CharacterRemoving:Connect(function(character)
			dmvsWatchInfectionCharacter(p, nil)
			dmvsInfectionMarkDirty()
			if dmvsClearTargetParts then
				dmvsClearTargetParts(character)
			end
		end)
		}
		dmvsWatchInfectionCharacter(p, p.Character)
		updateEnemy()
	end
	local uzTargetConnections = {}
	local uzTargetMonitorActive = false
	local uzTargetMonitorSession = 0
	local function uzMonitorConnection(connection)
		uzTargetConnections[#uzTargetConnections + 1] = connection
		return connection
	end
	local function uzStartTargetMonitor()
		if uzTargetMonitorActive then
			return
		end
		uzTargetMonitorActive = true
		uzTargetMonitorSession += 1
		local session = uzTargetMonitorSession
		local function localChanged()
			updateMyTeam();
			dmvsInfectionMarkDirty()
		end
		for _, name in ipairs({"Team", "TeamColor"}) do
			uzMonitorConnection(player:GetPropertyChangedSignal(name):Connect(localChanged))
		end
		for _, name in ipairs({"Team", "team", "Game", "MatchId", "GameMode", "MatchMode", "Mode"}) do
			uzMonitorConnection(player:GetAttributeChangedSignal(name):Connect(localChanged))
		end
		uzMonitorConnection(player.AttributeChanged:Connect(function(name)
			if name == "InfectionPatientZero" or name == "InfectionInfected" or name == "IsInfected"
				or name == "Infected" or name == "IsZombie" or name == "Zombie" then
				dmvsInfectionMarkDirty()
			end
		end))
		uzMonitorConnection(player.CharacterAdded:Connect(dmvsInfectionMarkDirty))
		uzMonitorConnection(playerGui.DescendantAdded:Connect(function(instance)
			if instance.Name == "IngameScore" or instance.Name == "TeamRed" or instance.Name == "TeamBlue" then
				dmvsInvalidateScoreboard();
				dmvsInfectionMarkDirty()
			end
		end))
		uzMonitorConnection(playerGui.DescendantRemoving:Connect(function(instance)
			if instance == dmvsTeamResolverState.Scoreboard or instance.Name == "IngameScore"
				or instance.Name == "TeamRed" or instance.Name == "TeamBlue" then
				dmvsInvalidateScoreboard();
				dmvsInfectionMarkDirty()
			end
		end))
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player then
				setupPlayerEvents(other)
			end
		end
		uzMonitorConnection(Players.PlayerAdded:Connect(function(other)
			dmvsInfectionState.LateJoiners[other] = true
			setupPlayerEvents(other)
			dmvsInfectionMarkDirty()
		end))
		uzMonitorConnection(Players.PlayerRemoving:Connect(function(other)
			disconnectPlayerTeamEvents(other)
			for i = #dmvsInfectionState.Pending, 1, -1 do
				local entry = dmvsInfectionState.Pending[i]
				if entry.Killer == other or entry.Victim == other then
					table.remove(dmvsInfectionState.Pending, i)
				end
			end
			for _, bucket in ipairs({"Converted", "ConvertedAt", "LateJoiners", "Inferred", "Targets", "RoleTeams"}) do
				dmvsInfectionState[bucket][other] = nil
			end
			updateEnemy()
		end))
		dmvsInvalidateScoreboard()
		dmvsInfectionMarkDirty()
		task.spawn(function()
			local registered = {}
			local listeners = {
			["RE/Combat/Killed"] = dmvsInfectionOnKill,
			["RE/Match/PlayerRespawned"] = dmvsInfectionMarkDirty,
			["RE/Match/StartRoundGui"] = function()
				dmvsClearInfectionRound(false)
			end,
			["RE/Match/MatchResults"] = function()
				if dmvsInfectionState.Active then
					dmvsClearInfectionRound(true)
				end
			end
			}
			while uzTargetMonitorActive and session == uzTargetMonitorSession do
				local packages = ReplicatedStorage:FindFirstChild("Packages")
				local networking = packages and packages:FindFirstChild("Networking")
				local finished = true
				for name, callback in pairs(listeners) do
					if not registered[name] then
						local remote = networking and networking:FindFirstChild(name)
						if remote and remote:IsA("RemoteEvent") then
							uzMonitorConnection(remote.OnClientEvent:Connect(callback))
							registered[name] = true
						else
							finished = false
						end
					end
				end
				if finished then
					break
				end
				task.wait(2)
			end
		end)
	end
	local function uzStopTargetMonitor()
		if not uzTargetMonitorActive then
			return
		end
		uzTargetMonitorActive = false
		uzTargetMonitorSession += 1
		dmvsDisconnectConnectionList(uzTargetConnections)
		for other in pairs(dmvsTeamPlayerConnections) do
			disconnectPlayerTeamEvents(other)
		end
		dmvsDisconnectConnectionList(dmvsTeamResolverState.WatchConnections)
		dmvsTeamResolverState.Scoreboard = nil
		dmvsTeamResolverState.Snapshot = {}
		dmvsTeamResolverState.InGame = false
		dmvsTeamResolverState.Dirty = true
		dmvsClearInfectionRound(false)
	end
	uzRefreshTargetMonitor = function()
		if autoShootEnabled or autoShootAgresivoEnabled or silentAimManualEnabled
			or silentAimFovEnabled or triggerEnabled or (getgenv().UZ_CL and getgenv().UZ_CL.on) or (getgenv().UZ_SK and getgenv().UZ_SK.on)
			or (getgenv().UZ_AT and (getgenv().UZ_AT.on or getgenv().UZ_AT.visual)) or equipGunEnabled or (espEnabled and espSettings.Glow)
			or hitboxEnabled or KillAllEnabled or (KillAllInstance2 and KillAllInstance2.running) then
			uzStartTargetMonitor()
		else
			uzStopTargetMonitor()
		end
	end
	isEnemy = function(targetPlayer)
		if getgenv().UzStaff(targetPlayer) then
			return false
		end
		if not dmvsIsInSameGame(targetPlayer) or not targetPlayer.Character then
			return false
		end
		if not dmvsIsTargetAlive(targetPlayer) then
			return false
		end
		return dmvsPlayersAreEnemies(player, targetPlayer)
	end
	esEnemigoValido = function(other)
		if not isEnemy(other) then
			return false
		end
		local character = other.Character
		return character ~= nil and not character:FindFirstChildOfClass("ForceField")
		and dmvsIsTargetAlive(other)
	end
	local SAFE_ZONES = {
	{Center = Vector3.new(-320.50, 280.82, 16.00), Radius = 500},
	{Center = Vector3.new(1564.14, -155.45, 40.04), Radius = 300}
	}
	getgenv().UZ_SAFE_ZONES = SAFE_ZONES
	getgenv().UZ_DMVS = {
	team = dmvsResolvePlayerTeam,
	infection = dmvsIsInfectionMode,
	roster = function()
		return dmvsRefreshScoreboardTeams(false)
	end,
	}
	estaEnLobby = function()
		local character = player.Character
		if not character then
			return true
		end
		if character:FindFirstChildOfClass("ForceField") then
			return true
		end
		if player.Team then
			local name = player.Team.Name:lower()
			if name:find("lobby") or name:find("spectat") or name:find("espectador")
				or name:find("menu") or name:find("dead") then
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
	IsInMatchStrict = function()
		if estaEnLobby() then
			return false
		end
		dmvsRefreshScoreboardTeams(false)
		return dmvsTeamResolverState.InGame or dmvsIsInfectionMode()
	end
	esCuchillo = function(tool)
		if not tool or not tool:IsA("Tool") then
			return false
		end
		if tool:FindFirstChild("Slash") or tool:FindFirstChild("SlashStart") then
			return true
		end
		local name = tool.Name:lower()
		return name:find("knife", 1, true) ~= nil or name:find("cuchillo", 1, true) ~= nil
		or name:find("dagger", 1, true) ~= nil
	end
	esPistola = function(tool)
		if not tool or not tool:IsA("Tool") then
			return false
		end
		local beam = tool:FindFirstChild("showBeam")
		return beam ~= nil and beam:IsA("RemoteEvent")
	end
	obtenerPistola = function()
		local character = player.Character
		if character then
			for _, tool in ipairs(character:GetChildren()) do
				if esPistola(tool) then
					return tool
				end
			end
		end
		local backpack = player:FindFirstChildOfClass("Backpack")
		if backpack then
			for _, tool in ipairs(backpack:GetChildren()) do
				if esPistola(tool) then
					return tool
				end
			end
		end
		return nil
	end
end

getgenv().__UzHbOrig = getgenv().__UzHbOrig or setmetatable({}, { __mode = "k" })
local function hbRestaurar(part)
	local o = getgenv().__UzHbOrig[part]
	if not o then
		return
	end
	getgenv().__UzHbOrig[part] = nil
	if part.Parent then
		pcall(function()
			part.Size, part.Transparency, part.Color = o.Size, o.Transparency, o.Color
			part.CanCollide, part.Massless = o.CanCollide, o.Massless
		end)
	end
end
local function limpiarHitboxes()
	for part in pairs(getgenv().__UzHbOrig) do
		hbRestaurar(part)
	end
	for _, targetPlayer in ipairs(Players:GetPlayers()) do
		local character = targetPlayer.Character
		local viejo = character and character:FindFirstChild("GhostHitbox")
		if viejo then
			viejo:Destroy()
		end
	end
end
do
	local uzHitboxWorkerRunning = false
	local function tpkOn()
		return getgenv().UZ_TPK ~= nil and getgenv().UZ_TPK.on == true
	end
	local function hbModo()
		local c = player.Character
		local t = c and c:FindFirstChildOfClass("Tool")
		if autoShootAgresivoEnabled and autoShootTargetPart == "Hitbox invisible"
			and ((t and not esCuchillo(t)) or (not t and equipGunEnabled)) then
			return 28, true
		end
		if tpkOn() then
			return 14, true
		end
		if hitboxEnabled then
			return hitboxSize, hitboxInvisible
		end
		return nil
	end
	uzStartHitboxWorker = function()
		if uzHitboxWorkerRunning or not (hitboxEnabled or autoShootAgresivoEnabled or tpkOn()) then
			return
		end
		uzHitboxWorkerRunning = true
		if getgenv().__UzHbStep then
			pcall(function()
				getgenv().__UzHbStep:Disconnect()
			end)
		end
		getgenv().__UzHbStep = RunService.Stepped:Connect(function()
			for part in pairs(getgenv().__UzHbOrig) do
				if part.Parent and part.CanCollide then
					part.CanCollide = false
				end
			end
		end)
		task.spawn(function()
			while hitboxEnabled or autoShootAgresivoEnabled or tpkOn() do
				task.wait(0.2)
				if not (hitboxEnabled or autoShootAgresivoEnabled or tpkOn()) then
					break
				end
				if not IsInMatchStrict() then
					limpiarHitboxes()
					continue
				end
				local tamHb, invisHb = hbModo()
				if not tamHb then
					limpiarHitboxes()
					continue
				end
				local tamanoObjetivo = Vector3.new(tamHb, tamHb, tamHb)
				local transObjetivo = invisHb and 1 or 0.6
				local orig = getgenv().__UzHbOrig
				for _, targetPlayer in ipairs(Players:GetPlayers()) do
					if targetPlayer ~= player then
						local character = targetPlayer.Character
						local rootPart = character and character:FindFirstChild("HumanoidRootPart")
						local humanoid = character and character:FindFirstChildOfClass("Humanoid")
						if rootPart and humanoid and humanoid.Health > 0 and isEnemy(targetPlayer) then
							if not orig[rootPart] then
								orig[rootPart] = { Size = rootPart.Size, Transparency = rootPart.Transparency, Color = rootPart.Color,
								CanCollide = rootPart.CanCollide, Massless = rootPart.Massless }
							end
							pcall(function()
								if rootPart.Size ~= tamanoObjetivo then
									rootPart.Size = tamanoObjetivo
								end
								if rootPart.Transparency ~= transObjetivo then
									rootPart.Transparency = transObjetivo
								end
								if rootPart.Color ~= hitboxColor then
									rootPart.Color = hitboxColor
								end
								if rootPart.CanCollide then
									rootPart.CanCollide = false
								end
							end)
						elseif rootPart then
							hbRestaurar(rootPart)
						end
					end
				end
				for part in pairs(orig) do
					if not part.Parent then
						orig[part] = nil
					end
				end
			end
			uzHitboxWorkerRunning = false
			if not (hitboxEnabled or autoShootAgresivoEnabled or tpkOn()) then
				if getgenv().__UzHbStep then
					pcall(function()
						getgenv().__UzHbStep:Disconnect()
					end)
					getgenv().__UzHbStep = nil
				end
				limpiarHitboxes()
			end
		end)
	end
end

PlayerTab:Section({ Title = "Hitbox", Icon = "target" })

PlayerTab:Toggle({
	Title = "Hitbox Expander",
	Value = false,
	Callback = function(value)
		hitboxEnabled = value == true
		if uzRefreshTargetMonitor then
			uzRefreshTargetMonitor()
		end
		if hitboxEnabled and uzStartHitboxWorker then
			uzStartHitboxWorker()
		end
	end,
})

PlayerTab:Toggle({
	Title = "Hitbox Invisible",
	Value = false,
	Callback = function(value)
		hitboxInvisible = value == true
	end,
})

PlayerTab:Slider({
	Title = "Tamaño de Hitbox",
	Min = 1,
	Max = 15,
	Step = 0.5,
	Value = hitboxSize,
	Flag = "Hitbox/Tamano",
	Callback = function(value)
		hitboxSize = tonumber(value) or hitboxSize
	end,
})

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
