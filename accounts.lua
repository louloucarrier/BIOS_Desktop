local ui = dofile("ui.lua")
local net = dofile("network.lua")

local M = {}

local function input(title, hidden)
    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center("BIOS DESKTOP", 3, colors.green)
    ui.center("GESTION COMPTES", 4, colors.lightGray)

    ui.center(title, 7, colors.white)

    local bw = math.min(24, w - 8)
    local bx = math.floor((w - bw) / 2) + 1
    local by = 9

    ui.borderBox(bx - 1, by - 1, bw + 2, 3, colors.magenta)
    term.setCursorPos(bx, by)

    if hidden then
        return read("*")
    end

    return read()
end

local function chooseRole(role)
    local items = {
        { label = "USER", action = "user" },
        { label = "SECURITY", action = "security" },
        { label = "ADMIN", action = "admin" }
    }

    if role == "root" then
        table.insert(items, { label = "ROOT", action = "root" })
    end

    table.insert(items, { label = "ANNULER", action = "back" })

    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center("CHOISIR LE ROLE", 3, colors.green)

    local bw = math.min(22, w - 6)
    local bh = 2
    local gap = 1
    local total = #items * bh + (#items - 1) * gap
    local y = math.floor((h - 6 - total) / 2) + 6
    local x = math.floor((w - bw) / 2) + 1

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

    return ui.wait()
end

local function create(user, role)
    local username = input("Nom du nouveau compte :", false)
    if username == "" then return "menu" end

    local password = input("Mot de passe :", true)
    if password == "" then return "menu" end

    local newRole = chooseRole(role)
    if newRole == "back" then return "menu" end

    local response = net.send({
        action = "create_account",
        requester = user,
        username = username,
        password = password,
        role = newRole
    })

    if response then
        ui.message("CREATION COMPTE", tostring(response.result))
    else
        ui.message("ERREUR", "Serveur inaccessible")
    end

    return "menu"
end

local function list(user)
    local response = net.send({
        action = "list_accounts",
        requester = user
    })

    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center("COMPTES", 3, colors.green)

    if not response or not response.success then
        ui.center(response and response.result or "Erreur serveur", 6, colors.red)
    else
        local y = 6
        for _, account in ipairs(response.accounts or {}) do
            if y <= h - 4 then
                local line = account.username .. " [" .. account.role .. "]"
                ui.center(line, y, colors.white)
                y = y + 1
            end
        end

        if y == 6 then
            ui.center("Aucun compte", 7, colors.lightGray)
        end
    end

    local bw = math.min(18, w - 6)
    local x = math.floor((w - bw) / 2) + 1
    ui.buttons = {}
    ui.button("RETOUR", x, h - 3, bw, 2, "back", colors.white, colors.gray)

    return ui.wait()
end

local function deleteAccount(user, role)
    local response = net.send({
        action = "list_accounts",
        requester = user
    })

    if not response or not response.success then
        ui.message("ERREUR", response and response.result or "Serveur inaccessible")
        return "menu"
    end

    local accounts = response.accounts or {}
    local items = {}

    for _, account in ipairs(accounts) do
        if account.username ~= "root" then
            table.insert(items, {
                label = account.username .. " [" .. account.role .. "]",
                action = account.username
            })
        end
    end

    table.insert(items, { label = "ANNULER", action = "back" })

    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center("SUPPRIMER UN COMPTE", 3, colors.green)

    local bw = math.min(24, w - 6)
    local bh = 2
    local gap = 1
    local total = #items * bh + (#items - 1) * gap
    local y = math.floor((h - 6 - total) / 2) + 6
    local x = math.floor((w - bw) / 2) + 1

    ui.buttons = {}
    for i, item in ipairs(items) do
        if y <= h - 3 then
            ui.button(
                item.label,
                x,
                y,
                bw,
                bh,
                item.action,
                colors.white,
                item.action == "back" and colors.gray or colors.red
            )
            y = y + bh + gap
        end
    end

    local target = ui.wait()
    if not target or target == "back" then
        return "menu"
    end

    ui.clear()
    ui.borderBox(2, 1, w - 2, h, colors.red)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center("CONFIRMATION", 3, colors.red)
    ui.center("Supprimer : " .. target .. " ?", 6, colors.white)

    local bw_conf = math.min(12, math.floor((w - 6) / 2))
    ui.buttons = {}
    ui.button("OUI", math.floor(w/2) - bw_conf - 1, h - 4, bw_conf, 3, "yes", colors.white, colors.red)
    ui.button("NON", math.floor(w/2) + 1, h - 4, bw_conf, 3, "no", colors.white, colors.gray)

    local confirmation = ui.wait()
    if confirmation ~= "yes" then
        return "menu"
    end

    local result = net.send({
        action = "delete_account",
        requester = user,
        username = target
    })

    if result then
        ui.message("SUPPRESSION", tostring(result.result))
    else
        ui.message("ERREUR", "Serveur inaccessible")
    end

    return "menu"
end

function M.menu(user, role)
    local items = {
        { label = "CREER UN COMPTE", action = "create" },
        { label = "LISTE DES COMPTES", action = "list" },
        { label = "SUPPRIMER UN COMPTE", action = "delete" },
        { label = "RETOUR", action = "back" }
    }

    while true do
        ui.clear()
        local w, h = ui.refresh()

        ui.borderBox(2, 1, w - 2, h, colors.green)
        ui.borderBox(4, 2, w - 6, 3, colors.gray)
        ui.center("GESTION COMPTES", 3, colors.green)

        local bw = math.min(24, w - 6)
        local bh = 2
        local gap = 1
        local total = #items * bh + (#items - 1) * gap
        local y = math.floor((h - 6 - total) / 2) + 6
        local x = math.floor((w - bw) / 2) + 1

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

        if action == "create" then
            create(user, role)
        elseif action == "list" then
            list(user)
        elseif action == "delete" then
            deleteAccount(user, role)
        elseif action == "back" then
            return "back"
        end
    end
end

return M
