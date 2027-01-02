local Players = game:GetService("Players")

while not (game:IsLoaded() and Players.LocalPlayer) do
    task.wait()
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local CommF = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CommF_")
local ServerBrowser = ReplicatedStorage:WaitForChild("__ServerBrowser")

local runToken = tick()
local tweenTarget = nil
local tweenConnection = nil
local forceHop = nil
local triedTeleportFruit = {}
local fruitTouchStart = {}
local failedFruits = {}
local handledTools = {}
local lastFruitSeenTime = tick()

local env = getgenv()
env.HopMode = env.HopMode or "API"
env.FruitRarity = env.FruitRarity or {}
env.FruitBlock = env.FruitBlock or {}
env.Loader = env.Loader or "loadstring(game:HttpGet(\"https://pastefy.app/gn4O0tae/raw\"))()"
env.FindFruit = runToken

local writeSave

LocalPlayer.OnTeleport:Connect(function(state)
    if state == Enum.TeleportState.InProgress and getgenv().FindFruit == runToken then
        local currentEnv = getgenv()
        queue_on_teleport(string.format(
            "getgenv().HopMode = %q\ngetgenv().FruitRarity = game:GetService('HttpService'):JSONDecode(%q)\ngetgenv().FruitBlock = game:GetService('HttpService'):JSONDecode(%q)\ngetgenv().Loader = %q\ngetgenv().FruitPause = %s\ngetgenv().FruitHide = %s\n%s",
            currentEnv.HopMode,
            HttpService:JSONEncode(currentEnv.FruitRarity),
            HttpService:JSONEncode(currentEnv.FruitBlock),
            currentEnv.Loader,
            tostring(currentEnv.FruitPause),
            tostring(not currentEnv.FruitGui.Enabled),
            currentEnv.Loader
        ))
        writeSave()
    end
end)

for _, connection in getconnections(LocalPlayer.Idled) do
    connection:Disable()
end

if not isfolder("NightZ") then
    makefolder("NightZ")
end

local saveData = nil
local savePath = "NightZ/findfruit_" .. LocalPlayer.Name .. ".json"
pcall(function()
    saveData = HttpService:JSONDecode(readfile(savePath))
end)

if not saveData then
    saveData = {
        List = {},
        Servers = 0,
        Time = 0,
        X = 0.5,
        Y = 0.57,
    }
end

if saveData.Job ~= game.JobId then
    saveData.Job = game.JobId
    saveData.Servers = saveData.Servers + 1
end

if env.FruitGui then
    env.FruitGui:Destroy()
end

for _, container in { LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character } do
    for _, item in container:GetChildren() do
        if item:GetAttribute("OriginalName") then
            item:SetAttribute("Counted", true)
        end
    end
end

local RARITY_ORDER = {
    "Common",
    "Uncommon",
    "Rare",
    "Legendary",
    "Mythical",
}

local RARITY_COLORS = {
    Common = Color3.new(0.6117647290229797, 0.6392157077789307, 0.686274528503418),
    Uncommon = Color3.new(0.3764705955982208, 0.6470588445663452, 0.9803921580314636),
    Rare = Color3.new(0.5058823823928833, 0.5490196347236633, 0.9725490212440491),
    Legendary = Color3.new(0.9098039269447327, 0.4745098054409027, 0.7843137383460999),
    Mythical = Color3.new(0.9725490212440491, 0.3529411852359772, 0.3529411852359772),
}

local function createInstance(className, parent, props)
    local inst = Instance.new(className)
    if inst:IsA("GuiObject") then
        inst.BorderSizePixel = 0
        inst.BackgroundColor3 = Color3.new(1, 1, 1)
    end
    for key, value in props do
        inst[key] = value
    end
    inst.Parent = parent
    return inst
end

local function createText(parent, text, textSize, weight, posX, posY, sizeX, sizeY, extraProps)
    local label = createInstance("TextLabel", parent, {
        Text = text,
        TextSize = textSize,
        Font = Enum.Font["BuilderSans" .. weight],
        Position = UDim2.fromOffset(posX, posY),
        Size = UDim2.fromOffset(sizeX, sizeY),
        BackgroundTransparency = 1,
        TextColor3 = Color3.new(1, 1, 1),
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoLocalize = false,
    })
    for key, value in (extraProps or {}) do
        label[key] = value
    end
    return label
end

local function playTween(target, duration, properties)
    TweenService:Create(target, TweenInfo.new(duration, Enum.EasingStyle.Quint), properties):Play()
end

local screenGui = createInstance("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"), {
    Name = "FindFruit",
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 500,
    Enabled = not env.FruitHide,
})

local rootContainer = createInstance("Frame", screenGui, {
    BackgroundTransparency = 1,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(saveData.X, 0, saveData.Y, 40),
    Size = UDim2.new(0, 560, 0, 286),
})

local rootScale = createInstance("UIScale", rootContainer, {})

local dragDetector = createInstance("UIDragDetector", rootContainer, {
    BoundingUI = screenGui,
})

createInstance("ImageLabel", rootContainer, {
    BackgroundTransparency = 1,
    Image = "rbxassetid://111165532119193",
    ImageRectSize = Vector2.new(132, 150),
    Position = UDim2.new(0, 404, 0, -149),
    Size = UDim2.new(0, 132, 0, 150),
})

local panelFrame = createInstance("Frame", rootContainer, {
    ClipsDescendants = true,
    Size = UDim2.fromOffset(560, saveData.Small and 40 or 286),
    BackgroundColor3 = Color3.new(0.06666667014360428, 0.06666667014360428, 0.07450980693101883),
    BackgroundTransparency = 0.07,
})

createInstance("UICorner", panelFrame, {
    CornerRadius = UDim.new(0, 20),
})

createInstance("UIStroke", panelFrame, {
    Color = Color3.new(1, 1, 1),
    Transparency = 0.92,
})

createText(panelFrame, "Find Fruit  <font transparency=\"0.55\">Night Hub</font>", 14, "Bold", 78, 0, 200, 40, {
    RichText = true,
})

createText(panelFrame, saveData.Servers .. (saveData.Servers == 1 and " server" or " servers"), 13, "Medium", 340, 0, 130, 40, {
    TextTransparency = 0.4,
    TextXAlignment = Enum.TextXAlignment.Right,
})

local timerLabel = createText(panelFrame, "", 13, "Medium", 484, 0, 70, 40, {
    TextTransparency = 0.4,
})

local beliAmountLabel = createText(panelFrame, "0", 38, "ExtraBold", 20, 46, 246, 40)

local beliSubLabel = createText(panelFrame, "Beli", 14, "Medium", 21, 87, 240, 18, {
    TextTransparency = 0.4,
})

local statusTitleLabel = createText(panelFrame, "", 15, "Bold", 21, 190, 230, 18)

local statusSubLabel = createText(panelFrame, "", 13, "Medium", 21, 208, 230, 18, {
    TextTransparency = 0.4,
})

local fruitListFrame = createInstance("ScrollingFrame", panelFrame, {
    BackgroundTransparency = 0.95,
    Position = UDim2.new(0, 272, 0, 40),
    Size = UDim2.new(0, 274, 0, 232),
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 0,
})

createInstance("UICorner", fruitListFrame, {
    CornerRadius = UDim.new(0, 14),
})

createInstance("UIListLayout", fruitListFrame, {
    SortOrder = Enum.SortOrder.LayoutOrder,
})

createInstance("UIPadding", fruitListFrame, {
    PaddingTop = UDim.new(0, 2),
    PaddingBottom = UDim.new(0, 2),
})

local emptyListLabel = createText(panelFrame, "No fruit yet", 14, "Medium", 272, 40, 274, 232, {
    TextTransparency = 0.4,
    TextXAlignment = Enum.TextXAlignment.Center,
})

local beliCounter = createInstance("NumberValue", screenGui, {})

env.FruitGui = screenGui
env.FruitHide = nil

local function fitUI()
    local viewport = workspace.CurrentCamera.ViewportSize
    local baseScale = math.min(1, viewport.X / 600, viewport.Y / 520)
    playTween(rootScale, 0.45, {
        Scale = baseScale * (saveData.Big and 1.3 or 1),
    })
end

writeSave = function()
    writefile(savePath, HttpService:JSONEncode(saveData))
end

local function formatComma(value)
    local formatted = value
    while true do
        local nextText, replacements = string.gsub(formatted, "^(%d+)(%d%d%d)", "%1,%2")
        formatted = nextText
        if replacements == 0 then
            break
        end
    end
    return formatted
end

local function getFruitInfo(fruitName)
    local ok, quality = pcall(function()
        return require(ReplicatedStorage.ItemConfig).match(
            require(ReplicatedStorage.IdMap).PhysicalMoveset[fruitName]
        ):unwrap().Quality
    end)
    local rarity = (ok and quality.Rarity) or "Common"
    local price = (ok and quality.MoneyPrice) or 0
    return rarity, price
end

local function showFruits(highlightedFruit)
    for _, child in fruitListFrame:GetChildren() do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end

    local totalBeli = 0
    local totalFruits = 0

    for index, entry in saveData.List do
        local rarity, price = getFruitInfo(entry.Name)
        local sprite = require(ReplicatedStorage.SpriteMap).PhysicalMovesets[entry.Name .. "1"]

        local row = createInstance("Frame", fruitListFrame, {
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            LayoutOrder = index,
            Size = UDim2.new(1, 0, 0, 38),
        })

        createInstance("UICorner", row, {
            CornerRadius = UDim.new(0, 12),
        })

        if sprite then
            createInstance("ImageLabel", row, {
                BackgroundTransparency = 1,
                Image = sprite.Image,
                ImageRectOffset = sprite.ImageRectOffset,
                ImageRectSize = sprite.ImageRectSize,
                ScaleType = Enum.ScaleType.Fit,
                Position = UDim2.new(0, 12, 0, 3),
                Size = UDim2.new(0, 32, 0, 32),
            })
        end

        local primaryText = price > 0 and formatComma(price) or string.split(entry.Name, "-")[1]
        local countSuffix = entry.Count > 1
            and string.format("  <font size=\"13\" transparency=\"0.4\">x%*</font>", entry.Count)
            or ""

        createText(row, primaryText .. countSuffix, 15, "Bold", 56, 0, 130, 38, {
            RichText = true,
        })

        createText(row, rarity, 14, "Bold", 160, 0, 100, 38, {
            TextColor3 = RARITY_COLORS[rarity],
            TextXAlignment = Enum.TextXAlignment.Right,
        })

        if entry.Name == highlightedFruit then
            if entry.Count > 1 then
                row.BackgroundTransparency = 0.84
                playTween(row, 0.7, { BackgroundTransparency = 1 })
            else
                row.Size = UDim2.new(1, 0, 0, 0)
                playTween(row, 0.5, { Size = UDim2.new(1, 0, 0, 38) })
            end
        end

        totalBeli = totalBeli + price * entry.Count
        totalFruits = totalFruits + entry.Count
    end

    beliSubLabel.Text = totalFruits == 0
        and "Beli"
        or string.format("Beli in %* %*", totalFruits, totalFruits == 1 and "fruit" or "fruits")
    emptyListLabel.Visible = totalFruits == 0
    fruitListFrame.Visible = totalFruits > 0

    if highlightedFruit then
        playTween(beliCounter, 0.6, { Value = totalBeli })
    else
        beliCounter.Value = totalBeli
    end
end

local function addFruit(fruitName)
    local existing = nil
    for _, entry in saveData.List do
        if entry.Name == fruitName then
            existing = entry
        end
    end

    if existing then
        existing.Count = existing.Count + 1
        writeSave()
        showFruits(fruitName)
        return
    end

    table.insert(saveData.List, {
        Name = fruitName,
        Count = 1,
    })

    table.sort(saveData.List, function(a, b)
        local rarityA, priceA = getFruitInfo(a.Name)
        local rarityB, priceB = getFruitInfo(b.Name)
        if rarityA == rarityB then
            return priceA > priceB
        end
        return table.find(RARITY_ORDER, rarityA) > table.find(RARITY_ORDER, rarityB)
    end)

    writeSave()
    showFruits(fruitName)
end

local function showNow()
    local remaining = math.ceil(5 - tick() + lastFruitSeenTime)
    if getgenv().FruitPause and not forceHop then
        statusTitleLabel.Text = "Paused"
        statusSubLabel.Text = ""
    elseif tweenConnection then
        local distance = (tweenTarget.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude // 1
        statusTitleLabel.Text = "Flying to fruit"
        statusSubLabel.Text = formatComma(distance) .. " studs"
    else
        statusTitleLabel.Text = "Hopping"
        if remaining > 0 and not forceHop then
            statusSubLabel.Text = string.format("Next server in %*s", remaining)
        else
            statusSubLabel.Text = "Finding server"
        end
    end

    statusTitleLabel.Position = UDim2.fromOffset(21, statusSubLabel.Text == "" and 208 or 190)
    timerLabel.Text = string.format("%02d:%02d:%02d", saveData.Time // 3600, saveData.Time // 60 % 60, saveData.Time % 60)
end

local function createDot(posX, color, onActivated)
    local dot = createInstance("TextButton", panelFrame, {
        Text = "",
        AutoButtonColor = false,
        BackgroundColor3 = color,
        Position = UDim2.fromOffset(posX, 14),
        Size = UDim2.new(0, 12, 0, 12),
    })
    createInstance("UICorner", dot, {
        CornerRadius = UDim.new(0, 6),
    })
    dot.Activated:Connect(onActivated)
end

local function createButton(label, posX, width, transparency, onActivated)
    local button = createInstance("TextButton", panelFrame, {
        Text = label,
        TextSize = 14,
        Font = Enum.Font.BuilderSansBold,
        TextColor3 = Color3.new(1, 1, 1),
        AutoLocalize = false,
        AutoButtonColor = false,
        BackgroundTransparency = transparency,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(posX + width / 2, 254),
        Size = UDim2.fromOffset(width, 36),
        ZIndex = 2,
    })

    local scale = createInstance("UIScale", button, {})
    createInstance("UICorner", button, {
        CornerRadius = UDim.new(0, 11),
    })

    button.MouseButton1Down:Connect(function()
        playTween(scale, 0.12, { Scale = 0.95 })
    end)

    button.InputEnded:Connect(function()
        playTween(scale, 0.3, { Scale = 1 })
    end)

    button.Activated:Connect(onActivated)
    return button
end

createDot(16, Color3.new(1, 0.37254902720451355, 0.34117648005485535), function()
    screenGui.Enabled = false
end)

createDot(35, Color3.new(0.9960784316062927, 0.7372549176216125, 0.18039216101169586), function()
    saveData.Small = not saveData.Small
    writeSave()
    playTween(panelFrame, 0.45, {
        Size = UDim2.fromOffset(560, saveData.Small and 40 or 286),
    })
end)

createDot(54, Color3.new(0.1568627506494522, 0.7843137383460999, 0.250980406999588), function()
    saveData.Big = not saveData.Big
    writeSave()
    fitUI()
end)

local pauseButton = nil
pauseButton = createButton(env.FruitPause and "Resume" or "Pause", 20, 80, 0.92, function()
    local currentEnv = getgenv()
    currentEnv.FruitPause = not currentEnv.FruitPause
    forceHop = false
    pauseButton.Text = currentEnv.FruitPause and "Resume" or "Pause"
    showNow()
end)

local hopButton = createButton("Hop server", 108, 148, 0, function()
    forceHop = true
    showNow()
end)
hopButton.TextColor3 = Color3.new(0.06666667014360428, 0.06666667014360428, 0.06666667014360428)

local hopGlow = createInstance("ImageLabel", panelFrame, {
    BackgroundTransparency = 1,
    Image = "rbxassetid://105435437124052",
    ImageTransparency = 1,
    ScaleType = Enum.ScaleType.Slice,
    SliceCenter = Rect.new(60, 60, 68, 68),
    SliceScale = 0.6,
    ZIndex = 0,
    Position = UDim2.new(0, 86, 0, 214),
    Size = UDim2.new(0, 192, 0, 80),
})

hopButton.MouseEnter:Connect(function()
    playTween(hopGlow, 0.2, { ImageTransparency = 0 })
end)

hopButton.MouseLeave:Connect(function()
    playTween(hopGlow, 0.2, { ImageTransparency = 1 })
end)

dragDetector.DragEnd:Connect(function()
    local normalized = (rootContainer.AbsolutePosition + rootContainer.AbsoluteSize / 2 - screenGui.AbsolutePosition) / screenGui.AbsoluteSize
    saveData.X = normalized.X
    saveData.Y = normalized.Y
    writeSave()
end)

beliCounter.Changed:Connect(function(value)
    beliAmountLabel.Text = formatComma(math.round(value))
    beliAmountLabel.TextSize = value >= 100000000 and 32 or 38
end)

writeSave()
fitUI()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitUI)

TweenService:Create(rootContainer, TweenInfo.new(0.6, Enum.EasingStyle.Back), {
    Position = UDim2.fromScale(saveData.X, saveData.Y),
}):Play()

task.spawn(showFruits)

task.spawn(function()
    while getgenv().FindFruit == runToken do
        pcall(showNow)
        task.wait(1)
        saveData.Time = saveData.Time + 1
    end
end)

while not LocalPlayer.Team do
    CommF:InvokeServer("SetTeam", "Pirates")
    task.wait(1)
end

local apiToken = nil
local apiKey = nil
local apiSeq = 0
local lastLoginTime = 0

local SHA256_K = {
    1116352408, 1899447441, 3049323471, 3921009573,
    961987163, 1508970993, 2453635748, 2870763221,
    3624381080, 310598401, 607225278, 1426881987,
    1925078388, 2162078206, 2614888103, 3248222580,
    3835390401, 4022224774, 264347078, 604807628,
    770255983, 1249150122, 1555081692, 1996064986,
    2554220882, 2821834349, 2952996808, 3210313671,
    3336571891, 3584528711, 113926993, 338241895,
    666307205, 773529912, 1294757372, 1396182291,
    1695183700, 1986661051, 2177026350, 2456956037,
    2730485921, 2820302411, 3259730800, 3345764771,
    3516065817, 3600352804, 4094571909, 275423344,
    430227734, 506948616, 659060556, 883997877,
    958139571, 1322822218, 1537002063, 1747873779,
    1955562222, 2024104815, 2227730452, 2361852424,
    2428436474, 2756734187, 3204031479, 3329325298,
}

local API_SECRET = "9c1f7a3e5d2b8046fa0c91e7d4b63852178ea2cf6b95d301e4f82a7c3b1d6e49"

local function sha256(message)
    local h = {
        1779033703, 3144134277, 1013904242, 2773480762,
        1359893119, 2600822924, 528734635, 1541459225,
    }
    local padded = message .. "\128" .. string.rep("\0", (55 - #message) % 64) .. string.pack(">I8", #message * 8)
    local w = {}

    for blockStart = 1, #padded, 64 do
        local state = table.clone(h)
        for i = 0, 15 do
            w[i] = string.unpack(">I4", padded, blockStart + i * 4)
        end
        for i = 16, 63 do
            local w15 = w[i - 15]
            local w2 = w[i - 2]
            local s0 = bit32.bxor(bit32.rrotate(w15, 7), bit32.rrotate(w15, 18), bit32.rshift(w15, 3))
            local s1 = bit32.bxor(bit32.rrotate(w2, 17), bit32.rrotate(w2, 19), bit32.rshift(w2, 10))
            w[i] = (w[i - 16] + w[i - 7] + s0 + s1) % 4294967296
        end
        for i = 0, 63 do
            local a = state[1]
            local e = state[5]
            local s1 = bit32.bxor(bit32.rrotate(e, 6), bit32.rrotate(e, 11), bit32.rrotate(e, 25))
            local ch = bit32.bxor(bit32.band(e, state[6]), bit32.band(bit32.bnot(e), state[7]))
            local temp1 = state[8] + SHA256_K[i + 1] + w[i] + s1 + ch
            local s0 = bit32.bxor(bit32.rrotate(a, 2), bit32.rrotate(a, 13), bit32.rrotate(a, 22))
            local maj = bit32.bxor(bit32.band(a, state[2]), bit32.band(a, state[3]), bit32.band(state[2], state[3]))
            state = {
                (temp1 + s0 + maj) % 4294967296,
                a,
                state[2],
                state[3],
                (state[4] + temp1) % 4294967296,
                e,
                state[6],
                state[7],
            }
        end
        for i, v in state do
            h[i] = (h[i] + v) % 4294967296
        end
    end

    return string.pack(">I4I4I4I4I4I4I4I4", unpack(h))
end

local function toHex(data)
    return (string.gsub(data, ".", function(ch)
        return string.format("%02x", string.byte(ch))
    end))
end

local function xorBytes(left, right)
    local out = {}
    for i = 1, #left do
        out[i] = string.char(bit32.bxor(string.byte(left, i), string.byte(right, i)))
    end
    return table.concat(out)
end

local function hmacSha256(key, message)
    local paddedKey = key .. string.rep("\0", 64 - #key)
    local outerPad = xorBytes(paddedKey, string.rep("\\", 64))
    local innerPad = xorBytes(paddedKey, string.rep("6", 64))
    return toHex(sha256(outerPad .. sha256(innerPad .. message)))
end

local function streamCipher(key, nonce, data)
    local blocks = {}
    for i = 0, #data // 32 do
        table.insert(blocks, sha256(key .. nonce .. i))
    end
    return xorBytes(data, table.concat(blocks))
end

local function getNonce()
    return string.lower((string.gsub(HttpService:GenerateGUID(false), "-", "")))
end

local function sealPayload(key, payload)
    local nonce = string.sub(getNonce(), 1, 24)
    local encryptedHex = toHex(streamCipher(key, nonce, HttpService:JSONEncode(payload)))
    local tag = string.sub(hmacSha256(key, nonce .. encryptedHex), 1, 32)
    return nonce .. tag .. encryptedHex
end

local function unsealPayload(key, sealed)
    local rawBytes = string.gsub(string.sub(sealed, 57), "..", function(hexPair)
        return string.char(tonumber(hexPair, 16))
    end)
    return HttpService:JSONDecode(streamCipher(key, string.sub(sealed, 1, 24), rawBytes))
end

local function sendApi(path, headers, body)
    headers["X-NH-Client"] = "BF1"
    headers["Content-Type"] = "text/plain"
    local response = request({
        Url = "https://nighthub.site" .. path,
        Method = "POST",
        Headers = headers,
        Body = body,
    })
    return HttpService:JSONDecode(response.Body)
end

local function callApi(path, payload, serverId)
    local timestamp = tostring(workspace:GetServerTimeNow() // 1)
    local sealedBody = sealPayload(apiKey, payload)
    apiSeq = apiSeq + 1
    local hash = hmacSha256(
        apiKey,
        table.concat({
            "POST",
            path,
            timestamp,
            apiSeq,
            serverId or "",
            toHex(sha256(sealedBody)),
        }, "|")
    )
    local queryPath = path .. string.format("?token=%*&hash=%*", apiToken, hash) .. (serverId and ("&server=" .. serverId) or "")
    local response = sendApi(queryPath, {
        ["X-NH-Ts"] = timestamp,
        ["X-NH-Seq"] = tostring(apiSeq),
    }, sealedBody)
    if response.d then
        return unsealPayload(apiKey, response.d)
    end
    return response.d
end

local function loginApi()
    local timestamp = tostring(workspace:GetServerTimeNow() // 1)
    local sealedBody = sealPayload(API_SECRET, {
        u = tostring(LocalPlayer.UserId),
        p = tostring(game.PlaceId),
        j = game.JobId,
        n = getNonce(),
        k = "",
        h = "",
    })
    local response = sendApi("/BF/Servers/Session", {
        ["X-NH-Ts"] = timestamp,
        ["X-NH-Sig"] = hmacSha256(API_SECRET, "S|" .. timestamp .. "|" .. sealedBody),
    }, sealedBody)
    local session = unsealPayload(API_SECRET, response.d)
    apiToken = session.token
    apiKey = session.key
    apiSeq = 0
    lastLoginTime = tick()
end

local function getVisitedServers()
    local visited = (isfile("NightZ/fruit.txt") and HttpService:JSONDecode(readfile("NightZ/fruit.txt"))) or {}
    for jobId, timestamp in visited do
        if os.time() - timestamp > 3600 then
            visited[jobId] = nil
        end
    end
    visited[game.JobId] = os.time()
    return visited
end

local function isWantedFruit(label)
    for _, part in string.split(label, ", ") do
        local name = string.gsub(part, " Fruit$", "")
        local rarity = (name == "Alive" or name == "Unknown") and "Unknown" or getFruitInfo(name .. "-" .. name)
        if not table.find(getgenv().FruitBlock, name) and not table.find(getgenv().FruitBlock, rarity) then
            if #getgenv().FruitRarity == 0 or rarity == "Unknown" or table.find(getgenv().FruitRarity, rarity) then
                return true
            end
        end
    end
    return nil
end

local function findApiServer(visited)
    if tick() - lastLoginTime > 150 then
        loginApi()
    end

    callApi("/BF/Servers", {
        j = game.JobId,
        pl = #Players:GetPlayers(),
        mx = Players.MaxPlayers,
        b = {},
    })

    local listResponse = callApi("/BF/Servers/List", {
        q = { "Fruit" },
    })
    local servers = listResponse.list
    table.sort(servers, function(a, b)
        return a.age < b.age
    end)

    local attempts = 0
    for _, entry in servers do
        local isLucky = entry.st == "Alive" or entry.st == "Unknown"
        local eligible = attempts < 30
            and entry.pl < entry.mx - 1
            and isWantedFruit(entry.st)
            and (not isLucky or (saveData.Servers - (saveData.Lucky or 0) >= 5))

        if eligible then
            attempts = attempts + 1
            local joinResponse = callApi("/BF/Servers/Join", {
                s = entry.s,
                u = tostring(LocalPlayer.UserId),
                pn = LocalPlayer.DisplayName,
            }, entry.s)
            if joinResponse and not visited[joinResponse.j] then
                print("API", entry.st, entry.age .. "s")
                if isLucky then
                    saveData.Lucky = saveData.Servers
                end
                return joinResponse.j
            end
        end
    end
    return nil
end

local function findNormalServer(visited)
    for jobId, info in ServerBrowser:InvokeServer("list") do
        if not visited[jobId] and info.Count > 3 and info.Count < 11 then
            return jobId
        end
    end
    return nil
end

local function hopServer()
    local visited = getVisitedServers()
    local targetJob = nil

    if getgenv().HopMode == "API" then
        local apiReady = not isfile("NightZ/apidown.txt")
            or (os.time() - tonumber(readfile("NightZ/apidown.txt")) > 600)
        if apiReady then
            local ok, result = pcall(findApiServer, visited)
            if ok then
                targetJob = result
            else
                warn("API", result)
                writefile("NightZ/apidown.txt", tostring(os.time()))
                lastLoginTime = 0
            end
        end
    end

    if not targetJob then
        targetJob = findNormalServer(visited)
    end

    if targetJob and (forceHop or not getgenv().FruitPause) then
        visited[targetJob] = os.time()
        writefile("NightZ/fruit.txt", HttpService:JSONEncode(visited))
        print("Hop", targetJob)
        task.spawn(ServerBrowser.InvokeServer, ServerBrowser, "teleport", targetJob)
        task.wait(15)
    elseif not targetJob then
        task.wait(5)
    end
end

local function stopTween()
    if tweenConnection then
        tweenConnection:Disconnect()
        tweenConnection = nil
        CollectionService:RemoveTag(LocalPlayer, "Teleporting")
    end
end

local function tweenTo(targetCFrame)
    tweenTarget = targetCFrame
    if not tweenConnection then
        CollectionService:AddTag(LocalPlayer, "Teleporting")
        tweenConnection = RunService.Heartbeat:Connect(function(deltaTime)
            local character = LocalPlayer.Character
            local hrp = character and character:FindFirstChild("HumanoidRootPart")
            if not (hrp and character.Humanoid.Health > 0) then
                return
            end

            for _, child in character:GetChildren() do
                if child:IsA("BasePart") then
                    child.CanCollide = false
                end
            end

            local offset = tweenTarget.Position - hrp.Position
            if offset.Magnitude <= 210 * deltaTime then
                hrp.CFrame = tweenTarget
            else
                local direction = offset
                if Vector3.new(offset.X, 0, offset.Z).Magnitude > 200 then
                    direction = Vector3.new(offset.X, 0, offset.Z).Unit
                        + Vector3.new(0, 1, 0) * math.clamp((math.max(tweenTarget.Y, 100) - hrp.Position.Y) / 50, -1, 1)
                end
                hrp.CFrame = hrp.CFrame + direction.Unit * 210 * deltaTime
            end
            hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        end)
    end
end

local function getNearestFruit()
    local bestDistance = math.huge
    local bestFruit = nil

    for _, child in workspace:GetChildren() do
        if string.find(child.Name, "Fruit")
            and child:FindFirstChild("Handle")
            and child.Handle.CanTouch
            and not failedFruits[child]
            and (child.Name == "Fruit " or isWantedFruit(child.Name))
        then
            local distance = (child.Handle.Position - LocalPlayer.Character.HumanoidRootPart.Position).Magnitude
            if child.Name ~= "Fruit " and not triedTeleportFruit[child] then
                distance = 0
            end
            if distance < bestDistance then
                bestDistance = distance
                bestFruit = child
            end
        end
    end

    return bestFruit, bestDistance
end

local function touchFruit(fruit)
    firetouchinterest(LocalPlayer.Character.HumanoidRootPart, fruit.Handle, 0)
    firetouchinterest(LocalPlayer.Character.HumanoidRootPart, fruit.Handle, 1)
end

local function pickFruit(fruit, distance)
    if fruit.Name ~= "Fruit " and not triedTeleportFruit[fruit] then
        local startTime = tick()
        local originalCFrame = fruit.Handle.CFrame
        triedTeleportFruit[fruit] = true
        while fruit.Parent == workspace and tick() - startTime < 2 do
            fruit.Handle.CFrame = LocalPlayer.Character.HumanoidRootPart.CFrame
            touchFruit(fruit)
            task.wait()
        end
        if fruit.Parent == workspace then
            fruit.Handle.CFrame = originalCFrame
        end
        return
    end

    if distance > 10 then
        tweenTo(fruit.Handle.CFrame)
        return
    end

    fruitTouchStart[fruit] = fruitTouchStart[fruit] or tick()
    touchFruit(fruit)
    failedFruits[fruit] = tick() - fruitTouchStart[fruit] > 10
end

local function storeFruits()
    for _, container in { LocalPlayer.Backpack, LocalPlayer.Character } do
        for _, tool in container:GetChildren() do
            local originalName = tool:GetAttribute("OriginalName")
            if originalName and not handledTools[tool] then
                local stored = CommF:InvokeServer("StoreFruit", originalName, tool)
                print(stored == true and "Stored" or "Holding", originalName)
                handledTools[tool] = true
                if not tool:GetAttribute("Counted") and getgenv().FindFruit == runToken then
                    tool:SetAttribute("Counted", true)
                    addFruit(originalName)
                end
            end
        end
    end
end

while task.wait() and getgenv().FindFruit == runToken do
    local ok, err = pcall(function()
        storeFruits()
        local fruit, distance = getNearestFruit()
        if forceHop then
            stopTween()
            hopServer()
        elseif getgenv().FruitPause then
            stopTween()
            lastFruitSeenTime = tick()
        elseif fruit then
            lastFruitSeenTime = tick()
            pickFruit(fruit, distance)
        else
            stopTween()
            if tick() - lastFruitSeenTime > 5 then
                hopServer()
            end
        end
    end)
    if not ok then
        warn(err)
        task.wait(1)
    end
end

stopTween()
