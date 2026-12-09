local ui = dofile("ui.lua")
local net = dofile("network.lua")
local M = {}

local function input(title)
    ui.clear()
    local w, h = ui.refresh()

    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)

    ui.center("BIOS DESKTOP", 3, colors.green)
    ui.center("SIGNALEMENT", 4, colors.lightGray)

    ui.center(title, 7, colors.white)

    local bw = math.min(28, w - 8)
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

    local totalHeight = #items * bh + (#items - 1) * gap
    local startY = math.floor((h - 6 - totalHeight) / 2) + 6
    local startX = math.floor((w - bw) / 2) + 1

    ui.buttons = {}
    for i, item in ipairs(items) do
        ui.button(item, startX, startY + (i - 1) * (bh + gap), bw, bh, actions[i] or item, colors.white, colors.magenta)
    end

    ui.button("RETOUR", startX, h - 3, bw, bh, "back", colors.white, colors.gray)

    return ui.wait()
end

local function printReport(report)
    local printer = peripheral.find("printer")

    if not printer then
        ui.message("IMPRESSION", "Aucune imprimante detectee")
        return
    end

    local ok, err = pcall(function()
        printer.newPage()
        printer.setPageTitle("BIOS - " .. tostring(report.title))
        printer.setCursorPos(1, 1)
        printer.write("BIOS DESKTOP")
        printer.setCursorPos(1, 3)
        printer.write("Titre : " .. tostring(report.title))
        printer.setCursorPos(1, 5)
        printer.write("Auteur : " .. tostring(report.author))
        printer.setCursorPos(1, 7)
        printer.write("Date : " .. report.date)
        printer.write("--------------------------------")

        local y = 9
        local content = tostring(report.content or "")

        for line in content:gmatch("[^\n]+") do
            local pos = 1
            while pos <= #line do
                if y > 48 then
                    printer.endPage()
                    printer.newPage()
                    y = 1
                end
                printer.setCursorPos(1, y)
                printer.write(string.sub(line, pos, pos + 24))
                pos = pos + 25
                y = y + 1
            end
            y = y + 1
        end
        printer.endPage()
    end)

    if ok then
        ui.message("IMPRESSION", "Signalement imprime")
    else
        ui.message("ERREUR", tostring(err))
    end
end

local function showReport(report)
    ui.clear()
    local w, h = ui.refresh()

    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)

    ui.center("RAPPORT", 3, colors.green)
    ui.center(tostring(report.title), 4, colors.lightGray)

    ui.screen.setCursorPos(4, 6)
    ui.screen.setTextColor(colors.magenta)
    ui.screen.write("Auteur : ")
    ui.screen.setTextColor(colors.white)
    ui.screen.write(tostring(report.author))

    ui.screen.setCursorPos(4, 7)
    ui.screen.setTextColor(colors.magenta)
    ui.screen.write("Date : ")
    ui.screen.setTextColor(colors.white)
    ui.screen.write(report.date)

    ui.borderBox(3, 9, w - 4, h - 14, colors.gray)

    local text = tostring(report.content)
    local lines = {}
    for line in text:gmatch("[^\n]+") do
        table.insert(lines, line)
    end

    for i, line in ipairs(lines) do
        if i <= h - 16 then
            ui.screen.setCursorPos(5, 9 + i)
            ui.screen.write(string.sub(line, 1, w - 8))
        end
    end

    local bw = math.min(18, math.floor((w - 6) / 2))
    ui.buttons = {}

    ui.button("IMPRIMER", 4, h - 4, bw, 3, "print", colors.white, colors.purple)
    ui.button("RETOUR", w - bw - 2, h - 4, bw, 3, "back", colors.white, colors.gray)

    local action = ui.wait()

    if action == "print" then
        printReport(report)
    end
end

function M.create(user)
    local title = input("Titre du rapport : ")
    if title == "" then return "menu" end

    local content = input("Contenu du rapport : ")
    if content == "" then return "menu" end

    local response = net.send({
        action = "create_report",
        requester = user,
        title = title,
        content = content
    })

    if response then
        ui.message("RAPPORT", tostring(response.result))
    else
        ui.message("ERREUR", "Serveur inaccessible")
    end

    return "menu"
end

function M.list(user)
    local response = net.send({
        action = "list_reports",
        requester = user
    })

    if not response or not response.success then
        ui.message("ERREUR", response and tostring(response.result) or "Erreur serveur")
        return "back"
    end

    local reports = response.reports or {}

    while true do
        ui.clear()
        local w, h = ui.refresh()

        ui.borderBox(2, 1, w - 2, h, colors.green)
        ui.borderBox(4, 2, w - 6, 3, colors.gray)

        ui.center("RAPPORTS", 3, colors.green)
        ui.center("Liste des rapports", 4, colors.lightGray)

        local bw = math.min(24, w - 6)
        local bh = 2
        local gap = 1
        local y = 6

        ui.buttons = {}

        for i, report in ipairs(reports) do
            if y <= h - 5 then
                ui.button(
                    tostring(report.title),
                    math.floor((w - bw) / 2) + 1,
                    y,
                    bw,
                    bh,
                    "report_" .. i,
                    colors.white,
                    colors.brown
                )
                y = y + bh + gap
            end
        end

        if #reports == 0 then
            ui.center("Aucun rapport disponible", 8, colors.lightGray)
        end

        ui.button("RETOUR", math.floor((w - 18) / 2) + 1, h - 3, 18, 2, "back", colors.white, colors.gray)

        local action = ui.wait()

        if action == "back" then
            return "back"
        end

        local n = action and tonumber(string.match(action, "^report_(%d+)$ "))
        if n and reports[n] then
            showReport(reports[n])
        end
    end
end

function M.menu(user, role)
    local items = {
        { label = "CREER UN RAPPORT", action = "create" }
    }

    if role == "admin" or role == "root" then
        table.insert(items, { label = "LIRE LES RAPPORTS", action = "list" })
    end

    table.insert(items, { label = "RETOUR", action = "back" })

    while true do
        ui.clear()
        local w, h = ui.refresh()

        ui.borderBox(2, 1, w - 2, h, colors.green)
        ui.borderBox(4, 2, w - 6, 3, colors.gray)

        ui.center("RAPPORTS", 3, colors.green)
        ui.center("Gestion des rapports", 4, colors.lightGray)

        local bw = math.min(24, w - 6)
        local bh = 2
        local gap = 1

        local totalHeight = #items * bh + (#items - 1) * gap
        local y = math.floor((h - 6 - totalHeight) / 2) + 6

        ui.buttons = {}

        for i, item in ipairs(items) do
            ui.button(
                item.label,
                math.floor((w - bw) / 2) + 1,
                y,
                bw,
                bh,
                item.action,
                colors.white,
                item.action == "back" and colors.gray or colors.magenta
            )
            y = y + bh + gap
        end

        local action = ui.wait()

        if action == "create" then
            M.create(user)
        elseif action == "list" then
            M.list(user)
        elseif action == "back" then
            return "back"
        end
    end
end

return M
