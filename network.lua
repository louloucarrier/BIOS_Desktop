local config=dofile("config.lua")
local M={}

local modem
local side

for _,s in ipairs(peripheral.getNames()) do
    if peripheral.getType(s)=="modem" then
        local m=peripheral.wrap(s)

        if m.isWireless() then
            modem=m
            side=s
            break
        end
    end
end

if not modem then
    error("Aucun modem sans fil detecte")
end

rednet.open(side)

M.serverID=nil

------------------------------------------------
-- DETECTER LE SERVEUR
------------------------------------------------

function M.findServer()

 M.serverID=nil

 rednet.broadcast({
  action="ping"
 },config.protocol)

 local timer=os.startTimer(3)

 while true do

  local e,a,b=os.pullEvent()

  if e=="rednet_message" then

   if type(b)=="table"
   and b.action=="server" then

    os.cancelTimer(timer)

    M.serverID=a

    return a
   end

  elseif e=="timer"
  and a==timer then

   return nil
  end
 end
end

------------------------------------------------
-- ATTENDRE UN SERVEUR
------------------------------------------------

function M.waitServer()

 while not M.serverID do

  M.findServer()

  if not M.serverID then
   sleep(1)
  end
 end

 return M.serverID
end

------------------------------------------------
-- ENVOYER AU SERVEUR
------------------------------------------------

function M.send(data)

 if type(data)~="table" then
  return nil
 end

 ------------------------------------------------
 -- DETECTION AUTOMATIQUE
 ------------------------------------------------

 if not M.serverID then
  M.waitServer()
 end

 ------------------------------------------------
 -- ENVOI
 ------------------------------------------------

 rednet.send(
  M.serverID,
  data,
  config.protocol
 )

 local timer=os.startTimer(
  config.serverTimeout
 )

 while true do

  local e,a,b=os.pullEvent()

  if e=="rednet_message" then

   if a==M.serverID
   and type(b)=="table" then

    os.cancelTimer(timer)

    return b
   end

  elseif e=="timer"
  and a==timer then

   ------------------------------------------------
   -- SERVEUR PERDU
   ------------------------------------------------

   M.serverID=nil

   ------------------------------------------------
   -- NOUVELLE RECHERCHE
   ------------------------------------------------

   if M.waitServer() then

    rednet.send(
     M.serverID,
     data,
     config.protocol
    )

    local timer2=os.startTimer(
     config.serverTimeout
    )

    while true do

     local e2,a2,b2=os.pullEvent()

     if e2=="rednet_message"
     and a2==M.serverID
     and type(b2)=="table" then

      os.cancelTimer(timer2)

      return b2

     elseif e2=="timer"
     and a2==timer2 then

      M.serverID=nil
      return nil
     end
    end
   end

   return nil
  end
 end
end

return M