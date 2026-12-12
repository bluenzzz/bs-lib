--[[
    Lib.Log — rich Discord webhook logs built with Components V2.

    Server only: the webhook URL is a secret and logs are authoritative state.
    Sends a single accent-colored container (title, description, fields,
    thumbnail, image and footer) instead of a legacy embed.
]]

local COMPONENTS_V2 <const> = 32768 -- message flag IS_COMPONENTS_V2 (1 << 15)

local CONTAINER <const> = 17
local TEXT_DISPLAY <const> = 10
local SEPARATOR <const> = 14
local SECTION <const> = 9
local THUMBNAIL <const> = 11
local MEDIA_GALLERY <const> = 12

local COLORS <const> = {
    default = 0x2b2d31,
    success = 0x43b581,
    error = 0xf04747,
    warning = 0xfaa61a,
    info = 0x5865f2,
}

---@param color? string|number name ("success"), "#hex", "hex" or an integer
---@return integer
local function ResolveColor(color)
    if type(color) == "number" then return color end
    if type(color) ~= "string" then return COLORS.default end

    local named = COLORS[color]
    if named then return named end

    return tonumber((color:gsub("#", "")), 16) or COLORS.default
end

---@param content string
local function TextDisplay(content)
    return { type = TEXT_DISPLAY, content = content }
end

---@param large? boolean large padding instead of small
local function Separator(large)
    return { type = SEPARATOR, divider = true, spacing = large and 2 or 1 }
end

---@class LogField
---@field name string
---@field value string
---@field inline? boolean render as "**name:** value" on one line

---@param fields LogField[]
---@return string
local function FieldsContent(fields)
    local lines = {}

    for i = 1, #fields do
        local field = fields[i]
        if field.inline then
            lines[i] = ("**%s:** %s"):format(field.name, field.value)
        else
            lines[i] = ("**%s**\n%s"):format(field.name, field.value)
        end
    end

    return table.concat(lines, "\n")
end

---@param data LogData
---@return table container
local function BuildContainer(data)
    local components = {}
    local container = { type = CONTAINER, accent_color = ResolveColor(data.color), components = components }

    if data.title and data.thumbnail then
        components[#components + 1] = {
            type = SECTION,
            components = { TextDisplay("## " .. data.title) },
            accessory = { type = THUMBNAIL, media = { url = data.thumbnail } },
        }
    elseif data.title then
        components[#components + 1] = TextDisplay("## " .. data.title)
    end

    if data.description then
        components[#components + 1] = TextDisplay(data.description)
    end

    if data.fields and data.fields[1] then
        if components[1] then components[#components + 1] = Separator() end
        components[#components + 1] = TextDisplay(FieldsContent(data.fields))
    end

    if data.image then
        components[#components + 1] = { type = MEDIA_GALLERY, items = { { media = { url = data.image } } } }
    end

    local stamp = data.timestamp ~= false and ("<t:%d:F>"):format(os.time()) or nil
    local footer
    if data.footer and stamp then
        footer = ("-# %s • %s"):format(data.footer, stamp)
    elseif data.footer then
        footer = "-# " .. data.footer
    elseif stamp then
        footer = "-# " .. stamp
    end

    if footer then
        if components[1] then components[#components + 1] = Separator() end
        components[#components + 1] = TextDisplay(footer)
    end

    return container
end

---@class LogData
---@field webhook string Discord webhook URL (required)
---@field title? string shown as the heading
---@field description? string body text under the title
---@field color? string|number accent bar: name, "#hex" or integer
---@field fields? LogField[] key/value blocks
---@field thumbnail? string small image shown top-right of the title
---@field image? string large image shown at the bottom
---@field footer? string small muted line at the bottom
---@field timestamp? boolean append a localized Discord timestamp to the footer (default true)
---@field username? string override the webhook name for this message
---@field avatar? string override the webhook avatar for this message

---Sends a Components V2 log message to a Discord webhook.
---@param data LogData
---@param cb? fun(success: boolean, status: integer) called with the Discord answer
---@return boolean sent whether the request was queued (false on invalid input)
local function Log(data, cb)
    if type(data) ~= "table" or type(data.webhook) ~= "string" or data.webhook == "" then
        print("^1[bs-lib] Lib.Log: missing or invalid 'webhook'^0")
        return false
    end

    local body = {
        flags = COMPONENTS_V2,
        components = { BuildContainer(data) },
    }

    if data.username then body.username = data.username end
    if data.avatar then body.avatar_url = data.avatar end

    -- channel webhooks need with_components to accept (non-interactive) components
    local url = data.webhook .. (data.webhook:find("?", 1, true) and "&" or "?") .. "with_components=true"

    PerformHttpRequest(url, function(status, text)
        local success = status == 200 or status == 204
        if not success then print(("^1[bs-lib] Lib.Log webhook failed (%s): %s^0"):format(status, text or "")) end

        if cb then cb(success, status) end
    end, "POST", json.encode(body), { ["Content-Type"] = "application/json" })

    return true
end

return Log
