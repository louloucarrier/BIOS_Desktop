local user = "louloucarrier"
local repo = "BIOS_Desktop"
local branch = "main"

local files = {
    "BIOS.lua", "accounts.lua", "basalt.lua", "config.lua",
    "help.lua", "login.lua", "music.lua", "music_launcher.lua",
    "network.lua", "notepad.lua", "report_print.lua",
    "reports.lua", "tasks.lua", "ui.lua", "update.lua", "uninstall.lua"
}

for _, file in ipairs(files) do
    if fs.exists(file) then fs.delete(file) end
    local url = ("https://raw.githubusercontent.com/%s/%s/%s/%s"):format(user, repo, branch, file)
    shell.run("wget", url, file)
end
print("Installation terminee !")
