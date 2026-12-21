---@param src number
---@param msg string
---@param notifType? "error"|"success"|"warning"|"info"
---@param time? number
local function Notify(src, msg, notifType, time)
    if src == 0 then return print(msg) end -- server console
    TriggerClientEvent("tgiann-ped-scale:notify", src, msg, notifType, time)
end

local stateName = config.stateName

local isQb = GetResourceState('qb-core') == 'started'
local isEsx = GetResourceState('es_extended') == 'started'

local frameWork = isQb and exports['qb-core']:GetCoreObject() or isEsx and exports['es_extended']:getSharedObject() or nil

--- The sizes the server set, by player. Clients can write their own player bag, so the bag is never read back here.
---@type table<number, HeightWeightState>
local scales = {}

---@param a HeightWeightState?
---@param b HeightWeightState?
---@return boolean
local function sameScale(a, b)
    -- (a client can write anything to its own bag)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    return a.height == b.height and a.weight == b.weight
end

--- The player's identifier.
---@param source number
---@return string?
local function getPlayerIdentifier(source)
    if not frameWork then
        return GetPlayerIdentifierByType(tostring(source), 'license') or GetPlayerIdentifierByType(tostring(source), 'license2')
    end

    if isQb then
        local xPlayer = frameWork.Functions.GetPlayer(source)
        if not xPlayer then return end
        return xPlayer.PlayerData.citizenid
    elseif isEsx then
        local xPlayer = frameWork.GetPlayerFromId(source)
        if not xPlayer then return end
        return xPlayer.identifier
    end
end

---@param source number
---@param weight number
---@param height number
local function updateSql(source, weight, height)
    local identifier = getPlayerIdentifier(source)
    if not identifier then return end

    local query = "INSERT INTO `tgiann_ped_scale` (`weight`, `height`, `player`) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE `weight` = VALUES(`weight`), `height` = VALUES(`height`)"
    MySQL.update(query, { weight, height, identifier })
end

---@param source number
---@return HeightWeightState
local function getPlayerHeightWeight(source)
    local query = "SELECT `weight`, `height` FROM `tgiann_ped_scale` WHERE `player` = ?"
    local result = MySQL.single.await(query, { getPlayerIdentifier(source) })
    return result and { weight = result.weight, height = result.height } or { weight = 1.0, height = 1.0 }
end

--- True if valid; false and the error message if not.
---@param source number
---@param value number
---@param valueType "height"|"weight"
---@return boolean, string?
local function checkCommand(source, value, valueType)
    local configData = config[valueType]
    assert(configData, "Invalid config data for " .. valueType)

    if not source or source <= 0 then
        return false, LANG.COMMAND_WRONG_PLAYER_ID
    end

    if not value then
        return false, LANG.COMMAND_WRONG_VALUE
    end

    if configData.min and value < configData.min then
        return false, string.format(LANG.COMMAND_VALUE_MIN, valueType, configData.min)
    end

    if configData.max and value > configData.max then
        return false, string.format(LANG.COMMAND_VALUE_MAX, valueType, configData.max)
    end

    return true
end

--- True if set; false and the error message if the player is not online.
---@param source number
---@param weight? number
---@param height? number
---@param update? boolean
---@return boolean, string?
local function setHeightWeight(source, weight, height, update)
    if GetPlayerPing(tostring(source)) <= 0 then
        return false, LANG.COMMAND_WRONG_PLAYER_ID
    end

    local current = scales[source]
    local scale = ParseScale({
        weight = weight or (current and current.weight or 1.0),
        height = height or (current and current.height or 1.0),
    })
    scales[source] = scale
    Player(source).state:set(stateName, scale, true)

    if update then updateSql(source, scale and scale.weight or 1.0, scale and scale.height or 1.0) end
    return true
end

---@param source number
local function loadPlayerHeightWeight(source)
    local result = getPlayerHeightWeight(source)
    setHeightWeight(source, result.weight, result.height)
end

if config.height.active then
    lib.addCommand(config.commands.setHeight.command, {
        help = LANG.COMMAND_SET_HEIGHT,
        restricted = config.commands.setHeight.permission or "group.admin",
        params = {
            {
                name = 'playerid',
                type = 'playerId',
                help = 'Target player\'s server id',
            },
            {
                name = 'height',
                type = 'number',
                help = 'height',
            },
        },
    }, function(source, args)
        local success1, errorMsg1 = checkCommand(args.playerid, args.height, "height")
        if not success1 then
            return Notify(source, errorMsg1)
        end

        local success2, errorMsg2 = setHeightWeight(args.playerid, nil, args.height, true)
        if not success2 then
            return Notify(source, errorMsg2)
        end
        Notify(source, string.format(LANG.COMMAND_SET_HEIGHT_SUCCESS, args.height))
    end)
end

if config.weight.active then
    lib.addCommand(config.commands.setWeight.command, {
        help = LANG.COMMAND_SET_WEIGHT,
        restricted = config.commands.setWeight.permission or "group.admin",
        params = {
            {
                name = 'playerid',
                type = 'playerId',
                help = 'Target player\'s server id',
            },
            {
                name = 'weight',
                type = 'number',
                help = 'Weight',
            },
        },
    }, function(source, args)
        local success1, errorMsg1 = checkCommand(args.playerid, args.weight, "weight")
        if not success1 then
            return Notify(source, errorMsg1)
        end

        local success2, errorMsg2 = setHeightWeight(args.playerid, args.weight, nil, true)
        if not success2 then
            return Notify(source, errorMsg2)
        end

        Notify(source, string.format(LANG.COMMAND_SET_WEIGHT_SUCCESS, args.weight))
    end)
end

-- Reset height and weight for all players when the resource stops
AddEventHandler('onResourceStop', function(resourceName)
    if cache.resource ~= resourceName then return end
    scales = {}
    for _, playerId in ipairs(GetPlayers()) do
        Player(playerId).state:set(stateName, nil, true)
    end
end)

--- The size the server set for a player. Other resources read it here, not from the player state bag: a client can
--- write its own bag. 1.0 for a size that is not set.
exports('GetPlayerScale',
    ---@param source number
    ---@return HeightWeightState
    function(source)
        local scale = scales[tonumber(source)]
        return { height = scale and scale.height or 1.0, weight = scale and scale.weight or 1.0 }
    end)

AddEventHandler('playerDropped', function()
    scales[source] = nil
end)

-- A client writing its own player bag gets the server's value written back. The handler runs before the new value
-- is stored and cannot reject it, so the server's value is written on the next tick.
AddStateBagChangeHandler(stateName, nil, function(bagName, _, value)
    local playerId = GetPlayerFromStateBagName(bagName)
    if playerId == 0 or sameScale(value, scales[playerId]) then return end
    SetTimeout(0, function()
        if GetPlayerPing(tostring(playerId)) <= 0 then return end
        Player(playerId).state:set(stateName, scales[playerId], true)
    end)
end)

AddEventHandler('onResourceStart', function(resourceName)
    if cache.resource ~= resourceName then return end
    SetTimeout(1000, function()
        for _, playerId in ipairs(GetPlayers()) do
            loadPlayerHeightWeight(tonumber(playerId))
        end
    end)
end)

if isQb then
    AddEventHandler('QBCore:Server:PlayerLoaded',
        ---@param xPlayer any
        function(xPlayer)
            loadPlayerHeightWeight(xPlayer.PlayerData.source)
        end)
elseif isEsx then
    AddEventHandler('esx:playerLoaded',
        ---@param playerId number
        function(playerId)
            loadPlayerHeightWeight(playerId)
        end)
else
    -- the event's argument is the old temporary id, the final id is the source
    AddEventHandler('playerJoining', function()
        loadPlayerHeightWeight(source)
    end)
end
