local source = [[
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()

local Window = WindUI:CreateWindow({
    Title = "LunaWare | [fps] flick",
    Icon = "moon",
    Author = "snow2yy",
    Folder = "snow2yyConfig",
    Size = UDim2.fromOffset(550, 420),
    Transparent = true,
    Theme = "Dark"
})

local TabCombat = Window:Tab({ Title = "Combat", Icon = "crosshair" })
local TabVisuals = Window:Tab({ Title = "Visuals", Icon = "eye" })
local TabSettings = Window:Tab({ Title = "Settings", Icon = "settings" })

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local AimbotEnabled = false
local WallCheckEnabled = false
local ShowFOV = false
local FOVRadius = 150

local ESPEnabled = false
local ESPTeamCheck = false
local ESPColor = Color3.fromRGB(255, 255, 255)
local ESPFillAlpha = 0.45

if getgenv().LunaWareFOV then getgenv().LunaWareFOV:Remove() end
if getgenv().LunaWareESP then
    for _, esp in pairs(getgenv().LunaWareESP) do
        if esp.Box then esp.Box:Remove() end
        if esp.BoxOutline then esp.BoxOutline:Remove() end
        if esp.HealthOutline then esp.HealthOutline:Remove() end
        if esp.HealthBar then esp.HealthBar:Remove() end
        if esp.Name then esp.Name:Remove() end
    end
end

local FOVCircle = Drawing.new("Circle")
FOVCircle.Color = Color3.fromRGB(255, 0, 0)
FOVCircle.Thickness = 1.5
FOVCircle.NumSides = 64
FOVCircle.Filled = false
FOVCircle.Visible = false
getgenv().LunaWareFOV = FOVCircle

local ESPBoxes = {}
getgenv().LunaWareESP = ESPBoxes

local function createESP(player)
    if player == LocalPlayer then return end

    local boxOutline = Drawing.new("Square")
    boxOutline.Color = Color3.fromRGB(255, 255, 255)
    boxOutline.Thickness = 1
    boxOutline.Filled = false
    boxOutline.Visible = false

    local box = Drawing.new("Square")
    box.Color = ESPColor
    box.Thickness = 1
    box.Filled = true
    box.Transparency = ESPFillAlpha
    box.Visible = false

    local hpOutline = Drawing.new("Square")
    hpOutline.Color = Color3.fromRGB(0, 0, 0)
    hpOutline.Thickness = 1
    hpOutline.Filled = true
    hpOutline.Visible = false

    local hpBar = Drawing.new("Square")
    hpBar.Color = Color3.fromRGB(0, 255, 0)
    hpBar.Thickness = 1
    hpBar.Filled = true
    hpBar.Visible = false

    local nameTag = Drawing.new("Text")
    nameTag.Text = player.Name
    nameTag.Size = 14
    nameTag.Color = Color3.fromRGB(255, 255, 255)
    nameTag.Center = true
    nameTag.Outline = false
    nameTag.Visible = false

    ESPBoxes[player] = {
        BoxOutline = boxOutline,
        Box = box,
        HealthOutline = hpOutline,
        HealthBar = hpBar,
        Name = nameTag
    }
end

for _, player in ipairs(Players:GetPlayers()) do createESP(player) end
Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(function(player)
    if ESPBoxes[player] then
        for _, obj in pairs(ESPBoxes[player]) do
            if obj then obj:Remove() end
        end
        ESPBoxes[player] = nil
    end
end)

local function isVisible(char, partName)
    local part = char:FindFirstChild(partName)
    if not part then return false end
    return #Camera:GetPartsObscuringTarget({ part.Position }, { LocalPlayer.Character, char }) == 0
end

local function getClosestPlayer()
    local target = nil
    local shortestDist = math.huge
    local screenCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            if char and char:FindFirstChild("Humanoid") and char.Humanoid.Health > 0 then
                local head = char:FindFirstChild("Head")
                if head and (not WallCheckEnabled or isVisible(char, "Head")) then
                    local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
                    local mouseDist = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude

                    if onScreen and mouseDist <= FOVRadius and mouseDist < shortestDist then
                        target = player
                        shortestDist = mouseDist
                    end
                end
            end
        end
    end
    return target
end

TabCombat:Toggle({ Title = "Enable Aimbot", Value = false, Callback = function(v) AimbotEnabled = v end })
TabCombat:Toggle({ Title = "Wall Check", Value = false, Callback = function(v) WallCheckEnabled = v end })
TabCombat:Toggle({ Title = "Show FOV Circle", Value = false, Callback = function(v) ShowFOV = v end })
TabCombat:Slider({
    Title = "FOV Radius",
    Value = { Min = 50, Max = 360, Default = 150 },
    Callback = function(val) FOVRadius = typeof(val) == "table" and (val.Value or val.Default) or val end
})

TabVisuals:Toggle({ Title = "Enable ESP", Value = false, Callback = function(v) ESPEnabled = v end })
TabVisuals:Toggle({ Title = "ESP Team Check", Value = false, Callback = function(v) ESPTeamCheck = v end })

TabSettings:Button({
    Title = "Discord",
    Callback = function()
        setclipboard("https://discord.gg/BdaNY7rE")
        WindUI:Notify({
            Title = "LunaWare",
            Content = "Discord link copied to clipboard!",
            Duration = 3
        })
    end
})

local function aimAtTarget(targetHead)
    local targetPos = targetHead.Position
    local jitter = Vector3.new(
        (math.random() - 0.5) * 0.02,
        (math.random() - 0.5) * 0.02,
        (math.random() - 0.5) * 0.02
    )
    local camPos = Camera.CFrame.Position
    local finalCFrame = CFrame.new(camPos, targetPos + jitter)
    Camera.CFrame = Camera.CFrame:Lerp(finalCFrame, 0.85)
end

RunService.RenderStepped:Connect(function()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    
    FOVCircle.Position = center
    FOVCircle.Radius = FOVRadius
    FOVCircle.Visible = ShowFOV

    if AimbotEnabled then
        local target = getClosestPlayer()
        if target and target.Character and target.Character:FindFirstChild("Head") then
            aimAtTarget(target.Character.Head)
        end
    end

    for player, data in pairs(ESPBoxes) do
        local char = player.Character
        local hum = char and char:FindFirstChild("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        if ESPEnabled and char and hum and hum.Health > 0 and hrp then
            if ESPTeamCheck and player.Team ~= nil and player.Team == LocalPlayer.Team then
                for _, obj in pairs(data) do obj.Visible = false end
                continue
            end

            local hrpPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)

            if onScreen then
                local head = char:FindFirstChild("Head")
                local headPos = head and Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0)) or hrpPos
                local legPos = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3, 0))

                local height = math.abs(headPos.Y - legPos.Y)
                local width = height / 1.5
                local boxPos = Vector2.new(hrpPos.X - width / 2, hrpPos.Y - height / 2)

                data.BoxOutline.Size = Vector2.new(width + 2, height + 2)
                data.BoxOutline.Position = Vector2.new(boxPos.X - 1, boxPos.Y - 1)
                data.BoxOutline.Visible = true

                data.Box.Size = Vector2.new(width, height)
                data.Box.Position = boxPos
                data.Box.Color = ESPColor
                data.Box.Transparency = ESPFillAlpha
                data.Box.Visible = true

                local healthPercent = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
                local barWidth = 3
                local barGap = 5
                local barHeight = height * healthPercent

                data.HealthOutline.Size = Vector2.new(barWidth + 2, height + 2)
                data.HealthOutline.Position = Vector2.new(boxPos.X - barGap - barWidth - 1, boxPos.Y - 1)
                data.HealthOutline.Visible = true

                data.HealthBar.Size = Vector2.new(barWidth, barHeight)
                data.HealthBar.Position = Vector2.new(boxPos.X - barGap - barWidth, boxPos.Y + (height - barHeight))
                data.HealthBar.Color = Color3.fromRGB(255 - (healthPercent * 255), healthPercent * 255, 0)
                data.HealthBar.Visible = true

                data.Name.Text = player.DisplayName
                data.Name.Position = Vector2.new(boxPos.X + (width / 2), boxPos.Y - 18)
                data.Name.Visible = true
            else
                for _, obj in pairs(data) do obj.Visible = false end
            end
        else
            for _, obj in pairs(data) do obj.Visible = false end
        end
    end
end)

LocalPlayer.CharacterRemoving:Connect(function()
    FOVCircle.Visible = false
    for _, data in pairs(ESPBoxes) do
        for _, obj in pairs(data) do obj.Visible = false end
    end
end)
]]

local bytes = {}
for i = 1, #source do
    bytes[i] = string.byte(source, i)
end

local function run()
    local realCode = ""
    for i = 1, #bytes do
        realCode = realCode .. string.char(bytes[i])
    end
    loadstring(realCode)()
end

run()
