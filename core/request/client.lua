local ACCEPT_COMMAND <const> = "bs-request-accept"
local DECLINE_COMMAND <const> = "bs-request-decline"

local LABELS <const> = {
    ["en"]    = { title = "Request",     accept = "Accept",         decline = "Decline" },
    ["es"]    = { title = "Solicitud",   accept = "Aceptar",        decline = "Rechazar" },
    ["fr"]    = { title = "Demande",     accept = "Accepter",       decline = "Refuser" },
    ["pt-br"] = { title = "Solicitação", accept = "Aceitar",        decline = "Recusar" },
    ["pt-pt"] = { title = "Pedido",      accept = "Aceitar",        decline = "Recusar" },
    ["de"]    = { title = "Anfrage",     accept = "Annehmen",       decline = "Ablehnen" },
    ["it"]    = { title = "Richiesta",   accept = "Accetta",        decline = "Rifiuta" },
    ["nl"]    = { title = "Verzoek",     accept = "Accepteren",     decline = "Weigeren" },
    ["pl"]    = { title = "Prośba",      accept = "Akceptuj",       decline = "Odrzuć" },
    ["cs"]    = { title = "Žádost",      accept = "Přijmout",       decline = "Odmítnout" },
    ["ro"]    = { title = "Cerere",      accept = "Acceptă",        decline = "Refuză" },
    ["sv"]    = { title = "Förfrågan",   accept = "Acceptera",      decline = "Avböj" },
    ["tr"]    = { title = "İstek",       accept = "Kabul Et",       decline = "Reddet" },
    ["ru"]    = { title = "Запрос",      accept = "Принять",        decline = "Отклонить" },
    ["uk"]    = { title = "Запит",       accept = "Прийняти",       decline = "Відхилити" },
    ["ar"]    = { title = "طلب",         accept = "قبول",          decline = "رفض" },
    ["hi"]    = { title = "अनुरोध",       accept = "स्वीकार करें",      decline = "अस्वीकार करें" },
    ["id"]    = { title = "Permintaan",  accept = "Terima",         decline = "Tolak" },
    ["vi"]    = { title = "Yêu cầu",     accept = "Chấp nhận",      decline = "Từ chối" },
    ["th"]    = { title = "คำขอ",        accept = "ยอมรับ",          decline = "ปฏิเสธ" },
    ["zh-cn"] = { title = "请求",         accept = "接受",           decline = "拒绝" },
    ["zh-tw"] = { title = "請求",         accept = "接受",           decline = "拒絕" },
    ["ja"]    = { title = "リクエスト",    accept = "承認",           decline = "拒否" },
    ["ko"]    = { title = "요청",         accept = "수락",            decline = "거절" },
}

local Labels = LABELS[GetConvar("bs_locale", "en")] or LABELS["en"]
local Requests = {}
local LastRequestId = 0
local LockedUntil = 0

local function GetKeyLabel(command, defaultKey)
    if GAME_NAME == "redm" then return defaultKey end

    local control = GetHashKey(("+%s_mapper"):format(command)) | 0x80000000
    local button = GetControlInstructionalButton(2, control, true)
    return button:match("^t_(.+)$") or defaultKey
end

local function RemoveRequest(index, accepted)
    local request = table.remove(Requests, index)

    SendNUIMessage({
        action = "RequestRemove",
        data = { id = request.id, accepted = accepted },
    })

    return request
end

local function FinishRequest(index, accepted)
    local request = RemoveRequest(index, accepted)
    if request.promise then return request.promise:resolve(accepted) end

    TriggerServerEvent("bs-lib:server:request:answer", request.serverId, accepted)
end

local function ExpireRequest(id)
    for i = 1, #Requests do
        if Requests[i].id == id then
            if i == 1 then LockedUntil = GetGameTimer() + 400 end

            return FinishRequest(i, false)
        end
    end
end

local function AddRequest(request, text, time, title)
    LastRequestId += 1

    local id = LastRequestId
    request.id = id
    Requests[#Requests + 1] = request

    SendNUIMessage({
        action = "RequestAdd",
        data = {
            id = id,
            title = title or Labels.title,
            text = tostring(text),
            time = time,
            acceptKey = GetKeyLabel(ACCEPT_COMMAND, "Y"),
            acceptLabel = Labels.accept,
            declineKey = GetKeyLabel(DECLINE_COMMAND, "U"),
            declineLabel = Labels.decline,
        },
    })

    SetTimeout(time * 1000, function()
        ExpireRequest(id)
    end)
end

---@param text string
---@param time? number
---@param title? string
function Lib.Request(text, time, title)
    local resource = GetInvokingResource() or RESOURCE_NAME
    Citizen.Await(Lib.UiReady)

    local request = { promise = promise.new(), resource = resource }
    AddRequest(request, text, time or 15, title)

    return Citizen.Await(request.promise)
end

local function ShowRequest(serverId, text, time, title)
    Citizen.Await(Lib.UiReady)
    AddRequest({ serverId = serverId }, text, time, title)
end
RegisterNetEvent("bs-lib:client:request:show", ShowRequest)

local function CancelRequest(serverId)
    for i = 1, #Requests do
        if Requests[i].serverId == serverId then
            if i == 1 then LockedUntil = GetGameTimer() + 400 end

            return RemoveRequest(i)
        end
    end
end
RegisterNetEvent("bs-lib:client:request:cancel", CancelRequest)

local function AnswerRequest(accepted)
    if not Requests[1] or LockedUntil > GetGameTimer() then return end

    FinishRequest(1, accepted)
end

local function AcceptRequest()
    if GAME_NAME == "redm" and IsNuiFocused() then return end

    AnswerRequest(true)
end

local function DeclineRequest()
    if GAME_NAME == "redm" and IsNuiFocused() then return end

    AnswerRequest(false)
end

if GAME_NAME == "redm" then
    RegisterRawKeymap(ACCEPT_COMMAND, AcceptRequest, nil, 89, true)
    RegisterRawKeymap(DECLINE_COMMAND, DeclineRequest, nil, 85, true)
else
    Lib.AddKeyMapping({
        command = ACCEPT_COMMAND,
        description = "Accept request",
        defaultMapper = "keyboard",
        defaultKey = "Y",
        onPressed = AcceptRequest,
    })

    Lib.AddKeyMapping({
        command = DECLINE_COMMAND,
        description = "Decline request",
        defaultMapper = "keyboard",
        defaultKey = "U",
        onPressed = DeclineRequest,
    })
end

local function OnResourceStop(resourceName)
    for i = #Requests, 1, -1 do
        if Requests[i].resource == resourceName then
            RemoveRequest(i)
        end
    end
end
AddEventHandler("onResourceStop", OnResourceStop)
