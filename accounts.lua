local ui = dofile("ui.lua")
local net = dofile("network.lua")

local M = {}

------------------------------------------------
-- INPUT
------------------------------------------------

local function input(title, hidden)

    term.clear()
    term.setCursorPos(1, 1)

    print("==============================")
    print("        BIOS DESKTOP")
    print("==============================")
    print("")
    print(title)
    print("")

    if hidden then
        return read("*")
    end

    return read()
end

------------------------------------------------
-- CHOISIR ROLE
------------------------------------------------

local function chooseRole(role)

    local items = {
        {
            label = "USER",
            action = "user"
        },
        {
            label = "SECURITY",
            action = "security"
        },
        {
            label = "ADMIN",
            action = "admin"
        }
    }

    if role == "root" then

        table.insert(
            items,
            {
                label = "ROOT",
                action = "root"
            }
        )
    end

    table.insert(
        items,
        {
            label = "ANNULER",
            action = "back"
        }
    )

    ui.clear()

    ui.center(
        "CHOISIR LE ROLE",
        2
    )

    local w, h =
        ui.refresh()

    local bw =
        math.min(
            22,
            w - 2
        )

    local bh =
        h < 10 and 1 or 2

    local gap = 1

    local total =
        #items * bh
        + (#items - 1) * gap

    local y =
        math.floor(
            (h - total) / 2
        ) + 1

    if y < 4 then
        y = 4
    end

    local x =
        math.floor(
            (w - bw) / 2
        ) + 1

    ui.buttons = {}

    for i, item in ipairs(items) do

        ui.button(
            item.label,
            x,
            y + (i - 1)
                * (bh + gap),
            bw,
            bh,
            item.action
        )
    end

    if ui.monitor then

        return ui.wait()

    end

    term.clear()
    term.setCursorPos(1, 1)

    print("CHOISIR LE ROLE")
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

    local n =
        tonumber(
            read()
        )

    if items[n] then
        return items[n].action
    end

    return "back"
end

------------------------------------------------
-- CREER COMPTE
------------------------------------------------

local function create(
    user,
    role
)

    local username =
        input(
            "Nom du nouveau compte :"
        )

    if username == "" then
        return "menu"
    end

    local password =
        input(
            "Mot de passe :",
            true
        )

    if password == "" then
        return "menu"
    end

    local newRole =
        chooseRole(role)

    if newRole == "back" then
        return "menu"
    end

    local response =
        net.send({
            action =
                "create_account",

            requester =
                user,

            username =
                username,

            password =
                password,

            role =
                newRole
        })

    if response then

        ui.message(
            "CREATION COMPTE",
            tostring(
                response.result
            )
        )

    else

        ui.message(
            "ERREUR",
            "Serveur inaccessible"
        )
    end

    return "menu"
end

------------------------------------------------
-- LISTE DES COMPTES
------------------------------------------------

local function list(user)

    local response =
        net.send({
            action =
                "list_accounts",

            requester =
                user
        })

    ui.clear()

    ui.center(
        "COMPTES",
        2
    )

    if not response
    or not response.success then

        ui.center(
            response
            and response.result
            or "Erreur serveur",
            5
        )

    else

        local y = 4
        local w, h =
            ui.refresh()

        for _, account
            in ipairs(
                response.accounts
                or {}
            ) do

            if y <= h - 4 then

                local line =
                    account.username
                    .. " ["
                    .. account.role
                    .. "]"

                if #line > w then

                    line =
                        string.sub(
                            line,
                            1,
                            w
                        )
                end

                ui.screen.setCursorPos(
                    1,
                    y
                )

                ui.screen.write(
                    line
                )

                y = y + 1
            end
        end

        if y == 4 then

            ui.center(
                "Aucun compte",
                5
            )
        end
    end

    local w, h =
        ui.refresh()

    local bw =
        math.min(
            18,
            w - 2
        )

    local x =
        math.floor(
            (w - bw) / 2
        ) + 1

    ui.buttons = {}

    ui.button(
        "RETOUR",
        x,
        math.max(
            1,
            h - 2
        ),
        bw,
        2,
        "back"
    )

    if ui.monitor then
        return ui.wait()
    end

    print("")
    print(
        "Appuyez sur ENTREE..."
    )

    read()

    return "back"
end

------------------------------------------------
-- CHOISIR COMPTE A SUPPRIMER
------------------------------------------------

local function deleteAccount(
    user,
    role
)

    local response =
        net.send({
            action =
                "list_accounts",

            requester =
                user
        })

    if not response
    or not response.success then

        ui.message(
            "ERREUR",
            response
            and response.result
            or "Serveur inaccessible"
        )

        return "menu"
    end

    local accounts =
        response.accounts or {}

    local items = {}

    for _, account
        in ipairs(accounts) do

        if account.username
            ~= "root"
        then

            table.insert(
                items,
                {
                    label =
                        account.username
                        .. " ["
                        .. account.role
                        .. "]",

                    action =
                        account.username
                }
            )
        end
    end

    table.insert(
        items,
        {
            label = "ANNULER",
            action = "back"
        }
    )

    ui.clear()

    ui.center(
        "SUPPRIMER UN COMPTE",
        2
    )

    local w, h =
        ui.refresh()

    local bw =
        math.min(
            24,
            w - 2
        )

    local bh =
        h < 10 and 1 or 2

    local x =
        math.floor(
            (w - bw) / 2
        ) + 1

    local y = 4

    ui.buttons = {}

    for _, item
        in ipairs(items) do

        if y <= h - 2 then

            ui.button(
                item.label,
                x,
                y,
                bw,
                bh,
                item.action
            )

            y =
                y + bh + 1
        end
    end

    local target

    if ui.monitor then

        target =
            ui.wait()

    else

        term.clear()
        term.setCursorPos(1, 1)

        print(
            "SUPPRIMER UN COMPTE"
        )

        print("")

        for i, item
            in ipairs(items) do

            print(
                i
                .. " - "
                .. item.label
            )
        end

        print("")
        write("> ")

        local n =
            tonumber(
                read()
            )

        if items[n] then

            target =
                items[n].action
        end
    end

    if not target
    or target == "back"
    then

        return "menu"
    end

    ui.clear()

    ui.center(
        "CONFIRMATION",
        3
    )

    ui.center(
        "Supprimer : "
        .. target
        .. " ?",
        5
    )

    local w, h =
        ui.refresh()

    local bw =
        math.min(
            12,
            w - 2
        )

    local gap = 2

    local total =
        bw * 2 + gap

    local x =
        math.floor(
            (w - total) / 2
        ) + 1

    ui.buttons = {}

    ui.button(
        "OUI",
        x,
        h - 3,
        bw,
        2,
        "yes"
    )

    ui.button(
        "NON",
        x + bw + gap,
        h - 3,
        bw,
        2,
        "no"
    )

    local confirmation

    if ui.monitor then

        confirmation =
            ui.wait()

    else

        print("")
        print("1 - OUI")
        print("2 - NON")
        write("> ")

        local n =
            tonumber(
                read()
            )

        if n == 1 then
            confirmation = "yes"
        else
            confirmation = "no"
        end
    end

    if confirmation ~= "yes" then
        return "menu"
    end

    local result =
        net.send({
            action =
                "delete_account",

            requester =
                user,

            username =
                target
        })

    if result then

        ui.message(
            "SUPPRESSION",
            tostring(
                result.result
            )
        )

    else

        ui.message(
            "ERREUR",
            "Serveur inaccessible"
        )
    end

    return "menu"
end

------------------------------------------------
-- MENU
------------------------------------------------

function M.menu(
    user,
    role
)

    local items = {
        {
            label = "CREER UN COMPTE",
            action = "create"
        },
        {
            label = "LISTE DES COMPTES",
            action = "list"
        },
        {
            label = "SUPPRIMER UN COMPTE",
            action = "delete"
        },
        {
            label = "RETOUR",
            action = "back"
        }
    }

    ui.clear()
    local w, h = ui.refresh()

    -- Cadre principal
    ui.borderBox(1, 1, w, h, colors.magenta)
    ui.borderBox(2, 2, w - 2, 4, colors.gray)

    ui.center("GESTION COMPTES", 3, colors.magenta)

    local bw = math.min(24, w - 6)
    local bh = 3
    local gap = 1

    local startY = 8
    local startX = math.floor((w - bw) / 2) + 1

    ui.buttons = {}

    for i, item in ipairs(items) do
        ui.button(
            item.label,
            startX,
            startY + (i - 1) * (bh + gap),
            bw,
            bh,
            item.action,
            colors.white,
            item.action == "back" and colors.gray or colors.magenta
        )
    end

    local action = ui.wait()

    if action == "create" then
        return create(user, role)
    elseif action == "list" then
        return list(user)
    elseif action == "delete" then
        return deleteAccount(user, role)
    end

    return "back"
end

return M