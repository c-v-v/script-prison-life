-- ESP + Fly + Menu v3 — LocalScript в StarterPlayerScripts
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

if getgenv().ESP_Fly_Loop then
    getgenv().ESP_Fly_Loop:Disconnect()
    getgenv().ESP_Fly_Loop = nil
end

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

-- ========== НАСТРОЙКИ ==========
local ESP = {
    enabled     = true,
    maxDistance = 500,
    teamCheck   = false,
    updateHz    = 20,
}

local Fly = {
    enabled        = false,
    speed          = 60,     -- studs/sec
    responsiveness = 25,    -- плавность поворота (20–30)
}

local Doors = {
    removed = false,
    cache   = {},
}

local Speed = {
    enabled = false,
    value   = 50, -- стандартная скорость в Roblox = 16
    default = 16,
}

local FreeCam = {
    enabled     = false,
    speed       = 60,
    sensitivity = 0.25,
    yaw         = 0,
    pitch       = 0,
    camCFrame   = nil,
}
-- ========== ЦВЕТА КОМАНД ==========
local TEAM_COLORS = {
    ["Criminals"] = BrickColor.new("Really red").Color,
    ["Inmates"]   = BrickColor.new("Bright orange").Color,
    ["Guards"]    = BrickColor.new("Bright blue").Color,
}
local DEFAULT_COLOR = Color3.fromRGB(255, 255, 255)

-- ========== ESP ==========
do
    local old = PlayerGui:FindFirstChild("ESP_Folder")
    if old then old:Destroy() end
end

local function newFolder()
    local f = Instance.new("ScreenGui")
    f.Name = "ESP_Folder"
    f.Parent = PlayerGui
    f.ResetOnSpawn = false
    return f
end

local ESPFolder = newFolder()
local espCache  = {}

local function getTeamColor(player)
    local team = player.Team
    if team and team.Name then
        return TEAM_COLORS[team.Name] or DEFAULT_COLOR
    end
    return DEFAULT_COLOR
end

local function isHiddenTeam(player)
    if not ESP.teamCheck then return false end
    return player.Team ~= nil and player.Team == LocalPlayer.Team
end

-- Жёстко гасит/включает ВСЕ billboard'ы в папке — не зависит от кэша
local function setAllBillboardsEnabled(state)
    if not ESPFolder then return end
    for _, desc in ipairs(ESPFolder:GetDescendants()) do
        if desc:IsA("BillboardGui") then
            desc.Enabled = state
        end
    end
end

local function createESP(player)
    local char = player.Character
    if not char then return nil end
    local head     = char:FindFirstChild("Head")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not head or not humanoid then return nil end

    local billboard = Instance.new("BillboardGui")
    billboard.Name        = "ESP_" .. player.Name
    billboard.Adornee     = head
    billboard.Size        = UDim2.new(0, 200, 0, 55)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Enabled     = false   -- включится в цикле, если ESP.enabled
    billboard.Parent      = ESPFolder

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size                   = UDim2.new(1, 0, 0.4, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.TextColor3             = getTeamColor(player)
    nameLabel.TextStrokeTransparency = 0
    nameLabel.Font                   = Enum.Font.SourceSansBold
    nameLabel.TextSize               = 16
    nameLabel.Text                   = player.DisplayName
    nameLabel.Parent                 = billboard

    local distLabel = Instance.new("TextLabel")
    distLabel.Size                   = UDim2.new(1, 0, 0.25, 0)
    distLabel.Position               = UDim2.new(0, 0, 0.4, 0)
    distLabel.BackgroundTransparency = 1
    distLabel.TextColor3             = Color3.fromRGB(255, 255, 255)
    distLabel.TextStrokeTransparency = 0
    distLabel.Font                   = Enum.Font.SourceSans
    distLabel.TextSize               = 14
    distLabel.Text                   = ""
    distLabel.Parent                 = billboard

    local healthBar = Instance.new("Frame")
    healthBar.Size             = UDim2.new(1, 0, 0.15, 0)
    healthBar.Position         = UDim2.new(0, 0, 0.75, 0)
    healthBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    healthBar.BorderSizePixel  = 1
    healthBar.Parent           = billboard

    local healthFill = Instance.new("Frame")
    healthFill.Size             = UDim2.new(1, 0, 1, 0)
    healthFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    healthFill.BorderSizePixel  = 0
    healthFill.Parent           = healthBar

    return {
        billboard  = billboard,
        nameLabel  = nameLabel,
        distLabel  = distLabel,
        healthFill = healthFill,
    }
end

local function destroyESP(player)
    local data = espCache[player]
    if data and data.billboard then
        data.billboard:Destroy()
    end
    espCache[player] = nil
end

local function updateAllESP()
    if not ESPFolder or not ESPFolder.Parent then
        ESPFolder = newFolder()
        espCache  = {}
    end

    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos = cam.CFrame.Position

    if not ESP.enabled then
        setAllBillboardsEnabled(false)
        return
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end

        local char     = player.Character
        local head     = char and char:FindFirstChild("Head")
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local root     = char and char:FindFirstChild("HumanoidRootPart")

        local visible = char ~= nil
            and head ~= nil
            and humanoid ~= nil
            and humanoid.Health > 0
            and not isHiddenTeam(player)

        if not visible then
            local d = espCache[player]
            if d and d.billboard and d.billboard.Parent then
                d.billboard.Enabled = false
            end
            continue
        end

        local dist = root and (camPos - root.Position).Magnitude or math.huge
        if dist > ESP.maxDistance then
            local d = espCache[player]
            if d and d.billboard and d.billboard.Parent then
                d.billboard.Enabled = false
            end
            continue
        end

        local data = espCache[player]
        if not data or not data.billboard or not data.billboard.Parent then
            data = createESP(player)
            espCache[player] = data
        end
        if not data then continue end

        if data.billboard.Adornee ~= head then
            data.billboard.Adornee = head
        end

        data.billboard.Enabled    = true
        data.nameLabel.TextColor3 = getTeamColor(player)
        data.nameLabel.Text       = player.DisplayName
        data.distLabel.Text       = string.format("[%d studs]", math.floor(dist))

        local pct = humanoid.Health / math.max(humanoid.MaxHealth, 1)
        data.healthFill.Size = UDim2.new(pct, 0, 1, 0)
        data.healthFill.BackgroundColor3 =
            pct > 0.5  and Color3.fromRGB(0, 255, 0) or
            pct > 0.25 and Color3.fromRGB(255, 255, 0) or
            Color3.fromRGB(255, 0, 0)
    end

    -- чистка ушедших игроков (безопасно, через отдельный список)
    local toRemove = {}
    for player in pairs(espCache) do
        if not player.Parent then
            table.insert(toRemove, player)
        end
    end
    for _, player in ipairs(toRemove) do
        destroyESP(player)
    end
end

-- ========== FLY (Attachment + AlignOrientation + LinearVelocity) ==========
local flyAttachment = nil
local flyLinearVel  = nil
local flyAlignOri   = nil

local function destroyFlyObjects()
    if flyAttachment then flyAttachment:Destroy() flyAttachment = nil end
    if flyLinearVel  then flyLinearVel:Destroy()  flyLinearVel  = nil end
    if flyAlignOri   then flyAlignOri:Destroy()   flyAlignOri   = nil end
end

local function setupFly()
    local char = LocalPlayer.Character
    if not char then return end
    local hrp      = char:FindFirstChild("HumanoidRootPart")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid then return end

    destroyFlyObjects()

    flyAttachment = Instance.new("Attachment")
    flyAttachment.Name   = "FlyAttachment"
    flyAttachment.Parent = hrp

    flyLinearVel = Instance.new("LinearVelocity")
    flyLinearVel.Attachment0    = flyAttachment
    flyLinearVel.MaxForce       = math.huge
    flyLinearVel.VectorVelocity = Vector3.zero
    flyLinearVel.Parent         = hrp

    flyAlignOri = Instance.new("AlignOrientation")
    flyAlignOri.Attachment0    = flyAttachment
    flyAlignOri.Mode           = Enum.OrientationAlignmentMode.OneAttachment
    flyAlignOri.MaxTorque      = math.huge
    flyAlignOri.Responsiveness = Fly.responsiveness
    flyAlignOri.PrimaryAxisOnly = false
    local cam = workspace.CurrentCamera
    flyAlignOri.CFrame = cam and cam.CFrame or hrp.CFrame
    flyAlignOri.Parent = hrp

    humanoid.PlatformStand = true
end

local function removeFlyPhysics()
    destroyFlyObjects()
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.PlatformStand = false end
    end
end

local function setFly(state)
    Fly.enabled = state
    if state then
        setupFly()
    else
        removeFlyPhysics()
    end
end

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.4)
    if Fly.enabled then
        setupFly()
    end
end)

local function setDoorsRemoved(state)
    Doors.removed = state

    if state then
        table.clear(Doors.cache)
        -- Ищем папку Doors и объекты со словом Door в Workspace
        for _, obj in ipairs(workspace:GetDescendants()) do
            local parentName = obj.Parent and obj.Parent.Name:lower() or ""
            local objName    = obj.Name:lower()

            if obj:IsA("BasePart") and (parentName:find("door") or objName:find("door") or obj:FindFirstAncestor("Doors")) then
                Doors.cache[obj] = {
                    CanCollide   = obj.CanCollide,
                    Transparency = obj.Transparency,
                }
                obj.CanCollide   = false
                obj.Transparency = 1
            end
        end
    else
        -- Возвращаем все двери в исходное состояние
        for obj, props in pairs(Doors.cache) do
            if obj and obj.Parent then
                obj.CanCollide   = props.CanCollide
                obj.Transparency = props.Transparency
            end
        end
        table.clear(Doors.cache)
    end
end

-- ========== МЕНЮ ==========
local function buildMenu()
    local old = PlayerGui:FindFirstChild("ESP_Fly_Menu")
    if old then old:Destroy() end

    local gui = Instance.new("ScreenGui")
    gui.Name          = "ESP_Fly_Menu"
    gui.ResetOnSpawn  = false
    gui.Parent        = PlayerGui

    local frame = Instance.new("Frame")
    frame.Name                   = "Main"
    frame.Size                   = UDim2.new(0, 220, 0, 258)
    frame.Position               = UDim2.new(0, 20, 0.5, -75)
    frame.BackgroundColor3       = Color3.fromRGB(25, 25, 25)
    frame.BackgroundTransparency = 0.15
    frame.BorderSizePixel        = 0
    frame.Visible                = false
    frame.Parent                 = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = frame

    local title = Instance.new("TextLabel")
    title.Size                   = UDim2.new(1, 0, 0, 28)
    title.BackgroundTransparency = 1
    title.Text                   = "Menu  [RSHIFT]"
    title.TextColor3             = Color3.fromRGB(255, 255, 255)
    title.Font                   = Enum.Font.SourceSansBold
    title.TextSize               = 14
    title.Parent                 = frame

    local ON_COLOR  = Color3.fromRGB(40, 120, 60)
    local OFF_COLOR = Color3.fromRGB(45, 45, 45)

    local function makeButton(y, text)
        local btn = Instance.new("TextButton")
        btn.Size             = UDim2.new(1, -16, 0, 30)
        btn.Position         = UDim2.new(0, 8, 0, y)
        btn.BackgroundColor3 = OFF_COLOR
        btn.BorderSizePixel  = 0
        btn.TextColor3       = Color3.fromRGB(255, 255, 255)
        btn.Font             = Enum.Font.SourceSans
        btn.TextSize         = 14
        btn.Text             = text
        btn.AutoButtonColor  = true
        btn.Active           = true
        btn.Parent           = frame
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn
        return btn
    end

    -- ESP кнопка
    local espBtn = makeButton(32, "ESP: " .. (ESP.enabled and "ON" or "OFF"))
    espBtn.BackgroundColor3 = ESP.enabled and ON_COLOR or OFF_COLOR
    espBtn.MouseButton1Click:Connect(function()
        ESP.enabled = not ESP.enabled
        espBtn.Text = "ESP: " .. (ESP.enabled and "ON" or "OFF")
        espBtn.BackgroundColor3 = ESP.enabled and ON_COLOR or OFF_COLOR
        -- ЖЁСТКО и мгновенно: гасим/включаем все billboard'ы в папке
        setAllBillboardsEnabled(ESP.enabled)
    end)

    -- Fly кнопка
    local flyBtn = makeButton(68, "Fly: " .. (Fly.enabled and "ON" or "OFF"))
    flyBtn.BackgroundColor3 = Fly.enabled and ON_COLOR or OFF_COLOR
    flyBtn.MouseButton1Click:Connect(function()
        setFly(not Fly.enabled)
        flyBtn.Text = "Fly: " .. (Fly.enabled and "ON" or "OFF")
        flyBtn.BackgroundColor3 = Fly.enabled and ON_COLOR or OFF_COLOR
    end)

    -- Speed
    local speedLabel = Instance.new("TextLabel")
    speedLabel.Size                   = UDim2.new(0, 100, 0, 30)
    speedLabel.Position               = UDim2.new(0, 55, 0, 104)
    speedLabel.BackgroundTransparency = 1
    speedLabel.Text                   = "Speed: " .. Fly.speed .. " studs"
    speedLabel.TextColor3             = Color3.fromRGB(220, 220, 220)
    speedLabel.Font                   = Enum.Font.SourceSans
    speedLabel.TextSize               = 13
    speedLabel.Parent                 = frame

    local function makeSmallBtn(x, y, text, cb)
        local b = Instance.new("TextButton")
        b.Size             = UDim2.new(0, 30, 0, 30)
        b.Position         = UDim2.new(0, x, 0, y)
        b.BackgroundColor3 = OFF_COLOR
        b.BorderSizePixel  = 0
        b.Text             = text
        b.TextColor3       = Color3.fromRGB(255, 255, 255)
        b.Font             = Enum.Font.SourceSansBold
        b.TextSize         = 16
        b.Active           = true
        b.Parent           = frame
        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = b
        b.MouseButton1Click:Connect(cb)
        return b
    end

    makeSmallBtn(10, 104, "-", function()
        Fly.speed = math.max(10, Fly.speed - 10)
        speedLabel.Text = "Speed: " .. Fly.speed .. " studs"
    end)
    makeSmallBtn(165, 104, "+", function()
        Fly.speed = Fly.speed + 10
        speedLabel.Text = "Speed: " .. Fly.speed .. " studs"
    end)

    local doorsBtn = makeButton(140, "No Doors: OFF")
    doorsBtn.MouseButton1Click:Connect(function()
        setDoorsRemoved(not Doors.removed)
        doorsBtn.Text = "No Doors: " .. (Doors.removed and "ON" or "OFF")
        doorsBtn.BackgroundColor3 = Doors.removed and ON_COLOR or OFF_COLOR
    end)

    local wsBtn = makeButton(176, "WalkSpeed: OFF")
    wsBtn.MouseButton1Click:Connect(function()
        Speed.enabled = not Speed.enabled
        wsBtn.Text = "WalkSpeed: " .. (Speed.enabled and "ON" or "OFF")
        wsBtn.BackgroundColor3 = Speed.enabled and ON_COLOR or OFF_COLOR

        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and not Speed.enabled then
            hum.WalkSpeed = Speed.default
        end
    end)

    local wsLabel = Instance.new("TextLabel")
    wsLabel.Size                   = UDim2.new(0, 100, 0, 30)
    wsLabel.Position               = UDim2.new(0, 55, 0, 212)
    wsLabel.BackgroundTransparency = 1
    wsLabel.Text                   = "WS: " .. Speed.value
    wsLabel.TextColor3             = Color3.fromRGB(220, 220, 220)
    wsLabel.Font                   = Enum.Font.SourceSans
    wsLabel.TextSize               = 13
    wsLabel.Parent                 = frame

    makeSmallBtn(10, 212, "-", function()
        Speed.value = math.max(16, Speed.value - 5)
        wsLabel.Text = "WS: " .. Speed.value
    end)
    makeSmallBtn(165, 212, "+", function()
        Speed.value = Speed.value + 5
        wsLabel.Text = "WS: " .. Speed.value
    end)

    local function setFreeCam(state)
        FreeCam.enabled = state
        local cam = workspace.CurrentCamera
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")

        if state then
            if not cam then return end
            FreeCam.camCFrame = cam.CFrame
            local rx, ry, _ = cam.CFrame:ToEulerAnglesYXZ()
            FreeCam.pitch = math.deg(rx)
            FreeCam.yaw   = math.deg(ry)

            cam.CameraType = Enum.CameraType.Scriptable
            if hum then
                hum.WalkSpeed = 0
                hum.JumpPower = 0
            end
        else
            UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            if cam then
                cam.CameraType = Enum.CameraType.Custom
                if hum then
                    cam.CameraSubject = hum
                end
            end
            if hum then
                hum.WalkSpeed = Speed.enabled and Speed.value or Speed.default
                hum.JumpPower = 50
            end
        end
    end

    local fcBtn = makeButton(248, "FreeCam: OFF")
    fcBtn.MouseButton1Click:Connect(function()
        -- Если был включен Fly, лучше выключить его, чтобы персонаж не улетел вслепую
        if not FreeCam.enabled and Fly.enabled then
            setFly(false)
            flyBtn.Text = "Fly: OFF"
            flyBtn.BackgroundColor3 = OFF_COLOR
        end

        setFreeCam(not FreeCam.enabled)
        fcBtn.Text = "FreeCam: " .. (FreeCam.enabled and "ON" or "OFF")
        fcBtn.BackgroundColor3 = FreeCam.enabled and ON_COLOR or OFF_COLOR
    end)

    UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.RightShift then
            frame.Visible = not frame.Visible
        end
    end)

    return gui
end

buildMenu()

-- ========== ГЛАВНЫЙ ЦИКЛ ==========
local espInterval = 1 / math.max(ESP.updateHz, 1)
local accumulator = 0

getgenv().ESP_Fly_Loop = RunService.Heartbeat:Connect(function(dt)
    -- ---------- FLY ----------
    if Fly.enabled then
        if not flyLinearVel or not flyLinearVel.Parent
           or not flyAlignOri  or not flyAlignOri.Parent then
            setupFly()
        else
            local cam = workspace.CurrentCamera
            if cam then
                local forward = cam.CFrame.LookVector
                local right   = cam.CFrame.RightVector
                local up      = Vector3.new(0, 1, 0)

                local move = Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W)          then move += forward end
                if UserInputService:IsKeyDown(Enum.KeyCode.S)          then move -= forward end
                if UserInputService:IsKeyDown(Enum.KeyCode.D)          then move += right   end
                if UserInputService:IsKeyDown(Enum.KeyCode.A)          then move -= right   end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space)      then move += up      end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)then move -= up      end

                if move.Magnitude > 0 then
                    flyLinearVel.VectorVelocity = move.Unit * Fly.speed
                else
                    flyLinearVel.VectorVelocity = Vector3.zero
                end

                -- плавный разворот корпуса в сторону камеры
                flyAlignOri.CFrame = cam.CFrame
            end
        end
    end

        -- ---------- FREECAM ----------
    if FreeCam.enabled then
        local cam = workspace.CurrentCamera
        if cam and FreeCam.camCFrame then
            -- Поворот камеры при зажатой правой кнопке мыши
            if UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
                UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
                local delta = UserInputService:GetMouseDelta()
                FreeCam.yaw   -= delta.X * FreeCam.sensitivity
                FreeCam.pitch = math.clamp(FreeCam.pitch - delta.Y * FreeCam.sensitivity, -89, 89)
            else
                UserInputService.MouseBehavior = Enum.MouseBehavior.Default
            end

            local rot = CFrame.fromEulerAnglesYXZ(math.rad(FreeCam.pitch), math.rad(FreeCam.yaw), 0)
            local pos = FreeCam.camCFrame.Position

            local move = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W)           then move += rot.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S)           then move -= rot.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D)           then move += rot.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A)           then move -= rot.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space)       then move += Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.yAxis end

            -- Ускорение камеры при зажатом LeftShift
            local mult = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and 2.5 or 1
            if move.Magnitude > 0 then
                pos += move.Unit * (FreeCam.speed * mult * dt)
            end

            FreeCam.camCFrame = CFrame.new(pos) * rot
            cam.CFrame = FreeCam.camCFrame
        end
    end

        -- ---------- WALKSPEED ----------
    if Speed.enabled then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.WalkSpeed ~= Speed.value then
            hum.WalkSpeed = Speed.value
        end
    end

    -- ---------- ESP ----------
    accumulator += dt
    if accumulator >= espInterval then
        accumulator = 0
        local ok, err = pcall(updateAllESP)
        if not ok then
            warn("[ESP] error:", err)
        end
    end
end)

Players.PlayerRemoving:Connect(destroyESP)
