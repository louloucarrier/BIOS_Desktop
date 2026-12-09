local ui = dofile("ui.lua")
local net = dofile("network.lua")
local M = {}

function M.menu(user, role)
    while true do
        local r = net.send({ action = "list_help", requester = user })
        local list = (r and r.reports) or {}

        local items = {
            "SIGNALER UN PROBLEME",
            "VOIR LES SIGNALEMENTS"
        }
        local actions = {"create", "view"}

        local choice = choose("HELP", items, actions)

        if choice == "create" then
            -- ...
        elseif choice == "back" then
            return "back"
        end
    end
end

return M
