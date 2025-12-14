local playerNames = {}
local playerHeights = {}
local playerAges = {}
local streamedPlayers = {}
local nameThread = false
local myName = false
local namesVisible = true
local showID = false

local markedPlayers = {}
local friendPlayers = {}
local metPlayers = {}
local meetingRequests = {}

local localPed = nil
local lastCameraMode = -1
local cachedCameraMode = -1


function convertHeightToFeetInches(height)
    if string.find(height, "'") and string.find(height, '"') then
        return height
    end
    
    local numHeight = tonumber(height)
    if numHeight then
        local feet = math.floor(numHeight / 12)
        local inches = numHeight % 12
        return feet .. "'" .. inches .. '"'
    end
    
    return "5'8\""
end

function formatPlayerAge(age)
    if not age or type(age) ~= "number" then
        return "Age: 25"
    end
    
    return "Age: " .. tostring(age)
end

function getCameraPerspective()
    local cam = GetRenderingCam()
    local currentMode
    if cam == -1 then
        currentMode = GetFollowPedCamViewMode()
    else
        currentMode = GetCamViewModeForContext(cam, 0)
    end
    
    if currentMode ~= lastCameraMode then
        lastCameraMode = currentMode
        cachedCameraMode = currentMode
    end
    
    return cachedCameraMode
end


function getNametagPosition(ped, cameraMode)
    local baseCoords = getPedHeadCoords(ped)
    
    if cameraMode == 0 then
        return baseCoords + vector3(0, 0, 0.12)
    elseif cameraMode == 1 then
        return baseCoords + vector3(0, 0, 0.12)
    elseif cameraMode == 2 then
        return baseCoords + vector3(0, 0, 0.12)
    elseif cameraMode == 3 then
        return baseCoords + vector3(0, 0, 0.12)
    else
        return baseCoords + vector3(0, 0, 0.12)
    end
end

RegisterCommand("toggleallnames", function()
    setNamesVisible(not namesVisible)
    if namesVisible then
        lib.notify({
            title = 'Nametags',
            description = 'All nametags enabled',
            type = 'success'
        })
    else
        lib.notify({
            title = 'Nametags',
            description = 'All nametags disabled',
            type = 'error'
        })
    end
end, false, {
    help = 'Toggle all player nametags on/off'
})

RegisterCommand("selfnametag", function()
    myName = not myName
    if myName then
        lib.notify({
            title = 'Nametags',
            description = 'Self nametag enabled',
            type = 'success'
        })
    else
        lib.notify({
            title = 'Nametags',
            description = 'Self nametag disabled',
            type = 'error'
        })
    end
end, false, {
    help = 'Toggle your own nametag on/off'
})

RegisterCommand("toggleid", function()
    showID = not showID
end, false, {
    help = 'Toggle player ID display on nametags'
})

RegisterCommand("mark", function(source, args)
    if #args < 1 then
        lib.notify({
            title = 'Nametags',
            description = 'Usage: /mark [player_id]',
            type = 'error'
        })
        return
    end
    
    local targetId = tonumber(args[1])
    if not targetId then
        lib.notify({
            title = 'Nametags',
            description = 'Invalid player ID',
            type = 'error'
        })
        return
    end
    
    TriggerServerEvent("nametags:markPlayer", targetId)
end, false, {
    help = 'Mark a player as red on nametags',
    args = {
        { name = 'player_id', help = 'The ID of the player to mark' }
    }
})

RegisterCommand("unmark", function(source, args)
    if #args < 1 then
        lib.notify({
            title = 'Nametags',
            description = 'Usage: /unmark [player_id]',
            type = 'error'
        })
        return
    end
    
    local targetId = tonumber(args[1])
    if not targetId then
        lib.notify({
            title = 'Nametags',
            description = 'Invalid player ID',
            type = 'error'
        })
        return
    end
    
    TriggerServerEvent("nametags:unmarkPlayer", targetId)
end, false, {
    help = 'Remove mark from a player',
    args = {
        { name = 'player_id', help = 'The ID of the player to unmark' }
    }
})

RegisterCommand("friend", function(source, args)
    if #args < 1 then
        lib.notify({
            title = 'Nametags',
            description = 'Usage: /friend [player_id]',
            type = 'error'
        })
        return
    end
    
    local targetId = tonumber(args[1])
    if not targetId then
        lib.notify({
            title = 'Nametags',
            description = 'Invalid player ID',
            type = 'error'
        })
        return
    end
    
    TriggerServerEvent("nametags:friendPlayer", targetId)
end, false, {
    help = 'Add a player as friend (blue nametag)',
    args = {
        { name = 'player_id', help = 'The ID of the player to add as friend' }
    }
})

RegisterCommand("unfriend", function(source, args)
    if #args < 1 then
        lib.notify({
            title = 'Nametags',
            description = 'Usage: /unfriend [player_id]',
            type = 'error'
        })
        return
    end
    
    local targetId = tonumber(args[1])
    if not targetId then
        lib.notify({
            title = 'Nametags',
            description = 'Invalid player ID',
            type = 'error'
        })
        return
    end
    
    TriggerServerEvent("nametags:unfriendPlayer", targetId)
end, false, {
    help = 'Remove friend status from a player',
    args = {
        { name = 'player_id', help = 'The ID of the player to remove from friends' }
    }
})

RegisterCommand("meet", function(source, args)
    if #args < 1 then
        lib.notify({
            title = 'Nametags',
            description = 'Usage: /meet [player_id]',
            type = 'error'
        })
        return
    end
    
    local targetId = tonumber(args[1])
    if not targetId then
        lib.notify({
            title = 'Nametags',
            description = 'Invalid player ID',
            type = 'error'
        })
        return
    end
    
    TriggerServerEvent("nametags:requestMeeting", targetId)
end, false, {
    help = 'Request to meet a player',
    args = {
        { name = 'player_id', help = 'The ID of the player to request a meeting with' }
    }
})


AddEventHandler("esx_skin:playerRegistered", function()
    Wait(1000)
    TriggerServerEvent("requestPlayerNames")
end)

RegisterNetEvent("receivePlayerNames", function(names, heights, ages)
    playerNames = names
    playerHeights = heights or {}
    playerAges = ages or {}
end)

RegisterNetEvent("nametags:updateMarkedPlayers")
AddEventHandler("nametags:updateMarkedPlayers", function(marked, friends, met)
    markedPlayers = marked or {}
    friendPlayers = friends or {}
    metPlayers = met or {}
end)

RegisterNetEvent("nametags:meetingRequest")
AddEventHandler("nametags:meetingRequest", function(senderId, senderName)
    meetingRequests[senderId] = {
        name = senderName,
        time = GetGameTimer()
    }
    
    print("Meeting request received from " .. senderName .. " (ID: " .. senderId .. ")")
    
    lib.notify({
        title = 'Meeting Request',
        description = 'Press [Y] to accept meeting ' .. senderName .. ' | Press [X] to cancel',
        type = 'info',
        duration = 10000
    })
    
    TriggerEvent('chat:addMessage', {
        color = {255, 255, 0},
        multiline = true,
        args = {"[Meeting Request]", "Press [Y] to accept meeting " .. senderName .. " | Press [X] to cancel"}
    })
    
    CreateThread(function()
        local timeout = 10000
        local startTime = GetGameTimer()
        
        while GetGameTimer() - startTime < timeout and meetingRequests[senderId] do
            if IsControlJustPressed(0, 246) then
                TriggerServerEvent("nametags:acceptMeeting", senderId)
                meetingRequests[senderId] = nil
                lib.notify({
                    title = 'Meeting',
                    description = 'You have accepted the meeting with ' .. senderName,
                    type = 'success'
                })
                return
            elseif IsControlJustPressed(0, 73) then
                TriggerServerEvent("nametags:denyMeeting", senderId)
                meetingRequests[senderId] = nil
                lib.notify({
                    title = 'Meeting',
                    description = 'You have denied the meeting with ' .. senderName,
                    type = 'error'
                })
                return
            end
            Wait(100)
        end
        
        if meetingRequests[senderId] then
            TriggerServerEvent("nametags:denyMeeting", senderId)
            meetingRequests[senderId] = nil
            lib.notify({
                title = 'Meeting',
                description = 'Meeting request from ' .. senderName .. ' has timed out',
                type = 'warning'
            })
        end
    end)
end)

RegisterNetEvent("nametags:meetingAccepted")
AddEventHandler("nametags:meetingAccepted", function(targetId, targetName)
    metPlayers[targetId] = true
    lib.notify({
        title = 'Meeting',
        description = 'Meeting accepted! You have met ' .. targetName,
        type = 'success'
    })
end)

RegisterNetEvent("nametags:meetingDenied")
AddEventHandler("nametags:meetingDenied", function(targetId, targetName)
    lib.notify({
        title = 'Meeting',
        description = 'Meeting with ' .. targetName .. ' was denied',
        type = 'error'
    })
end)

AddEventHandler('gameEventTriggered', function(eventName, data)
    if eventName == 'CEventNetworkEntityDamage' then
        local victim = data[1]
        local attacker = data[2]
        
        if IsEntityAPed(victim) and victim == PlayerPedId() then
            TriggerServerEvent("syncDamageState", true)
        end
    end
end)

RegisterNetEvent("updateDamageState")
AddEventHandler("updateDamageState", function(serverId, isDamaged)
    if streamedPlayers[serverId] then
        streamedPlayers[serverId].isDamaged = isDamaged
        if isDamaged then
            streamedPlayers[serverId].damageTimer = GetGameTimer()
        end
    end
end)

function playerStreamer()
    while namesVisible do
        streamedPlayers = {}
        localPed = PlayerPedId()

        local localCoords <const> = GetEntityCoords(localPed)
        local localId <const> = PlayerId()

        for _, player in pairs(GetActivePlayers()) do
            local playerPed <const> = GetPlayerPed(player)

            if (player == localId and myName) or (player ~= localId) then
                if DoesEntityExist(playerPed) and HasEntityClearLosToEntity(localPed, playerPed, 17) and IsEntityVisible(playerPed) then
                    local playerCoords = GetEntityCoords(playerPed)
                    if IsSphereVisible(playerCoords, 0.0099999998) then
                        local distance <const> = #(localCoords - playerCoords)

                        local serverId <const> = tonumber(GetPlayerServerId(player))
                        if serverId and distance <= STREAM_DISTANCE then
                            local playerName = (playerNames[serverId] or GetPlayerName(player))
                            local displayName = playerName
                            
                            if string.find(playerName, "^MASKED_") then
                                displayName = "Unknown"
                            elseif not metPlayers[serverId] and serverId ~= GetPlayerServerId(PlayerId()) then
                                displayName = "Unknown"
                            end
                            
                            local label = displayName .. " [" .. serverId .. "]"

                            local rawHeight = playerHeights[serverId] or "5'8\""
                            local heightText = convertHeightToFeetInches(rawHeight)
                            
                            local rawAge = playerAges[serverId] or 25
                            local age = formatPlayerAge(rawAge)
                            
                            streamedPlayers[serverId] = {
                                playerId = player,
                                ped = playerPed,
                                label = label,
                                age = age,
                                height = heightText,
                                isDamaged = streamedPlayers[serverId] and streamedPlayers[serverId].isDamaged or false,
                                damageTimer = streamedPlayers[serverId] and streamedPlayers[serverId].damageTimer or 0,
                            }
                        end
                    end
                end
            end
        end

        if next(streamedPlayers) and not nameThread then
            CreateThread(drawNames)
        end

        Wait(500)
    end

    streamedPlayers = {}
end
CreateThread(playerStreamer)

function drawNames()
    nameThread = true

    while next(streamedPlayers) do
        local myCoords <const> = GetEntityCoords(localPed)
        local cameraMode = getCameraPerspective() -- Get once per frame

        for serverId, playerData in pairs(streamedPlayers) do
            local coords <const> = getNametagPosition(playerData.ped, cameraMode)
            local dist <const> = #(coords - myCoords)
            local scale <const> = 1 - dist / STREAM_DISTANCE

            if scale > 0 then
                local labelColor = { 255, 255, 255 }
                
                if markedPlayers[serverId] then
                    labelColor = { 255, 0, 0 }
                elseif friendPlayers[serverId] then
                    labelColor = { 0, 0, 255 }
                elseif playerData.isDamaged then
                    labelColor = { 255, 0, 0 }

                    if GetGameTimer() - playerData.damageTimer > 3000 then
                        playerData.isDamaged = false
                        TriggerServerEvent("syncDamageState", false)
                    end
                end

                local firstLineSpacing
                if cameraMode == 0 then
                    firstLineSpacing = -0.11
                elseif cameraMode == 1 then
                    firstLineSpacing = -0.05
                elseif cameraMode == 2 then
                    firstLineSpacing = -0.02
                elseif cameraMode == 3 then
                    firstLineSpacing = -0.10
                else
                    firstLineSpacing = -0.10
                end
                
                DrawText3D(coords + vector3(0, 0, firstLineSpacing), {
                    { text = playerData.label, color = labelColor },
                }, scale, 200 * scale)
                
                local secondLineText = playerData.age .. " | " .. playerData.height
                local lineSpacing
                if cameraMode == 1 then
                    lineSpacing = -0.15
                elseif cameraMode == 2 then
                    lineSpacing = -0.15
                else
                    lineSpacing = -0.15
                end
                DrawText3D(coords + vector3(0, 0, lineSpacing), {
                    { text = secondLineText, color = { 200, 200, 200 }, scale = 0.4 },
                }, scale, 200 * scale)
            end
        end

        Wait(0)
    end

    nameThread = false
end


function setMyNameVisible(state)
    myName = state
end
exports("setMyNameVisible", setMyNameVisible)

function getMyNameVisible()
    return myName
end
exports("getMyNameVisible", getMyNameVisible)

function setNamesVisible(state)
    namesVisible = state
    if namesVisible and not nameThread then
        CreateThread(playerStreamer)
    end
end
exports("setNamesVisible", setNamesVisible)

exports("isNamesVisible", function()
    return namesVisible
end)

function IsPedWearingMask(ped)
    local maskIndex = GetPedDrawableVariation(ped, 1)
    return maskIndex > 0
end

function cleanupMeetingRequests()
    local currentTime = GetGameTimer()
    for senderId, request in pairs(meetingRequests) do
        if currentTime - request.time > 15000 then
            meetingRequests[senderId] = nil
        end
    end
end

CreateThread(function()
    while true do
        Wait(30000)
        cleanupMeetingRequests()
    end
end)
