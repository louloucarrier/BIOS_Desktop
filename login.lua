local ui = dofile("ui.lua")
local net = dofile("network.lua")

local M = {}

local function input(title, hidden)
    return ui.inputBox(title, hidden)
end

function M.login()
    while true do
        ui.clear()
        local w, h = ui.refresh()

        ui.borderBox(2, 1, w - 4, h - 2, colors.green)
        ui.borderBox(4, 2, w - 8, 3, colors.gray)

        ui.center("BIOS DESKTOP", 3, colors.green)
        ui.center("CONNEXION", 4, colors.lightGray)

        if not net.serverID then
            ui.center("Recherche du serveur...", 7, colors.yellow)

            if not net.findServer() then
                ui.message("ERREUR", "Serveur introuvable")
            end
        else
            local username = input("Utilisateur :", false)
            local password = input("Mot de passe :", true)

            local response =
                net.send({
                    action = "login",
                    username = username,
                    password = password
                })

            if response
            and response.action == "login_result" then

                if response.success then
                    return username,
                           response.result
                end

                ui.message(
                    "CONNEXION REFUSEE",
                    tostring(response.result)
                )

            else
                net.serverID = nil

                ui.message(
                    "ERREUR",
                    "Serveur inaccessible"
                )
            end
        end
    end
end

return M
