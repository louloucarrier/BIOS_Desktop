local M = {}

M.monitor = peripheral.find("monitor")
M.screen = M.monitor or term.current()
M.buttons = {}

-- Sauvegarde de la palette d'origine
local original_palette = {}
for i = 0, 15 do
    local c = 2^i
    if M.screen.getPaletteColor then
        original_palette[c] = {M.screen.getPaletteColor(c)}
    end
end

function M.initPalette()
    if not M.screen.isColor() then return end
    -- Style Spotify/Musiclo
    M.screen.setPaletteColor(colors.green, 0x1ED760)
    M.screen.setPaletteColor(colors.lightGray, 0xb3b3b3)
    M.screen.setPaletteColor(colors.gray, 0x212121)
    M.screen.setPaletteColor(colors.purple, 0x457e59)
    M.screen.setPaletteColor(colors.magenta, 0x62d089)
    M.screen.setPaletteColor(colors.brown, 0x2e2e2e)
end

function M.restorePalette()
    if not M.screen.isColor() then return end
    for c, rgb in pairs(original_palette) do
        M.screen.setPaletteColor(c, unpack(rgb))
    end
end

function M.refresh()
    M.screen = M.monitor or term.current()
    return M.screen.getSize()
end

function M.clear()
    M.refresh()
    M.initPalette()
    M.screen.setBackgroundColor(colors.black)
    M.screen.setTextColor(colors.white)
    M.screen.clear()
    M.screen.setCursorPos(1, 1)
    M.buttons = {}
end

-- Fonction helper pour clamp une valeur
local function clamp(val, min, max)
    if val < min then return min end
    if val > max then return max end
    return val
end

function M.borderBox(x, y, width, height, fgColor, bgColor)
    local sw, sh = M.refresh()

    -- Clamp pour ne pas depasser les bords de l'ecran
    x = clamp(x, 1, sw)
    y = clamp(y, 1, sh)
    width = clamp(width, 1, sw - x + 1)
    height = clamp(height, 1, sh - y + 1)

    if width < 1 or height < 1 then return end

    fgColor = fgColor or colors.gray
    bgColor = bgColor or colors.black

    M.screen.setBackgroundColor(bgColor)
    M.screen.setTextColor(fgColor)

    -- Dessin des coins et lignes (caractères CC)
    M.screen.setCursorPos(x, y)
    M.screen.write("\x9C" .. ("\x8C"):rep(math.max(0, width - 2)) .. "\x93")

    for i = 1, math.max(0, height - 2) do
        M.screen.setCursorPos(x, y + i)
        M.screen.write("\x95")
        if width > 1 then
            M.screen.setCursorPos(x + width - 1, y + i)
            M.screen.write("\x95")
        end
    end

    if height > 1 then
        M.screen.setCursorPos(x, y + height - 1)
        M.screen.write("\x8D" .. ("\x8C"):rep(math.max(0, width - 2)) .. "\x8E")
    end
end

function M.center(text, y, fg, bg)
    local w, h = M.refresh()
    if y < 1 or y > h then return end

    text = tostring(text)
    local x = math.floor((w - #text) / 2) + 1
    x = clamp(x, 1, w - #text + 1)
    if x < 1 then x = 1 end

    M.screen.setCursorPos(x, y)
    M.screen.setTextColor(fg or colors.white)
    M.screen.setBackgroundColor(bg or colors.black)
    M.screen.write(text)
end

function M.button(text, x, y, w, h, action, fg, bg)
    local sw, sh = M.refresh()

    -- Clamp pour ne pas depasser les bords
    x = clamp(x, 1, sw)
    y = clamp(y, 1, sh)
    w = clamp(w, 1, sw - x + 1)
    h = clamp(h, 1, sh - y + 1)

    if w < 1 or h < 1 then return end

    table.insert(M.buttons, {
        x = x, y = y, w = w, h = h, action = action
    })

    fg = fg or colors.white
    bg = bg or colors.gray

    M.screen.setBackgroundColor(bg)
    M.screen.setTextColor(fg)

    for yy = y, y + h - 1 do
        M.screen.setCursorPos(x, yy)
        M.screen.write(string.rep(" ", w))
    end

    local tx = x + math.floor((w - #text) / 2)
    local ty = y + math.floor(h / 2)
    tx = clamp(tx, x, x + w - #text)
    ty = clamp(ty, y, y + h - 1)
    M.screen.setCursorPos(tx, ty)
    M.screen.write(text)
    M.screen.setBackgroundColor(colors.black)
end

function M.wait()
    local name = M.monitor and peripheral.getName(M.monitor) or nil

    while true do
        local e, side, x, y = os.pullEvent()

        if (e == "monitor_touch" and side == name) or (e == "mouse_click" and side == 1) then
            for _, b in ipairs(M.buttons) do
                if x >= b.x and x < b.x + b.w and y >= b.y and y < b.y + b.h then
                    -- Petit effet visuel au clic
                    M.screen.setCursorPos(b.x, b.y)
                    M.screen.setBackgroundColor(colors.lightGray)
                    M.screen.write(string.rep(" ", b.w))
                    sleep(0.05)
                    return b.action
                end
            end
        end
    end
end

function M.message(title, text)
    M.clear()
    local w, h = M.refresh()
    M.borderBox(2, 2, w - 4, h - 4, colors.green)
    M.center(title, 4, colors.green)
    M.center(text, 6)

    local bw = math.min(8, w - 4)
    M.button("OK", math.floor((w - bw) / 2), h - 4, bw, 3, "ok", colors.white, colors.magenta)
    M.wait()
end

function M.inputBox(title, hidden)
    M.clear()
    local w, h = M.refresh()
    M.borderBox(2, 1, w - 4, h - 2, colors.green)
    M.borderBox(4, 2, w - 8, 3, colors.gray)

    M.center("BIOS DESKTOP", 3, colors.green)
    M.center("CONNEXION", 4, colors.lightGray)

    M.center(title, 7, colors.white)

    local bw = math.min(24, w - 10)
    local bx = math.floor((w - bw) / 2)
    local by = 9

    M.borderBox(bx - 1, by - 1, bw + 2, 3, colors.magenta)
    M.screen.setCursorPos(bx, by)

    if hidden then
        return read("*")
    end

    return read()
end

return M
