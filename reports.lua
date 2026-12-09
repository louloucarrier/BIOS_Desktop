local ui = dofile("ui.lua")
local net = dofile("network.lua")

local M = {}

local function input(title)
    term.clear()
    term.setCursorPos(1,1)

    print("==============================")
    print("        BIOS DESKTOP")
    print("==============================")
    print("")
    print(title)
    print("")

    return read()
end

local function printReport(report)
    local printer = peripheral.find("printer")

    if not printer then
        ui.message(
            "IMPRESSION",
            "Aucune imprimante"
        )
        return
    end

    if not printer.newPage() then
        ui.message(
            "IMPRESSION",
            "Impossible de creer la page"
        )
        return
    end

    printer.setPageTitle(
        tostring(report.title)
    )

    printer.write("BIOS DESKTOP")

    printer.setCursorPos(
        1,
        3
    )

    printer.write(
        "Auteur : "
        .. tostring(report.author)
    )

    printer.setCursorPos(
        1,
        5
    )

    printer.write(
        "Titre : "
        .. tostring(report.title)
    )

    printer.setCursorPos(
        1,
        7
    )

    printer.write(
        tostring(report.content)
    )

    if printer.endPage() then
        ui.message(
            "IMPRESSION",
            "Rapport imprime"
        )
    else
        ui.message(
            "IMPRESSION",
            "Echec impression"
        )
    end
end

local function showReport(report)
    ui.clear()

    ui.center(
        "RAPPORT",
        2
    )

    local w, h = ui.refresh()

    ui.screen.setCursorPos(
        1,
        4
    )

    ui.screen.write(
        "Auteur : "
        .. tostring(report.author)
    )

    ui.screen.setCursorPos(
        1,
        5
    )

    ui.screen.write(
        "Titre : "
        .. tostring(report.title)
    )

    ui.screen.setCursorPos(
        1,
        7
    )

    local text =
        tostring(report.content)

    if #text > w then
        text = string.sub(
            text,
            1,
            w
        )
    end

    ui.screen.write(text)

    local bw = math.min(
        18,
        w - 2
    )

    local x =
        math.floor(
            (w - bw) / 2
        ) + 1

    ui.buttons = {}

    ui.button(
        "IMPRIMER",
        x,
        h - 5,
        bw,
        2,
        "print"
    )

    ui.button(
        "RETOUR",
        x,
        h - 2,
        bw,
        2,
        "back"
    )

    local action

    if ui.monitor then
        action = ui.wait()
    else
        term.clear()
        term.setCursorPos(1,1)

        print("==============================")
        print("            RAPPORT")
        print("==============================")
        print("")
        print(
            "Auteur : "
            .. tostring(report.author)
        )
        print(
            "Titre : "
            .. tostring(report.title)
        )
        print("")
        print(
            tostring(report.content)
        )
        print("")
        print("1 - IMPRIMER")
        print("0 - RETOUR")
        print("")

        write("> ")

        local n = tonumber(read())

        if n == 1 then
            action = "print"
        else
            action = "back"
        end
    end

    if action == "print" then
        printReport(report)
    end
end

function M.create(user)
    local title =
        input("Titre du rapport :")

    if title == "" then
        return "menu"
    end

    local content =
        input("Contenu du rapport :")

    if content == "" then
        return "menu"
    end

    local response = net.send({
        action = "create_report",
        requester = user,
        title = title,
        content = content
    })

    if response then
        ui.message(
            "RAPPORT",
            tostring(response.result)
        )
    else
        ui.message(
            "ERREUR",
            "Serveur inaccessible"
        )
    end

    return "menu"
end

function M.list(user)
    local response = net.send({
        action = "list_reports",
        requester = user
    })

    if not response
    or not response.success then

        ui.message(
            "ERREUR",
            response
            and tostring(response.result)
            or "Erreur serveur"
        )

        return "back"
    end

    local reports =
        response.reports or {}

    while true do
        ui.clear()

        ui.center(
            "RAPPORTS",
            2
        )

        local w, h = ui.refresh()
        local bw = math.min(
            24,
            w - 2
        )

        local y = 4

        ui.buttons = {}

        for i, report in ipairs(reports) do
            if y <= h - 4 then

                ui.button(
                    tostring(report.title),
                    math.floor(
                        (w - bw) / 2
                    ) + 1,
                    y,
                    bw,
                    2,
                    "report_" .. i
                )

                y = y + 3
            end
        end

        if #reports == 0 then
            ui.center(
                "Aucun rapport",
                5
            )
        end

        ui.button(
            "RETOUR",
            math.floor(
                (w - 18) / 2
            ) + 1,
            h - 2,
            18,
            2,
            "back"
        )

        local action

        if ui.monitor then
            action = ui.wait()
        else
            term.clear()
            term.setCursorPos(1,1)

            print("==============================")
            print("           RAPPORTS")
            print("==============================")
            print("")

            for i, report in ipairs(reports) do
                print(
                    i
                    .. " - "
                    .. tostring(report.title)
                )
            end

            print("")
            print("0 - RETOUR")
            print("")

            write("> ")

            local n = tonumber(read())

            if n == 0 then
                action = "back"
            elseif reports[n] then
                action = "report_" .. n
            end
        end

        if action == "back" then
            return "back"
        end

        local n =
            action
            and tonumber(
                string.match(
                    action,
                    "^report_(%d+)$"
                )
            )

        if n and reports[n] then
            showReport(reports[n])
        end
    end
end

function M.menu(user, role)
    local items = {
        {
            label = "CREER UN RAPPORT",
            action = "create"
        }
    }

    if role == "admin"
    or role == "root" then

        table.insert(items, {
            label = "LIRE LES RAPPORTS",
            action = "list"
        })
    end

    table.insert(items, {
        label = "RETOUR",
        action = "back"
    })

    ui.clear()

    ui.center(
        "RAPPORTS",
        2
    )

    local w, h = ui.refresh()
    local bw = math.min(
        22,
        w - 2
    )

    local y = 4

    ui.buttons = {}

    for _, item in ipairs(items) do

        ui.button(
            item.label,
            math.floor(
                (w - bw) / 2
            ) + 1,
            y,
            bw,
            2,
            item.action
        )

        y = y + 3
    end

    local action

    if ui.monitor then
        action = ui.wait()
    else
        term.clear()
        term.setCursorPos(1,1)

        print("==============================")
        print("           RAPPORTS")
        print("==============================")
        print("")

        for i, item in ipairs(items) do
            print(
                i
                .. " - "
                .. item.label
            )
        end

        print("")
        write("> ")

        local n = tonumber(read())

        if items[n] then
            action = items[n].action
        end
    end

    if action == "create" then
        return M.create(user)

    elseif action == "list" then
        return M.list(user)
    end

    return "back"
end

return M