local playerNames = {}
local playerHeights = {}
local playerAges = {}
local maskData = {} -- Integration with prodigy-chat maskname system

-- Player marking and friend system storage
local markedPlayers = {} -- [playerId] = { [targetId] = true }
local friendPlayers = {} -- [playerId] = { [targetId] = true }
local metPlayers = {} -- [playerId] = { [targetId] = true }
local pendingMeetings = {} -- [targetId] = { senderId, senderName, time }

CreateThread(function()
	-- Add height column if it doesn't exist
	local heightResult = MySQL.query.await("SHOW COLUMNS FROM `users` LIKE 'height'")
	if not heightResult or #heightResult <= 0 then
		MySQL.query([[
      ALTER TABLE `users`
      ADD COLUMN `height` VARCHAR(50) NULL DEFAULT '5\'8"'
    ]])
	end
	
	-- Add age column if it doesn't exist
	local ageResult = MySQL.query.await("SHOW COLUMNS FROM `users` LIKE 'age'")
	if not ageResult or #ageResult <= 0 then
		MySQL.query([[
      ALTER TABLE `users`
      ADD COLUMN `age` INT NULL DEFAULT 25
    ]])
	end

	for _, player in pairs(GetPlayers()) do
		local xPlayer = ESX.GetPlayerFromId(player)
		if xPlayer then
			playerNames[tonumber(player)] = xPlayer.getName()
		end
	end
end)


function getPlayerHeight(player)
	local xPlayer = ESX.GetPlayerFromId(player)
	if not xPlayer then
		return "5'8\""
	end

	local result = MySQL.query.await("SELECT height FROM users WHERE identifier = ?", { xPlayer.identifier })
	return (result and #result > 0) and result[1].height or "5'8\""
end
exports("getPlayerHeight", getPlayerHeight)

function getPlayerAge(player)
	local xPlayer = ESX.GetPlayerFromId(player)
	if not xPlayer then
		return 25
	end

	local result = MySQL.query.await("SELECT age FROM users WHERE identifier = ?", { xPlayer.identifier })
	if result and #result > 0 and result[1].age then
		return result[1].age
	else
		return 25
	end
end
exports("getPlayerAge", getPlayerAge)

function getPlayerMaskedName(player)
	-- First try to get from local maskData
	for k, v in pairs(maskData) do
		if v.source == player and v.server_maskedNameEnabled and v.maskName then
			return v.maskName
		end
	end
	
	-- Try to get mask data directly from prodigy-chat's global table
	if GetResourceState("prodigy-chat") == "started" then
		local success, chatMaskData = pcall(function()
			-- Try to access prodigy-chat's global maskData table
			return exports["prodigy-chat"]:getMaskData()
		end)
		
		if success and chatMaskData then
			for k, v in pairs(chatMaskData) do
				if v.source == player and v.server_maskedNameEnabled and v.maskName then
					return v.maskName
				end
			end
		end
	end
	
	return nil
end
exports("getPlayerMaskedName", getPlayerMaskedName)

RegisterNetEvent("requestPlayerNames", function()
	local xPlayer = ESX.GetPlayerFromId(source)
	local playerName = xPlayer.getName()
	
	-- Sync mask data from prodigy-chat before checking
	syncMaskDataFromChat()
	
	-- Check if player is masked
	local maskedName = getPlayerMaskedName(source)
	if maskedName then
		playerName = maskedName
	end
	
	playerNames[source] = playerName
	
	if not playerHeights[source] then
		playerHeights[source] = getPlayerHeight(source)
	end
	if not playerAges[source] then
		playerAges[source] = getPlayerAge(source)
	end

	TriggerClientEvent("receivePlayerNames", -1, playerNames, playerHeights, playerAges)
end)

CreateThread(function()
	Wait(1000)

	for _, xPlayer in pairs(ESX.GetExtendedPlayers()) do
		local playerName = xPlayer.getName()
		
		-- Check if player is masked
		local maskedName = getPlayerMaskedName(xPlayer.source)
		if maskedName then
			playerName = maskedName
		end
		
		playerNames[xPlayer.source] = playerName

		if not playerHeights[xPlayer.source] then
			playerHeights[xPlayer.source] = getPlayerHeight(xPlayer.source)
		end
		if not playerAges[xPlayer.source] then
			playerAges[xPlayer.source] = getPlayerAge(xPlayer.source)
		end
	end

	TriggerClientEvent("receivePlayerNames", -1, playerNames, playerHeights, playerAges)
end)

AddEventHandler("esx:playerLoaded", function(player, xPlayer)
	local playerName = xPlayer.getName()
	
	-- Check if player is masked
	local maskedName = getPlayerMaskedName(player)
	if maskedName then
		playerName = maskedName
	end
	
	playerNames[player] = playerName

	if not playerHeights[player] then
		playerHeights[player] = getPlayerHeight(player)
	end
	if not playerAges[player] then
		playerAges[player] = getPlayerAge(player)
	end

	TriggerClientEvent("receivePlayerNames", -1, playerNames, playerHeights, playerAges)
end)


RegisterNetEvent("syncDamageState")
AddEventHandler("syncDamageState", function(damaged)
    local source = source
    TriggerClientEvent("updateDamageState", -1, source, damaged)
end)

-- Player marking system
RegisterNetEvent("nametags:markPlayer")
AddEventHandler("nametags:markPlayer", function(targetId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local xTarget = ESX.GetPlayerFromId(targetId)
    
    if not xPlayer or not xTarget then
        return
    end
    
    -- Prevent marking yourself
    if source == targetId then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Nametags',
            description = 'You cannot mark yourself',
            type = 'error'
        })
        return
    end
    
    if not markedPlayers[source] then
        markedPlayers[source] = {}
    end
    
    markedPlayers[source][targetId] = true
    
    -- Remove from friends if they were friends
    if friendPlayers[source] and friendPlayers[source][targetId] then
        friendPlayers[source][targetId] = nil
    end
    
    -- Update client data
    TriggerClientEvent("nametags:updateMarkedPlayers", source, markedPlayers[source], friendPlayers[source], metPlayers[source])
    
    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Nametags',
        description = 'You have marked player ' .. targetId .. ' (' .. xTarget.getName() .. ')',
        type = 'error'
    })
end)

RegisterNetEvent("nametags:unmarkPlayer")
AddEventHandler("nametags:unmarkPlayer", function(targetId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local xTarget = ESX.GetPlayerFromId(targetId)
    
    if not xPlayer or not xTarget then
        return
    end
    
    -- Prevent unmarking yourself
    if source == targetId then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Nametags',
            description = 'You cannot unmark yourself',
            type = 'error'
        })
        return
    end
    
    if markedPlayers[source] then
        markedPlayers[source][targetId] = nil
    end
    
    -- Update client data
    TriggerClientEvent("nametags:updateMarkedPlayers", source, markedPlayers[source], friendPlayers[source], metPlayers[source])
    
    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Nametags',
        description = 'You have unmarked player ' .. targetId .. ' (' .. xTarget.getName() .. ')',
        type = 'success'
    })
end)

-- Friend system
RegisterNetEvent("nametags:friendPlayer")
AddEventHandler("nametags:friendPlayer", function(targetId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local xTarget = ESX.GetPlayerFromId(targetId)
    
    if not xPlayer or not xTarget then
        return
    end
    
    -- Prevent friending yourself
    if source == targetId then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Nametags',
            description = 'You cannot friend yourself',
            type = 'error'
        })
        return
    end
    
    if not friendPlayers[source] then
        friendPlayers[source] = {}
    end
    
    friendPlayers[source][targetId] = true
    
    -- Remove from marked if they were marked
    if markedPlayers[source] and markedPlayers[source][targetId] then
        markedPlayers[source][targetId] = nil
    end
    
    -- Update client data
    TriggerClientEvent("nametags:updateMarkedPlayers", source, markedPlayers[source], friendPlayers[source], metPlayers[source])
    
    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Nametags',
        description = 'You have added player ' .. targetId .. ' (' .. xTarget.getName() .. ') as a friend',
        type = 'info'
    })
end)

RegisterNetEvent("nametags:unfriendPlayer")
AddEventHandler("nametags:unfriendPlayer", function(targetId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local xTarget = ESX.GetPlayerFromId(targetId)
    
    if not xPlayer or not xTarget then
        return
    end
    
    -- Prevent unfriending yourself
    if source == targetId then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Nametags',
            description = 'You cannot unfriend yourself',
            type = 'error'
        })
        return
    end
    
    if friendPlayers[source] then
        friendPlayers[source][targetId] = nil
    end
    
    -- Update client data
    TriggerClientEvent("nametags:updateMarkedPlayers", source, markedPlayers[source], friendPlayers[source], metPlayers[source])
    
    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Nametags',
        description = 'You have removed player ' .. targetId .. ' (' .. xTarget.getName() .. ') from friends',
        type = 'warning'
    })
end)

-- Meeting system
RegisterNetEvent("nametags:requestMeeting")
AddEventHandler("nametags:requestMeeting", function(targetId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local xTarget = ESX.GetPlayerFromId(targetId)
    
    if not xPlayer or not xTarget then
        return
    end
    
    if source == targetId then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Nametags',
            description = 'You cannot request a meeting with yourself',
            type = 'error'
        })
        return
    end
    
    -- Check if there's already a pending meeting
    if pendingMeetings[targetId] then
        TriggerClientEvent('ox_lib:notify', source, {
            title = 'Nametags',
            description = 'This player already has a pending meeting request',
            type = 'error'
        })
        return
    end
    
    -- Store pending meeting
    pendingMeetings[targetId] = {
        senderId = source,
        senderName = xPlayer.getName(),
        time = GetGameTimer()
    }
    
    -- Send meeting request to target
    print("Sending meeting request from " .. xPlayer.getName() .. " to " .. xTarget.getName())
    TriggerClientEvent("nametags:meetingRequest", targetId, source, xPlayer.getName())
    
    TriggerClientEvent('ox_lib:notify', source, {
        title = 'Nametags',
        description = 'Meeting request sent to ' .. xTarget.getName(),
        type = 'success'
    })
end)

RegisterNetEvent("nametags:acceptMeeting")
AddEventHandler("nametags:acceptMeeting", function(senderId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local xSender = ESX.GetPlayerFromId(senderId)
    
    if not xPlayer or not xSender then
        return
    end
    
    -- Check if there's a pending meeting
    if not pendingMeetings[source] or pendingMeetings[source].senderId ~= senderId then
        return
    end
    
    -- Add to met players for both sides using KVP
    if not metPlayers[source] then
        metPlayers[source] = {}
    end
    if not metPlayers[senderId] then
        metPlayers[senderId] = {}
    end
    
    metPlayers[source][senderId] = true
    metPlayers[senderId][source] = true
    
    -- Save to KVP for persistence
    local sourceKvp = json.encode(metPlayers[source])
    local senderKvp = json.encode(metPlayers[senderId])
    
    SetResourceKvp("nametags_met_" .. source, sourceKvp)
    SetResourceKvp("nametags_met_" .. senderId, senderKvp)
    
    -- Clear pending meeting
    pendingMeetings[source] = nil
    
    -- Notify both players
    TriggerClientEvent("nametags:meetingAccepted", source, senderId, xSender.getName())
    TriggerClientEvent("nametags:meetingAccepted", senderId, source, xPlayer.getName())
    
    -- Update client data for both players
    TriggerClientEvent("nametags:updateMarkedPlayers", source, markedPlayers[source], friendPlayers[source], metPlayers[source])
    TriggerClientEvent("nametags:updateMarkedPlayers", senderId, markedPlayers[senderId], friendPlayers[senderId], metPlayers[senderId])
end)

RegisterNetEvent("nametags:denyMeeting")
AddEventHandler("nametags:denyMeeting", function(senderId)
    local source = source
    local xPlayer = ESX.GetPlayerFromId(source)
    local xSender = ESX.GetPlayerFromId(senderId)
    
    if not xPlayer or not xSender then
        return
    end
    
    -- Check if there's a pending meeting
    if not pendingMeetings[source] or pendingMeetings[source].senderId ~= senderId then
        return
    end
    
    -- Clear pending meeting
    pendingMeetings[source] = nil
    
    -- Notify both players
    TriggerClientEvent("nametags:meetingDenied", source, senderId, xSender.getName())
    TriggerClientEvent("nametags:meetingDenied", senderId, source, xPlayer.getName())
end)

-- Cleanup function for player data when they disconnect
AddEventHandler("esx:playerDropped", function(player)
    -- Save met players to KVP before cleanup
    if metPlayers[player] then
        local kvpData = json.encode(metPlayers[player])
        SetResourceKvp("nametags_met_" .. player, kvpData)
    end
    
    -- Clean up player data
    playerNames[player] = nil
    playerHeights[player] = nil
    playerAges[player] = nil
    markedPlayers[player] = nil
    friendPlayers[player] = nil
    metPlayers[player] = nil
    pendingMeetings[player] = nil
    
    -- Clean up mask data
    for k, v in pairs(maskData) do
        if v.source == player then
            table.remove(maskData, k)
            break
        end
    end
    
    -- Clean up references to this player in other players' data
    for otherPlayer, data in pairs(markedPlayers) do
        if data[player] then
            data[player] = nil
        end
    end
    
    for otherPlayer, data in pairs(friendPlayers) do
        if data[player] then
            data[player] = nil
        end
    end
    
    for otherPlayer, data in pairs(metPlayers) do
        if data[player] then
            data[player] = nil
        end
    end
end)

-- Function to load met players from KVP
function loadMetPlayersFromKvp(playerId)
    local kvpData = GetResourceKvpString("nametags_met_" .. playerId)
    if kvpData then
        local success, metData = pcall(json.decode, kvpData)
        if success and metData then
            metPlayers[playerId] = metData
            return true
        end
    end
    return false
end

-- Send player data when they join
AddEventHandler("esx:playerLoaded", function(player, xPlayer)
    local playerName = xPlayer.getName()
    
    -- Check if player is masked
    local maskedName = getPlayerMaskedName(player)
    if maskedName then
        playerName = maskedName
    end
    
    playerNames[player] = playerName

    if not playerHeights[player] then
        playerHeights[player] = getPlayerHeight(player)
    end
    if not playerAges[player] then
        playerAges[player] = getPlayerAge(player)
    end

    -- Load met players from KVP
    if not loadMetPlayersFromKvp(player) then
        metPlayers[player] = {}
    end

    TriggerClientEvent("receivePlayerNames", -1, playerNames, playerHeights, playerAges)
    
    -- Send marking/friend data to the player
    Wait(1000) -- Small delay to ensure client is ready
    TriggerClientEvent("nametags:updateMarkedPlayers", player, markedPlayers[player] or {}, friendPlayers[player] or {}, metPlayers[player] or {})
end)

-- Integration with prodigy-chat maskname system
-- Listen for mask state changes from prodigy-chat
RegisterNetEvent("prodigy-chat:updateMaskState")
AddEventHandler("prodigy-chat:updateMaskState", function(isMasked)
    local source = source
    print("DEBUG: Received prodigy-chat:updateMaskState for player " .. source .. ", isMasked: " .. tostring(isMasked))
    
    if isMasked then
        -- Get the mask name from prodigy-chat's maskData
        local maskName = getPlayerMaskedName(source)
        if maskName then
            playerNames[source] = maskName
            print("DEBUG: Set player " .. source .. " name to masked: " .. maskName)
        end
    else
        -- Restore original player name
        local xPlayer = ESX.GetPlayerFromId(source)
        if xPlayer then
            playerNames[source] = xPlayer.getName()
            print("DEBUG: Set player " .. source .. " name to real: " .. xPlayer.getName())
        end
    end
    
    -- Update all clients with new name data
    TriggerClientEvent("receivePlayerNames", -1, playerNames, playerHeights, playerAges)
end)

-- Listen for direct mask name changes from prodigy-chat
RegisterNetEvent("prodigy-chat:maskStateChanged")
AddEventHandler("prodigy-chat:maskStateChanged", function(playerId, isMasked, maskName)
    if isMasked and maskName then
        -- Update mask data
        local found = false
        for k, v in pairs(maskData) do
            if v.source == playerId then
                v.maskName = maskName
                v.server_maskedNameEnabled = true
                found = true
                break
            end
        end
        
        if not found then
            table.insert(maskData, { source = playerId, maskName = maskName, server_maskedNameEnabled = true })
        end
        
        -- Update player name
        playerNames[playerId] = maskName
    else
        -- Remove mask data
        for k, v in pairs(maskData) do
            if v.source == playerId then
                v.server_maskedNameEnabled = false
                break
            end
        end
        
        -- Restore original player name
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            playerNames[playerId] = xPlayer.getName()
        end
    end
    
    -- Update all clients with new name data
    TriggerClientEvent("receivePlayerNames", -1, playerNames, playerHeights, playerAges)
end)

-- Listen for direct mask state changes from prodigy-chat
RegisterNetEvent("nametags:maskStateChanged")
AddEventHandler("nametags:maskStateChanged", function(playerId, isMasked, maskName)
    if isMasked and maskName then
        -- Update mask data
        local found = false
        for k, v in pairs(maskData) do
            if v.source == playerId then
                v.maskName = maskName
                v.server_maskedNameEnabled = true
                found = true
                break
            end
        end
        
        if not found then
            table.insert(maskData, { source = playerId, maskName = maskName, server_maskedNameEnabled = true })
        end
        
        -- Update player name
        playerNames[playerId] = maskName
    else
        -- Remove mask data
        for k, v in pairs(maskData) do
            if v.source == playerId then
                v.server_maskedNameEnabled = false
                break
            end
        end
        
        -- Restore original player name
        local xPlayer = ESX.GetPlayerFromId(playerId)
        if xPlayer then
            playerNames[playerId] = xPlayer.getName()
        end
    end
    
    -- Update all clients with new name data
    TriggerClientEvent("receivePlayerNames", -1, playerNames, playerHeights, playerAges)
end)

-- Function to sync mask data from prodigy-chat
function syncMaskDataFromChat()
    -- Since prodigy-chat doesn't have exports, we'll rely on events
    -- This function is kept for compatibility but doesn't do anything
end

-- Initial sync with prodigy-chat mask data on startup
CreateThread(function()
    Wait(15000) -- Wait 15 seconds for prodigy-chat to fully load
    syncMaskDataFromChat()
end)

-- Periodic sync to keep mask data updated
CreateThread(function()
    Wait(20000) -- Wait 20 seconds for everything to load
    while true do
        Wait(10000) -- Check every 10 seconds
        syncMaskDataFromChat()
    end
end)