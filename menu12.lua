local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

-- Безопасное ожидание загрузки важных папок данных игрока (чтобы скрипт не вылетал на старте)
local Data = LocalPlayer:WaitForChild("Data", 20)
local Level = Data and Data:WaitForChild("Level", 20)

getgenv().BFSettings = {
AutoFarmLevel = false,
FarmTool = "Melee", -- "Melee", "Sword", "Fruit"
BringMobs = true,   -- Стягивание мобов

-- Статистика
AutoStats = false,
StatTarget = "Melee", -- "Melee", "Defense", "Sword", "Gun", "Demon Fruit"

-- Сундуки
AutoCollectChests = false,
ChestCount = 0,

-- Фрукты
FruitESP = false,

-- Авто-Раса
AutoRaceV2 = false,
AutoRaceV3 = false,

-- Общие
NoClip = false,


}

-- База данных квестов для 1 моря
local LevelQuests = {
{MinLevel = 1, QuestName = "BanditQuest1", QuestGiver = "Bandit Recruiter", TargetNPC = "Bandit", QuestID = 1, Position = Vector3.new(1059, 15, 1549)},
{MinLevel = 10, QuestName = "MonkeyQuest1", QuestGiver = "Monkey Trainer", TargetNPC = "Monkey", QuestID = 1, Position = Vector3.new(-1598, 36, 153)},
{MinLevel = 15, QuestName = "GorillaQuest1", QuestGiver = "Monkey Trainer", TargetNPC = "Gorilla", QuestID = 2, Position = Vector3.new(-1598, 36, 153)},
{MinLevel = 30, QuestName = "PirateQuest1", QuestGiver = "Pirate Adventurer", TargetNPC = "Pirate", QuestID = 1, Position = Vector3.new(-1134, 4, 3824)},
{MinLevel = 75, QuestName = "DesertQuest1", QuestGiver = "Desert Adventurer", TargetNPC = "Desert Bandit", QuestID = 1, Position = Vector3.new(894, 6, 4383)},
{MinLevel = 90, QuestName = "DesertQuest2", QuestGiver = "Desert Adventurer", TargetNPC = "Desert Officer", QuestID = 2, Position = Vector3.new(894, 6, 4383)}
}

-- Автоматическое определение текущего моря
local CurrentSea = 1
local placeId = game.PlaceId
if placeId == 275391518 then
CurrentSea = 1
elseif placeId == 4442272144 then
CurrentSea = 2
elseif placeId == 7407953350 then
CurrentSea = 3
end

-- Система уведомлений на экране
local function showNotification(title, text, duration)
pcall(function()
local bindable = Instance.new("BindableFunction")
game:GetService("StarterGui"):SetCore("SendNotification", {
Title = title,
Text = text,
Duration = duration or 4,
Callback = bindable
})
end)
end

-- Логика безопасных перемещений (Tween Teleport)
local function secureTeleport(targetCFrame)
local character = LocalPlayer.Character
if character and character:FindFirstChild("HumanoidRootPart") then
getgenv().BFSettings.NoClip = true
local hrp = character.HumanoidRootPart
local distance = (hrp.Position - targetCFrame.Position).Magnitude

    if distance < 150 then
        hrp.CFrame = targetCFrame
    else
        -- Плавный полет во избежание киков
        local speed = 350 
        local duration = distance / speed
        local tween = TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = targetCFrame})
        tween:Play()
        tween.Completed:Wait()
    end
    getgenv().BFSettings.NoClip = false
end


end

-- Постоянный NoClip во время активных функций
RunService.Stepped:Connect(function()
if getgenv().BFSettings.AutoFarmLevel or getgenv().BFSettings.NoClip or getgenv().BFSettings.AutoCollectChests or getgenv().BFSettings.AutoRaceV2 or getgenv().BFSettings.AutoRaceV3 then
local character = LocalPlayer.Character
if character then
for _, part in pairs(character:GetChildren()) do
if part:IsA("BasePart") then
part.CanCollide = false
end
end
end
end
end)

-- Экипировка оружия
local function equipTool()
local character = LocalPlayer.Character
local backpack = LocalPlayer:FindFirstChild("Backpack")
if not character or not backpack then return end

local searchType = getgenv().BFSettings.FarmTool
local toolToEquip = nil

for _, tool in pairs(backpack:GetChildren()) do
    if tool:IsA("Tool") then
        if searchType == "Melee" and (tool.ToolTip == "Melee" or tool:FindFirstChild("Combat")) then
            toolToEquip = tool
            break
        elseif searchType == "Sword" and tool.ToolTip == "Sword" then
            toolToEquip = tool
            break
        elseif searchType == "Fruit" and tool.ToolTip == "Blox Fruit" then
            toolToEquip = tool
            break
        end
    end
end

if toolToEquip then
    toolToEquip.Parent = character
elseif character:FindFirstChildOfClass("Tool") == nil then
    local anyTool = backpack:FindFirstChildOfClass("Tool")
    if anyTool then anyTool.Parent = character end
end


end

-- Быстрый автокликер
local function performAttack()
local character = LocalPlayer.Character
if character then
local tool = character:FindFirstChildOfClass("Tool")
if tool then
tool:Activate()
end
end
local virtualUser = game:GetService("VirtualUser")
virtualUser:CaptureController()
virtualUser:ClickButton1(Vector2.new(800, 800))
end

-- Поиск лучшего квеста на основе уровня
local function getBestQuest()
local currentLevel = Level and Level.Value or 1
local bestQuest = LevelQuests[1]
for _, quest in ipairs(LevelQuests) do
if currentLevel >= quest.MinLevel then
bestQuest = quest
end
end
return bestQuest
end

-- Стягивание мобов в одну точку
local function bringEnemies(targetName, centralCFrame)
if not getgenv().BFSettings.BringMobs then return end
for _, enemy in pairs(workspace.Enemies:GetChildren()) do
if enemy.Name == targetName and enemy:FindFirstChild("HumanoidRootPart") and enemy:FindFirstChild("Humanoid") and enemy.Humanoid.Health > 0 then
enemy.HumanoidRootPart.CanCollide = false
enemy.HumanoidRootPart.CFrame = centralCFrame
enemy.Humanoid.Active = false
end
end
end

-- Главный цикл автоматического фарма уровня
task.spawn(function()
while true do
task.wait(0.1)
if getgenv().BFSettings.AutoFarmLevel then
pcall(function()
local character = LocalPlayer.Character
if character and character:FindFirstChild("HumanoidRootPart") then
local hrp = character.HumanoidRootPart
local questInfo = getBestQuest()

                local mainGui = LocalPlayer.PlayerGui:FindFirstChild("Main")
                local questFolder = mainGui and mainGui:FindFirstChild("Quest")
                local hasQuest = questFolder and questFolder.Visible
                
                if not hasQuest then
                    -- Летим брать квест
                    local questGiverPos = questInfo.Position
                    if (hrp.Position - questGiverPos).Magnitude > 25 then
                        secureTeleport(CFrame.new(questGiverPos + Vector3.new(0, 5, 0)))
                    else
                        local args = {
                            [1] = "StartQuest",
                            [2] = questInfo.QuestName,
                            [3] = questInfo.QuestID
                        }
                        ReplicatedStorage.Remotes.CommF_:InvokeServer(unpack(args))
                    end
                else
                    -- Квест взят, ищем цель
                    local targetEnemy = nil
                    for _, enemy in pairs(workspace.Enemies:GetChildren()) do
                        if enemy.Name == questInfo.TargetNPC and enemy:FindFirstChild("Humanoid") and enemy.Humanoid.Health > 0 then
                            targetEnemy = enemy
                            break
                        end
                    end
                    
                    if not targetEnemy then
                        -- Летим на точку спавна мобов
                        for _, spawnPoint in pairs(workspace._WorldOrigin.EnemySpawns:GetChildren()) do
                            if spawnPoint.Name == questInfo.TargetNPC then
                                secureTeleport(spawnPoint.CFrame + Vector3.new(0, 20, 0))
                                break
                            end
                        end
                    else
                        local enemyHrp = targetEnemy:FindFirstChild("HumanoidRootPart")
                        if enemyHrp then
                            bringEnemies(questInfo.TargetNPC, enemyHrp.CFrame)
                            
                            -- Позиционирование персонажа БЕЗОПАСНО НАД мобами (на 9 единиц выше)
                            hrp.CFrame = enemyHrp.CFrame * CFrame.new(0, 9, 0) * CFrame.Angles(math.rad(-90), 0, 0)
                            
                            equipTool()
                            performAttack()
                        end
                    end
                end
            end
        end)
    end
end


end)

-- Исправленный автофарм и сбор сундуков
task.spawn(function()
while true do
task.wait(0.2)
if getgenv().BFSettings.AutoCollectChests then
pcall(function()
local chests = {}
-- Ищем сундуки во всех возможных папках игры
for _, obj in pairs(workspace:GetChildren()) do
if obj.Name:find("Chest") and obj:IsA("BasePart") then
table.insert(chests, obj)
end
end

            if #chests > 0 then
                local character = LocalPlayer.Character
                if character and character:FindFirstChild("HumanoidRootPart") then
                    local hrp = character.HumanoidRootPart
                    local closestChest = nil
                    local minDist = math.huge
                    
                    for _, chest in pairs(chests) do
                        local dist = (hrp.Position - chest.Position).Magnitude
                        if dist < minDist then
                            minDist = dist
                            closestChest = chest
                        end
                    end
                    
                    if closestChest then
                        secureTeleport(closestChest.CFrame)
                        task.wait(0.35) -- Время на регистрацию сбора сервером
                        getgenv().BFSettings.ChestCount = getgenv().BFSettings.ChestCount + 1
                    end
                end
            else
                task.wait(1)
            end
        end)
    end
end


end)

-- Авто-прокачка характеристик
task.spawn(function()
while true do
task.wait(0.5)
if getgenv().BFSettings.AutoStats then
pcall(function()
local points = Data and Data:FindFirstChild("Points") and Data.Points.Value or 0
if points > 0 then
local args = {
[1] = "AddPoint",
[2] = getgenv().BFSettings.StatTarget,
[3] = points
}
ReplicatedStorage.Remotes.CommF_:InvokeServer(unpack(args))
end
end)
end
end
end)

-- АВТОМАТИЧЕСКАЯ РАСА V2 И V3
task.spawn(function()
while true do
task.wait(1)

    -- === АВТО-РАСА V2 (ЦВЕТЫ) ===
    if getgenv().BFSettings.AutoRaceV2 then
        pcall(function()
            if CurrentSea ~= 2 then
                showNotification("Авто-Раса V2", "Пожалуйста, перейдите во 2 море!", 5)
                getgenv().BFSettings.AutoRaceV2 = false
                return
            end
            
            local hasRed = LocalPlayer.Backpack:FindFirstChild("Red Flower") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Red Flower"))
            local hasBlue = LocalPlayer.Backpack:FindFirstChild("Blue Flower") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Blue Flower"))
            local hasYellow = LocalPlayer.Backpack:FindFirstChild("Yellow Flower") or (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Yellow Flower"))
            
            -- Взятие квеста у Алхимика, если еще нет цветков
            if not (hasRed or hasBlue or hasYellow) then
                secureTeleport(CFrame.new(-304, 75, -3035)) -- ТП к Алхимику
                task.wait(0.5)
                ReplicatedStorage.Remotes.CommF_:InvokeServer("Alchemist", "1")
            end
            
            if not hasRed then
                -- Поиск Красного цветка на спавне
                showNotification("Авто-Раса V2", "Ищем Красный цветок...", 3)
                for _, obj in pairs(workspace:GetChildren()) do
                    if obj.Name == "Flower1" or obj.Name == "Red Flower" then
                        secureTeleport(obj.CFrame)
                        task.wait(1)
                    end
                end
            elseif not hasBlue then
                -- Поиск Синего цветка
                showNotification("Авто-Раса V2", "Ищем Синий цветок...", 3)
                for _, obj in pairs(workspace:GetChildren()) do
                    if obj.Name == "Flower2" or obj.Name == "Blue Flower" then
                        secureTeleport(obj.CFrame)
                        task.wait(1)
                    end
                end
            elseif not hasYellow then
                -- Фарм пиратов Лебедя для получения Желтого цветка
                showNotification("Авто-Раса V2", "Фармим Пиратов для Желтого цветка...", 3)
                local pirate = nil
                for _, enemy in pairs(workspace.Enemies:GetChildren()) do
                    if enemy.Name == "Swan Pirate" and enemy:FindFirstChild("Humanoid") and enemy.Humanoid.Health > 0 then
                        pirate = enemy
                        break
                    end
                end
                if pirate then
                    local pHrp = pirate:FindFirstChild("HumanoidRootPart")
                    local myHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if pHrp and myHrp then
                        myHrp.CFrame = pHrp.CFrame * CFrame.new(0, 9, 0)
                        equipTool()
                        performAttack()
                    end
                else
                    secureTeleport(CFrame.new(-1134, 4, 3824)) -- Зона Swan Pirates
                end
            else
                -- Все цветки собраны, сдаем Алхимику
                showNotification("Авто-Раса V2", "Все цветы собраны! Идем к Алхимику.", 5)
                secureTeleport(CFrame.new(-304, 75, -3035))
                task.wait(1)
                ReplicatedStorage.Remotes.CommF_:InvokeServer("Alchemist", "2")
                getgenv().BFSettings.AutoRaceV2 = false
            end
        end)
    end
    
    -- === АВТО-РАСА V3 (АРОВЕН) ===
    if getgenv().BFSettings.AutoRaceV3 then
        pcall(function()
            if CurrentSea ~= 2 then
                showNotification("Авто-Раса V3", "Доступно только во 2 море!", 5)
                getgenv().BFSettings.AutoRaceV3 = false
                return
            end
            
            local currentRace = Data and Data:FindFirstChild("Race") and Data.Race.Value or "Human"
            showNotification("Авто-Раса V3", "Раса определена: " .. currentRace, 4)
            
            -- Подходим к Аровену для старта квеста
            secureTeleport(CFrame.new(-1866, 15, -2750)) -- Скрытая пещера Аровена
            task.wait(0.5)
            ReplicatedStorage.Remotes.CommF_:InvokeServer("Alchemist", "3")
            
            if currentRace == "Rabbit" or currentRace == "Mink" then
                -- Квест Mink: собрать 30 сундуков
                if getgenv().BFSettings.ChestCount < 30 then
                    showNotification("Авто-Раса V3", "Собираем 30 сундуков. Собрано: " .. tostring(getgenv().BFSettings.ChestCount) .. "/30", 3)
                    getgenv().BFSettings.AutoCollectChests = true
                else
                    getgenv().BFSettings.AutoCollectChests = false
                    secureTeleport(CFrame.new(-1866, 15, -2750))
                    task.wait(1)
                    ReplicatedStorage.Remotes.CommF_:InvokeServer("Alchemist", "4") -- Завершаем V3
                    getgenv().BFSettings.AutoRaceV3 = false
                    showNotification("Авто-Раса V3", "Раса Mink улучшена до V3!", 5)
                end
                
            elseif currentRace == "Human" then
                -- Квест Human: победить Diamond, Jeremy и Fajita
                showNotification("Авто-Раса V3", "Ищем боссов: Diamond, Jeremy, Fajita", 3)
                local bossNames = {"Diamond", "Jeremy", "Fajita"}
                local targetBoss = nil
                
                for _, bName in ipairs(bossNames) do
                    for _, enemy in pairs(workspace.Enemies:GetChildren()) do
                        if enemy.Name == bName and enemy:FindFirstChild("Humanoid") and enemy.Humanoid.Health > 0 then
                            targetBoss = enemy
                            break
                        end
                    end
                    if targetBoss then break end
                end
                
                if targetBoss then
                    local bHrp = targetBoss:FindFirstChild("HumanoidRootPart")
                    local myHrp = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                    if bHrp and myHrp then
                        myHrp.CFrame = bHrp.CFrame * CFrame.new(0, 10, 0)
                        equipTool()
                        performAttack()
                    end
                else
                    -- Если боссы не заспавнены, летим к Аровену сдать, если они уже были убиты ранее
                    secureTeleport(CFrame.new(-1866, 15, -2750))
                    task.wait(1)
                    ReplicatedStorage.Remotes.CommF_:InvokeServer("Alchemist", "4")
                end
                
            elseif currentRace == "Fishman" or currentRace == "Shark" then
                showNotification("Авто-Раса V3", "Квест Shark: Убейте Морского Зверя (Sea Beast)!", 5)
                getgenv().BFSettings.AutoRaceV3 = false
            elseif currentRace == "Cyborg" then
                showNotification("Авто-Раса V3", "Квест Cyborg: Дайте любой физический фрукт Аровену!", 5)
                getgenv().BFSettings.AutoRaceV3 = false
            else
                -- Завершение квеста для остальных рас
                secureTeleport(CFrame.new(-1866, 15, -2750))
                task.wait(1)
                ReplicatedStorage.Remotes.CommF_:InvokeServer("Alchemist", "4")
                getgenv().BFSettings.AutoRaceV3 = false
            end
        end)
    end
end


end)

-- === СОЗДАНИЕ КРАСИВОГО МЕНЮ ===
local Colors = {
Background = Color3.fromRGB(18, 18, 24),
Sidebar = Color3.fromRGB(12, 12, 16),
Accent = Color3.fromRGB(0, 210, 255),
Text = Color3.fromRGB(245, 245, 245),
TextMuted = Color3.fromRGB(140, 140, 150),
Card = Color3.fromRGB(26, 26, 34),
Green = Color3.fromRGB(46, 204, 113)
}

-- Инициализация ScreenGui с мульти-экзекутор поддержкой (CoreGui -> gethui() -> PlayerGui)
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BFmenuBF_GuiPro"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

-- Определение родителя
local function getGuiParent()
local success, CoreGui = pcall(function() return game:GetService("CoreGui") end)
if success and CoreGui then
return CoreGui
end
local success2, PlayerGui = pcall(function() return LocalPlayer:WaitForChild("PlayerGui", 10) end)
if success2 and PlayerGui then
return PlayerGui
end
return LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

if syn and syn.protect_gui then
pcall(function() syn.protect_gui(ScreenGui) end)
end
ScreenGui.Parent = getGuiParent()

-- Главное Окно
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 480, 0, 310)
MainFrame.Position = UDim2.new(0.5, -240, 0.5, -155)
MainFrame.BackgroundColor3 = Colors.Background
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 10)
UICorner.Parent = MainFrame

local UIStroke = Instance.new("UIStroke")
UIStroke.Color = Colors.Accent
UIStroke.Thickness = 1.5
UIStroke.Parent = MainFrame

-- Система Touch-перетаскивания (Drag)
local dragging, dragInput, dragStart, startPos
local function update(input)
local delta = input.Position - dragStart
MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
end

MainFrame.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
dragging = true
dragStart = input.Position
startPos = MainFrame.Position
input.Changed:Connect(function()
if input.UserInputState == Enum.UserInputState.End then dragging = false end
end)
end
end)

MainFrame.InputChanged:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
dragInput = input
end
end)

RunService.RenderStepped:Connect(function()
if dragging and dragInput then update(dragInput) end
end)

-- Иконка Свернуть/Развернуть
local ToggleIcon = Instance.new("TextButton")
ToggleIcon.Name = "ToggleIcon"
ToggleIcon.Size = UDim2.new(0, 50, 0, 50)
ToggleIcon.Position = UDim2.new(0.05, 0, 0.15, 0)
ToggleIcon.BackgroundColor3 = Colors.Sidebar
ToggleIcon.Text = "BF"
ToggleIcon.TextColor3 = Colors.Accent
ToggleIcon.Font = Enum.Font.GothamBold
ToggleIcon.TextSize = 20
ToggleIcon.Visible = false
ToggleIcon.BorderSizePixel = 0
ToggleIcon.Parent = ScreenGui

local IconCorner = Instance.new("UICorner")
IconCorner.CornerRadius = UDim.new(1, 0)
IconCorner.Parent = ToggleIcon

local IconStroke = Instance.new("UIStroke")
IconStroke.Color = Colors.Accent
IconStroke.Thickness = 1.5
IconStroke.Parent = ToggleIcon

-- Перетаскивание Иконки
local iDrag, iStart, iPos
ToggleIcon.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
iDrag = true
iStart = input.Position
iPos = ToggleIcon.Position
input.Changed:Connect(function()
if input.UserInputState == Enum.UserInputState.End then iDrag = false end
end)
end
end)

ToggleIcon.InputChanged:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
if iDrag then
local delta = input.Position - iStart
ToggleIcon.Position = UDim2.new(iPos.X.Scale, iPos.X.Offset + delta.X, iPos.Y.Scale, iPos.Y.Offset + delta.Y)
end
end
end)

-- Шапка (Header)
local Header = Instance.new("Frame")
Header.Name = "Header"
Header.Size = UDim2.new(1, 0, 0, 40)
Header.BackgroundColor3 = Colors.Sidebar
Header.BorderSizePixel = 0
Header.Parent = MainFrame

local HeaderCorner = Instance.new("UICorner")
HeaderCorner.CornerRadius = UDim.new(0, 10)
HeaderCorner.Parent = Header

local Title = Instance.new("TextLabel")
Title.Name = "Title"
Title.Text = "  BFmenuBF — Mobile Client"
Title.Size = UDim2.new(0.7, 0, 1, 0)
Title.BackgroundTransparency = 1
Title.TextColor3 = Colors.Text
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = Header

-- Кнопка скрытия в иконку
local CloseButton = Instance.new("TextButton")
CloseButton.Name = "CloseButton"
CloseButton.Size = UDim2.new(0, 30, 0, 30)
CloseButton.Position = UDim2.new(1, -35, 0, 5)
CloseButton.BackgroundTransparency = 1
CloseButton.Text = "×"
CloseButton.TextColor3 = Color3.fromRGB(250, 70, 70)
CloseButton.Font = Enum.Font.GothamMedium
CloseButton.TextSize = 24
CloseButton.Parent = Header

CloseButton.MouseButton1Click:Connect(function()
MainFrame.Visible = false
ToggleIcon.Visible = true
end)

ToggleIcon.MouseButton1Click:Connect(function()
MainFrame.Visible = true
ToggleIcon.Visible = false
end)

-- Боковая панель (Sidebar)
local Sidebar = Instance.new("Frame")
Sidebar.Name = "Sidebar"
Sidebar.Size = UDim2.new(0, 120, 1, -40)
Sidebar.Position = UDim2.new(0, 0, 0, 40)
Sidebar.BackgroundColor3 = Colors.Sidebar
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame

local SidebarLayout = Instance.new("UIListLayout")
SidebarLayout.Padding = UDim.new(0, 4)
SidebarLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
SidebarLayout.Parent = Sidebar

-- Контейнер контента
local ContentContainer = Instance.new("Frame")
ContentContainer.Name = "ContentContainer"
ContentContainer.Size = UDim2.new(1, -130, 1, -50)
ContentContainer.Position = UDim2.new(0, 125, 0, 45)
ContentContainer.BackgroundTransparency = 1
ContentContainer.Parent = MainFrame

local tabs = {}
local currentTab = nil

local function createTab(tabName)
local TabButton = Instance.new("TextButton")
TabButton.Size = UDim2.new(0.9, 0, 0, 32)
TabButton.BackgroundColor3 = Colors.Card
TabButton.Text = tabName
TabButton.TextColor3 = Colors.TextMuted
TabButton.Font = Enum.Font.GothamMedium
TabButton.TextSize = 12
TabButton.BorderSizePixel = 0
TabButton.Parent = Sidebar

local btnCorner = Instance.new("UICorner")
btnCorner.CornerRadius = UDim.new(0, 5)
btnCorner.Parent = TabButton

local TabPage = Instance.new("ScrollingFrame")
TabPage.Size = UDim2.new(1, 0, 1, 0)
TabPage.BackgroundTransparency = 1
TabPage.BorderSizePixel = 0
TabPage.ScrollBarThickness = 3
TabPage.ScrollBarImageColor3 = Colors.Accent
TabPage.Visible = false
TabPage.Parent = ContentContainer

local pageLayout = Instance.new("UIListLayout")
pageLayout.Padding = UDim.new(0, 6)
pageLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
pageLayout.Parent = TabPage

TabButton.MouseButton1Click:Connect(function()
    for _, tab in pairs(tabs) do
        tab.Button.TextColor3 = Colors.TextMuted
        tab.Button.BackgroundColor3 = Colors.Card
        tab.Page.Visible = false
    end
    TabButton.TextColor3 = Colors.Accent
    TabButton.BackgroundColor3 = Colors.Background
    TabPage.Visible = true
    currentTab = tabName
end)

tabs[tabName] = {Button = TabButton, Page = TabPage}
return TabPage


end

-- Конструктор UI-элементов
local UIBuilder = {}

function UIBuilder.createToggle(parent, text, configKey, callback)
local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0.95, 0, 0, 36)
Frame.BackgroundColor3 = Colors.Card
Frame.BorderSizePixel = 0
Frame.Parent = parent

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 5)
corner.Parent = Frame

local label = Instance.new("TextLabel")
label.Size = UDim2.new(0.7, 0, 1, 0)
label.Position = UDim2.new(0, 8)
label.BackgroundTransparency = 1
label.Text = text
label.TextColor3 = Colors.Text
label.Font = Enum.Font.GothamSemibold
label.TextSize = 12
label.TextXAlignment = Enum.TextXAlignment.Left
label.Parent = Frame

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0, 40, 0, 18)
toggleBtn.Position = UDim2.new(1, -48, 0.5, -9)
toggleBtn.BackgroundColor3 = Colors.Background
toggleBtn.Text = ""
toggleBtn.Parent = Frame

local tCorner = Instance.new("UICorner")
tCorner.CornerRadius = UDim.new(1, 0)
tCorner.Parent = toggleBtn

local indicator = Instance.new("Frame")
indicator.Size = UDim2.new(0, 14, 0, 14)
indicator.Position = UDim2.new(0, 2, 0.5, -7)
indicator.BackgroundColor3 = Color3.fromRGB(120, 120, 120)
indicator.Parent = toggleBtn

local iCorner = Instance.new("UICorner")
iCorner.CornerRadius = UDim.new(1, 0)
iCorner.Parent = indicator

local function setVisualState(state)
    if state then
        TweenService:Create(indicator, TweenInfo.new(0.15), {Position = UDim2.new(1, -16, 0.5, -7), BackgroundColor3 = Colors.Accent}):Play()
    else
        TweenService:Create(indicator, TweenInfo.new(0.15), {Position = UDim2.new(0, 2, 0.5, -7), BackgroundColor3 = Color3.fromRGB(120, 120, 120)}):Play()
    end
end

setVisualState(getgenv().BFSettings[configKey])

toggleBtn.MouseButton1Click:Connect(function()
    getgenv().BFSettings[configKey] = not getgenv().BFSettings[configKey]
    setVisualState(getgenv().BFSettings[configKey])
    if callback then callback(getgenv().BFSettings[configKey]) end
end)


end

function UIBuilder.createButton(parent, text, callback)
local Button = Instance.new("TextButton")
Button.Size = UDim2.new(0.95, 0, 0, 36)
Button.BackgroundColor3 = Colors.Card
Button.Text = text
Button.TextColor3 = Colors.Text
Button.Font = Enum.Font.GothamSemibold
Button.TextSize = 12
Button.BorderSizePixel = 0
Button.Parent = parent

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 5)
corner.Parent = Button

Button.MouseButton1Click:Connect(callback)


end

function UIBuilder.createDropdown(parent, text, list, configKey, callback)
local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0.95, 0, 0, 36)
Frame.BackgroundColor3 = Colors.Card
Frame.BorderSizePixel = 0
Frame.ClipsDescendants = true
Frame.Parent = parent

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 5)
corner.Parent = Frame

local label = Instance.new("TextLabel")
label.Size = UDim2.new(0.5, 0, 0, 36)
label.Position = UDim2.new(0, 8, 0, 0)
label.BackgroundTransparency = 1
label.Text = text
label.TextColor3 = Colors.Text
label.Font = Enum.Font.GothamSemibold
label.TextSize = 12
label.TextXAlignment = Enum.TextXAlignment.Left
label.Parent = Frame

local currentText = Instance.new("TextLabel")
currentText.Size = UDim2.new(0.4, 0, 0, 36)
currentText.Position = UDim2.new(0.5, 0, 0, 0)
currentText.BackgroundTransparency = 1
currentText.Text = tostring(getgenv().BFSettings[configKey])
currentText.TextColor3 = Colors.Accent
currentText.Font = Enum.Font.GothamMedium
currentText.TextSize = 11
currentText.TextXAlignment = Enum.TextXAlignment.Right
currentText.Parent = Frame

local clickBtn = Instance.new("TextButton")
clickBtn.Size = UDim2.new(1, 0, 0, 36)
clickBtn.BackgroundTransparency = 1
clickBtn.Text = ""
clickBtn.Parent = Frame

local expanded = false
local listContainer = Instance.new("Frame")
listContainer.Size = UDim2.new(1, 0, 0, #list * 28)
listContainer.Position = UDim2.new(0, 0, 0, 36)
listContainer.BackgroundTransparency = 1
listContainer.Parent = Frame

local listLayout = Instance.new("UIListLayout")
listLayout.Parent = listContainer

for _, val in pairs(list) do
    local optBtn = Instance.new("TextButton")
    optBtn.Size = UDim2.new(1, 0, 0, 28)
    optBtn.BackgroundColor3 = Colors.Background
    optBtn.Text = tostring(val)
    optBtn.TextColor3 = Colors.TextMuted
    optBtn.Font = Enum.Font.GothamMedium
    optBtn.TextSize = 11
    optBtn.BorderSizePixel = 0
    optBtn.Parent = listContainer
    
    optBtn.MouseButton1Click:Connect(function()
        getgenv().BFSettings[configKey] = val
        currentText.Text = tostring(val)
        expanded = false
        TweenService:Create(Frame, TweenInfo.new(0.2), {Size = UDim2.new(0.95, 0, 0, 36)}):Play()
        if callback then callback(val) end
    end)
end

clickBtn.MouseButton1Click:Connect(function()
    expanded = not expanded
    if expanded then
        TweenService:Create(Frame, TweenInfo.new(0.2), {Size = UDim2.new(0.95, 0, 0, 36 + (#list * 28))}):Play()
    else
        TweenService:Create(Frame, TweenInfo.new(0.2), {Size = UDim2.new(0.95, 0, 0, 36)}):Play()
    end
end)


end

-- === СБОРКА ТАБОВ И ВКЛАДОК ===

-- 1. Вкладка "Автофарм"
local pageFarm = createTab("Автофарм")
UIBuilder.createToggle(pageFarm, "Включить Фарм Лвл", "AutoFarmLevel")
UIBuilder.createDropdown(pageFarm, "Оружие для Фарма", {"Melee", "Sword", "Fruit"}, "FarmTool")
UIBuilder.createToggle(pageFarm, "Стягивать Мобцов (Bring)", "BringMobs")
UIBuilder.createToggle(pageFarm, "Авто-Сбор Сундуков", "AutoCollectChests")

-- 2. Вкладка "Статистика"
local pageStats = createTab("Статистика")
UIBuilder.createToggle(pageStats, "Авто-прокачка", "AutoStats")
UIBuilder.createDropdown(pageStats, "Качать Стат:", {"Melee", "Defense", "Sword", "Gun", "Demon Fruit"}, "StatTarget")

-- 3. Вкладка "Авто-Раса" (Новая эксклюзивная вкладка)
local pageRace = createTab("Авто-Раса")
UIBuilder.createToggle(pageRace, "Авто-Раса V2 (Цветы)", "AutoRaceV2")
UIBuilder.createToggle(pageRace, "Авто-Раса V3 (Аровен)", "AutoRaceV3")

-- 4. Вкладка "Фрукты"
local pageFruit = createTab("Фрукты")
local fruitESPLabels = {}

local function updateFruitESP()
for _, label in pairs(fruitESPLabels) do label:Destroy() end
fruitESPLabels = {}
if not getgenv().BFSettings.FruitESP then return end

for _, obj in pairs(workspace:GetChildren()) do
    if obj:IsA("Tool") and obj:FindFirstChild("Handle") and obj.Name:lower():find("fruit") then
        local billboard = Instance.new("BillboardGui")
        billboard.Adornee = obj.Handle
        billboard.Size = UDim2.new(0, 180, 0, 40)
        billboard.AlwaysOnTop = true
        
        local textLabel = Instance.new("TextLabel")
        textLabel.Size = UDim2.new(1, 0, 1, 0)
        textLabel.BackgroundTransparency = 1
        textLabel.TextColor3 = Colors.Green
        textLabel.Font = Enum.Font.GothamBold
        textLabel.TextSize = 12
        textLabel.Parent = billboard
        
        billboard.Parent = obj.Handle
        table.insert(fruitESPLabels, billboard)
        
        task.spawn(function()
            while obj.Parent == workspace and getgenv().BFSettings.FruitESP do
                local char = LocalPlayer.Character
                if char and char:FindFirstChild("HumanoidRootPart") then
                    local dist = math.round((char.HumanoidRootPart.Position - obj.Handle.Position).Magnitude)
                    textLabel.Text = obj.Name .. "\n[" .. tostring(dist) .. "м]"
                end
                task.wait(0.2)
            end
            billboard:Destroy()
        end)
    end
end


end

UIBuilder.createToggle(pageFruit, "Фрукты ESP (Метры)", "FruitESP", function(state)
updateFruitESP()
end)

UIBuilder.createButton(pageFruit, "ТП к Ближайшему Фрукту", function()
local target = nil
local minDist = math.huge
local char = LocalPlayer.Character

if char and char:FindFirstChild("HumanoidRootPart") then
    for _, obj in pairs(workspace:GetChildren()) do
        if obj:IsA("Tool") and obj:FindFirstChild("Handle") and obj.Name:lower():find("fruit") then
            local dist = (char.HumanoidRootPart.Position - obj.Handle.Position).Magnitude
            if dist < minDist then
                minDist = dist
                target = obj.Handle
            end
        end
    end
    if target then
        secureTeleport(target.CFrame)
    end
end


end)

-- 5. Вкладка "Телепорты"
local pageTeleports = createTab("Телепорты")
local Islands = {}
if CurrentSea == 1 then
Islands = {
{"Начальный Остров (Starter)", Vector3.new(1059, 15, 1549)},
{"Джунгли (Jungle)", Vector3.new(-1598, 36, 153)},
{"Пустыня (Desert)", Vector3.new(894, 6, 4383)},
{"Остров Пиратов (Pirate)", Vector3.new(-1134, 4, 3824)},
{"Скайпия (Skypiea)", Vector3.new(-12422, 374, -7914)}
}
elseif CurrentSea == 2 then
Islands = {
{"Королевство Роз (Kingdom of Rose)", Vector3.new(-1550, 12, 350)},
{"Зеленая Зона (Green Zone)", Vector3.new(-2450, 70, -2800)},
{"Кладбище (Graveyard)", Vector3.new(-5150, 10, -1000)},
{"Ледяной Остров (Snow Mountain)", Vector3.new(1000, 50, -1500)}
}
elseif CurrentSea == 3 then
Islands = {
{"Портовый Город (Port Town)", Vector3.new(-12500, 10, -5000)},
{"Остров Черепахи (Floating Turtle)", Vector3.new(-13200, 200, -8000)},
{"Замок на Воде (Castle on the Sea)", Vector3.new(-5000, 100, -3000)}
}
end

for _, island in pairs(Islands) do
UIBuilder.createButton(pageTeleports, island[1], function()
secureTeleport(CFrame.new(island[2]))
end)
end

-- 6. Вкладка "Полезное"
local pageMisc = createTab("Полезное")

UIBuilder.createButton(pageMisc, "Активировать Все Промокоды", function()
local codes = {
"Sub2CaptainMaui", "DEVSCOOKING", "kittgaming", "Sub2Fer999",
"Enyu_is_Pro", "Magicbus", "JCWN", "Starcodeheo", "SUB2GAMERROBOT_EXP1",
"StrawHatMaine", "Sub2OfficialNoobie", "BIGNEWS", "THEGREATACE"
}
for , code in pairs(codes) do
ReplicatedStorage.Remotes.CommF:InvokeServer("RedeemCode", code)
task.wait(0.1)
end
end)

UIBuilder.createButton(pageMisc, "Сбросить Спавнпоинт (Home)", function()
ReplicatedStorage.Remotes.CommF_:InvokeServer("SetSpawnPoint")
end)

-- Установка дефолтной вкладки при запуске
tabs["Автофарм"].Button.TextColor3 = Colors.Accent
tabs["Автофарм"].Button.BackgroundColor3 = Colors.Background
tabs["Автофарм"].Page.Visible = true
currentTab = "Автофарм"
