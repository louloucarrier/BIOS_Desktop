local files = {
    "BIOS.lua", "accounts.lua", "basalt.lua", "config.lua",
    "help.lua", "login.lua", "music.lua", "music_launcher.lua",
    "network.lua", "notepad.lua", "report_print.lua",
    "reports.lua", "startup.lua", "tasks.lua", "ui.lua", "update.lua", "uninstall.lua"
}

print("Suppression des fichiers BIOS...")
for _, file in ipairs(files) do
    if fs.exists(file) then
        fs.delete(file)
        print("Supprime: " .. file)
    end
end

if fs.exists("notes") then
    fs.delete("notes")
    print("Dossier notes supprime")
end

print("Desinstallation terminee.")
