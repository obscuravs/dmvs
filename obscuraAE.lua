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
	Desc = "Mantiene el impulso vertical al solicitar saltos.",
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
	Desc = "Desactiva las colisiones del personaje mientras está activo.",
	Value = false,
	Callback = setNoclip,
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
