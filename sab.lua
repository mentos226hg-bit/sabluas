task.wait(1)

local startTime = tick()
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

while not Players.LocalPlayer do
    task.wait(0.1)
end

local player = Players.LocalPlayer

local MUTATION_MULTIPLIERS = {
    ["Default"] = 0,
    ["Gold"] = 0.25,
    ["Diamond"] = 0.5,
    ["Bloodrot"] = 1,
    ["Candy"] = 3,
    ["Lava"] = 5,
    ["Galaxy"] = 6,
    ["Yin Yang"] = 6.5,
    ["YinYang"] = 6.5,
    ["Radioactive"] = 7.5,
    ["Cursed"] = 8,
    ["Rainbow"] = 9
}

local TRAIT_MULTIPLIERS = {
    ["Strawberry"] = 8,
    ["Meowl"] = 7,
    ["Skibidi"] = 6.5,
    ["Lightning"] = 6,
    ["Fireworks"] = 6,
    ["Nyan"] = 6,
    ["Reindeer Pet"] = 6,
    ["Paint"] = 6,
    ["Fire"] = 6,
    ["Jack O' Lantern Pet"] = 5.5,
    ["Indonesian"] = 5,
    ["Sombrero"] = 5,
    ["Rap Concert"] = 5,
    ["Tung Tung Attack"] = 5,
    ["Glitched"] = 5,
    ["Crab"] = 5,
    ["santa hat"] = 5,
    ["Tie"] = 4.75,
    ["RIP Tombstone"] = 4.5,
    ["Witching Hour"] = 4.5,
    ["Matteo Hat"] = 4.5,
    ["10B"] = 4,
    ["Explosive"] = 4,
    ["Galactic"] = 4,
    ["Extinct"] = 4,
    ["Bubblegum"] = 4,
    ["Spider"] = 3.5,
    ["Comet-struck"] = 3.5,
    ["Snowy"] = 3,
    ["UFO"] = 3,
    ["Taco"] = 3,
    ["Rain"] = 2.5
}

local animalsData = {}
local success, err = pcall(function()
    local datasFolder = ReplicatedStorage:WaitForChild("Datas", 5)
    if datasFolder then
        local animalsModule = datasFolder:FindFirstChild("Animals")
        if animalsModule then
            animalsData = require(animalsModule)
        end
    end
end)

local function waitForPlot()
    local maxAttempts = 100
    local attempt = 0

    if not player.Character or not player.Character:FindFirstChild("HumanoidRootPart") then
        player.CharacterAdded:Wait()
        task.wait(0.5)
    end

    local root = player.Character:WaitForChild("HumanoidRootPart", 5)

    while attempt < maxAttempts do
        attempt = attempt + 1

        local plotsParent = Workspace:FindFirstChild("Plots")
        if not plotsParent then
            task.wait(0.1)
            continue
        end

        local myPlot = nil

        myPlot = plotsParent:FindFirstChild(player.Name)

        if not myPlot then
            myPlot = plotsParent:FindFirstChild(player.DisplayName)
        end

        if not myPlot then
            myPlot = plotsParent:FindFirstChild(tostring(player.UserId))
        end

        if not myPlot then
            for _, plot in ipairs(plotsParent:GetChildren()) do
                local attrs = plot:GetAttributes()
                for _, value in pairs(attrs) do
                    if tostring(value) == player.Name or tostring(value) == tostring(player.UserId) then
                        myPlot = plot
                        break
                    end
                end
                if myPlot then break end
            end
        end

        if not myPlot then
            for _, plot in ipairs(plotsParent:GetChildren()) do
                local ownerValue = plot:FindFirstChild("Owner")
                if ownerValue and ownerValue:IsA("StringValue") then
                    if tostring(ownerValue.Value) == player.Name then
                        myPlot = plot
                        break
                    end
                end
            end
        end

        if not myPlot then
            local closest = math.huge
            for _, plot in ipairs(plotsParent:GetChildren()) do
                local base = plot:FindFirstChildWhichIsA("BasePart")
                if base then
                    local dist = (root.Position - base.Position).Magnitude
                    if dist < closest then
                        closest = dist
                        myPlot = plot
                    end
                end
            end
        end

        if myPlot then
            local modelCount = 0
            for _, obj in ipairs(myPlot:GetChildren()) do
                if obj:IsA("Model") then
                    local hasAnimController = obj:FindFirstChild("AnimationController")
                    local hasHumanoid = obj:FindFirstChild("Humanoid")
                    if hasAnimController and not hasHumanoid then
                        modelCount = modelCount + 1
                    end
                end
            end

            if modelCount > 0 then
                return myPlot
            end
        end

        task.wait(0.1)
    end

    return nil
end

local function normalizeName(name)
    if not name then return "" end
    name = name:match("^%s*(.-)%s*$")
    return name
end

local function getCleanName(name)
    if not name then return "" end
    local cleaned = name:gsub("%d+", "")
    cleaned = cleaned:gsub("%s+", " ")
    cleaned = cleaned:match("^%s*(.-)%s*$")
    return cleaned
end

local function formatTraits(traits)
    if not traits or traits == "" then return {} end

    local traitList = {}
    for trait in string.gmatch(traits, "[^,]+") do
        trait = trait:match("^%s*(.-)%s*$")
        if trait ~= "" then
            table.insert(traitList, trait)
        end
    end

    return traitList
end

local function getMutationAndTraits(obj)
    local attrs = obj:GetAttributes()
    local mutations = {}
    local traits = {}

    if attrs.Mutation and attrs.Mutation ~= "" then
        table.insert(mutations, attrs.Mutation)
    end

    if attrs.Traits and attrs.Traits ~= "" then
        traits = formatTraits(attrs.Traits)
    end

    return mutations, traits
end

local function formatNumber(num)
    if not num then return "0" end

    num = tonumber(num) or 0

    if num >= 1000000000 then
        return string.format("%.2fB", num / 1000000000)
    elseif num >= 1000000 then
        return string.format("%.2fM", num / 1000000)
    elseif num >= 1000 then
        return string.format("%.2fK", num / 1000)
    else
        return tostring(math.floor(num))
    end
end

local function calculateMS(fullName, mutations, traits)
    local animalData = animalsData[fullName]

    if not animalData then
        local cleanName = getCleanName(fullName)
        animalData = animalsData[cleanName]
    end

    if not animalData then
        return 0, "Unknown"
    end

    local baseMS = animalData.Generation or 0
    local rarity = animalData.Rarity or "Unknown"
    local totalMultiplier = 0

    for _, mut in ipairs(mutations) do
        local mult = MUTATION_MULTIPLIERS[mut] or 0
        totalMultiplier = totalMultiplier + mult
    end

    for _, trait in ipairs(traits) do
        local mult = TRAIT_MULTIPLIERS[trait] or 0
        totalMultiplier = totalMultiplier + mult
    end

    local finalMS = baseMS * (1 + totalMultiplier)

    return finalMS, rarity
end

local myPlot = waitForPlot()

if not myPlot then
    local httprequest = (syn and syn.request) or (http and http.request) or http_request or request
    if httprequest then
        pcall(function()
            httprequest({
                Url = "http://127.0.0.1:5000/",
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json"
                },
                Body = HttpService:JSONEncode({
                    username = player.Name,
                    content = "Username: " .. player.Name .. "\n\nОшибка: Плот не найден",
                    game = "stealbrainrot",
                    timestamp = os.time()
                })
            })
        end)
    end

    task.wait(0.5)
    return
end

local brainrots = {}

for _, obj in ipairs(myPlot:GetChildren()) do
    if obj:IsA("Model") then
        local hasAnimController = obj:FindFirstChild("AnimationController")
        local hasHumanoid = obj:FindFirstChild("Humanoid")

        if hasAnimController and not hasHumanoid then
            local rawName = obj.Name
            local fullName = normalizeName(rawName)
            local mutations, traits = getMutationAndTraits(obj)
            local finalMS, rarity = calculateMS(fullName, mutations, traits)

            local extrasTable = {}
            for _, mut in ipairs(mutations) do
                table.insert(extrasTable, mut)
            end
            for _, trait in ipairs(traits) do
                table.insert(extrasTable, trait)
            end

            local extras = #extrasTable > 0 and table.concat(extrasTable, ", ") or nil

            table.insert(brainrots, {
                name = fullName,
                rarity = rarity,
                ms = finalMS,
                extras = extras
            })
        end
    end
end

local brainrotsList = {}

if #brainrots > 0 then
    for i, br in ipairs(brainrots) do
        local line = br.name

        if br.extras then
            line = line .. " (" .. br.extras .. ")"
        end

        line = line .. " - " .. formatNumber(br.ms) .. "/s"

        table.insert(brainrotsList, line)
    end
end

local outputLines = {}
table.insert(outputLines, "Username: " .. player.Name)
table.insert(outputLines, "")

if #brainrotsList > 0 then
    for i, brainrotLine in ipairs(brainrotsList) do
        table.insert(outputLines, string.format("%d. %s", i, brainrotLine))
    end
else
    table.insert(outputLines, "No brainrots found")
end

table.insert(outputLines, "")
table.insert(outputLines, "Total: " .. #brainrots .. " brainrots")

local finalText = table.concat(outputLines, "\n")

local jsonData = {
    username = player.Name,
    userid = player.UserId,
    content = finalText,
    stats = {
        total_brainrots = #brainrots,
        brainrots = brainrotsList
    },
    game = "stealbrainrot",
    timestamp = os.time()
}

local jsonString = HttpService:JSONEncode(jsonData)

local function sendData()
    local httpFunc = (syn and syn.request) or (http and http.request) or http_request or request
    if not httpFunc then
        return false
    end

    for attempt = 1, 2 do
        local success, result = pcall(function()
            return httpFunc({
                Url = "http://127.0.0.1:5000/",
                Method = "POST",
                Headers = {
                    ["Content-Type"] = "application/json"
                },
                Body = jsonString,
                Timeout = 3
            })
        end)

        if success then
            return true
        else
            if attempt < 2 then
                task.wait(0.5)
            end
        end
    end

    return false
end

sendData()