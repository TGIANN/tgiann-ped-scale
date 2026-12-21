---@param msg string
---@param notifType? "error"|"success"|"warning"|"info"
---@param time? number
local function Notify(msg, notifType, time)
    lib.notify({
        title = msg,
        type = notifType or "info",
        position = "top-right",
        duration = time or 5000
    })
end

RegisterNetEvent("tgiann-ped-scale:notify", Notify)

local tick = nil

---@alias BagName string

---@class (exact) PlayerHeightWeight
---@field weight number
---@field height number
---@field ply number

---@type table<BagName, PlayerHeightWeight>
local closestPlayer = {}

-- the collision capsule radius of a ped at normal size (walking into a wall, a ped stops as close as with 0.35 set)
local CAPSULE_RADIUS <const> = 0.35

---@param vec vector3
---@return vector3
local function norm(vec)
    local mag = math.sqrt(vec.x ^ 2 + vec.y ^ 2 + vec.z ^ 2)
    if mag == 0 then return vec end
    return vector3(vec.x / mag, vec.y / mag, vec.z / mag)
end

---@param ped number
---@param heightScale number
---@param widthScale number
local function changeEntitySize(ped, heightScale, widthScale)
    if not DoesEntityExist(ped) then return end
    if IsPedInAnyVehicle(ped, false) then return end -- Set Entity Size does not work properly in vehicles
    -- an attached ped is still written: it is drawn at its parent's size, but the matrix written here moves its arm IK
    -- (tgiann-hold-hands arm in arm aims at it)

    local forward, right, upVector, position = GetEntityMatrix(ped)

    local adjustedWidthScale = config.weight.active and heightScale * widthScale or heightScale

    local forwardNorm = norm(forward) * adjustedWidthScale
    local rightNorm   = norm(right) * adjustedWidthScale
    local upNorm      = norm(upVector) * heightScale

    local entitySpeed             = GetEntitySpeed(ped)
    local entityHeightAboveGround = GetEntityHeightAboveGround(ped)

    local adjustedZ               = (entitySpeed <= 0 and entityHeightAboveGround < 2) and (entityHeightAboveGround - heightScale) or (GetEntityUprightValue(ped) - heightScale)

    -- Disable look at the arround to prevent flickering
    TaskLookAtEntity(ped, ped, 1, 2048, 3)

    SetEntityMatrix(ped,
        forwardNorm.x, forwardNorm.y, forwardNorm.z,
        rightNorm.x, rightNorm.y, rightNorm.z,
        upNorm.x, upNorm.y, upNorm.z,
        position.x, position.y, (position.z - adjustedZ)
    )
    -- the body bumps into walls and other peds as wide as it is drawn (for this frame only, so it is set every frame);
    -- not while attached: it is drawn at the parent's size then
    if not IsEntityAttached(ped) then SetPedCapsule(ped, CAPSULE_RADIUS * adjustedWidthScale) end
end

--- Stops scaling a player; their ped gets its normal size back, which the game does not restore while it stands still.
---@param bagName BagName
local function removePlayerValue(bagName)
    local data = closestPlayer[bagName]
    if not data then return end
    closestPlayer[bagName] = nil
    if NetworkIsPlayerActive(data.ply) then changeEntitySize(GetPlayerPed(data.ply), 1.0, 1.0) end
end

CreateThread(function()
    while true do
        if not tick then
            if next(closestPlayer) then
                tick = SetInterval(function()
                    local playerCoords = GetEntityCoords(cache.ped)
                    for key, data in pairs(closestPlayer) do
                        if NetworkIsPlayerActive(data.ply) and (data.height ~= 1.0 or data.weight ~= 1.0) then
                            local ped = GetPlayerPed(data.ply)
                            if DoesEntityExist(ped) then
                                local distance = #(playerCoords - GetEntityCoords(ped))
                                if distance < 100 then
                                    changeEntitySize(ped, data.height, data.weight)
                                end
                            end
                        else
                            removePlayerValue(key)
                        end
                    end
                end)
            end
        elseif not next(closestPlayer) then
            tick = ClearInterval(tick)
        end
        Wait(1000)
    end
end)

-- a player can write their own bag, so the value is parsed before use
AddStateBagChangeHandler(config.stateName, nil,
    ---@param bagName BagName
    ---@param value any
    function(bagName, _, value)
        local ply = GetPlayerFromStateBagName(bagName)
        local scale = ParseScale(value)
        if not scale or ply == 0 then return removePlayerValue(bagName) end

        closestPlayer[bagName] = {
            ply    = ply,
            weight = scale.weight,
            height = scale.height
        }
    end)

AddEventHandler('onResourceStop', function(resourceName)
    if cache.resource ~= resourceName then return end
    for bagName in pairs(closestPlayer) do removePlayerValue(bagName) end
end)
