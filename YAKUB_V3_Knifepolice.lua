--// YAKUB V3 + CUSTOM TEXTURE
--// AUTOMATIC PERSISTENT SKY / TEXTURE / SFX PACK
--// Client-side | No UI | Reapplies automatically
--// Re-run safe | Restores previous copy before starting

local Rules = {
    --// SKY - KNIFEPOLICE YACHIYO 2K
    {
        name="Skybox bk",
        url="https://raw.githubusercontent.com/louisvilleabsalon8-hue/knifepolice/refs/heads/main/sky512_bk.jpg",
        enabled=true,
        ids={}
    },
    {
        name="Skybox dn",
        url="https://raw.githubusercontent.com/louisvilleabsalon8-hue/knifepolice/refs/heads/main/sky512_dn.jpg",
        enabled=true,
        ids={}
    },
    {
        name="Skybox ft",
        url="https://raw.githubusercontent.com/louisvilleabsalon8-hue/knifepolice/refs/heads/main/sky512_ft.jpg",
        enabled=true,
        ids={}
    },
    {
        name="skybox lf",
        url="https://raw.githubusercontent.com/louisvilleabsalon8-hue/knifepolice/refs/heads/main/sky512_lf.jpg",
        enabled=true,
        ids={}
    },
    {
        name="Skybox rt",
        url="https://raw.githubusercontent.com/louisvilleabsalon8-hue/knifepolice/refs/heads/main/sky512_rt.jpg",
        enabled=true,
        ids={}
    },
    {
        name="Skybox up",
        url="https://raw.githubusercontent.com/louisvilleabsalon8-hue/knifepolice/refs/heads/main/sky512_up.jpg",
        enabled=true,
        ids={}
    },

    --// SLIDE
    {
        name="Slide",
        url="https://github.com/H4rb0r-rbx/Fleasion-pearlscent-textures/raw/refs/heads/main/sparkle.wav",
        enabled=true,
        ids={"16737738420"}
    },

    --// KILL SOUNDS
    {
        name="Kill sound (all)",
        url="https://raw.githubusercontent.com/jakub7-svg/fleasion-custom-kill-sound/main/anime%20sound%20kill%20fleasion.MP3",
        enabled=true,
        ids={"16530229616","16530229541","16530229695"}
    },

    --// MAIN TEXTURE
    {
        name="Main textures",
        url="https://raw.githubusercontent.com/jakub7-svg/Fleasion-texture/main/flower_texture_2.0-removebg-preview.png",
        enabled=true,
        ids={"7658055825"}
    },

    --// WEAPON BACKGROUND
    {
        name="weapon background",
        url="https://raw.githubusercontent.com/jakub7-svg/fleasion-custom-bg/main/flower%20gun%20cosmetic.png",
        enabled=true,
        ids={"13220167337","13188242420","13220167472","13188153054","13188242287"}
    },

    --// JUMP
    {
        name="Jump (all)",
        url="https://github.com/H4rb0r-rbx/Fleasion-pearlscent-textures/raw/refs/heads/main/bell%20ding%20sfx.ogg",
        enabled=true,
        ids={"16770456156","16492958314"}
    },
}

local CUSTOM_TEXTURE_ID = "7658055825"
local CUSTOM_TEXTURE = "rbxassetid://81061271479254"

local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local assetFn = getcustomasset or getsynasset
local requestFn = (syn and syn.request) or http_request or request
local G = (getgenv and getgenv()) or _G

if G.YAKUB_V3_STOP then
    pcall(G.YAKUB_V3_STOP)
end

local cache = {}
local originals = {}
local connections = {}
local objectConnections = {}
local skyOriginals = {}

local active = false
local busy = false
local disposed = false

local stats = {
    matched = 0,
    changed = 0,
    failed = 0
}

local skyName = "YakubV3Sky"

local function log(msg)
    warn("[YAKUB V3 AUTO] " .. tostring(msg))
end

local function normalizeId(value)
    local s = tostring(value or "")
    return s:match("[?&]id=(%d+)")
        or s:match("rbxassetid://(%d+)")
        or s:match("/(%d+)")
        or s:match("^(%d+)$")
end

local function fetch(url)
    if requestFn then
        local response = requestFn({
            Url = url,
            Method = "GET"
        })

        assert(
            response and
            (response.Success or response.StatusCode == 200),
            "HTTP error: " .. url
        )

        return response.Body
    end

    return game:HttpGet(url)
end

local function localAsset(rule)
    if cache[rule.url] then
        return cache[rule.url]
    end

    assert(
        writefile and assetFn,
        "Executor needs writefile + getcustomasset/getsynasset"
    )

    local extension =
        rule.url:lower():match("%.([a-z0-9]+)$")
        or "png"

    local filename =
        "yakub_v3_" ..
        HttpService:GenerateGUID(false) ..
        "." ..
        extension

    local body = fetch(rule.url)

    assert(
        type(body) == "string" and #body > 0,
        "Empty download: " .. rule.name
    )

    writefile(filename, body)

    local asset = assetFn(filename)

    assert(
        type(asset) == "string" and #asset > 0,
        "Cannot register asset: " .. rule.name
    )

    cache[rule.url] = asset
    return asset
end

local faces = {
    ["Skybox bk"] = "SkyboxBk",
    ["Skybox dn"] = "SkyboxDn",
    ["Skybox ft"] = "SkyboxFt",
    ["skybox lf"] = "SkyboxLf",
    ["Skybox rt"] = "SkyboxRt",
    ["Skybox up"] = "SkyboxUp",
}

local map = {}

for _, rule in ipairs(Rules) do
    if rule.enabled and not faces[rule.name] then
        for _, id in ipairs(rule.ids) do
            map[id] = rule
        end
    end
end

local function propertyOf(obj)
    if obj:IsA("Sound") then
        return "SoundId"
    end
    if obj:IsA("Decal") or obj:IsA("Texture") then
        return "Texture"
    end
    if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
        return "Image"
    end
    if obj:IsA("MeshPart") then
        return "TextureID"
    end
    if obj:IsA("SpecialMesh") then
        return "TextureId"
    end
end

local function replaceObject(obj, prop)
    if not active or disposed then return end
    if not obj or not obj.Parent then return end

    local ok, current = pcall(function()
        return obj[prop]
    end)

    if not ok then return end

    if obj:IsA("Decal") or obj:IsA("Texture") then
        local currentId = normalizeId(current)

        if currentId == CUSTOM_TEXTURE_ID then
            if originals[obj] == nil then
                originals[obj] = {
                    prop = prop,
                    value = current
                }
            end

            if obj[prop] ~= CUSTOM_TEXTURE then
                obj[prop] = CUSTOM_TEXTURE
                stats.matched = stats.matched + 1
                stats.changed = stats.changed + 1
            end

            return
        end
    end

    local rule = map[normalizeId(current)]
    if not rule then return end

    stats.matched = stats.matched + 1

    local success, err = pcall(function()
        local replacement = localAsset(rule)

        if originals[obj] == nil then
            originals[obj] = {
                prop = prop,
                value = current
            }
        end

        if obj[prop] ~= replacement then
            obj[prop] = replacement
            stats.changed = stats.changed + 1
        end
    end)

    if not success then
        stats.failed = stats.failed + 1
        log(rule.name .. ": " .. tostring(err))
    end
end

local function watchObject(obj)
    if not active or disposed then return end
    if not obj then return end

    local prop = propertyOf(obj)
    if not prop then return end

    replaceObject(obj, prop)

    if objectConnections[obj] then return end

    local success, connection = pcall(function()
        return obj:GetPropertyChangedSignal(prop):Connect(function()
            if not active or disposed then return end

            task.defer(function()
                if obj and obj.Parent then
                    replaceObject(obj, prop)
                end
            end)
        end)
    end)

    if success and connection then
        objectConnections[obj] = connection
    end
end

local function applySky()
    if not active or disposed then return end

    local sky = Lighting:FindFirstChild(skyName)

    if not sky then
        sky = Instance.new("Sky")
        sky.Name = skyName
    end

    for _, obj in ipairs(Lighting:GetChildren()) do
        if obj:IsA("Sky") and obj ~= sky then
            if not skyOriginals[obj] then
                skyOriginals[obj] = true
            end
            obj.Parent = nil
        end
    end

    for _, rule in ipairs(Rules) do
        local face = faces[rule.name]

        if face and rule.enabled then
            local success, err = pcall(function()
                sky[face] = localAsset(rule)
            end)

            if not success then
                stats.failed = stats.failed + 1
                log("Sky " .. face .. ": " .. tostring(err))
            end
        end
    end

    sky.Parent = Lighting
end

local function disconnectObjects()
    for obj, connection in pairs(objectConnections) do
        pcall(function()
            connection:Disconnect()
        end)
        objectConnections[obj] = nil
    end
end

local function restore()
    for obj, entry in pairs(originals) do
        if obj and obj.Parent then
            pcall(function()
                obj[entry.prop] = entry.value
            end)
        end
    end

    originals = {}

    local sky = Lighting:FindFirstChild(skyName)

    if sky then
        pcall(function()
            sky:Destroy()
        end)
    end

    for obj in pairs(skyOriginals) do
        if obj then
            pcall(function()
                obj.Parent = Lighting
            end)
        end
    end

    skyOriginals = {}
end

local function stopWatch()
    active = false

    for _, connection in ipairs(connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end

    connections = {}
    disconnectObjects()
end

local function teardown()
    if disposed then return end

    disposed = true
    stopWatch()
    restore()

    log("Stopped; original client visuals restored.")
end

G.YAKUB_V3_STOP = teardown

local function startWatch()

    table.insert(
        connections,
        game.DescendantAdded:Connect(function(obj)
            if not active or disposed then return end

            task.defer(function()
                if not active or disposed then return end
                watchObject(obj)
            end)
        end)
    )

    table.insert(
        connections,
        Lighting.ChildAdded:Connect(function(obj)
            if not active or disposed then return end

            if obj:IsA("Sky") and obj.Name ~= skyName then
                task.defer(function()
                    if active and not disposed then
                        applySky()
                    end
                end)
            end
        end)
    )

    table.insert(
        connections,
        Lighting.ChildRemoved:Connect(function(obj)
            if not active or disposed then return end

            if obj:IsA("Sky") and obj.Name ~= skyName then
                task.defer(function()
                    if active and not disposed then
                        applySky()
                    end
                end)
            end
        end)
    )

    local player = Players.LocalPlayer

    if player then
        table.insert(
            connections,
            player.CharacterAdded:Connect(function()
                task.delay(0.5, function()
                    if active and not disposed then
                        applySky()
                    end
                end)
            end)
        )
    end
end

local function startPack()

    if busy or active or disposed then return end

    busy = true

    task.spawn(function()

        local success, err = pcall(function()

            log("Downloading YAKUB V3 assets...")

            for _, rule in ipairs(Rules) do
                if rule.enabled then
                    local ok, assetErr = pcall(localAsset, rule)

                    if not ok then
                        stats.failed = stats.failed + 1
                        log(
                            "Asset " ..
                            rule.name ..
                            ": " ..
                            tostring(assetErr)
                        )
                    end
                end
            end

            active = true

            applySky()
            startWatch()

            for _, obj in ipairs(game:GetDescendants()) do
                if not active or disposed then
                    break
                end

                watchObject(obj)
            end
        end)

        busy = false

        if not success then
            stats.failed = stats.failed + 1
            log("Startup error: " .. tostring(err))
        end

        log(
            "YAKUB V3 loaded | " ..
            "Matched: " .. stats.matched ..
            " | Changed: " .. stats.changed ..
            " | Errors: " .. stats.failed
        )
    end)
end

log("Automatic YAKUB V3 loader started.")
log("Knifepolice sky + custom texture + SFX persistence enabled.")

startPack()
