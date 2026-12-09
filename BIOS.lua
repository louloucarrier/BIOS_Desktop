local ui = dofile("ui.lua")

-- Lancement de la mise à jour au démarrage
if fs.exists("update.lua") then
    shell.run("update.lua")
end

local login = dofile("login.lua")
local accounts = dofile("accounts.lua")
local tasks = dofile("tasks.lua")
local reports = dofile("reports.lua")
local notepad = dofile("notepad.lua")
local help = dofile("help.lua")

local user, role = login.login()

------------------------------------------------
-- MUSIQUE
------------------------------------------------

local function music()

    ui.clear()

    ui.center("MUSIQUE", 3)
    ui.center("Lancement...", 5)

    sleep(1)

    shell.run("/music")

    return "home"
end

------------------------------------------------
-- LANCER UN CHAT
------------------------------------------------

local function launchChat(hostname)

    ui.clear()

    ui.center("CHAT", 3)

    ui.center(
        "Connexion a " .. hostname .. "...",
        5
    )

    sleep(1)

    shell.run(
        "chat",
        "join",
        hostname,
        user
    )

    return "home"
end

------------------------------------------------
-- MENU CHAT
------------------------------------------------

local function chatMenu()

    while true do

        ui.clear()
        local w, h = ui.refresh()

        ui.borderBox(1, 1, w, h, colors.green)
        ui.borderBox(2, 2, w - 2, 3, colors.gray)

        ui.center("CHAT", 3, colors.green)

        local items = {
            { label = "GENERAL", action = "general" }
        }

        if role == "security" or role == "admin" or role == "root" then
            table.insert(items, { label = "SECURITY", action = "security" })
        end
        if role == "admin" or role == "root" then
            table.insert(items, { label = "ADM", action = "adm" })
        end
        table.insert(items, { label = "RETOUR", action = "back" })

        local bw = math.min(24, w - 4)
        local bh = 2
        local gap = 1

        local total = #items * bh + (#items - 1) * gap
        local y = math.floor((h - 6 - total) / 2) + 7
        if y < 6 then y = 6 end

        local x = math.floor((w - bw) / 2)
        if x < 1 then x = 1 end

        ui.buttons = {}

        for i, item in ipairs(items) do
            ui.button(
                item.label,
                x,
                y + (i - 1) * (bh + gap),
                bw,
                bh,
                item.action,
                colors.white,
                item.action == "back" and colors.gray or colors.magenta
            )
        end

        local action = ui.wait()

        ------------------------------------------------
        -- GENERAL
        ------------------------------------------------

        if action == "general" then

            launchChat("general")

        ------------------------------------------------
        -- SECURITY
        ------------------------------------------------

        elseif action == "security" then

            if role == "security"
            or role == "admin"
            or role == "root" then

                launchChat("security")
            end

        ------------------------------------------------
        -- ADM
        ------------------------------------------------

        elseif action == "adm" then

            if role == "admin"
            or role == "root" then

                launchChat("adm")
            end

        ------------------------------------------------
        -- RETOUR
        ------------------------------------------------

        elseif action == "back" then

            return "home"
        end
    end
end

------------------------------------------------
-- BOUCLE PRINCIPALE
------------------------------------------------

while true do

    ui.clear()
    local w, h = ui.refresh()

    -- Cadre principal
    ui.borderBox(1, 1, w, h, colors.green)

    -- Zone titre
    ui.borderBox(2, 2, w - 2, 3, colors.gray)

    ui.center(
        "BIOS DESKTOP",
        3,
        colors.green
    )

    ui.center(
        user
        .. " ["
        .. role
        .. "]",
        4,
        colors.lightGray
    )

    local items = {
        {
            label = "TACHES",
            action = "tasks"
        },
        {
            label = "RAPPORTS",
            action = "reports"
        },
        {
            label = "MUSIQUE",
            action = "music"
        },
        {
            label = "CHAT",
            action = "chat"
        },
        {
            label = "NOTEPAD",
            action = "notepad"
        },
        {
            label = "HELP",
            action = "help"
        }
    }

    ------------------------------------------------
    -- COMPTES
    ------------------------------------------------

    if role == "admin"
    or role == "root" then

        table.insert(
            items,
            {
                label = "COMPTES",
                action = "accounts"
            }
        )
    end

    ------------------------------------------------
    -- DECONNEXION
    ------------------------------------------------

    table.insert(
        items,
        {
            label = "DECONNEXION",
            action = "logout"
        }
    )

    local bh = 2
    local gap = 1

    -- Calcul rigoureux pour 2 colonnes comme sur l'image 16
    local columns = 2
    local marginX = 4
    local innerGap = 2

    -- La largeur de chaque bouton est calculée pour tenir parfaitement entre les bordures
    local bw = math.floor((w - (marginX * 2) - innerGap) / 2)
    if bw > 24 then bw = 24 end

    local rows = math.ceil(#items / columns)
    local totalHeight = rows * bh + (rows - 1) * gap
    local startY = math.floor((h - 6 - totalHeight) / 2) + 6
    if startY < 6 then startY = 6 end

    -- Calcul du point de départ pour centrer la grille entière
    local totalGridWidth = (columns * bw) + innerGap
    local startX = math.floor((w - totalGridWidth) / 2) + 1

    ui.buttons = {}

    for i, item in ipairs(items) do
        local col = (i - 1) % columns
        local row = math.floor((i - 1) / columns)

        local x = startX + col * (bw + innerGap)
        local y = startY + row * (bh + gap)

        -- Couleur : Rouge pour deconnexion, gris/noir pour les autres (y compris musique)
        local btnCol = colors.gray
        if item.action == "logout" then
            btnCol = colors.red
        end

        ui.button(
            item.label,
            x,
            y,
            bw,
            bh,
            item.action,
            colors.white,
            btnCol
        )
    end

    local action = ui.wait()

    ------------------------------------------------
    -- ACTIONS
    ------------------------------------------------

    if action == "tasks" then

        tasks.menu(
            user,
            role
        )

    elseif action == "reports" then

        reports.menu(
            user,
            role
        )

    elseif action == "accounts" then

        accounts.menu(
            user,
            role
        )

    elseif action == "music" then

        music()

    elseif action == "chat" then

        chatMenu()

    elseif action == "notepad" then

        notepad.menu(
            user,
            role
        )

    elseif action == "help" then

        help.menu(
            user,
            role
            )

    elseif action == "logout" then

        user, role =
            login.login()
    end
end
