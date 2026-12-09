local M = {}

function M.print(report)

    local printer = peripheral.find("printer")

    if not printer then
        return false, "Aucune imprimante detectee"
    end

    local ok, err = pcall(function()

        printer.newPage()

        printer.setPageTitle(
            "BIOS - " .. tostring(report.title)
        )

        printer.setCursorPos(1, 1)
        printer.write("BIOS DESKTOP")

        printer.setCursorPos(1, 3)
        printer.write(
            "Rapport : " .. tostring(report.title)
        )

        printer.setCursorPos(1, 5)
        printer.write(
            "Auteur : " .. tostring(report.author)
        )

        printer.setCursorPos(1, 7)
        printer.write("--------------------------------")

        local y = 9
        local content = tostring(report.content or "")

        for line in content:gmatch("[^\n]+") do

            local pos = 1

            while pos <= #line do

                if y > 48 then
                    printer.endPage()
                    printer.newPage()
                    y = 1
                end

                printer.setCursorPos(1, y)

                printer.write(
                    string.sub(
                        line,
                        pos,
                        pos + 24
                    )
                )

                pos = pos + 25
                y = y + 1
            end

            y = y + 1
        end

        printer.endPage()
    end)

    if not ok then
        return false, tostring(err)
    end

    return true, "Rapport imprime"
end

return M