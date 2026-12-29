local LONGEST = 12
keep.grows = keep.grows or {}
keep.made = keep.made or 0

-- How far the next moonstone is, when nothing stands before it.
local function next_stone(x, y, z, dx, dz)
    for far = 1, LONGEST do
        local there = game.block(x + dx * far, y, z + dz * far)
        if there == "Moonstone" then return far end
        if there then return nil end
    end
end

function on.built(x, y, z, name)
    if name ~= "Moonstone" then return end
    for _, way in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local far = next_stone(x, y, z, way[1], way[2])
        if far and far > 1 then
            keep.grows[#keep.grows + 1] = { x = x, y = y, z = z, dx = way[1], dz = way[2], at = 1, far = far }
        end
    end
end

function on.beat()
    for i = #keep.grows, 1, -1 do
        local one = keep.grows[i]
        if one.at < one.far then
            game.put(one.x + one.dx * one.at, one.y, one.z + one.dz * one.at, "Moonstone")
            one.at = one.at + 1
        else
            table.remove(keep.grows, i)
            keep.made = keep.made + 1
            game.say("The moonstones grow together. Bridges: " .. keep.made)
        end
    end
end
