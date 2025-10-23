-- LocalScript: slide_coin_server_safe.lua
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local ABOVE_OFFSET = 2
local SLIDE_SPEED = 35
local COIN_RESET_COUNT = 40

local lastCoin
local coinsCollected = 0
local visitedCoins = {}

-- Enable noclip continuously
local function enableNoclip()
    local char = player.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = false
                part.Velocity = Vector3.new(0,0,0)
                part.Anchored = false
            end
        end
    end
end
RunService.Stepped:Connect(enableNoclip)

-- Find closest Coin_Server
local function findClosestCoinServer(originPos)
    local closest, dist = nil, math.huge
    for _, obj in ipairs(Workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Name == "Coin_Server" and obj ~= lastCoin and not visitedCoins[obj] then
            local d = (obj.Position - originPos).Magnitude
            if d < dist then
                dist = d
                closest = obj
            end
        end
    end
    return closest
end

-- Easing for smooth slide
local function easeInOut(t)
    return t < 0.5 and 2*t*t or 1 - ((-2*t + 2)^2)/2
end

-- Slide to target position
local function slideTo(targetPos)
    local char = player.Character or player.CharacterAdded:Wait()
    local hrp = char:WaitForChild("HumanoidRootPart")
    if not hrp then return end

    local startPos = hrp.Position
    local distance = (targetPos - startPos).Magnitude
    if distance <= 0.05 then return end

    local duration = distance / SLIDE_SPEED
    local startTime = tick()

    while tick() - startTime < duration do
        local t = math.clamp((tick() - startTime)/duration, 0, 1)
        local eased = easeInOut(t)
        local lerpPos = startPos:Lerp(targetPos, eased)
        lerpPos = Vector3.new(lerpPos.X, targetPos.Y, lerpPos.Z)
        hrp.CFrame = CFrame.new(lerpPos, lerpPos + hrp.CFrame.LookVector)
        enableNoclip()
        RunService.RenderStepped:Wait()
    end

    hrp.CFrame = CFrame.new(targetPos, targetPos + hrp.CFrame.LookVector)
    enableNoclip()
end

-- Check if inside Lobby
local function inLobby()
    local char = player.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local lobby = Workspace:FindFirstChild("Lobby")
    if not lobby then return false end

    if lobby:IsA("Model") then
        local success, lobbyCFrame, lobbySize = pcall(function()
            return lobby:GetBoundingBox()
        end)
        if success then
            local hrpPos = hrp.Position
            local halfSize = lobbySize / 2
            local lobbyMin = lobbyCFrame.Position - halfSize
            local lobbyMax = lobbyCFrame.Position + halfSize
            return (hrpPos.X >= lobbyMin.X and hrpPos.X <= lobbyMax.X) and
                   (hrpPos.Y >= lobbyMin.Y and hrpPos.Y <= lobbyMax.Y) and
                   (hrpPos.Z >= lobbyMin.Z and hrpPos.Z <= lobbyMax.Z)
        end
    end
    return false
end

-- Main loop
while true do
    local char = player.Character or player.CharacterAdded:Wait()
    local hrp = char:WaitForChild("HumanoidRootPart")

    if inLobby() then
        task.wait(1)
        continue
    end

    local target = findClosestCoinServer(hrp.Position)
    if target then
        local targetPos = target.Position + Vector3.new(0, target.Size.Y/2 + ABOVE_OFFSET, 0)
        slideTo(targetPos)

        lastCoin = target
        visitedCoins[target] = true
        coinsCollected = coinsCollected + 1

        -- Wait 2 seconds at the coin
        task.wait(2)

        if coinsCollected >= COIN_RESET_COUNT then
            coinsCollected = 0
            lastCoin = nil
            visitedCoins = {}
            player:LoadCharacter()
            char = player.Character or player.CharacterAdded:Wait()
            hrp = char:WaitForChild("HumanoidRootPart")
            task.wait(0.5)
        end
    end
end
