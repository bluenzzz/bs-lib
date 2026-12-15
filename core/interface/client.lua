rawset(Lib, "UiReady", promise.new())

local function OnUiReady(_, cb)
    Lib.UiReady:resolve(true)
    cb("ok")
end
RegisterNUICallback("uiReady", OnUiReady)

function GetKeyLabel(command, defaultKey)
    if GAME_NAME == "redm" then return defaultKey end

    local control = GetHashKey(("+%s_mapper"):format(command)) | 0x80000000
    local button = GetControlInstructionalButton(2, control, true)
    return button:match("^t_(.+)$") or defaultKey
end
