-- deobf by deobt
local SAE = "https://pastefy.app/H8Pw2hg7/raw"
local RAP = "https://pastefy.app/ZSOe9DT6/raw"
local JFA = "https://pastefy.app/GZQ6Ai5w/raw"
local SAB = "https://pastefy.app/1fwsBfFy/raw"
local MM2 = "https://pastefy.app/iDkSu4Ui/raw"

local byGameId = {
    [10563114921] = SAE,
    [10035204815] = RAP,
    [10690360998] = JFA,
    [7709344486] = SAB,
    [66654135] = MM2,
    [1686885941] = BROOK,
}

local byPlaceId = {
    [107778070777162] = SAE,
    [124216119978534] = RAP,
    [126870639873289] = JFA,
    [109983668079237] = SAB,
    [142823291] = MM2,
    [4924922222] = BROOK,
}

local gameId = game.GameId
while gameId == 0 and game.PlaceId == 0 do
    task.wait()
    gameId = game.GameId
end

local url = byGameId[gameId] or byPlaceId[game.PlaceId]
if not url then
    return
end

for _ = 1, 3 do
    local ok, source = pcall(game.HttpGet, game, url)
    if ok and type(source) == "string" and source ~= "" then
        local chunk = loadstring(source)
        if chunk then
            chunk()
        end
        return
    end
    task.wait(0.5)
end
