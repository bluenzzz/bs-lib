local CANCEL_COMMAND <const> = "bs-progress-cancel"

local LABELS <const> = {
    ["en"]    = "Cancel",
    ["es"]    = "Cancelar",
    ["fr"]    = "Annuler",
    ["pt-br"] = "Cancelar",
    ["pt-pt"] = "Cancelar",
    ["de"]    = "Abbrechen",
    ["it"]    = "Annulla",
    ["nl"]    = "Annuleren",
    ["pl"]    = "Anuluj",
    ["cs"]    = "Zrušit",
    ["ro"]    = "Anulează",
    ["sv"]    = "Avbryt",
    ["tr"]    = "İptal",
    ["ru"]    = "Отмена",
    ["uk"]    = "Скасувати",
    ["ar"]    = "إلغاء",
    ["hi"]    = "रद्द करें",
    ["id"]    = "Batal",
    ["vi"]    = "Hủy",
    ["th"]    = "ยกเลิก",
    ["zh-cn"] = "取消",
    ["zh-tw"] = "取消",
    ["ja"]    = "キャンセル",
    ["ko"]    = "취소",
}

local CancelLabel = LABELS[GetConvar("bs_locale", "en")] or LABELS["en"]
local Current = nil
local LastProgressId = 0

local function IsInterrupted(progress, start)
    if progress.cancelled then return true end
    if IsEntityDead(Lib.Ply) then return true end
    if not progress.distance then return false end

    return not (#(GetEntityCoords(Lib.Ply) - start) <= progress.distance)
end

local function HideProgress(progress, completed)
    if Current == progress then Current = nil end

    SendNUIMessage({
        action = "Progress",
        data = { show = false, id = progress.id, completed = completed },
    })
end

---@param data { label: string, duration: number, canCancel?: boolean, distance?: number, color?: string }
---@return boolean completed
function Lib.Progress(data)
    if Current then return false end

    local resource = GetInvokingResource() or RESOURCE_NAME
    Citizen.Await(Lib.UiReady)

    LastProgressId += 1

    local progress = {
        id = LastProgressId,
        resource = resource,
        canCancel = data.canCancel ~= false,
        distance = data.distance,
        cancelled = false,
    }
    Current = progress

    SendNUIMessage({
        action = "Progress",
        data = {
            show = true,
            id = progress.id,
            label = tostring(data.label),
            duration = data.duration,
            cancelKey = progress.canCancel and GetKeyLabel(CANCEL_COMMAND, "X") or nil,
            cancelLabel = CancelLabel,
            color = data.color,
        },
    })

    local start = GetEntityCoords(Lib.Ply)
    local finish = GetGameTimer() + data.duration
    local completed = true

    while GetGameTimer() < finish do
        if IsInterrupted(progress, start) then
            completed = false
            break
        end

        Wait(0)
    end

    HideProgress(progress, completed)
    return completed
end

function Lib.CancelProgress()
    if not Current then return end

    Current.cancelled = true
end

---@return boolean
function Lib.IsProgressActive()
    return Current ~= nil
end

local function CancelByKey()
    if not Current or not Current.canCancel then return end
    if GAME_NAME == "redm" and IsNuiFocused() then return end

    Current.cancelled = true
end

if GAME_NAME == "redm" then
    RegisterRawKeymap(CANCEL_COMMAND, CancelByKey, nil, 88, true)
else
    Lib.AddKeyMapping({
        command = CANCEL_COMMAND,
        description = "Cancel progress",
        defaultMapper = "keyboard",
        defaultKey = "X",
        onPressed = CancelByKey,
    })
end

local function OnResourceStop(resourceName)
    if not Current or Current.resource ~= resourceName then return end

    HideProgress(Current, false)
end
AddEventHandler("onResourceStop", OnResourceStop)
