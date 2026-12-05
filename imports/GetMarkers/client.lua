local Markers = {}

local function CreateMarkers()
    for i = 0, 43 do
        Markers[i + 1] = {
            id = i,
            image = Lib.CdnUrl("lib/fivem/markers/%d.webp", i),
        }
    end
end
CreateMarkers()

local function GetMarkers()
    return Markers
end

return GetMarkers
