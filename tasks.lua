local ui = dofile("ui.lua")
local net = dofile("network.lua")

local M = {}

local function input(title)
    ui.clear()
    local w, h = ui.refresh()
    ui.borderBox(2, 1, w - 2, h, colors.green)
    ui.borderBox(4, 2, w - 6, 3, colors.gray)
    ui.center("TACHES", 3, colors.green)
    ui.center(title, 7, colors.white)
    local bw = math.min(28, w - 8)
    local bx = math.floor((w - bw) / 2) + 1
    ui.borderBox(bx - 1, 8, bw + 2, 3, colors.magenta)
    term.setCursorPos(bx, 9)
    return read()
end

function M.menu(user, role)
    while true do
        ui.clear()
        local w, h = ui.refresh()

        ui.borderBox(2, 1, w - 2, h, colors.green)
        ui.borderBox(4, 2, w - 6, 3, colors.gray)

        ui.center("TACHES", 3, colors.green)
        ui.center("Gestion des taches", 4, colors.lightGray)

        -- Simulation de liste de tâches via le réseau (ou locale)
        local items = {
            { label = "VOIR LES TACHES", action = "view" },
            { label = "AJOUTER UNE TACHE", action = "add" },
            { label = "RETOUR", action = "back" }
        }

        local bw = math.min(24, w - 6)
        local bh = 2
        local gap = 1
        local total = #items * bh + (#items - 1) * gap
        local y = math.floor((h - 6 - total) / 2) + 6

        ui.buttons = {}
        for i, item in ipairs(items) do
            ui.button(
                item.label,
                math.floor((w - bw) / 2) + 1,
                y + (i - 1) * (bh + gap),
                bw,
                bh,
                item.action,
                colors.white,
                item.action == "back" and colors.gray or colors.magenta
            )
        end

        local action = ui.wait()

        if action == "back" then
            return "back"
        elseif action == "view" then
            ui.message("TACHES", "Aucune tache pour le moment.")
        elseif action == "add" then
            local t = input("Nouvelle tache :")
            if t ~= "" then
                ui.message("SUCCES", "Tache ajoutee (simulation)")
            end
        end
    end
end

return M
