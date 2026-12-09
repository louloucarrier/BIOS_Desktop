local ui = dofile("ui.lua")
local M = {}
local DIR = "notes"
local printer = peripheral.find("printer")

if not fs.exists(DIR) then fs.makeDir(DIR) end

local function save(name, pages)
    local f = fs.open(fs.combine(DIR, name .. ".db"), "w")
    f.write(textutils.serialize(pages))
    f.close()
end

local function load(name)
    local f = fs.open(fs.combine(DIR, name .. ".db"), "r")
    local d = textutils.unserialize(f.readAll())
    f.close()
    if type(d) ~= "table" then d = {} end
    if #d == 0 then table.insert(d, {}) end
    for i = 1, #d do
        if type(d[i]) ~= "table" then d[i] = {} end
        if #d[i] == 0 then table.insert(d[i], "") end
    end
    return d
end

local function notes()
    local r = {}
    for _, n in ipairs(fs.list(DIR)) do
        if n:sub(-3) == ".db" then
            table.insert(r, n:sub(1, -4))
        end
    end
    table.sort(r)
    return r
end

local function input(title)
    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(1, 1, w, h, colors.green)
    ui.borderBox(2, 2, w - 2, 3, colors.gray)
    ui.center("NOTEPAD", 3, colors.green)
    ui.center(title, 7, colors.white)

    local bw = math.min(20, w - 6)
    local bx = math.floor((w - bw) / 2)
    local by = 9
    ui.borderBox(bx, by, bw, 3, colors.magenta)
    term.setCursorPos(bx + 1, by + 1)
    return read()
end

local function choose(title, items, actions)
    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(1, 1, w, h, colors.green)
    ui.borderBox(2, 2, w - 2, 3, colors.gray)
    ui.center(title, 3, colors.green)

    local allItems = {}
    local allActions = {}
    for i, item in ipairs(items) do
        table.insert(allItems, item)
        table.insert(allActions, actions[i] or item)
    end
    table.insert(allItems, "RETOUR")
    table.insert(allActions, "back")

    local bw = math.min(24, w - 6)
    local bh = 1 -- Compact height
    local gap = 1

    local totalHeight = #allItems * bh + (#allItems - 1) * gap
    local startY = math.floor((h - 6 - totalHeight) / 2) + 6
    if startY < 5 then startY = 5 end
    local startX = math.floor((w - bw) / 2) + 1

    ui.buttons = {}
    for i, item in ipairs(allItems) do
        local color = (allActions[i] == "back") and colors.red or colors.gray
        ui.button(item, startX, startY + (i - 1) * (bh + gap), bw, bh, allActions[i], colors.white, color)
    end

    return ui.wait()
end

local function editor(name, pages)
    local page = 1
    local curLine = 1
    local curCol = 1
    local scroll = 0
    local dirty = false

    local function lines()
        return pages[page]
    end

    local function clampCursor()
        local p = lines()
        if #p == 0 then table.insert(p, "") end
        if curLine < 1 then curLine = 1 end
        if curLine > #p then curLine = #p end
        local len = #p[curLine]
        if curCol < 1 then curCol = 1 end
        if curCol > len + 1 then curCol = len + 1 end
    end

    local function redraw()
        ui.clear()
        local w, h = ui.refresh()

        ui.borderBox(1, 1, w, h, colors.green)

        local title = "NOTEPAD : " .. name .. (dirty and " *" or "")
        ui.label(ui.screen, 3, 2, title, colors.green)
        ui.label(ui.screen, 3, 3, "PAGE " .. page .. "/" .. #pages, colors.lightGray)

        -- Zone de texte
        local yTop = 5
        local yFooterSep = h - 2
        local visible = math.max(1, yFooterSep - yTop)

        ui.horizontalLine(ui.screen, 2, 4, w - 2, colors.gray)

        -- Garder le curseur visible
        if curLine - 1 - scroll >= visible then
            scroll = curLine - visible
        elseif curLine - 1 - scroll < 0 then
            scroll = curLine - 1
        end

        local p = lines()
        for i = 1, visible do
            local idx = scroll + i
            if idx > #p then break end
            local txt = p[idx]
            if #txt > w - 4 then txt = txt:sub(1, w - 4) end
            ui.label(ui.screen, 3, yTop + i - 1, txt, colors.white)
        end

        -- Footer
        ui.horizontalLine(ui.screen, 2, yFooterSep, w - 2, colors.gray)
        local help = "CTRL+S:SAVE  CTRL+N:NOUVELLE PAGE  CTRL+Q:QUITTER"
        if #help > w - 2 then help = help:sub(1, w - 2) end
        ui.label(ui.screen, 3, h - 1, help, colors.lightGray)

        -- Curseur
        local cy = yTop + (curLine - 1 - scroll)
        local cx = 3 + (curCol - 1)
        if cx > w - 2 then cx = w - 2 end
        ui.screen.setCursorPos(cx, cy)
        ui.screen.setCursorBlink(true)
    end

    local function insertText(text)
        local p = lines()
        local line = p[curLine]
        p[curLine] = line:sub(1, curCol - 1) .. text .. line:sub(curCol)
        curCol = curCol + #text
        dirty = true
    end

    while true do
        clampCursor()
        redraw()

        local e, k = os.pullEvent()

        if e == "char" then
            insertText(k)
        elseif e == "paste" then
            -- Collage de texte (retours a la ligne pris en compte)
            local cur = k
            local first, rest = cur:match("^([^\n]*)\n?(.*)$")
            insertText(first)
            if rest and #rest > 0 then
                for part in rest:gmatch("([^\n]*)\n?") do
                    local p = lines()
                    local line = p[curLine]
                    local before = line:sub(1, curCol - 1)
                    local after = line:sub(curCol)
                    p[curLine] = before
                    table.insert(p, curLine + 1, part .. after)
                    curLine = curLine + 1
                    curCol = #part + 1
                end
                dirty = true
            end
        elseif e == "key" then
            if k == keys.enter then
                local p = lines()
                local line = p[curLine]
                local before = line:sub(1, curCol - 1)
                local after = line:sub(curCol)
                p[curLine] = before
                table.insert(p, curLine + 1, after)
                curLine = curLine + 1
                curCol = 1
                dirty = true

            elseif k == keys.backspace then
                local p = lines()
                if curCol > 1 then
                    local line = p[curLine]
                    p[curLine] = line:sub(1, curCol - 2) .. line:sub(curCol)
                    curCol = curCol - 1
                elseif curLine > 1 then
                    local prevLen = #p[curLine - 1]
                    p[curLine - 1] = p[curLine - 1] .. p[curLine]
                    table.remove(p, curLine)
                    curLine = curLine - 1
                    curCol = prevLen + 1
                end
                dirty = true

            elseif k == keys["delete"] then
                local p = lines()
                local line = p[curLine]
                if curCol <= #line then
                    p[curLine] = line:sub(1, curCol - 1) .. line:sub(curCol + 1)
                    dirty = true
                elseif curLine < #p then
                    p[curLine] = line .. p[curLine + 1]
                    table.remove(p, curLine + 1)
                    dirty = true
                end

            elseif k == keys.up then
                curLine = curLine - 1
            elseif k == keys.down then
                curLine = curLine + 1
            elseif k == keys.left then
                if curCol > 1 then
                    curCol = curCol - 1
                elseif curLine > 1 then
                    curLine = curLine - 1
                    curCol = #lines()[curLine] + 1
                end
            elseif k == keys.right then
                if curCol <= #lines()[curLine] then
                    curCol = curCol + 1
                elseif curLine < #lines() then
                    curLine = curLine + 1
                    curCol = 1
                end
            elseif k == keys.home then
                curCol = 1
            elseif k == keys["end"] then
                curCol = #lines()[curLine] + 1
            elseif k == keys.pageUp then
                curLine = curLine - 10
            elseif k == keys.pageDown then
                curLine = curLine + 10

            elseif k == keys.leftCtrl or k == keys.rightCtrl then
                -- Raccourcis CTRL +
                local _, k2 = os.pullEvent("key")

                if k2 == keys.s then
                    save(name, pages)
                    dirty = false
                elseif k2 == keys.n then
                    save(name, pages)
                    table.insert(pages, { "" })
                    page = #pages
                    curLine = 1
                    curCol = 1
                    scroll = 0
                    dirty = false
                elseif k2 == keys.q then
                    save(name, pages)
                    ui.screen.setCursorBlink(false)
                    return
                elseif k2 == keys.left then
                    if page > 1 then
                        page = page - 1
                        curLine = 1
                        curCol = 1
                        scroll = 0
                    end
                elseif k2 == keys.right then
                    if page < #pages then
                        page = page + 1
                        curLine = 1
                        curCol = 1
                        scroll = 0
                    end
                end
            end
        end
    end
end

local function create()
    local name = input("Nom de la note :")
    if not name or name == "" then return end
    if fs.exists(fs.combine(DIR, name .. ".db")) then
        ui.message("ERREUR", "Note deja existante")
        return
    end
    editor(name, { { "" } })
end

local function open(name)
    editor(name, load(name))
end

local function delete(name)
    local r = input("Tape OUI pour supprimer " .. name)
    if r == "OUI" then
        fs.delete(fs.combine(DIR, name .. ".db"))
        ui.message("NOTEPAD", "Note supprimee")
    end
end

local function printNote(name)
    if not printer then
        ui.message("ERREUR", "Imprimante introuvable")
        return
    end
    local pages = load(name)
    local ok, err = pcall(function()
        for _, pageLines in ipairs(pages) do
            printer.newPage()
            for _, line in ipairs(pageLines) do
                printer.write(line)
                local _, y = printer.getCursorPos()
                printer.setCursorPos(1, y + 1)
            end
            printer.endPage()
        end
    end)
    if ok then
        ui.message("IMPRESSION", "Note imprimee")
    else
        ui.message("ERREUR", tostring(err))
    end
end

function M.menu()
    while true do
        local a = choose("NOTEPAD", {
            "NOUVELLE NOTE",
            "OUVRIR UNE NOTE",
            "IMPRIMER UNE NOTE",
            "SUPPRIMER UNE NOTE"
        }, { "create", "open", "print", "delete" })

        if a == "create" then
            create()
        elseif a == "open" then
            local n = choose("OUVRIR", notes(), notes())
            if n ~= "back" and n then open(n) end
        elseif a == "print" then
            local n = choose("IMPRIMER", notes(), notes())
            if n ~= "back" and n then printNote(n) end
        elseif a == "delete" then
            local n = choose("SUPPRIMER", notes(), notes())
            if n ~= "back" and n then delete(n) end
        elseif a == "back" then
            return "back"
        end
    end
end

return M
