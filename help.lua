local ui = dofile("ui.lua")
local net = dofile("network.lua")
local M = {}

local function input(title)
    ui.clear()
    local w, h = ui.refresh()

    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)

    ui.center("BIOS DESKTOP", 3, colors.green)
    ui.center("HELP", 4, colors.lightGray)

    ui.center(title, 7, colors.white)

    local bw = math.min(24, w - 8)
    local bx = math.floor((w - bw) / 2) + 1
    local by = 9

    ui.borderBox(bx - 1, by - 1, bw + 2, 3, colors.magenta)
    term.setCursorPos(bx, by)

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

    local total = #items * bh + (#items - 1) * gap
    local y = math.floor((h - 6 - total) / 2) + 6

    local x = math.floor((w - bw) / 2) + 1

    ui.buttons = {}
    for i, item in ipairs(items) do
        ui.button(
            item,
            x,
            y + (i - 1) * (bh + gap),
            bw,
            bh,
            actions[i] or item,
            colors.white,
            (actions[i] == "back" or item == "RETOUR") and colors.gray or colors.magenta
        )
    end

    return ui.wait()
end

local function create(user)
    local title = input("Titre du probleme :")
    if title == "" then return end

    local description = input("Description :")
    if description == "" then return end

    local r = net.send({
        action = "create_help",
        requester = user,
        title = title,
        description = description
    })

    if r then
        ui.message("SIGNALEMENT", tostring(r.result))
    else
        ui.message("ERREUR", "Serveur inaccessible")
    end
end

local function view(user, role)
    local r = net.send({
        action = "list_help",
        requester = user
    })

    if not r or not r.success then
        ui.message("ERREUR", r and r.result or "Serveur inaccessible")
        return
    end

    local list = r.reports or {}
    if #list == 0 then
        ui.message("SIGNALEMENTS", "Aucun signalement")
        return
    end

    while true do
        local items = {}
        local actions = {}
        for i, v in ipairs(list) do
            table.insert(items, i .. " - " .. v.title)
            table.insert(actions, tostring(i))
        end
        table.insert(items, "RETOUR")
        table.insert(actions, "back")

        local a = choose("SIGNALEMENTS", items, actions)
        if a == "back" then return end

        local index = tonumber(a)
        local report = list[index]

        if report then
            ui.clear()
            local w, h = ui.refresh()
            ui.borderBox(2, 1, w - 2, h, colors.green)
            ui.borderBox(4, 2, w - 6, 3, colors.gray)
            ui.center("SIGNALEMENT #" .. index, 3, colors.green)

            ui.screen.setCursorPos(4, 6)
            ui.screen.setTextColor(colors.magenta)
            ui.screen.write("Auteur : ")
            ui.screen.setTextColor(colors.white)
            ui.screen.write(tostring(report.author))

            ui.screen.setCursorPos(4, 7)
            ui.screen.setTextColor(colors.magenta)
            ui.screen.write("Date : ")
            ui.screen.setTextColor(colors.white)
            ui.screen.write(tostring(report.date))

            ui.borderBox(3, 9, w - 4, h - 14, colors.gray)
            ui.screen.setCursorPos(5, 10)
            ui.screen.write(string.sub(tostring(report.description), 1, w - 8))

            ui.buttons = {}
            local bw = 12
            ui.button("RETOUR", math.floor(w/2) - 6, h - 3, 12, 2, "back", colors.white, colors.gray)

            ui.wait()
        end
    end
end

function M.menu(user, role)
    while true do
        local a = choose("HELP", {"SIGNALER UN PROBLEME", "VOIR LES SIGNALEMENTS", "RETOUR"}, {"create", "view", "back"})

        if a == "create" then
            create(user)
        elseif a == "view" then
            view(user, role)
        elseif a == "back" then
            return "back"
        end
    end
end

return M
