local CDN_URL <const> = "https://cdn.bluenscripts.com"

---@param path string
---@param ... any
local function CdnUrl(path, ...)
    return ("%s/" .. path):format(CDN_URL, ...)
end

return CdnUrl
