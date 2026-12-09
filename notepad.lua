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
    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center("NOTEPAD", 3, colors.green)
    ui.center(title, 5, colors.lightGray)
    term.setCursorPos(math.floor(w/2) - 5, 7)
    return read()
end

local function choose(title, items, actions)
    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center(title, 3, colors.green)

    local bw = math.min(24, w - 6)
    local bh = 2
    local gap = 1

    local startY = 6
    local startX = math.floor((w - bw) / 2) + 1

    ui.buttons = {}
    for i, item in ipairs(items) do
        ui.button(item, startX, startY + (i - 1) * (bh + gap), bw, bh, actions[i] or item, colors.white, colors.magenta)
    end

    ui.button("RETOUR", startX, h - 3, bw, bh, "back", colors.white, colors.gray)

    return ui.wait()
end

local function editor(name, pages)
    local page = 1
    while true do
        ui.clear()
        local w, h = ui.refresh()
        ui.borderBox(2, 1, w - 2, h, colors.green)

        ui.label(term.current(), 3, 2, "NOTEPAD : "..name, colors.green)
        ui.label(term.current(), 3, 3, "PAGE "..page.."/"..#pages, colors.lightGray)
        ui.horizontalLine(term.current(), 2, 4, w - 2, colors.gray)

        term.setCursorPos(3, 5)
        for _, line in ipairs(pages[page]) do
            print(line)
        end

        write("> ")
        local line = ""
        while true do
            local e, k = os.pullEvent()
            if e == "char" then
                line = line .. k
                write(k)
            elseif e == "key" then
                if k == keys.enter then
                    table.insert(pages[page], line)
                    break
                elseif k == keys.backspace then
                    if #line > 0 then
                        line = line:sub(1, -2)
                        local x, y = term.getCursorPos()
                        term.setCursorPos(x - 1, y)
                        write(" ")
                        term.setCursorPos(x - 1, y)
                    end
                elseif k == keys.leftCtrl then
                    local _, key = os.pullEvent("key")
                    if key == keys.p then
                        table.insert(pages, {})
                        page = #pages
                        save(name, pages)
                        break
                    elseif key == keys.s then
                        table.insert(pages[page], line)
                        save(name, pages)
                        break
                    elseif key == keys.q then
                        save(name, pages)
                        return
                    end
                end
            end
        end
    end
end

function M.menu()
    while true do
        local a = choose("NOTEPAD", {
            "NOUVELLE NOTE",
            "OUVRIR UNE NOTE",
            "IMPRIMER UNE NOTE",
            "SUPPRIMER UNE NOTE"
        }, {"create", "open", "print", "delete"})

        if a == "create" then
            local name = input("Nom de la note :")
            if name ~= "" then editor(name, {{}}) end
        elseif a == "open" then
            local n = choose("OUVRIR", notes(), notes())
            if n ~= "back" then editor(n, load(n)) end
        elseif a == "back" then
            return "back"
        end
    end
end

return M
