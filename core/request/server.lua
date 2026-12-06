local Requests = {}
local LastRequestId = 0

local function FinishRequest(id, accepted)
    local request = Requests[id]
    if not request then return end

    Requests[id] = nil
    request.promise:resolve(accepted)
end

---@param source number
---@param text string
---@param time? number
---@param title? string
function Lib.Request(source, text, time, title)
    source = tonumber(source)
    if not DoesPlayerExist(source) then return false end

    time = time or 15
    LastRequestId += 1

    local id = LastRequestId
    local request = {
        source = source,
        promise = promise.new(),
        resource = GetInvokingResource() or RESOURCE_NAME,
    }

    Requests[id] = request
    TriggerClientEvent("bs-lib:client:request:show", source, id, text, time, title)

    SetTimeout(time * 1000 + 2000, function()
        if not Requests[id] then return end

        TriggerClientEvent("bs-lib:client:request:cancel", source, id)
        FinishRequest(id, false)
    end)

    return Citizen.Await(request.promise)
end

local function AnswerRequest(id, accepted)
    local request = Requests[id]
    if not request or request.source ~= source then return end

    FinishRequest(id, accepted == true)
end
RegisterNetEvent("bs-lib:server:request:answer", AnswerRequest)

local function OnPlayerDropped()
    local source = source
    local ids = {}

    for id, request in pairs(Requests) do
        if request.source == source then
            ids[#ids + 1] = id
        end
    end

    for i = 1, #ids do
        FinishRequest(ids[i], false)
    end
end
AddEventHandler("playerDropped", OnPlayerDropped)

local function OnResourceStop(resourceName)
    if resourceName == RESOURCE_NAME then return end

    for id, request in pairs(Requests) do
        if request.resource == resourceName then
            Requests[id] = nil
            TriggerClientEvent("bs-lib:client:request:cancel", request.source, id)
        end
    end
end
AddEventHandler("onResourceStop", OnResourceStop)
