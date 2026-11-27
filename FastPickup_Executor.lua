-- Script Path: game:GetService("StarterPlayer").StarterPlayerScripts.LGHXK2
-- Took 1.14s to decompile.
-- Executor: Solara (3.0)

-- https://lua.expert

-- FastPickup: executor adaptation of the supplied decompiled LocalScript.
-- Game-specific RemoteEvents and object paths are intentionally kept unchanged.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    error("FastPickup: LocalPlayer is unavailable")
end

local Character
local t1 = { nil }
local HumanoidRootPart

-- The original LocalScript expected helper globals installed by the game's
-- bootstrap. Provide conservative fallbacks when it is run independently.
local CompatGVF = {
    Parent = true,
    RagdollTime = { Value = 0 },
    Currents = Instance.new("Folder")
}
CompatGVF.Currents.Name = "FastPickupCompatCurrents"

local function GetGameValues()
    if type(_G.GVF) == "function" then
        local ok, result = pcall(_G.GVF)
        if ok and result then
            return result
        end
    end
    return CompatGVF
end

if type(_G.WaitForChar) ~= "function" then
    _G.WaitForChar = function()
        return true
    end
end
if type(_G.GVF) ~= "function" then
    _G.GVF = function()
        return CompatGVF
    end
end
if type(_G.CheckIfFlinching) ~= "function" then
    _G.CheckIfFlinching = function()
        return false
    end
end
if type(_G.CheckIfCan) ~= "function" then
    _G.CheckIfCan = function(character, limb)
        if limb == "Any" then
            return character ~= nil and character.Parent ~= nil
        end
        if not character then
            return false
        end
        return character:FindFirstChild("Left Arm") ~= nil
            or character:FindFirstChild("LeftHand") ~= nil
            or character:FindFirstChild("LeftLowerArm") ~= nil
    end
end
if type(_G.AffectChar) ~= "function" then
    _G.AffectChar = function()
        return nil
    end
end

local t2 = {}
local Events = ReplicatedStorage:WaitForChild("Events", 15)
local Events2 = ReplicatedStorage:WaitForChild("Events2", 15)
if not Events or not Events2 then
    error("FastPickup: ReplicatedStorage.Events or Events2 was not found")
end

local storage = ReplicatedStorage:WaitForChild("Storage", 15)
local guiFolder = storage and storage:WaitForChild("GUIs", 15)
local promptTemplate = guiFolder and guiFolder:WaitForChild("ProximityPrompt", 15)
if promptTemplate and promptTemplate:IsA("ProximityPrompt") then
    table.insert(t2, promptTemplate:Clone())
else
    -- Basic fallback; game-specific styling is only available from Storage.GUIs.
    local fallbackPrompt = Instance.new("ProximityPrompt")
    fallbackPrompt.ActionText = "Interact"
    fallbackPrompt.ObjectText = ""
    fallbackPrompt.RequiresLineOfSight = false
    table.insert(t2, fallbackPrompt)
    warn("FastPickup: custom ProximityPrompt template missing; using default prompt")
end

local v1 = workspace:WaitForChild("Map", 30)
if not v1 then
    error("FastPickup: workspace.Map was not found")
end

for _, folderName in ipairs({ "Doors", "ATMz", "ProximityShops", "Shopz" }) do
    if not v1:WaitForChild(folderName, 15) then
        error("FastPickup: workspace.Map." .. folderName .. " was not found")
    end
end

-- Inlined equivalents of Gets.GetDoor, Gets.GetMP and Gets.GetDrops.
local function GetDoor(p1, p2, p3)
    if not (p1 and p1.Parent) then
        return
    end

    local minimum = p1.Position - Vector3.new(12.5, 6.25, 12.5)
    local maximum = p1.Position + Vector3.new(12.5, 6.25, 12.5)
    local region = Region3.new(minimum, maximum)
    local parts = (#p2 <= 0) and {} or workspace:FindPartsInRegion3WithWhiteList(region, p2, 25, true)
    if #parts == 0 then
        return
    end

    local nearestDistance = math.huge
    local nearestDoor
    local preferredDoor

    for _, part in ipairs(parts) do
        if part.Name == "DFrame" and part.Parent then
            local door = part.Parent
            local doorBase = door:FindFirstChild("DoorBase")
            local knob1 = door:FindFirstChild("Knob1")
            local knob2 = door:FindFirstChild("Knob2")
            local events = door:FindFirstChild("Events")
            local values = door:FindFirstChild("Values")

            if doorBase and knob1 and events and values then
                local distance = (p1.Position - doorBase.Position).Magnitude
                local isPreferred = p3[knob1] or (knob2 and p3[knob2])
                if isPreferred then
                    preferredDoor = part
                    break
                elseif distance < nearestDistance then
                    nearestDoor = part
                    nearestDistance = distance
                end
            end
        end
    end

    local frame = preferredDoor or nearestDoor
    if not frame or not frame.Parent then
        return nil
    end

    local door = frame.Parent
    local knob1 = door:FindFirstChild("Knob1")
    local knob2 = door:FindFirstChild("Knob2")
    if not knob1 then
        return nil
    end

    if door:FindFirstChild("IsGarageDoor") or door:FindFirstChild("IsElevator1") then
        return door, knob1
    end

    if knob2 then
        local pA = knob1:FindFirstChild("P")
        local pB = knob2:FindFirstChild("P")
        if pA and pB then
            if (pA.WorldPosition - p1.Position).Magnitude < (pB.WorldPosition - p1.Position).Magnitude then
                return door, knob1
            end
            return door, knob2
        end
    end
    return door, knob1
end

local function GetMP(p1, p2, p3)
    if not (p1 and p1.Parent) then
        return
    end

    local region = Region3.new(
        p1.Position - Vector3.new(4, 2, 4),
        p1.Position + Vector3.new(4, 2, 4)
    )
    local parts = (#p2 <= 0) and {} or workspace:FindPartsInRegion3WithWhiteList(region, p2, 5, true)
    if #parts == 0 then
        return
    end

    local nearestDistance = math.huge
    local nearestPart
    local preferredPart
    for _, part in ipairs(parts) do
        local distance = (p1.Position - part.Position).Magnitude
        if distance < nearestDistance or p3[part] then
            if p3[part] then
                preferredPart = part
                break
            end
            nearestPart = part
            nearestDistance = distance
        end
    end
    return preferredPart or nearestPart
end

local function GetDrops(p1, p2, p3, p4, p5)
    if not (p1 and p1.Parent) then
        return
    end

    local center = p1.Position + Vector3.new(0, p5, 0)
    local region = Region3.new(
        center - Vector3.new(p4, p4 / 2, p4),
        center + Vector3.new(p4, p4 / 2, p4)
    )
    local parts = (#p2 <= 0) and {} or workspace:FindPartsInRegion3WithWhiteList(region, p2, 30, true)
    if #parts == 0 then
        return
    end

    local nearestDistance = math.huge
    local nearestPart
    local preferredPart
    for _, part in ipairs(parts) do
        local distance = (p1.Position - part.Position).Magnitude
        if (part.CanQuery and distance < nearestDistance) or p3[part] then
            if p3[part] then
                preferredPart = part
                break
            end
            nearestPart = part
            nearestDistance = distance
        end
    end
    return preferredPart or nearestPart
end

local t23 = {
    GetDoor = GetDoor,
    GetMP = GetMP,
    GetDrops = GetDrops
}

local t3 = {}
local t4 = {}
local t5 = {}
local t6 = {}
local t7 = {}
local t8 = {}
local t9 = {}
local t10 = {}
local t11 = {}
local t12 = {}
local t13 = {}
local t14 = {}
local t15 = {}
local n1 = 1
local t16 = {
    toggle1 = nil,
    toggle2 = nil
}
local t17 = {}
local t18 = {}
local t19 = {}
local t20 = {}
local t21 = {}
local t22 = {}
local v2
local _ = workspace.CurrentCamera
local v3 = Vector3.new(0, 0, 0)
local function RayCheck(p1, p2, p3, p4, p5, p6) -- line: 77
    local v4 = Ray.new(p1, (p2.Position - p1).Unit * p3)
    local v5, v6 = workspace:FindPartOnRayWithWhitelist(v4, p4, true)
    local v7, v8

    if v5 == p2 then
        v7 = true
        v8 = true
    elseif p5 and v5 then
        local v9 = v5:IsDescendantOf(p2)

        if v9 then
            v7 = v9
            v8 = true
        else
            v8 = false
        end
    else
        v8 = false
    end

    if not v8 then
        v7 = p6 and v5 and v5:IsDescendantOf(p2.Parent)
    end

    return v7, v6
end

local function KeyTxt(p7) -- line: 84
    return (string.sub(tostring(p7), 14, (string.len((tostring(p7))))))
end

function AliveCheck() -- line: 88
    -- upvalues: Character (ref), t1 (copy), HumanoidRootPart (ref), v2 (ref)
    return Character and Character.Parent and HumanoidRootPart and HumanoidRootPart.Parent and t1[1] and t1[1].Parent and t1[1]:GetState() ~= Enum.HumanoidStateType.Dead and (not v2 or v2 and v2.RagdollTime.Value <= 0)
end

function CancelDo(p8)
    local data = t19[p8]
    if data and typeof(p8) == "Instance" and p8.Parent then
        pcall(function()
            local gui = data[2]
            local frame = gui and gui:FindFirstChild("Frame")
            local bar = frame and frame:FindFirstChild("Bar")
            if bar then
                bar:TweenSize(UDim2.new(0, 0, 1, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Linear, 0, true)
            end
        end)
        t19[p8] = nil
    end
end

function t21.DoorCheck() -- line: 117
    -- upvalues: Character (ref), HumanoidRootPart (ref), t5 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v14, v15 = t23.GetDoor(HumanoidRootPart, t5, t19)
    local E, G, K = Enum.KeyCode.E, Enum.KeyCode.G, Enum.KeyCode.K

    if v14 and v15 then
        local Events, Values = v14.Events, v14.Values
        local _, Open, Broken, Busy = Values.Health, Values.Open, Values.Broken, Values.Busy
        local Busy2, Busy2_5, Busy3, Busy4 = Values.Busy2, Values.Busy2_5, Values.Busy3, Values.Busy4
        local Locked = Values.Locked
        local Lock = v14:FindFirstChild("Lock")

        if t21.DoorCheck_knob ~= v15 then
            CancelDo(t21.DoorCheck_knob)
        end

        if t21.DoorCheck_l ~= Lock then
            CancelDo(t21.DoorCheck_l)
        end

        if v14.DoorBase:FindFirstChild("KnockPos") and t21.DoorCheck_knockPos ~= v14.DoorBase.KnockPos then
            CancelDo(t21.DoorCheck_knockPos)
        end

        t21.DoorCheck_knob = v15
        t21.DoorCheck_l = Lock
        t21.DoorCheck_knockPos = v14.DoorBase:FindFirstChild("KnockPos")

        if not Broken.Value then
            local Position = HumanoidRootPart.Position
            local Value = Values.ActiveDistance.Value
            local t24 = {
                workspace.Map
            }
            local v16 = Ray.new(Position, (v15.Position - Position).Unit * Value)

            if workspace:FindPartOnRayWithWhitelist(v16, t24, true) == v15 then
                local Tool = Character:FindFirstChildOfClass("Tool")
                local v17 = not _G.CheckIfFlinching(Character, true) and not GetGameValues().Currents:FindFirstChild("AntiDoor") and not (Tool and not Tool:FindFirstChild("DoorAllow") and Tool:FindFirstChild("DoorUnable"))

                if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                    v17 = false
                end

                local t25 = {}

                if v17 then
                    if Busy.Value or Busy2.Value then
                        t25[1] = {
                            false,
                            0,
                            v15,
                            Color3.new(0.5, 0.5, 0.5),
                            E
                        }
                    elseif Busy3.Value then
                        t25[1] = {
                            false,
                            0,
                            v15,
                            Color3.new(1, 0, 0),
                            E
                        }
                    else
                        local v18 = if v14:FindFirstChild("IsGarageDoor") or v14:FindFirstChild("IsElevator1") then "Do" elseif Open.Value then "Close" else "Open"

                        t25[1] = {
                            true,
                            0,
                            v15,
                            Color3.new(1, 1, 1),
                            E,
                            Events.Toggle,
                            {
                                v18,
                                v15
                            }
                        }
                    end

                    local v19, v20

                    if Lock then
                        local Position = HumanoidRootPart.Position
                        local Lock = v14.Lock
                        local Value = Values.ActiveDistance.Value
                        local t26 = {
                            workspace.Map
                        }
                        local v21 = Ray.new(Position, (Lock.Position - Position).Unit * Value)
                        local v22 = workspace:FindPartOnRayWithWhitelist(v21, t26, true)

                        if v22 == Lock then
                            v19 = true
                            v20 = true
                        elseif v22 then
                            local v23 = v22:IsDescendantOf(Lock)

                            if v23 then
                                v19 = v23
                                v20 = true
                            else
                                v20 = false
                            end
                        else
                            v20 = false
                        end
                    else
                        v19 = Lock
                        v20 = true
                    end

                    if not v20 then
                        v19 = nil
                    end

                    if Lock and Values.CanLock.Value and not Busy2.Value and not Busy2_5.Value and not Open.Value and not Busy.Value and v19 then
                        t25[2] = if Locked.Value then {
                            true,
                            0.15,
                            Lock,
                            Color3.fromRGB(24, 147, 255),
                            G,
                            Events.Toggle,
                            {
                                "Unlock",
                                v14.Lock
                            }
                        } else {
                            true,
                            0.15,
                            Lock,
                            Color3.new(1, 1, 1),
                            G,
                            Events.Toggle,
                            {
                                "Lock",
                                v14.Lock
                            }
                        }
                    elseif Lock and Values.CanLock.Value and not Open.Value and v19 then
                        t25[2] = {
                            false,
                            0.15,
                            Lock,
                            Color3.new(0.5, 0.5, 0.5),
                            G
                        }
                    elseif not v19 and not Open.Value and v14.DoorBase:FindFirstChild("KnockPos") then
                        t25[2] = if not Busy4.Value and not Busy.Value and not Busy2.Value and not Busy3.Value then {
                            true,
                            0,
                            v14.DoorBase.KnockPos,
                            Color3.new(1, 1, 1),
                            K,
                            Events.Toggle,
                            { "Knock", v15 }
                        } else {
                            false,
                            0,
                            v14.DoorBase.KnockPos,
                            Color3.new(0.5, 0.5, 0.5),
                            K
                        }
                    end
                else
                    t25[1] = {
                        false,
                        0,
                        v15,
                        Color3.new(0.5, 0.5, 0.5),
                        E
                    }
                end

                local v24 = if t25[1] then 0 + 1 else 0

                if t25[2] then
                    v24 += 1
                end

                if t25[3] then
                    v24 += 1
                end

                return t25[1] and t25, v24
            end
        end
    else
        CancelDo(t21.DoorCheck_knob)
        CancelDo(t21.DoorCheck_l)
        CancelDo(t21.DoorCheck_knockPos)
    end
end

function t21.ATMCheck() -- line: 242
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events2 (copy), t4 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v25 = t23.GetMP(HumanoidRootPart, t4, t19)
    local E = Enum.KeyCode.E

    if v25 then
        local Position = HumanoidRootPart.Position
        local t27 = {
            workspace.Map
        }
        local v26 = Ray.new(Position, (v25.Position - Position).Unit * 4.5)
        local v27 = workspace:FindPartOnRayWithWhitelist(v26, t27, true)

        if v27 == v25 or v27 and (v27:IsDescendantOf(v25) or v27:IsDescendantOf(v25.Parent)) then
            Character:FindFirstChildOfClass("Tool")

            local v28 = not _G.CheckIfFlinching()

            if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v28 = false
            end

            if t21.ATMCheck_atm and t21.ATMCheck_atm ~= v25 then
                CancelDo(t21.ATMCheck_atm)
            end

            t21.ATMCheck_atm = v25

            return {
                if v28 then {
                    true,
                    0,
                    v25.posA,
                    Color3.new(1, 1, 1),
                    E,
                    Events2.ATM,
                    { v25 }
                } else {
                    false,
                    0,
                    v25.posA,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.ATMCheck_atm)
end

function t21.LootCheck() -- line: 272
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events (copy), t10 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v29 = t23.GetMP(HumanoidRootPart, t10, t19)
    local E = Enum.KeyCode.E

    if v29 then
        local Position = HumanoidRootPart.Position
        local t29 = {
            workspace.Map
        }
        local v30 = Ray.new(Position, (v29.Position - Position).Unit * 4.5)
        local v31 = workspace:FindPartOnRayWithWhitelist(v30, t29, true)

        if (v31 == v29 or v31 and (v31:IsDescendantOf(v29) or v31:IsDescendantOf(v29.Parent))) and not Character:GetAttribute("LOOTING") and not v29.Parent:GetAttribute("EMPTY") and not v29:GetAttribute("DISABLED") and not v29:GetAttribute("LOCKED") then
            Character:FindFirstChildOfClass("Tool")

            local v32 = not _G.CheckIfFlinching()

            if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v32 = false
            end

            if t21.LootCheck_loot and t21.LootCheck_loot ~= v29 then
                CancelDo(t21.LootCheck_loot)
            end

            t21.LootCheck_loot = v29

            return {
                if v32 then {
                    true,
                    1,
                    v29.posA,
                    Color3.new(1, 1, 1),
                    E,
                    Events.LootEvent,
                    { v29 }
                } else {
                    false,
                    1,
                    v29.posA,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.LootCheck_loot)
end

function t21.DialogueCheck() -- line: 304
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events (copy), t11 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v33 = t23.GetMP(HumanoidRootPart, t11, t19)
    local E = Enum.KeyCode.E

    if v33 then
        local Position = HumanoidRootPart.Position
        local t31 = {
            workspace.Map
        }
        local v34 = Ray.new(Position, (v33.Position - Position).Unit * 4.5)
        local v35 = workspace:FindPartOnRayWithWhitelist(v34, t31, true)

        if (v35 == v33 or v35 and (v35:IsDescendantOf(v33) or v35:IsDescendantOf(v33.Parent))) and not Character:GetAttribute("InDialogueSequence") then
            local v36 = not _G.CheckIfFlinching()

            if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v36 = false
            end

            if t21.LootCheck_loot and t21.LootCheck_loot ~= v33 then
                CancelDo(t21.LootCheck_loot)
            end

            t21.LootCheck_loot = v33

            return {
                if v36 then {
                    true,
                    1,
                    v33.posA,
                    Color3.new(1, 1, 1),
                    E,
                    Events.DialogueStartEvent,
                    { v33 }
                } else {
                    false,
                    1,
                    v33.posA,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.LootCheck_loot)
end

function t21.ShopCheck() -- line: 337
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events2 (copy), t8 (copy), t16 (ref), t19 (copy), t21 (copy), t23 (copy)
    local v37 = t23.GetMP(HumanoidRootPart, t8, t19)
    local E = Enum.KeyCode.E

    if v37 then
        local Position = HumanoidRootPart.Position
        local t33 = {
            workspace.Map
        }
        local v38 = Ray.new(Position, (v37.Position - Position).Unit * 4.5)
        local v39 = workspace:FindPartOnRayWithWhitelist(v38, t33, true)

        if v39 == v37 or v39 and (v39:IsDescendantOf(v37) or v39:IsDescendantOf(v37.Parent)) then
            local Tool = Character:FindFirstChildOfClass("Tool")
            local v40 = not _G.CheckIfFlinching()

            if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v40 = false
            end

            if Tool and Tool:FindFirstChild("CantDrop") and Tool.CantDrop.Value then
                v40 = false
            end

            if t21.ShopCheck_shop ~= v37 then
                CancelDo(t21.ShopCheck_shop)
            end

            if v37.Parent:FindFirstChild("ENABLED") and not v37.Parent.ENABLED.Value then
                return
            end

            t21.ShopCheck_shop = v37

            return {
                if v40 then {
                    true,
                    0,
                    v37.posA,
                    Color3.new(1, 1, 1),
                    E,
                    Events2.Shop,
                    { v37 },
                    t16.toggle1
                } else {
                    false,
                    0,
                    v37.posA,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.ShopCheck_shop)
end

function t21.ProxCheck() -- line: 374
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events (copy), t6 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v41 = t23.GetMP(HumanoidRootPart, t6, t19)
    local E = Enum.KeyCode.E

    if v41 then
        local Position = HumanoidRootPart.Position
        local t35 = {
            workspace.Map
        }
        local v42 = Ray.new(Position, (v41.Position - Position).Unit * 4.5)
        local v43 = workspace:FindPartOnRayWithWhitelist(v42, t35, true)

        if v43 == v41 or v43 and (v43:IsDescendantOf(v41) or v43:IsDescendantOf(v41.Parent)) then
            local Tool = Character:FindFirstChildOfClass("Tool")
            local v44 = not _G.CheckIfFlinching()

            if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v44 = false
            end

            if Tool and Tool:FindFirstChild("CantDrop") and Tool.CantDrop.Value then
                v44 = false
            end

            if t21.ProxCheck_shop ~= v41 then
                CancelDo(t21.ProxCheck_shop)
            end

            t21.ProxCheck_shop = v41

            return {
                if v44 then {
                    true,
                    1,
                    v41.posA,
                    Color3.new(1, 1, 1),
                    E,
                    Events.PIC_CI,
                    { v41 }
                } else {
                    false,
                    1,
                    v41.posA,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.ProxCheck_shop)
end

function t21.StoneCheck() -- line: 405
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events (copy), t7 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v45 = t23.GetMP(HumanoidRootPart, t7, t19)
    local E = Enum.KeyCode.E

    if v45 then
        local Position = HumanoidRootPart.Position
        local t37 = {
            workspace.Map
        }
        local v46 = Ray.new(Position, (v45.Position - Position).Unit * 4.5)
        local v47 = workspace:FindPartOnRayWithWhitelist(v46, t37, true)

        if v47 == v45 or v47 and (v47:IsDescendantOf(v45) or v47:IsDescendantOf(v45.Parent)) then
            local Tool = Character:FindFirstChildOfClass("Tool")
            local v48 = not _G.CheckIfFlinching()

            if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v48 = false
            end

            if Tool and Tool:FindFirstChild("CantDrop") and Tool.CantDrop.Value then
                v48 = false
            end

            if t21.StoneCheck_shop ~= v45 then
                CancelDo(t21.StoneCheck_shop)
            end

            t21.StoneCheck_shop = v45

            return {
                if v48 then {
                    true,
                    4,
                    v45.posA,
                    Color3.new(1, 1, 1),
                    E,
                    Events.PIC_S,
                    { v45 }
                } else {
                    false,
                    4,
                    v45.posA,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.StoneCheck_shop)
end

function t21.VendingCheck() -- line: 436
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events2 (copy), t9 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v49 = t23.GetMP(HumanoidRootPart, t9, t19)
    local E = Enum.KeyCode.E

    if v49 and math.acos((v49.CFrame.LookVector:Dot((HumanoidRootPart.Position - v49.Position).Unit))) < 1.3962634015954636 then
        local Position = HumanoidRootPart.Position
        local t39 = {
            workspace.Map
        }
        local v52 = Ray.new(Position, (v49.Position - Position).Unit * 4.5)
        local v53 = workspace:FindPartOnRayWithWhitelist(v52, t39, true)

        if v53 == v49 or v53 and (v53:IsDescendantOf(v49) or v53:IsDescendantOf(v49.Parent)) then
            Character:FindFirstChildOfClass("Tool")

            local v54 = not _G.CheckIfFlinching()

            if v49.Parent.Values.Busy.Value or v49.Parent.Values.Broken.Value or v49.Parent.Values.Stuck.Value or _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v54 = false
            end

            if t21.VendingCheck_machine and t21.VendingCheck_machine ~= v49 then
                CancelDo(t21.VendingCheck_machine)
            end

            t21.VendingCheck_machine = v49

            return {
                if v54 then {
                    true,
                    0,
                    v49.posA,
                    Color3.new(1, 1, 1),
                    E,
                    Events2.VendingMachine,
                    { v49 }
                } else {
                    false,
                    0,
                    v49.posA,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.VendingCheck_machine)
end

function t21.KeyUseCheck() -- line: 470
    -- upvalues: Character (ref), HumanoidRootPart (ref), Events (copy), t3 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v55 = t23.GetMP(HumanoidRootPart, t3, t19)
    local E = Enum.KeyCode.E

    if v55 then
        local Position = HumanoidRootPart.Position
        local t41 = {
            workspace.Map
        }
        local v56 = Ray.new(Position, (v55.Position - Position).Unit * 10)
        local v57 = workspace:FindPartOnRayWithWhitelist(v56, t41, true)

        if v57 == v55 or v57 and (v57:IsDescendantOf(v55) or v57:IsDescendantOf(v55.Parent)) then
            Character:FindFirstChildOfClass("Tool")

            local v58 = not _G.CheckIfFlinching()
            local Enabled = v55:FindFirstChild("Enabled")
            local FuncInfo = v55:FindFirstChild("FuncInfo")
            local v59

            if Enabled then
                v59 = Enabled.Value
            elseif v55:FindFirstChild("Redirect") then
                local Enabled = v55.Redirect.Value:FindFirstChild("Enabled")

                v59 = Enabled and Enabled.Value
                FuncInfo = v55.Redirect.Value:FindFirstChild("FuncInfo")
            else
                v59 = true
            end

            if not v59 then
                CancelDo(t21.KeyUse_machine)

                return
            end

            local v60 = (not FuncInfo or not FuncInfo:FindFirstChild("PartsLocation") or not FuncInfo.PartsLocation.Value or not FuncInfo.PartsLocation.Value:GetAttribute("OnCooldown")) and v58

            if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
                v60 = false
            end

            if t21.KeyUse_machine and t21.KeyUse_machine ~= v55 then
                CancelDo(t21.KeyUse_machine)
            end

            t21.KeyUse_machine = v55

            return {
                if v60 then {
                    true,
                    0.5,
                    v55,
                    v55.INTERACT_COLOR.Value,
                    E,
                    Events.KeyUseRemote,
                    { v55 }
                } else {
                    false,
                    0.5,
                    v55,
                    Color3.new(0.5, 0.5, 0.5),
                    E
                }
            }, 1
        end
    end

    CancelDo(t21.KeyUse_machine)
end

function t21.ScrapDropCheck() -- line: 528
    -- upvalues: Character (ref), t1 (copy), HumanoidRootPart (ref), Events (copy), t12 (copy), t16 (ref), t19 (copy), t21 (copy), t23 (copy)
    local v61 = t23.GetDrops(HumanoidRootPart, t12, t19, 3, -1)
    local E = Enum.KeyCode.E

    if not (HumanoidRootPart and HumanoidRootPart.Parent) then
        return
    end

    local v62, v63

    if v61 then
        local Position = HumanoidRootPart.Position
        local t43 = {
            workspace.Map.MysteryBoxes,
            workspace.Map.Parts,
            workspace.Map.Doors,
            workspace.Map.ATMz,
            workspace.Map.StreetLights,
            unpack(t12)
        }
        local v64 = Ray.new(Position, (v61.Position - Position).Unit * 4)
        local v65

        v65, v62 = workspace:FindPartOnRayWithWhitelist(v64, t43, true)
        v63 = v65 == v61 or v65 and v65:IsDescendantOf(v61) or false
    end

    if v61 and v62 and (v63 or (v62 - v61.Position).Magnitude <= 0.1) then
        Character:FindFirstChildOfClass("Tool")

        local v66 = not _G.CheckIfFlinching()

        if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
            v66 = false
        end

        local t44 = {}

        if t21.ScrapDropCheck_drop ~= v61 then
            CancelDo(t21.ScrapDropCheck_drop)
        end

        t21.ScrapDropCheck_drop = v61

        local CardInfo = v61:FindFirstChild("CardInfo")

        if v66 then
            local jzu = v61.Parent:GetAttribute("jzu")
            local cot_ = v61.Parent:GetAttribute("cot_")
            local t45 = {
                jzu and string.reverse(jzu)
            }

            v61.Parent:GetAttribute("IsCrate")

            local PIC_PU = Events.PIC_PU

            if v61:FindFirstChild("Interact") and v61:FindFirstChild("Interact"):IsA("RemoteEvent") then
                PIC_PU = v61:FindFirstChild("Interact")
            end

            if CardInfo then
                CardInfo.FuncInfo.reversedID.Value = t45[1]
            end

            if CardInfo then
                local t46 = {
                    FuncInfo = {
                        reversedID = CardInfo.FuncInfo.reversedID.Value
                    },
                    Enabled = CardInfo.Enabled.Value,
                    FuncName = CardInfo.FuncName.Value,
                    INTERACT_COLOR = CardInfo.INTERACT_COLOR.Value,
                    RequiredCardName = CardInfo.RequiredCardName.Value
                }
                local Value = CardInfo.INTERACT_COLOR.Value
                local KeyUseRemote = Events.KeyUseRemote
                local t48 = {
                    t46
                }
                local pickup1

                if _G.CheckIfCan(Character, "Left Arm") then
                    pickup1 = t16.pickup1

                    if not pickup1 then
                        pickup1 = t16.pickup2
                    end
                else
                    pickup1 = t16.pickup2
                end

                t44[1] = {
                    true,
                    1,
                    v61,
                    Value,
                    E,
                    KeyUseRemote,
                    t48,
                    pickup1,
                    v61.Position.Y + 1 < HumanoidRootPart.Position.Y and t1[1]:GetState() ~= Enum.HumanoidStateType.Swimming and t1[1]:GetState() ~= Enum.HumanoidStateType.Climbing
                }
            else
                t44[1] = {
                    true,
                    cot_ or 3,
                    v61,
                    Color3.new(1, 1, 1),
                    E,
                    PIC_PU,
                    t45,
                    _G.CheckIfCan(Character, "Left Arm") and t16.pickup1 or t16.pickup2,
                    v61.Position.Y + 1 < HumanoidRootPart.Position.Y and t1[1]:GetState() ~= Enum.HumanoidStateType.Swimming and t1[1]:GetState() ~= Enum.HumanoidStateType.Climbing
                }
            end
        else
            t44[1] = if CardInfo then {
                false,
                1,
                v61,
                Color3.new(0.5, 0.5, 0.5),
                E
            } else {
                false,
                3,
                v61,
                Color3.new(0.5, 0.5, 0.5),
                E
            }
        end

        return t44, 1
    end

    CancelDo(t21.ScrapDropCheck_drop)
end

function t21.ToolDropCheck() -- line: 620
    -- upvalues: Character (ref), t1 (copy), HumanoidRootPart (ref), Events (copy), t14 (copy), t16 (ref), t19 (copy), t21 (copy), t23 (copy)
    local v71 = t23.GetDrops(HumanoidRootPart, t14, t19, 6, -1)
    local E = Enum.KeyCode.E
    local v72 = false
    local v73 = false
    local v74 = false
    local v75 = false
    local v76 = false

    if HumanoidRootPart then
        v72 = true
    else
        v76 = true
    end

    if v72 then
        if HumanoidRootPart.Parent then
            v73 = true
        else
            v76 = true
        end
    end

    v72 = false

    local v77, v78

    if v73 then
        if v71 then
            v72 = true
        else
            v76 = false
        end
    end

    v73 = false

    local v79, v80, v81

    if v72 then
        local Position = HumanoidRootPart.Position
        local t52 = {
            workspace.Map.MysteryBoxes,
            workspace.Map.Parts,
            workspace.Map.Doors,
            workspace.Map.ATMz,
            workspace.Map.StreetLights,
            workspace.Filter.SpawnedTools
        }
        local v82 = Ray.new(Position, (v71.Position - Position).Unit * 6)

        v79, v80 = workspace:FindPartOnRayWithWhitelist(v82, t52, true)

        if v79 == v71 then
            v81 = true
            v74 = true
        else
            v73 = true
        end
    end

    v72 = false

    if v73 then
        if v79 then
            v72 = true
        else
            v75 = true
        end
    end

    v73 = false

    if v72 then
        local v83 = v79:IsDescendantOf(v71)

        if v83 then
            v81 = v83
            v74 = true
        else
            v75 = true
        end
    end

    v72 = false

    if v75 then
        if v79 then
            v72 = true
        else
            v81 = v79
            v74 = true
        end
    end

    v75 = false

    if v72 then
        v81 = v79:IsDescendantOf(v71.Parent)
        v74 = true
    end

    v72 = false

    if v74 then
        if v81 then
            v78 = v81
            v77 = v80
            v76 = false
        else
            v72 = true
        end
    end

    v74 = false

    local v84, v85, v86

    if v72 then
        local HeadPosition = HumanoidRootPart.Parent.Head.Position
        local t53 = {
            workspace.Map.MysteryBoxes,
            workspace.Map.Parts,
            workspace.Map.Doors,
            workspace.Map.ATMz,
            workspace.Map.StreetLights,
            workspace.Filter.SpawnedTools
        }
        local v87 = Ray.new(HeadPosition, (v71.Position - HeadPosition).Unit * 5)

        v84, v85 = workspace:FindPartOnRayWithWhitelist(v87, t53, true)

        if v84 == v71 then
            v86 = true
            v75 = true
        else
            v74 = true
        end
    end

    v72 = false

    if v74 then
        if v84 then
            v72 = true
        else
            v73 = true
        end
    end

    if v72 then
        local v88 = v84:IsDescendantOf(v71)

        if v88 then
            v86 = v88
            v75 = true
        else
            v73 = true
        end
    end

    v72 = false

    if v73 then
        if v84 then
            v72 = true
        else
            v86 = v84
            v75 = true
        end
    end

    if v72 then
        v86 = v84:IsDescendantOf(v71.Parent)
        v75 = true
    end

    if v75 then
        v78 = v86
        v77 = v85
        v76 = false
    end

    if v76 then
        return
    end

    if v71 and v77 and (v78 or (v77 - v71.Position).Magnitude <= 0.1) then
        Character:FindFirstChildOfClass("Tool")

        local v89 = not _G.CheckIfFlinching()

        if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
            v89 = false
        end

        local t54 = {}

        if t21.ToolDropCheck_drop ~= v71 then
            CancelDo(t21.ToolDropCheck_drop)
        end

        t21.ToolDropCheck_drop = v71

        if v89 then
            local v90 = Color3.new(1, 1, 1)
            local PIC_TLO = Events.PIC_TLO
            local t56 = {
                v71
            }
            local pickup1

            if _G.CheckIfCan(Character, "Left Arm") then
                pickup1 = t16.pickup1

                if not pickup1 then
                    pickup1 = t16.pickup2
                end
            else
                pickup1 = t16.pickup2
            end

            t54[1] = {
                true,
                1,
                v71,
                v90,
                E,
                PIC_TLO,
                t56,
                pickup1,
                v71.Position.Y + 1 < HumanoidRootPart.Position.Y and t1[1]:GetState() ~= Enum.HumanoidStateType.Swimming and t1[1]:GetState() ~= Enum.HumanoidStateType.Climbing
            }
        else
            t54[1] = {
                false,
                1,
                v71,
                Color3.new(0.5, 0.5, 0.5),
                E
            }
        end

        return t54, 1
    end

    CancelDo(t21.ToolDropCheck_drop)
end

function t21.CashDropCheck() -- line: 676
    -- upvalues: Character (ref), t1 (copy), HumanoidRootPart (ref), Events (copy), t13 (copy), t16 (ref), t19 (copy), t21 (copy), t23 (copy)
    local v92 = t23.GetDrops(HumanoidRootPart, t13, t19, 6, -1)
    local E = Enum.KeyCode.E
    local v93 = false
    local v94 = false
    local v95 = false
    local v96 = false
    local v97 = false

    if HumanoidRootPart then
        v93 = true
    else
        v97 = true
    end

    if v93 then
        if HumanoidRootPart.Parent then
            v94 = true
        else
            v97 = true
        end
    end

    v93 = false

    local v98, v99

    if v94 then
        if v92 then
            v93 = true
        else
            v97 = false
        end
    end

    v94 = false

    local v100, v101, v102

    if v93 then
        local Position = HumanoidRootPart.Position
        local t59 = {
            workspace.Map.MysteryBoxes,
            workspace.Map.Parts,
            workspace.Map.Doors,
            workspace.Map.ATMz,
            workspace.Map.StreetLights,
            workspace.Filter.SpawnedBread
        }
        local v103 = Ray.new(Position, (v92.Position - Position).Unit * 6)

        v100, v101 = workspace:FindPartOnRayWithWhitelist(v103, t59, true)

        if v100 == v92 then
            v102 = true
            v95 = true
        else
            v94 = true
        end
    end

    v93 = false

    if v94 then
        if v100 then
            v93 = true
        else
            v96 = true
        end
    end

    v94 = false

    if v93 then
        local v104 = v100:IsDescendantOf(v92)

        if v104 then
            v102 = v104
            v95 = true
        else
            v96 = true
        end
    end

    v93 = false

    if v96 then
        v102 = false
        v95 = true
    end

    v96 = false

    if v95 then
        if v102 then
            v99 = v102
            v98 = v101
            v97 = false
        else
            v96 = true
        end
    end

    v95 = false

    local v105, v106, v107

    if v96 then
        local HeadPosition = HumanoidRootPart.Parent.Head.Position
        local t60 = {
            workspace.Map.MysteryBoxes,
            workspace.Map.Parts,
            workspace.Map.Doors,
            workspace.Map.ATMz,
            workspace.Map.StreetLights,
            workspace.Filter.SpawnedBread
        }
        local v108 = Ray.new(HeadPosition, (v92.Position - HeadPosition).Unit * 5)

        v105, v106 = workspace:FindPartOnRayWithWhitelist(v108, t60, true)

        if v105 == v92 then
            v107 = true
            v93 = true
        else
            v95 = true
        end
    end

    v96 = false

    if v95 then
        if v105 then
            v96 = true
        else
            v94 = true
        end
    end

    if v96 then
        local v109 = v105:IsDescendantOf(v92)

        if v109 then
            v107 = v109
            v93 = true
        else
            v94 = true
        end
    end

    if v94 then
        v107 = false
        v93 = true
    end

    if v93 then
        v99 = v107
        v98 = v106
        v97 = false
    end

    if v97 then
        return
    end

    if v92 and v98 and (v99 or (v98 - v92.Position).Magnitude <= 0.1) then
        Character:FindFirstChildOfClass("Tool")

        local v110 = not _G.CheckIfFlinching()

        if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
            v110 = false
        end

        local t61 = {}

        if v92.Parent ~= workspace.Filter.SpawnedBread then
            v92 = v92.Parent
        end

        if t21.CashDropCheck_drop ~= v92 then
            CancelDo(t21.CashDropCheck_drop)
        end

        t21.CashDropCheck_drop = v92

        if v110 then
            local v111 = Color3.new(1, 1, 1)
            local CZDPZUS = Events.CZDPZUS
            local t63 = {
                v92
            }
            local pickup1

            if _G.CheckIfCan(Character, "Left Arm") then
                pickup1 = t16.pickup1

                if not pickup1 then
                    pickup1 = t16.pickup2
                end
            else
                pickup1 = t16.pickup2
            end

            t61[1] = {
                true,
                1,
                v92,
                v111,
                E,
                CZDPZUS,
                t63,
                pickup1,
                v92.Position.Y + 1 < HumanoidRootPart.Position.Y and t1[1]:GetState() ~= Enum.HumanoidStateType.Swimming and t1[1]:GetState() ~= Enum.HumanoidStateType.Climbing
            }
        else
            t61[1] = {
                false,
                1,
                v92,
                Color3.new(0.5, 0.5, 0.5),
                E
            }
        end

        return t61, 1
    end

    CancelDo(t21.CashDropCheck_drop)
end

function t21.GetExtrasCheck()
    if not (HumanoidRootPart and HumanoidRootPart.Parent) then
        CancelDo(t21.ExtraDrop_drop)
        return
    end

    local targets = {}
    local metadata = {}
    for _, entry in pairs(t22) do
        local part = entry[1]
        if part and part.Parent and part:IsA("BasePart") then
            table.insert(targets, part)
            metadata[part] = entry
        end
    end

    local target = t23.GetDrops(HumanoidRootPart, targets, t19, 5, 0)
    if not target then
        CancelDo(t21.ExtraDrop_drop)
        return
    end

    -- Check from the root part, then the head. This replaces broken decompiler
    -- output containing the undefined identifiers `raycheck` and `v121`.
    local function IsTargetHit(origin)
        local direction = target.Position - origin
        if direction.Magnitude <= 0.001 then
            return true
        end
        local ray = Ray.new(origin, direction.Unit * math.min(direction.Magnitude + 0.25, 6))
        local hit = workspace:FindPartOnRayWithWhitelist(ray, targets, true)
        return hit == target or (hit and hit:IsDescendantOf(target)) or false
    end

    local visible = IsTargetHit(HumanoidRootPart.Position)
    if not visible then
        local head = Character and Character:FindFirstChild("Head")
        if head then
            visible = IsTargetHit(head.Position)
        end
    end

    if not visible and (target.Position - HumanoidRootPart.Position).Magnitude > 1.5 then
        CancelDo(t21.ExtraDrop_drop)
        return
    end

    local entry = metadata[target]
    if not entry then
        CancelDo(t21.ExtraDrop_drop)
        return
    end

    Character:FindFirstChildOfClass("Tool")
    local canInteract = not _G.CheckIfFlinching(Character)
    if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
        canInteract = false
    end

    if t21.ExtraDrop_drop ~= target then
        CancelDo(t21.ExtraDrop_drop)
    end
    t21.ExtraDrop_drop = target

    local holdDuration = entry[4] or 0
    local keyCode = entry[5]
    local remote = entry[2]
    local arguments = entry[3]

    if type(entry[6]) == "function" then
        pcall(entry[6])
    end

    if not canInteract then
        return {{ false, holdDuration, target, Color3.new(0.5, 0.5, 0.5), keyCode }}, 1
    end

    local pickupAnimation = _G.CheckIfCan(Character, "Left Arm") and t16.pickup1 or t16.pickup2
    return {{ true, holdDuration, target, Color3.new(1, 1, 1), keyCode, remote, arguments, pickupAnimation }}, 1
end

function t21.MysteryBoxCheck() -- line: 808
    -- upvalues: LocalPlayer (copy), HumanoidRootPart (ref), Events2 (copy), t15 (copy), t19 (copy), t21 (copy), t23 (copy)
    local v133 = t23.GetMP(HumanoidRootPart, t15, t19)
    local E = Enum.KeyCode.E

    if not (HumanoidRootPart and HumanoidRootPart.Parent) then
        return
    end

    local v134, v135

    if v133 and math.acos((v133.CFrame.LookVector:Dot((HumanoidRootPart.Position - v133.Position).Unit))) < 2.0943951023931953 then
        local Position = HumanoidRootPart.Position
        local t72 = {
            workspace.Map.MysteryBoxes,
            workspace.Map.Parts,
            workspace.Map.Doors,
            workspace.Map.ATMz,
            workspace.Map.StreetLights,
            workspace.Filter.SpawnedTools
        }
        local v137 = Ray.new(Position, (v133.Position - Position).Unit * 6)
        local v138

        v138, v134 = workspace:FindPartOnRayWithWhitelist(v137, t72, true)
        v135 = v138 == v133 or v138 and (v138:IsDescendantOf(v133) or v138:IsDescendantOf(v133.Parent))
    end

    if v133 and v134 and (v135 or (v134 - v133.Position).Magnitude <= 0.1) then
        local v139 = not _G.CheckIfFlinching()

        if _G.DoorOpenCheck and not _G.DoorOpenCheck() then
            v139 = false
        end

        local t73 = {}

        if t21.MysteryBoxCheck_drop ~= v133 then
            CancelDo(t21.MysteryBoxCheck_drop)
        end

        t21.MysteryBoxCheck_drop = v133

        local Parent = v133.Parent

        if Parent.Values.Active.Value then
            local v140, v141, v142

            if Parent.Values.Open.Value then
                if not Parent.Values.CanTake.Value or Parent.Values.UsePlayer.Value ~= LocalPlayer then
                    CancelDo(t21.MysteryBoxCheck_drop)

                    return nil
                end

                v140 = true
                v141 = "PosB"
                v142 = "Take"
            else
                v140 = if Parent.Values.Open.Value then true else not Parent.Values.Busy.Value
                v141 = "PosA"
                v142 = "Buy"
            end

            if not v139 then
                v140 = false
            end

            t73[1] = if not v139 or not v140 then {
                false,
                0,
                v133[v141],
                Color3.new(0.5, 0.5, 0.5),
                E
            } else {
                true,
                0,
                v133[v141],
                Color3.new(1, 1, 1),
                E,
                Events2.MysteryBoxInteract,
                { v133, v142 }
            }

            return t73, 1
        end

        CancelDo(t21.MysteryBoxCheck_drop)

        return nil
    end

    CancelDo(t21.MysteryBoxCheck_drop)
end

local function RemoveGuiCon(p9, p10) -- line: 899
    -- upvalues: t20 (ref)
    local v143 = t20[p9]

    if not v143 or p10 and v143[10] ~= p10 then
        return
    end

    if typeof(v143[12]) == "function" then
        local v145 = v143[12]

        pcall(v145)
    end

    if v143[11] and v143[11].Parent then
        v143[11]:Destroy()
    end

    local t74 = t20

    t74[p9] = nil
end

local function AddGuiCon(p11, p12, p13, p14) -- line: 922
    -- upvalues: RunService (copy), Character (ref), t1 (copy), t2 (copy), t16 (ref), t18 (ref), t20 (ref)
    local v146

    if t20[p11] then
        if typeof(t20[p11][12]) == "function" then
            t20[p11][12]()
        end

        v146 = t20[p11][11]
    end

    local v148 = p13[1]
    local v149 = p13[2]
    local v150 = p13[3]
    local v151 = p13[4]
    local v152 = p13[5]
    local v153 = p13[6]
    local v154 = p13[7]
    local v155 = p13[8]
    local v156 = p13[9]
    local v157 = v146

    if not v146 then
        v146 = t2[1]:Clone()
        v157 = v146
    end

    v146:SetAttribute("Color3", v151)
    v146.Parent = v150
    v146.KeyboardKeyCode = v152

    -- Instant interactions: remove the client-side hold delay for normal prompts.
    -- PIC_S is intentionally preserved because this action uses explicit Start/End
    -- RemoteEvent messages while the prompt is held.
    local effectiveHoldDuration = v149

    if not (v153 and v153.Name == "PIC_S") then
        effectiveHoldDuration = 0
    end

    v146.HoldDuration = effectiveHoldDuration
    v146.Enabled = true

    local t75 = {
        v153,
        v149,
        v154,
        v150,
        v155,
        v146,
        p12,
        p14,
        v156
    }
    local t76 = t75
    local v158 = t75[1]
    local v159 = t75[2]
    local v160 = t75[3]
    local v161 = t75[4]
    local v162 = t75[5]
    local v163 = t75[6]
    local _ = t75[7]
    local _ = t75[8]
    local v164 = t75[9]

    local function Fire() -- line: 981
        -- upvalues: v158 (copy), v159 (copy), v160 (copy), v161 (copy), v162 (copy), v163 (copy), Character (ref), t1 (copy), t16 (ref), t18 (ref)
        if t1[1] and t1[1].Parent and t1[1].Health > 0 and v158 and v159 and v160 and v161 and v163 and not t18[v161] then
            local function ToggleType() -- line: 985
                -- upvalues: Character (ref), t16 (ref)
                if _G.CheckIfCan(Character, "Left Arm") then
                    return t16.toggle2
                end

                return t16.toggle1
            end

            if v158.Name ~= "PIC_CI" and v158.Name ~= "PIC_S" then
                local v166 = v162

                if not v162 then
                    v166 = if _G.CheckIfCan(Character, "Left Arm") then t16.toggle2 else t16.toggle1
                end

                v166:Play(0.1)
            end

            if v158:IsA("RemoteEvent") then
                v158:FireServer(unpack(v160))
            elseif v158:IsA("BindableEvent") then
                v158:Fire(unpack(v160))
            end

            local t77 = t18

            t77[v161] = true
            delay(0.25, function() -- line: 1005
                -- upvalues: v161 (copy), t18 (ref)
                local function v167() -- line: 1006
                    -- upvalues: v161 (copy), t18 (ref)
                    t18[v161] = nil
                end

                pcall(v167)
            end)
        end
    end

    local v168 = false
    local v169

    local function Triggered() -- line: 1016
        -- upvalues: v148 (copy), Fire (ref), v168 (ref), v169 (ref)
        v168 = false

        if v148 then
            if v169 then
                v169:Stop(0.05)
                v169 = nil
            end

            Fire()
        end
    end

    local Triggered2 = Triggered

    local function TriggerEnded() -- line: 1029
        -- upvalues: v168 (ref)
        v168 = false
    end

    local TriggerEnded2 = TriggerEnded

    local function TriggerHoldEnd() -- line: 1033
        -- upvalues: v158 (copy), v168 (ref), t16 (ref)
        if v168 then
            t16.grabbing1:Stop(0.15)
            t16.grabbing2:Stop(0.15)
            t16.openloop:Stop(0.15)

            if v158.Name == "PIC_S" then
                v158:FireServer("End")
            end
        end

        v168 = false
    end

    local function TriggerHoldStart() -- line: 1045
        -- upvalues: v148 (copy), v157 (ref), v158 (copy), v159 (copy), v164 (copy), v168 (ref), v169 (ref), TriggerHoldEnd (ref), RunService (copy), Character (ref), t16 (ref)
        if not v148 then
            return
        end

        v168 = true

        if v169 then
            v169:Stop(0.05)
        end

        v169 = t16.grabbing1

        if not _G.CheckIfCan(Character, "Left Arm") then
            v169 = t16.grabbing2
        end

        if v158.Name == "PIC_S" then
            v158:FireServer("Start")
        end

        v169:Play(0.15)

        local v170 = v164 and _G.AffectChar("FORCEC", v159 + 0.15)
        local v171 = tick()

        while tick() - v171 < v159 and v168 and v157 ~= nil and v157.Parent do
            if _G.CheckIfFlinching(Character) then
                v157:InputHoldEnd()
                TriggerHoldEnd()
                break
            end

            RunService.Heartbeat:Wait()
        end

        if v170 and v170.Parent then
            v170:Destroy()
        end

        if v169 then
            v169:Stop(0.05)
        end
    end

    local TriggerHoldStart2 = TriggerHoldStart
    local connection

    connection = v157.AncestryChanged:Connect(function(_, p16) -- line: 1088
        -- upvalues: p13 (copy), TriggerHoldEnd (ref), connection (ref)
        if p16 then
            return
        end

        connection:Disconnect()

        local function v172() -- line: 1091
            -- upvalues: p13 (copy), TriggerHoldEnd (ref)
            if p13 then
                p13[12]()
            end

            TriggerHoldEnd()
        end

        pcall(v172)
    end)

    local t79 = {}
    local t80 = t79

    table.insert(t79, v157.Triggered:Connect(Triggered))
    table.insert(t79, v157.TriggerEnded:Connect(TriggerEnded))
    table.insert(t79, v157.PromptButtonHoldBegan:Connect(TriggerHoldStart))

    local PromptButtonHoldEnded = v157.PromptButtonHoldEnded
    local TriggerHoldEnd2 = TriggerHoldEnd

    table.insert(t79, PromptButtonHoldEnded:Connect(TriggerHoldEnd2))
    p13[10] = math.random()
    p13[11] = v157

    p13[12] = function() -- line: 1110
        -- upvalues: v157 (ref), t76 (ref), Fire (ref), Triggered2 (ref), TriggerEnded2 (ref), TriggerHoldEnd (ref), TriggerHoldStart2 (ref), t80 (ref)
        if t80 then
            for _, v173 in pairs(t80) do
                if v173 then
                    v173:Disconnect()
                end
            end
        end

        local TriggerEnded = TriggerEnded2

        pcall(TriggerEnded)

        local TriggerHoldEnd2 = TriggerHoldEnd

        pcall(TriggerHoldEnd2)
        t80 = nil
        t76 = nil
        v157 = nil
        Triggered2 = nil
        TriggerEnded2 = nil
        TriggerHoldEnd = nil
        TriggerHoldStart2 = nil
        Fire = nil
    end

    local t81 = t20

    t81[v150] = p13
end

function Main() -- line: 1149
    -- upvalues: Character (ref), t1 (copy), HumanoidRootPart (ref), n1 (ref), t20 (ref), t21 (copy), v2 (ref), AddGuiCon (copy)
    local v174 = true

    if _G.ATM_Active or _G.Shop_Active then
    elseif _G.CheckIfCan(Character, "Any") then
        if not v2 or not v2.Parent then
            v2 = GetGameValues()
        end

        v174 = false
    end

    if not v174 then
        if v2 then
            local v181, v182 = (function() -- GetInteract | line: 1174
                -- upvalues: t1 (copy), HumanoidRootPart (ref), t21 (copy)
                local t82 = {
                    t21.ATMCheck,
                    t21.ShopCheck,
                    t21.ProxCheck,
                    t21.StoneCheck,
                    t21.DoorCheck,
                    t21.CashDropCheck,
                    t21.ScrapDropCheck,
                    t21.ToolDropCheck,
                    t21.VendingCheck,
                    t21.MysteryBoxCheck,
                    t21.GetExtrasCheck,
                    t21.LootCheck,
                    t21.DialogueCheck,
                    t21.KeyUseCheck
                }
                local t83 = {
                    t21.KeyUseCheck
                }

                if not t1[1]:GetAttribute("NoInteract") then
                    t83 = t82
                end

                local v175, v176
                local n2 = 1e999

                for _, v177 in pairs(t83) do
                    local v178, v179 = v177()

                    if v178 and v178[1] then
                        local v180 = v178[1][3]
                        local Magnitude = ((v180:IsA("Attachment") and v180.WorldPosition or v180.Position) - HumanoidRootPart.Position).Magnitude

                        v178[9] = v177

                        if Magnitude < n2 then
                            n2 = Magnitude
                            v175 = v178
                            v176 = v179
                        end
                    end
                end

                return v175, v176
            end)()
            local v183 = v181 and v181[9]
            local t84 = {}

            if v181 then
                n1 = 2

                for i = 1, v182 do
                    local v184 = v181[i]

                    if v184 then
                        local _ = v184[1]
                        local _ = v184[2]
                        local v185 = v184[3]
                        local _ = v184[4]
                        local _ = v184[5]
                        local _ = v184[6]
                        local _ = v184[7]
                        local _ = v184[8]
                        local _ = v184[9]

                        t84[v185] = true

                        if not t20[v185] or t20[v185] and t20[v185][1] ~= v184[1] then
                            AddGuiCon(v185, i, v184, v183)
                        end
                    end
                end
            else
                n1 = 1
            end

            for v186, v187 in pairs(t20) do
                if not t84[v186] then
                    local v188 = v187[10]
                    local v189 = t20[v186]

                    if v189 and (not v188 or v189[10] == v188) then
                        if typeof(v189[12]) == "function" then
                            local v193 = v189[12]

                            pcall(v193)
                        end

                        if v189[11] and v189[11].Parent then
                            v189[11]:Destroy()
                        end

                        t20[v186] = nil
                    end
                end
            end
        end
    else
        for v194, v195 in pairs(t20) do
            local v196 = v195[10]
            local v197 = t20[v194]

            if v197 and (not v196 or v197[10] == v196) then
                if typeof(v197[12]) == "function" then
                    local v201 = v197[12]

                    pcall(v201)
                end

                if v197[11] and v197[11].Parent then
                    v197[11]:Destroy()
                end

                t20[v194] = nil
            end
        end
    end
end

local function InputBegan(_, _) -- line: 1411
end

local function InputEnded(_, _) -- line: 1417
end

local function newChar() -- line: 1427
    -- upvalues: ReplicatedStorage (copy), LocalPlayer (copy), Character (ref), t1 (copy), HumanoidRootPart (ref), n1 (ref), t16 (ref), t17 (ref), t18 (ref), t20 (ref), v3 (ref)
    Character = LocalPlayer.Character

    if not (Character and Character.Parent) then
        return
    end

    pcall(_G.WaitForChar)
    for target in pairs(t20) do
        RemoveGuiCon(target)
    end
    t20 = {}

    if not (Character and Character.Parent) then
        return
    end

    t1[1] = Character:WaitForChild("Humanoid")
    HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
    t16 = {}

    local animationFolder = storage and storage:WaitForChild("Animations", 10)
    if not animationFolder then
        error("FastPickup: ReplicatedStorage.Storage.Animations was not found")
    end

    local animator = t1[1]:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = t1[1]
    end

    t16.toggle1 = animator:LoadAnimation(animationFolder:WaitForChild("Toggle1"))
    t16.toggle2 = animator:LoadAnimation(animationFolder:WaitForChild("Toggle2"))
    t16.pickup1 = animator:LoadAnimation(animationFolder:WaitForChild("Pickup1"))
    t16.pickup2 = animator:LoadAnimation(animationFolder:WaitForChild("Pickup2"))
    t16.grabbing1 = animator:LoadAnimation(animationFolder:WaitForChild("Grabbing1"))
    t16.grabbing2 = animator:LoadAnimation(animationFolder:WaitForChild("Grabbing2"))
    t16.openloop = animator:LoadAnimation(animationFolder:WaitForChild("OpenLoop"))
    t16.toggle1.Priority = Enum.AnimationPriority.Action
    t16.toggle2.Priority = Enum.AnimationPriority.Action
    t16.pickup1.Priority = Enum.AnimationPriority.Action
    t16.pickup2.Priority = Enum.AnimationPriority.Action
    t16.openloop.Priority = Enum.AnimationPriority.Action
    t16.grabbing1.Priority = Enum.AnimationPriority.Action
    t16.grabbing2.Priority = Enum.AnimationPriority.Action

    local connection
    local v202 = true

    connection = Character.AncestryChanged:Connect(function(_, p22) -- line: 1463
        -- upvalues: connection (ref), v202 (ref)
        if p22 then
            return
        end

        v202 = nil
        connection:Disconnect()
    end)
    n1 = 1
    t17 = {}
    t18 = {}

    while v202 do
        task.wait(0.05)

        local _Main = Main
        local ok, result = pcall(_Main)

        if not ok then
            warn("IE:", result)
        end

        v3 = HumanoidRootPart.Position
    end
end

local function SetUp() -- line: 1485
    -- upvalues: UserInputService (copy), RunService (copy), LocalPlayer (copy), Events2 (copy), v1 (copy), t3 (copy), t4 (copy), t5 (copy), t6 (copy), t7 (copy), t8 (copy), t9 (copy), t10 (copy), t11 (copy), t12 (copy), t13 (copy), t14 (copy), t15 (copy), t22 (copy), InputBegan (copy), InputEnded (copy), newChar (copy)
    local function Door_Setup() -- line: 1486
        -- upvalues: v1 (copy), t5 (copy)
        local function x_d(p23) -- line: 1487
            -- upvalues: t5 (copy)
            if p23:WaitForChild("DFrame", 2) ~= nil then
                local DFrame = p23.DFrame

                table.insert(t5, DFrame)

                local connection

                connection = DFrame.AncestryChanged:Connect(function(_, p25) -- line: 1494
                    -- upvalues: DFrame (copy), connection (ref), t5 (copy)
                    if p25 then
                        return
                    end

                    connection:Disconnect()

                    for v203, v204 in pairs(t5) do
                        if v204 == DFrame then
                            table.remove(t5, v203)
                        end
                    end
                end)
            else
                warn("No DFrame in door!")
            end
        end

        for _, child in pairs(v1.Doors:GetChildren()) do
            spawn(function() -- line: 1512
                -- upvalues: x_d (copy), child (copy)
                x_d(child)
            end)
        end

        v1.Doors.ChildAdded:Connect(x_d)
    end

    local function ATM_Setup() -- line: 1519
        -- upvalues: v1 (copy), t4 (copy)
        for _, child in pairs(v1.ATMz:GetChildren()) do
            if child:FindFirstChild("MainPart") then
                table.insert(t4, child.MainPart)
            else
                warn("ATM: Not a MainPart!")
            end
        end
    end

    local function Shop_Setup() -- line: 1529
        -- upvalues: v1 (copy), t8 (copy)
        for _, child in pairs(v1.Shopz:GetChildren()) do
            if child:FindFirstChild("MainPart") then
                table.insert(t8, child.MainPart)
            else
                warn("Shop: Not a MainPart!")
            end
        end
    end

    local NewDealer = Events:FindFirstChild("NewDealer")
    if NewDealer and NewDealer:IsA("RemoteEvent") then
        NewDealer.OnClientEvent:Connect(function(p26, p27)
            if p27 then
                local mainPart = p26 and p26:FindFirstChild("MainPart")
                if mainPart then
                    table.insert(t8, mainPart)
                else
                    warn("Rebel: Not a MainPart!")
                end
            else
                local mainPart = p26 and p26:FindFirstChild("MainPart")
                local index = mainPart and table.find(t8, mainPart)
                if index then
                    table.remove(t8, index)
                end
            end
        end)
    end

    local NewSword = Events:FindFirstChild("NewSword")
    if NewSword and NewSword:IsA("RemoteEvent") then
        NewSword.OnClientEvent:Connect(function(p28, p29)
            if p29 then
                local handle = p28 and p28:FindFirstChild("Handle")
                if handle then
                    table.insert(t7, handle)
                else
                    warn("Sword: Not a Handle!")
                end
            else
                local handle = p28 and p28:FindFirstChild("Handle")
                local index = handle and table.find(t7, handle)
                if index then
                    table.remove(t7, index)
                end
            end
        end)
    end

    local function Prox_Setup() -- line: 1567
        -- upvalues: v1 (copy), t6 (copy)
        for _, child in pairs(v1.ProximityShops:GetChildren()) do
            if child:FindFirstChild("MainPart") then
                table.insert(t6, child.MainPart)
            else
                warn("Prox: Not a MainPart!")
            end
        end
    end

    local function Stone_Setup() -- line: 1577
        -- upvalues: v1 (copy), t7 (copy)
        for _, child in pairs(v1.SlayerStones:GetChildren()) do
            if child:FindFirstChild("Handle") then
                table.insert(t7, child.Handle)
            end
        end
    end

    local function Vending_Setup() -- line: 1585
        -- upvalues: v1 (copy), t9 (copy)
        if not v1:FindFirstChild("VendingMachines") then
            return
        end

        local function newMachine(p30) -- line: 1587
            -- upvalues: t9 (copy)
            if p30:FindFirstChild("MainPart") then
                table.insert(t9, p30.MainPart)
            else
                warn("VendingMachine: Not a MainPart!")
            end
        end

        for _, child in pairs(v1.VendingMachines:GetChildren()) do
            if child:FindFirstChild("MainPart") then
                table.insert(t9, child.MainPart)
            else
                warn("VendingMachine: Not a MainPart!")
            end
        end

        v1.VendingMachines.ChildAdded:Connect(newMachine)
    end

    local function Loot_Setup() -- line: 1603
        -- upvalues: v1 (copy), t10 (copy)
        task.spawn(function() -- line: 1604
            -- upvalues: v1 (copy), t10 (copy)
            if not v1:FindFirstChild("Loot") then
                return
            end

            local function newMachine(p31) -- line: 1606
                -- upvalues: t10 (copy)
                if not p31:FindFirstChild("MainPart") then
                    return
                end

                table.insert(t10, p31.MainPart)
            end

            for _, child in pairs(v1.Loot:GetChildren()) do
                if child:FindFirstChild("MainPart") then
                    table.insert(t10, child.MainPart)
                end
            end

            v1.Loot.ChildAdded:Connect(newMachine)
        end)
    end

    local function Dialogue_Setup() -- line: 1621
        -- upvalues: v1 (copy), t11 (copy)
        task.spawn(function() -- line: 1622
            -- upvalues: v1 (copy), t11 (copy)
            if not v1:FindFirstChild("DialogueNPCs") then
                return
            end

            local function newMachine(p32) -- line: 1624
                -- upvalues: t11 (copy)
                if not p32:FindFirstChild("MainPart") then
                    return
                end

                table.insert(t11, p32.MainPart)
            end

            for _, child in pairs(v1.DialogueNPCs:GetChildren()) do
                if child:FindFirstChild("MainPart") then
                    table.insert(t11, child.MainPart)
                end
            end

            v1.DialogueNPCs.ChildAdded:Connect(newMachine)
        end)
    end

    local function Keyuse_Setup() -- line: 1639
        -- upvalues: v1 (copy), t3 (copy)
        if not v1:FindFirstChild("KeycardRelated") then
            return
        end

        local function newMachine(p33) -- line: 1641
            -- upvalues: t3 (copy)
            table.insert(t3, p33)
        end

        for _, child in pairs(v1.KeycardRelated:GetChildren()) do
            table.insert(t3, child)
        end

        v1.KeycardRelated.ChildAdded:Connect(newMachine)
    end

    local function Piles_Setup() -- line: 1653
        -- upvalues: t12 (copy)
        local function newPile(p34) -- line: 1654
            -- upvalues: t12 (copy)
            wait(0.1)

            if not p34 or not p34.Parent or p34.ClassName ~= "Model" or not p34.PrimaryPart or p34:GetAttribute("IsLocked") then
                return
            end

            local PrimaryPart = p34.PrimaryPart

            table.insert(t12, PrimaryPart)

            local connection

            connection = PrimaryPart.AncestryChanged:Connect(function(_, p36) -- line: 1661
                -- upvalues: PrimaryPart (copy), connection (ref), t12 (copy)
                if p36 and p36 ~= workspace.Debris then
                    return
                end

                connection:Disconnect()

                local v207 = table.find(t12, PrimaryPart)

                if v207 then
                    table.remove(t12, v207)
                end
            end)
        end

        workspace.Filter.SpawnedPiles.ChildAdded:Connect(newPile)

        for _, child in pairs(workspace.Filter.SpawnedPiles:GetChildren()) do
            newPile(child)
        end
    end

    local function Cash_Setup() -- line: 1679
        -- upvalues: t13 (copy)
        local function newCash(p37) -- line: 1680
            -- upvalues: t13 (copy)
            wait()

            if p37 then
                if p37.Parent then
                    p37:WaitForChild("Value", 60)
                end

                if p37.Parent and p37:FindFirstChild("Value") then
                    table.insert(t13, p37)

                    local connection

                    connection = p37.AncestryChanged:Connect(function(_, p39) -- line: 1689
                        -- upvalues: p37 (copy), connection (ref), t13 (copy)
                        if p39 then
                            return
                        end

                        connection:Disconnect()

                        local v208 = table.find(t13, p37)

                        if v208 then
                            table.remove(t13, v208)
                        end
                    end)
                end
            end
        end

        workspace.Filter.SpawnedBread.ChildAdded:Connect(newCash)

        for _, child in pairs(workspace.Filter.SpawnedBread:GetChildren()) do
            newCash(child)
        end
    end

    local function Tools_Setup() -- line: 1707
        -- upvalues: t14 (copy)
        local function newTool(p40) -- line: 1708
            -- upvalues: t14 (copy)
            wait()

            if not (p40 and p40.Parent and p40.PrimaryPart) then
                return
            end

            local PrimaryPart = p40.PrimaryPart

            table.insert(t14, PrimaryPart)

            local connection

            connection = PrimaryPart.AncestryChanged:Connect(function(_, p42) -- line: 1715
                -- upvalues: PrimaryPart (copy), connection (ref), t14 (copy)
                if p42 then
                    return
                end

                connection:Disconnect()

                local v209 = table.find(t14, PrimaryPart)

                if v209 then
                    table.remove(t14, v209)
                end
            end)
        end

        workspace.Filter.SpawnedTools.ChildAdded:Connect(newTool)

        for _, child in pairs(workspace.Filter.SpawnedTools:GetChildren()) do
            wait()

            if child and child.Parent and child.PrimaryPart then
                local PrimaryPart = child.PrimaryPart

                table.insert(t14, PrimaryPart)

                local connection

                connection = PrimaryPart.AncestryChanged:Connect(function(_, p44) -- line: 1715
                    -- upvalues: PrimaryPart (copy), connection (ref), t14 (copy)
                    if p44 then
                        return
                    end

                    connection:Disconnect()

                    local v210 = table.find(t14, PrimaryPart)

                    if v210 then
                        table.remove(t14, v210)
                    end
                end)
            end
        end
    end

    local function Mystery_SetUp() -- line: 1733
        -- upvalues: RunService (copy), v1 (copy), t15 (copy)
        if not v1:WaitForChild("MysteryBoxes", 2) then
            return
        end

        local function newBox(p45) -- line: 1735
            -- upvalues: RunService (copy), t15 (copy)
            RunService.Heartbeat:Wait()

            if p45:FindFirstChild("MainPart") then
                table.insert(t15, p45.MainPart)
            else
                warn("MysteryBox: Not a MainPart!")
            end
        end

        for _, child in pairs(v1.MysteryBoxes:GetChildren()) do
            RunService.Heartbeat:Wait()

            if child:FindFirstChild("MainPart") then
                table.insert(t15, child.MainPart)
            else
                warn("MysteryBox: Not a MainPart!")
            end
        end

        v1.MysteryBoxes.ChildAdded:Connect(newBox)
    end

    Door_Setup()
    ATM_Setup()
    Shop_Setup()
    Prox_Setup()
    Piles_Setup()
    Cash_Setup()
    Stone_Setup()
    Tools_Setup()
    Vending_Setup()
    Keyuse_Setup()
    task.spawn(function() -- line: 1604
        -- upvalues: v1 (copy), t10 (copy)
        if not v1:FindFirstChild("Loot") then
            return
        end

        local function newMachine(p46) -- line: 1606
            -- upvalues: t10 (copy)
            if not p46:FindFirstChild("MainPart") then
                return
            end

            table.insert(t10, p46.MainPart)
        end

        for _, child in pairs(v1.Loot:GetChildren()) do
            if child:FindFirstChild("MainPart") then
                table.insert(t10, child.MainPart)
            end
        end

        v1.Loot.ChildAdded:Connect(newMachine)
    end)
    task.spawn(function() -- line: 1622
        -- upvalues: v1 (copy), t11 (copy)
        if not v1:FindFirstChild("DialogueNPCs") then
            return
        end

        local function newMachine(p47) -- line: 1624
            -- upvalues: t11 (copy)
            if not p47:FindFirstChild("MainPart") then
                return
            end

            table.insert(t11, p47.MainPart)
        end

        for _, child in pairs(v1.DialogueNPCs:GetChildren()) do
            if child:FindFirstChild("MainPart") then
                table.insert(t11, child.MainPart)
            end
        end

        v1.DialogueNPCs.ChildAdded:Connect(newMachine)
    end)
    spawn(Mystery_SetUp)
    local AddExtraInteract = Events2:FindFirstChild("AddExtraInteract")
    if AddExtraInteract and AddExtraInteract:IsA("BindableEvent") then
        AddExtraInteract.Event:Connect(function(p48, p49, p50, p51, p52, p53)
            if not (p48 and p48:IsA("BasePart")) then
                return
            end

            t22[p48] = { p48, p49, p50, p51, p52, p53 }
            local connection
            connection = p48.AncestryChanged:Connect(function(_, parent)
                if parent then
                    return
                end
                t22[p48] = nil
                connection:Disconnect()
            end)
        end)
    end
    LocalPlayer.CharacterAdded:Connect(newChar)
    UserInputService.InputBegan:Connect(InputBegan)
    UserInputService.InputEnded:Connect(InputEnded)
    newChar()
end

local setupOk, setupError = pcall(SetUp)
if not setupOk then
    warn("FastPickup initialization failed: " .. tostring(setupError))
    error(setupError)
end
