local Checkpoints

local function GetCheckpoints()
    if Checkpoints then return Checkpoints end

    local types = {}
    local numbers = {}

    if GetGameBuildNumber() >= 2189 then
        for i = 0, 49 do
            types[i + 1] = {
                id = i,
                image = Lib.CdnUrl("lib/fivem/checkpoints/%d.webp", (i == 45 or i == 46) and 44 or i),
            }
        end

        for i = 0, 189 do
            numbers[i + 1] = {
                id = i,
                image = Lib.CdnUrl("lib/fivem/checkpoints/44-%d.webp", i),
            }
        end
    end

    Checkpoints = { types = types, numbers = numbers }
    return Checkpoints
end

return GetCheckpoints
