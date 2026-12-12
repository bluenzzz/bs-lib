local COLORS <const> = {
    default = 0x2b2d31,
    success = 0x43b581,
    error = 0xf04747,
    warning = 0xfaa61a,
    info = 0x5865f2,
}

---@param color? string|number
local function ResolveColor(color)
    if not color then return COLORS.default end

    if type(color) == "number" then return color end

    return COLORS[color] or tonumber((color:gsub("#", "")), 16) or COLORS.default
end

---@param content string
local function TextDisplay(content)
    return { type = 10, content = content }
end

local function Separator()
    return { type = 14, divider = true, spacing = 1 }
end

---@class LogField
---@field name string
---@field value string
---@field inline? boolean

---@param fields LogField[]
local function FieldsContent(fields)
    local lines = {}

    for i = 1, #fields do
        local field = fields[i]
        lines[i] = (field.inline and "**%s:** %s" or "**%s**\n%s"):format(field.name, field.value)
    end

    return table.concat(lines, "\n")
end

---@param data LogData
local function BuildContainer(data)
    local components = {}

    if data.title then
        local title = TextDisplay("## " .. data.title)
        components[1] = data.thumbnail and { type = 9, components = { title }, accessory = { type = 11, media = { url = data.thumbnail } } } or title
    end

    if data.description then components[#components + 1] = TextDisplay(data.description) end

    if data.fields and data.fields[1] then
        if components[1] then components[#components + 1] = Separator() end

        components[#components + 1] = TextDisplay(FieldsContent(data.fields))
    end

    if data.image then components[#components + 1] = { type = 12, items = { { media = { url = data.image } } } } end

    local footer = data.footer and "-# " .. data.footer
    if data.timestamp ~= false then footer = (footer and footer .. " • " or "-# ") .. ("<t:%d:F>"):format(os.time()) end

    if footer then
        if components[1] then components[#components + 1] = Separator() end

        components[#components + 1] = TextDisplay(footer)
    end

    return { type = 17, accent_color = ResolveColor(data.color), components = components }
end

---@class LogData
---@field webhook string
---@field title? string
---@field description? string
---@field color? string|number
---@field fields? LogField[]
---@field thumbnail? string
---@field image? string
---@field footer? string
---@field timestamp? boolean
---@field username? string
---@field avatar? string

---@param data LogData
---@param cb? fun(success: boolean, status: integer)
local function Log(data, cb)
    if not data.webhook or data.webhook == "" then return print("^1[bs-lib] Lib.Log: missing 'webhook'^0") end

    local body = { flags = 32768, components = { BuildContainer(data) }, username = data.username, avatar_url = data.avatar }
    local url = data.webhook .. (data.webhook:find("?", 1, true) and "&" or "?") .. "with_components=true"

    PerformHttpRequest(url, function(status, text)
        local success = status == 200 or status == 204
        if not success then print(("^1[bs-lib] Lib.Log webhook failed (%s): %s^0"):format(status, text or "")) end

        if cb then cb(success, status) end
    end, "POST", json.encode(body), { ["Content-Type"] = "application/json" })

    return true
end

return Log
