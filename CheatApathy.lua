-- ==========================================
--  CRIMINALITY AIMBOT + ESP SCRIPT (FIXED VERSION)
--  С УЧЁТОМ ВСЕХ ИСПРАВЛЕНИЙ И ОПТИМИЗАЦИЕЙ
-- ==========================================
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local guiBind = Enum.KeyCode.Insert
local waitingForBind = false
local bind2 = Enum.KeyCode.G
local waitingForBind2 = false
local isAimOn = false

local function SetGuiBind(keyCode)
    if typeof(keyCode) ~= "EnumItem" then
        return
    end

    if keyCode.EnumType ~= Enum.KeyCode then
        return
    end

    guiBind = keyCode
end

local dragging = false

UserInputService.WindowFocusReleased:Connect(function()
    dragging = false
end)
local Lighting = game:GetService("Lighting") -- ✅ Исправление: объявление сервиса
print("[Criminality] Script started")

local success, result = pcall(function()
    local CoreGui = game:GetService("CoreGui")
    assert(CoreGui, "CoreGui unavailable")

    local testGui = Instance.new("ScreenGui")
    testGui.Name = "CriminalityTest"
    testGui.ResetOnSpawn = false
    testGui.Parent = CoreGui

    return testGui
end)

if success then
    print("[Criminality] GUI test successful")
    result:Destroy()
else
    warn("[Criminality] GUI ERROR: " .. tostring(result))
end
-- === НАСТРОЙКИ ===
local KEYBIND = Enum.UserInputType.MouseButton2
local AIM_SPEED = 0.15
local FOV_THRESHOLD = 0.6

-- === ЗАЩИТА ОТ ДУБЛИКАТОВ GUI ===
if game.CoreGui:FindFirstChild("CriminalityAimGUI") then
    game.CoreGui.CriminalityAimGUI:Destroy()
end

-- === СОЗДАНИЕ GUI ===
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CriminalityAimGUI"
screenGui.ResetOnSpawn = false
local CoreGui = game:GetService("CoreGui")
screenGui.Parent = CoreGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainUI"
mainFrame.BackgroundTransparency = 0.65
mainFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
-- ✅ Исправление: размер и позиция подгоняются под высоту кнопок (Y scale 0-1 покрывает высоту фрейма)
mainFrame.Size = UDim2.fromOffset(400, 400)
mainFrame.Position = UDim2.new(0.5, -200, 0.5, -200) -- Центрирование по экрану
mainFrame.Parent = screenGui

-- === ЭЛЕМЕНТЫ UI ===
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "ToggleBtn"
toggleBtn.Text = "Свернуть"
toggleBtn.Size = UDim2.fromOffset(384, 36)
toggleBtn.Position = UDim2.fromOffset(8, 8)
toggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.SourceSansBold
toggleBtn.TextSize = 16
toggleBtn.Parent = mainFrame

local aimToggleBtn = Instance.new("TextButton")
aimToggleBtn.Name = "AimToggle"
aimToggleBtn.Text = "Aimbot: OFF"
aimToggleBtn.Size = UDim2.fromOffset(184, 48)
aimToggleBtn.Position = UDim2.fromOffset(8, 56)
aimToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
aimToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
aimToggleBtn.Font = Enum.Font.SourceSansBold
aimToggleBtn.TextSize = 14
aimToggleBtn.Parent = mainFrame

local espToggleBtn = Instance.new("TextButton")
espToggleBtn.Name = "ESPBtn"
espToggleBtn.Text = "ESP: OFF"
espToggleBtn.Size = UDim2.fromOffset(184, 48)
espToggleBtn.Position = UDim2.fromOffset(208, 56)
espToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
espToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
espToggleBtn.Font = Enum.Font.SourceSansBold
espToggleBtn.TextSize = 14
espToggleBtn.Parent = mainFrame

local nickEspToggleBtn = Instance.new("TextButton")
nickEspToggleBtn.Name = "NickEspToggle"
nickEspToggleBtn.Text = "NicknameESP: OFF"
nickEspToggleBtn.Size = UDim2.fromOffset(184, 48)
nickEspToggleBtn.Position = UDim2.fromOffset(8, 112)
nickEspToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
nickEspToggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
nickEspToggleBtn.Font = Enum.Font.SourceSansBold
nickEspToggleBtn.TextSize = 13
nickEspToggleBtn.Parent = mainFrame

local espNameBox = Instance.new("TextBox")
espNameBox.Name = "ESPNameInput"
espNameBox.PlaceholderText = "Никнейм (или пусто для всех)"
espNameBox.Size = UDim2.fromOffset(384, 42)
espNameBox.Position = UDim2.fromOffset(8, 224)
espNameBox.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
espNameBox.TextColor3 = Color3.fromRGB(255, 255, 255)
espNameBox.Font = Enum.Font.SourceSans
espNameBox.TextSize = 13
espNameBox.Parent = mainFrame

local bindInfo = Instance.new("TextButton")
bindInfo.Name = "BindInfo"
bindInfo.Text = "GUI Bind: INSERT"
bindInfo.Size = UDim2.fromOffset(384, 34)
bindInfo.Position = UDim2.fromOffset(8, 274)
bindInfo.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
bindInfo.TextColor3 = Color3.fromRGB(255, 255, 255)
bindInfo.Font = Enum.Font.SourceSans
bindInfo.TextSize = 13
bindInfo.Parent = mainFrame

bindInfo.MouseButton1Click:Connect(function()
    waitingForBind = true
    bindInfo.Text = "Нажми клавишу..."
    bindInfo.BackgroundColor3 = Color3.fromRGB(180, 120, 0)
end)

local bind2Info = Instance.new("TextButton")
bind2Info.Name = "Bind2Info"
bind2Info.Text = "Aimbot Bind: G"
bind2Info.Size = UDim2.fromOffset(384, 34)
bind2Info.Position = UDim2.fromOffset(8, 314)
bind2Info.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
bind2Info.TextColor3 = Color3.fromRGB(255, 255, 255)
bind2Info.Font = Enum.Font.SourceSans
bind2Info.TextSize = 13
bind2Info.Parent = mainFrame

bind2Info.MouseButton1Click:Connect(function()
    waitingForBind2 = true
    waitingForBind = false

    bind2Info.Text = "Нажми клавишу для Aimbot..."
    bind2Info.BackgroundColor3 = Color3.fromRGB(180, 120, 0)
end)

local noclipBtn = Instance.new("TextButton")
noclipBtn.Name = "NoclipBtn"
noclipBtn.Text = "Noclip: OFF"
noclipBtn.Size = UDim2.fromOffset(184, 48)
noclipBtn.Position = UDim2.fromOffset(208, 112)
noclipBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
noclipBtn.TextColor3 = Color3.fromRGB(255, 255, 255) -- ✅ Исправление опечатки
noclipBtn.Font = Enum.Font.SourceSansBold
noclipBtn.TextSize = 14
noclipBtn.Parent = mainFrame

local speedBtn = Instance.new("TextButton")
speedBtn.Name = "SpeedBtn"
speedBtn.Text = "Speed: OFF"
speedBtn.Size = UDim2.fromOffset(184, 48)
speedBtn.Position = UDim2.fromOffset(8, 168) -- ✅ Исправление: последний элемент в пределах фрейма
speedBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
speedBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
speedBtn.Font = Enum.Font.SourceSansBold
speedBtn.TextSize = 14
speedBtn.Parent = mainFrame

local fullBrightBtn = Instance.new("TextButton")
fullBrightBtn.Name = "FullBrightBtn"
fullBrightBtn.Text = "FullBright: OFF"
fullBrightBtn.Size = UDim2.fromOffset(184, 48)
fullBrightBtn.Position = UDim2.fromOffset(208, 168) -- ✅ Исправление: выходит за границы, поднимем фрейм или кнопку
fullBrightBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
fullBrightBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
fullBrightBtn.Font = Enum.Font.SourceSansBold
fullBrightBtn.TextSize = 14
fullBrightBtn.Parent = mainFrame

-- === ЛОГИКА GUI ===
local guiVisible = true
mainFrame.Visible = true

toggleBtn.MouseButton1Click:Connect(function()
print("[DEBUG] Toggle button clicked")
    if guiVisible then
        mainFrame.Visible = false
        toggleBtn.Text = "Показать"
        guiVisible = false
    else
        mainFrame.Visible = true
        toggleBtn.Text = "Свернуть"
        guiVisible = true
    end
end)

-- ✅ Исправление: Ключ Insert для показа/скрытия окна (так как кнопка скрылась вместе с фреймом)
UserInputService.InputBegan:Connect(function(input, processed)

    -- Назначение клавиши Aimbot
    if waitingForBind2 then
        if input.UserInputType == Enum.UserInputType.Keyboard
            and input.KeyCode ~= Enum.KeyCode.Unknown then

            bind2 = input.KeyCode
            waitingForBind2 = false

            bind2Info.Text = "Aimbot Bind: " .. bind2.Name
            bind2Info.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        end
        return
    end

    -- Назначение клавиши GUI
    if waitingForBind then
        if input.UserInputType == Enum.UserInputType.Keyboard
            and input.KeyCode ~= Enum.KeyCode.Unknown then

            guiBind = input.KeyCode
            waitingForBind = false

            bindInfo.Text = "GUI Bind: " .. guiBind.Name
            bindInfo.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
        end
        return
    end

    if processed then return end

    -- GUI Bind
    if input.KeyCode == guiBind then
        mainFrame.Visible = not mainFrame.Visible

        toggleBtn.Text = mainFrame.Visible
            and "Свернуть"
            or "Показать"

        guiVisible = mainFrame.Visible

    -- Aimbot Bind
    elseif input.KeyCode == bind2 then
        isAimOn = not isAimOn

        aimToggleBtn.Text = isAimOn
            and "Aimbot: ON"
            or "Aimbot: OFF"

        aimToggleBtn.BackgroundColor3 = isAimOn
            and Color3.fromRGB(0, 255, 0)
            or Color3.fromRGB(40, 40, 40)
    end
end)
-- === ПЕРЕТАСКИВАНИЕ GUI ===
local dragStartPos = nil
local offset = nil

mainFrame.InputBegan:Connect(function(input)
print("[DEBUG] MainFrame InputBegan:", input.UserInputType)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local clickedOnBtn = false
        for _, child in ipairs(mainFrame:GetChildren()) do
            if child:IsA("TextButton") or child:IsA("TextBox") or child:IsA("TextLabel") then
                local absPos = child.AbsolutePosition
                local absSize = child.AbsoluteSize
                if input.Position.X >= absPos.X and input.Position.X <= absPos.X + absSize.X and
                   input.Position.Y >= absPos.Y and input.Position.Y <= absPos.Y + absSize.Y then
                    clickedOnBtn = true
                    break
                end
            end
        end

        if not clickedOnBtn then
            dragging = true
            dragStartPos = input.Position
            offset = Vector2.new(mainFrame.AbsolutePosition.X, mainFrame.AbsolutePosition.Y)
        end
    end
end)

mainFrame.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement and dragging then
        local delta = input.Position - dragStartPos
        mainFrame.Position = UDim2.new(0, offset.X + delta.X, 0, offset.Y + delta.Y)
    end
end)

-- === AIMBOT ЛОГИКА ===
local aimActive = false

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.UserInputType == KEYBIND then
        aimActive = true
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == KEYBIND then
        aimActive = false
    end
end)

aimToggleBtn.MouseButton1Click:Connect(function()
    print("[DEBUG] Aim button clicked")
    isAimOn = not isAimOn
    if isAimOn then
        aimToggleBtn.Text = "Aimbot: ON"
        aimToggleBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    else
        aimToggleBtn.Text = "Aimbot: OFF"
        aimToggleBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
    end
end)

-- ==========================================
-- === ESP LOGIC (REWORKED) ===
-- ==========================================

local espActive = false
local nickEspActive = false

local espHighlights = {}
local nickEspBillboards = {}

local ESPUpdateConnection

-- Получение фильтра из TextBox
local function GetESPFilter()
    return string.lower(
        (espNameBox.Text or ""):match("^%s*(.-)%s*$")
    )
end

-- Проверка никнейма
local function MatchesPlayer(player, filterName)
    -- Пустое поле = все игроки
    if filterName == nil or filterName == "" then
        return true
    end

    return string.lower(player.Name) == filterName
        or string.lower(player.DisplayName) == filterName
end

-- Обновление кнопок
local function UpdateESPButtons()
    espToggleBtn.Text = espActive and "ESP: ON" or "ESP: OFF"

    espToggleBtn.BackgroundColor3 = espActive
        and Color3.fromRGB(0, 170, 0)
        or Color3.fromRGB(40, 40, 40)

    nickEspToggleBtn.Text = nickEspActive
        and "NicknameESP: ON"
        or "NicknameESP: OFF"

    nickEspToggleBtn.BackgroundColor3 = nickEspActive
        and Color3.fromRGB(0, 170, 0)
        or Color3.fromRGB(40, 40, 40)
end

-- Очистка ESP
local function ClearESP()
    for char, highlight in pairs(espHighlights) do
        if highlight then
            highlight:Destroy()
        end

        espHighlights[char] = nil
    end
end

-- Очистка Nickname ESP
local function ClearNickESP()
    for char, billboard in pairs(nickEspBillboards) do
        if billboard then
            billboard:Destroy()
        end

        nickEspBillboards[char] = nil
    end
end

-- ==========================================
-- ESP UPDATE
-- ==========================================

local function updateESP()
    if not espActive then
        ClearESP()
        return
    end

    local localPlayer = Players.LocalPlayer
    local filterName = GetESPFilter()
    local targets = {}

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= localPlayer
            and MatchesPlayer(player, filterName)
            and player.Character then

            local character = player.Character
            local humanoid = character:FindFirstChildOfClass("Humanoid")

            if humanoid and humanoid.Health > 0 then
                targets[character] = true
            end
        end
    end

    -- Удаляем ненужные Highlight
    for char, highlight in pairs(espHighlights) do
        if not targets[char] then
            highlight:Destroy()
            espHighlights[char] = nil
        end
    end

    -- Создаём недостающие Highlight
    for char in pairs(targets) do
        local highlight = espHighlights[char]

        if not highlight or not highlight.Parent then
            highlight = Instance.new("Highlight")
            highlight.Name = "ESP_Highlight"
            highlight.Adornee = char
            highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
            highlight.OutlineTransparency = 0
            highlight.FillTransparency = 0.8
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.Parent = workspace

            espHighlights[char] = highlight
        end
    end
end

-- ==========================================
-- NICKNAME ESP UPDATE
-- ==========================================

local function updateNickEsp()
    if not nickEspActive then
        ClearNickESP()
        return
    end

    local localPlayer = Players.LocalPlayer
    local filterName = GetESPFilter()
    local targets = {}

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= localPlayer
            and MatchesPlayer(player, filterName)
            and player.Character then

            local character = player.Character
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local head = character:FindFirstChild("Head")

            if humanoid and humanoid.Health > 0 and head then
                targets[character] = {
                    Player = player,
                    Head = head
                }
            end
        end
    end

    -- Удаление старых объектов
    for char, billboard in pairs(nickEspBillboards) do
        if not targets[char] then
            billboard:Destroy()
            nickEspBillboards[char] = nil
        end
    end

    -- Создание и обновление объектов
    for char, data in pairs(targets) do
        local billboard = nickEspBillboards[char]

        if not billboard or not billboard.Parent then
            billboard = Instance.new("BillboardGui")
            billboard.Name = "NicknameESP"
            billboard.AlwaysOnTop = true
            billboard.Size = UDim2.fromOffset(180, 40)
            billboard.StudsOffset = Vector3.new(0, 2.5, 0)
            billboard.Adornee = data.Head
            billboard.Parent = char

            local label = Instance.new("TextLabel")
            label.Name = "PlayerName"
            label.BackgroundTransparency = 1
            label.Size = UDim2.fromScale(1, 1)
            label.Font = Enum.Font.SourceSansBold
            label.TextSize = 18
            label.TextColor3 = Color3.fromRGB(255, 255, 255)
            label.TextStrokeTransparency = 0
            label.Parent = billboard

            nickEspBillboards[char] = billboard
        end

        billboard.Adornee = data.Head

        local label = billboard:FindFirstChild("PlayerName")

        if label then
            label.Text = data.Player.DisplayName
                .. " (@" .. data.Player.Name .. ")"
        end
    end
end

-- ==========================================
-- BUTTON CONNECTIONS
-- ==========================================

espToggleBtn.MouseButton1Click:Connect(function()
    espActive = not espActive

    if espActive then
        espNameBox.Text = ""
    end

    print("[ESP] Enabled:", espActive)

    UpdateESPButtons()
    updateESP()
end)

nickEspToggleBtn.MouseButton1Click:Connect(function()
    nickEspActive = not nickEspActive

    if nickEspActive then
        espNameBox.Text = ""
    end

    print("[Nickname ESP] Enabled:", nickEspActive)

    UpdateESPButtons()
    updateNickEsp()
end)

-- ==========================================
-- TEXTBOX UPDATE
-- ==========================================

espNameBox:GetPropertyChangedSignal("Text"):Connect(function()
    if espActive then
        updateESP()
    end

    if nickEspActive then
        updateNickEsp()
    end
end)

-- ==========================================
-- AUTOMATIC UPDATE
-- ==========================================

local updateAccumulator = 0

ESPUpdateConnection = RunService.Heartbeat:Connect(function(deltaTime)
    updateAccumulator = updateAccumulator + deltaTime

    if updateAccumulator < 0.25 then
        return
    end

    updateAccumulator = 0

    if espActive then
        updateESP()
    end

    if nickEspActive then
        updateNickEsp()
    end
end)

print("[ESP] ESP system initialized")

-- === NICKNAME ESP ЛОГИКА ===

-- ==========================================
-- === NOCLIP LOGIC (FIXED) ===
-- ==========================================
local noclipActive = false
local Noclip2Original = setmetatable({}, {__mode = "k"})
local Noclip2Connection

noclipBtn.MouseButton1Click:Connect(function()
    noclipActive = not noclipActive
    if noclipActive then
        noclipBtn.Text = "Noclip: ON"
        noclipBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)

        Noclip2Original = setmetatable({}, {__mode = "k"})
        Noclip2Connection = RunService.Heartbeat:Connect(function()
            local character = Players.LocalPlayer.Character
            if not character then return end
            
            -- ✅ Исправление: обработка новых частей при респауне
            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") and Noclip2Original[part] == nil then
                    Noclip2Original[part] = part.CanCollide
                end
                -- ✅ Исправление: проверка наличия свойства CanCollide перед присваиванием
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end)
    else
        noclipBtn.Text = "Noclip: OFF"
        noclipBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)

        if Noclip2Connection then
            Noclip2Connection:Disconnect()
            Noclip2Connection = nil
        end
        
        -- ✅ Исправление: восстановление оригинальных значений
        for part, original in pairs(Noclip2Original) do
            if part and part:IsA("BasePart") then
                part.CanCollide = original
            end
        end
        Noclip2Original = setmetatable({}, {__mode = "k"})
    end
end)

-- ==========================================
-- === SPEED LOGIC (FIXED) ===
-- ==========================================
local speedActive = false
local SpeedConnection
local originalSpeed = nil -- ✅ Исправление: сохранение оригинальной скорости

speedBtn.MouseButton1Click:Connect(function()
    speedActive = not speedActive
    if speedActive then
        speedBtn.Text = "Speed: ON"
        speedBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)

        SpeedConnection = RunService.Heartbeat:Connect(function()
            local character = Players.LocalPlayer.Character
            if not character then return end
            
            local hrp = character:FindFirstChild("HumanoidRootPart")
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            
            -- ✅ Исправление: проверка состояния Humanoid и сохранение оригинальной скорости
            if hrp and humanoid and humanoid.Health > 0 then
                if originalSpeed == nil then
                    originalSpeed = hrp.AssemblyLinearVelocity
                end
                
                local moveDir = humanoid.MoveDirection
                if moveDir.Magnitude > 0.1 then -- ✅ Исправление: проверка направления движения
                    hrp.AssemblyLinearVelocity = (moveDir * 40) + Vector3.new(0, hrp.AssemblyLinearVelocity.Y, 0)
                end
            end
        end)
    else
        speedBtn.Text = "Speed: OFF"
        speedBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)

        if SpeedConnection then
            SpeedConnection:Disconnect()
            SpeedConnection = nil
        end
        
        -- ✅ Исправление: восстановление оригинальной скорости
        local character = Players.LocalPlayer.Character
        local hrp = character and character:FindFirstChild("HumanoidRootPart")
        if hrp and originalSpeed then
            hrp.AssemblyLinearVelocity = originalSpeed
            originalSpeed = nil
        end
    end
end)

-- ==========================================
-- === FULLBRIGHT LOGIC (FIXED) ===
-- ==========================================
local fullbrightActive = false
local FullBright_Connection
local OriginalValues = {}

fullBrightBtn.MouseButton1Click:Connect(function()
    fullbrightActive = not fullbrightActive
    if fullbrightActive then
        fullBrightBtn.Text = "FullBright: ON"
        fullBrightBtn.BackgroundColor3 = Color3.fromRGB(0, 255, 0)

        OriginalValues = {
            ClockTime = Lighting.ClockTime,
            Brightness = Lighting.Brightness,
            Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
            ColorShift_Top = Lighting.ColorShift_Top,
            FogStart = Lighting.FogStart,
            FogEnd = Lighting.FogEnd
        }

        local function ApplyFullBright()
            Lighting.Brightness = 5
            Lighting.ClockTime = 14
            Lighting.Ambient = Color3.new(1, 1, 1)
            Lighting.OutdoorAmbient = Color3.new(1, 1, 1)
            Lighting.ColorShift_Top = Color3.new(0, 0, 0)
            Lighting.FogStart = 100000
            Lighting.FogEnd = 100000
        end

        ApplyFullBright()
        FullBright_Connection = RunService.RenderStepped:Connect(function()
            if not fullbrightActive then return end
            ApplyFullBright()
        end)
    else
        fullBrightBtn.Text = "FullBright: OFF"
        fullBrightBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 40)

        if FullBright_Connection then
            FullBright_Connection:Disconnect()
            FullBright_Connection = nil
        end

        -- ✅ Исправление: безопасное восстановление настроек
        pcall(function()
            for property, value in pairs(OriginalValues) do
                Lighting[property] = value
            end
        end)
        OriginalValues = {}
    end
end)

-- ==========================================
-- === AIMBOT LOOP (FIXED) ===
-- ==========================================
RunService.RenderStepped:Connect(function()
    if not isAimOn or not aimActive then return end

    local camera = workspace.CurrentCamera
    if not camera then return end

    local camCFrame = camera.CFrame
    local camPos = camCFrame.Position
    local camDir = camCFrame.LookVector

    local bestTarget = nil
    local bestDot = -1

    for _, player in ipairs(Players:GetChildren()) do
        if player ~= Players.LocalPlayer and player.Character then
            local char = player.Character
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            
            -- ✅ Исправление: проверка здоровья и наличие Humanoid
            if not humanoid or humanoid.Health <= 0 then continue end
            
            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then continue end

            local targetPos = root.Position
            local direction = targetPos - camPos

            if direction.Magnitude > 0.1 then
                local dirToTarget = direction.Unit
                local dot = camDir:Dot(dirToTarget)

                if dot > bestDot and dot > FOV_THRESHOLD then
                    bestDot = dot
                    bestTarget = root
                end
            end
        end
    end

    if bestTarget then
        local goalCFrame = CFrame.new(camPos, bestTarget.Position)
        camera.CFrame = camera.CFrame:Lerp(goalCFrame, AIM_SPEED)
    end
end)

-- ✅ Исправление: Синхронизация с респауном (CharacterAdded)
Players.LocalPlayer.CharacterAdded:Connect(function(character)
    if noclipActive and not Noclip2Connection then
        Noclip2Connection = RunService.Heartbeat:Connect(function()
            if not noclipActive then return end

            for _, part in ipairs(character:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end)
    end

    if espActive then
        task.wait(0.5)
        updateESP()
    end

    if nickEspActive then
        task.wait(0.5)
        updateNickEsp()
    end
end)

-- ✅ Удаление связей при закрытии скрипта (защита от утечек)
screenGui.Destroying:Connect(function()

    if ESPUpdateConnection then
        ESPUpdateConnection:Disconnect()
        ESPUpdateConnection = nil
    end

    for char, hl in pairs(espHighlights) do
        if hl then
            hl:Destroy()
        end
    end

    for char, bg in pairs(nickEspBillboards) do
        if bg then
            bg:Destroy()
        end
    end

    if Noclip2Connection then
        Noclip2Connection:Disconnect()
    end

    if SpeedConnection then
        SpeedConnection:Disconnect()
    end

    if FullBright_Connection then
        FullBright_Connection:Disconnect()
    end

end)

print("✅ Criminality Aimbot + ESP Script Loaded Successfully")
print("[DEBUG] All GUI handlers initialized")