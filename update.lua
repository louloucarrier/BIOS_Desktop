local user = "louloucarrier"
local repo = "BIOS_Desktop"
local branch = "main"

local files = {
    "BIOS.lua", "accounts.lua", "basalt.lua", "config.lua",
    "help.lua", "login.lua", "music.lua", "music_launcher.lua",
    "network.lua", "notepad.lua", "report_print.lua",
    "reports.lua", "startup.lua", "tasks.lua", "ui.lua", "uninstall.lua"
}

print("Verification des mises a jour...")

for _, file in ipairs(files) do
    local url = ("https://raw.githubusercontent.com/%s/%s/%s/%s"):format(user, repo, branch, file)

    local ok, response = pcall(http.get, url)

    if ok and response then
        local content = response.readAll()
        response.close()

        local localContent = ""
        if fs.exists(file) then
            local f = fs.open(file, "r")
            if f then
                localContent = f.readAll()
                f.close()
            end
        end

        if content ~= localContent then
            print("Mise a jour de " .. file)
            local f = fs.open(file, "w")
            if f then
                f.write(content)
                f.close()
            end
        end
    else
        print("Erreur de verification pour " .. file)
    end
end

print("Mises a jour terminees.")
