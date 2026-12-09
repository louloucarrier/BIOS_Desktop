local ui = dofile("ui.lua")

local function start()
    ui.clear()
    ui.center("MUSIQUE", 3)

    shell.run("/music")

    return "back"
end

return {
    start = start
}