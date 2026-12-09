local M = {}

M.monitor = peripheral.find("monitor")
M.screen = M.monitor or term.current()
M.buttons = {}

local original_palette = {}
for i = 0, 15 do
    local c = 2^i
    if M.screen.getPaletteColor then
        original_palette[c] = {M.screen.getPaletteColor(c)}
    end
end

function M.initPalette()
    if not M.screen.isColor() then return end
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

-- Fonction ultra-simple et robuste pour dessiner un rectangle avec bordure
function M.borderBox(x, y, width, height, fgColor, bgColor)
    local sw, sh = M.refresh()

    -- Clamp pour ne jamais depasser les bords
    if x < 1 then x = 1 end
    if y < 1 then y = 1 end
    if x + width > sw + 1 then width = sw - x + 1 end
    if y + height > sh + 1 then height = sh - y + 1 end
    if width < 1 then width = 1 end
    if height < 1 then height = 1 end

    fgColor = fgColor or colors.gray
    bgColor = bgColor or colors.black

    M.screen.setBackgroundColor(bgColor)
    M.screen.setTextColor(fgColor)

    -- Ligne du haut
    M.screen.setCursorPos(x, y)
    M.screen.write("\x9C" .. string.rep("\x8C", width - 2) .. "\x93")

    -- Cotes
    for i = 1, height - 2 do
        M.screen.setCursorPos(x, y + i)
        M.screen.write("\x95")
        if width > 1 then
            M.screen.setCursorPos(x + width - 1, y + i)
            M.screen.write("\x95")
        end
    end

    -- Ligne du bas
    if height > 1 then
        M.screen.setCursorPos(x, y + height - 1)
        M.screen.write("\x8D" .. string.rep("\x8C", width - 2) .. "\x8E")
    end
end

function M.center(text, y, fg, bg)
    local w, h = M.refresh()
    if y < 1 or y > h then return end

    text = tostring(text)
    local x = math.floor((w - #text) / 2) + 1
    if x < 1 then x = 1 end
    if x + #text > w + 1 then x = w - #text + 1 end
    if x < 1 then x = 1 end

    M.screen.setCursorPos(x, y)
    M.screen.setTextColor(fg or colors.white)
    M.screen.setBackgroundColor(bg or colors.black)
    M.screen.write(text)
end

function M.label(win, x, y, text, fg, bg)
    if not win or not win.setCursorPos then win = M.screen end
    win.setCursorPos(x, y)
    win.setTextColor(fg or colors.white)
    win.setBackgroundColor(bg or colors.black)
    win.write(text)
end

function M.horizontalLine(win, x, y, width, fg, bg)
    if not win or not win.setCursorPos then win = M.screen end
    win.setCursorPos(x, y)
    win.setTextColor(fg or colors.gray)
    win.setBackgroundColor(bg or colors.black)
    win.write(string.rep("\x8C", width))
end

function M.button(text, x, y, w, h, action, fg, bg)
    local sw, sh = M.refresh()

    if x < 1 then x = 1 end
    if y < 1 then y = 1 end
    if x + w > sw + 1 then w = sw - x + 1 end
    if y + h > sh + 1 then h = sh - y + 1 end
    if w < 1 then w = 1 end
    if h < 1 then h = 1 end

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
    if tx < x then tx = x end
    if tx + #text > x + w then tx = x + w - #text end
    if ty < y then ty = y end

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
    local bw = math.min(8, w - 4)
    M.borderBox(2, 2, w - 4, h - 4, colors.green)
    M.center(title, 4, colors.green)
    M.center(text, 6)
    M.button("OK", math.floor((w - bw) / 2), h - 4, bw, 3, "ok", colors.white, colors.magenta)
    M.wait()
end

function M.inputBox(title, hidden)
    M.clear()
    local w, h = M.refresh()

    -- Cadre principal qui prend tout l'ecran
    M.borderBox(1, 1, w, h, colors.green)
    M.borderBox(2, 2, w - 2, 3, colors.gray)

    M.center("BIOS DESKTOP", 3, colors.green)
    M.center("CONNEXION", 4, colors.lightGray)

    M.center(title, 7, colors.white)

    -- Zone de saisie : largeur max 20, centree, avec marge de securite
    local bw = math.min(20, w - 6)
    local bx = math.floor((w - bw) / 2)
    local by = 9

    M.borderBox(bx, by, bw, 3, colors.magenta)
    M.screen.setCursorPos(bx + 1, by + 1)

    if hidden then
        return read("*")
    end
    return read()
end

return M
