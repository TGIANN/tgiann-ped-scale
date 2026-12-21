LANG = setmetatable(config.langs[config.lang], {
    __index = function(object, k)
        local value = rawget(object, k)
        if value == nil then
            local text = string.format("[%s] %s", k, "Missing translation")
            pcall(function() assert(false, text) end)
            rawset(object, k, text)
            return text
        end
        return value
    end
})

---@class (exact) HeightWeightState
---@field weight number
---@field height number

---@param value any
---@param limits { active: boolean, min: number, max: number }
---@return number
local function clampSize(value, limits)
    if not limits.active or type(value) ~= "number" or value ~= value then return 1.0 end
    return math.min(math.max(value, limits.min), limits.max) + 0.0
end

--- Every scale read from the database, a command or a state bag goes through here: sizes are numbers within the
--- config limits, a disabled or missing size is 1.0. Nil when both sizes are 1.0 or the value is not a scale.
---@param value any
---@return HeightWeightState?
function ParseScale(value)
    if type(value) ~= "table" then return end
    local height = clampSize(value.height, config.height)
    local weight = clampSize(value.weight, config.weight)
    if height == 1.0 and weight == 1.0 then return end
    return { height = height, weight = weight }
end

---@event tgiann-ped-scale:notify fun(msg: string, notifType?: "error"|"success"|"warning"|"info", time?: number)
