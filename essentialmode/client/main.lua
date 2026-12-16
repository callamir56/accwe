local Keys = {
	["ESC"] = 322, ["F1"] = 288, ["F2"] = 289, ["F3"] = 170, ["F5"] = 166, ["F6"] = 167, ["F7"] = 168, ["F8"] = 169, ["F9"] = 56, ["F10"] = 57,
	["~"] = 243, ["1"] = 157, ["2"] = 158, ["3"] = 160, ["4"] = 164, ["5"] = 165, ["6"] = 159, ["7"] = 161, ["8"] = 162, ["9"] = 163, ["-"] = 84, ["="] = 83, ["BACKSPACE"] = 177,
	["TAB"] = 37, ["Q"] = 44, ["W"] = 32, ["E"] = 38, ["R"] = 45, ["T"] = 245, ["Y"] = 246, ["U"] = 303, ["P"] = 199, ["["] = 39, ["]"] = 40, ["ENTER"] = 18,
	["CAPS"] = 137, ["A"] = 34, ["S"] = 8, ["D"] = 9, ["F"] = 23, ["G"] = 47, ["H"] = 74, ["K"] = 311, ["L"] = 182,
	["LEFTSHIFT"] = 21, ["Z"] = 20, ["X"] = 73, ["C"] = 26, ["V"] = 0, ["B"] = 29, ["N"] = 249, ["M"] = 244, [","] = 82, ["."] = 81,
	["LEFTCTRL"] = 36, ["LEFTALT"] = 19, ["SPACE"] = 22, ["RIGHTCTRL"] = 70,
	["HOME"] = 213, ["PAGEUP"] = 10, ["PAGEDOWN"] = 11, ["DELETE"] = 178,
	["LEFT"] = 174, ["RIGHT"] = 175, ["TOP"] = 27, ["DOWN"] = 173,
	["NENTER"] = 201, ["N4"] = 108, ["N5"] = 60, ["N6"] = 107, ["N+"] = 96, ["N-"] = 97, ["N7"] = 117, ["N8"] = 61, ["N9"] = 118
}
local LoadoutLoaded = false
local IsPaused      = false
local PlayerSpawned = false
local LastLoadout   = {}
local Pickups       = {}
local isDead        = false
local UpdatePos		= true
local adminTalk, activencz 	= false, false
local states = {}
states.frozen = false
states.frozenPos = nil

local inPaintBall = false

AddEventHandler('esx_paintball:inPaintBall', function(state)
	inPaintBall = state
end)

Citizen.CreateThread(function()
	while true do
		Citizen.Wait(0)

		if NetworkIsSessionStarted() then
			TriggerServerEvent('fristJoinCheck')
			return
		end
	end
end)

-- Keep the server-side position fresh, but never send the loading-screen spawn
-- before the character data has arrived. Re-sending also recovers from transient
-- event loss and keeps the last saved location current if the client disconnects.
Citizen.CreateThread(function()
	while true do
		Citizen.Wait(5000)
		if ESX.PlayerLoaded and PlayerSpawned and UpdatePos then
			local ped = PlayerPedId()
			if DoesEntityExist(ped) and not IsEntityDead(ped) then
				local pos = GetEntityCoords(ped)
				TriggerServerEvent('updatePositions', pos.x, pos.y, pos.z, GetEntityHeading(ped))
			end
		end
	end
end)

Citizen.CreateThread(function()
	for i = 0,255 do
		if NetworkIsPlayerActive(i) then
			SetCanAttackFriendly(GetPlayerPed(i), true, true)
			NetworkSetFriendlyFireOption(true)
		end
	end
end)

function SetVehicleMaxMods(vehicle, turbo)
	local props = {}
		if turbo then
			props = {
				modEngine       =   3,
				modBrakes       =   2,
				windowTint      =   1,
				modArmor        =   4,
				modTransmission =   2,
				modSuspension   =   -1,
				modTurbo        =   true,
			}
		else
			props = {
				modEngine       =   3,
				modBrakes       =   2,
				windowTint      =   1,
				modArmor        =   4,
				modTransmission =   2,
				modSuspension   =   -1,
				modTurbo        =   false,
			}
		end
		ESX.Game.SetVehicleProperties(vehicle, props)
end


local myDecorators = {}

RegisterNetEvent("es:setPlayerDecorator")
AddEventHandler("es:setPlayerDecorator", function(key, value, doNow)
	myDecorators[key] = value
	DecorRegister(key, 3)

	if(doNow)then
		DecorSetInt(PlayerPedId(), key, value)
	end
end)

local enableNative = {}

local firstSpawn = true
AddEventHandler("playerSpawned", function()
	for k,v in pairs(myDecorators)do
		DecorSetInt(PlayerPedId(), k, v)
	end

	if enableNative[1] then
		N_0xc2d15bef167e27bc()
		SetPlayerCashChange(1, 0)
		Citizen.InvokeNative(0x170F541E1CADD1DE, true)
		SetPlayerCashChange(-1, 0)
	end

	if enableNative[2] then
		SetMultiplayerBankCash()
		Citizen.InvokeNative(0x170F541E1CADD1DE, true)
		SetPlayerCashChange(0, 1)
		SetPlayerCashChange(0, -1)
	end

	while not ESX.PlayerLoaded do
		Citizen.Wait(1)
	end

	local playerPed = PlayerPedId()

	if firstSpawn then
		local lastPosition = ESX.PlayerData and ESX.PlayerData.lastPosition
		if type(lastPosition) == 'table'
			and tonumber(lastPosition.x) and tonumber(lastPosition.y) and tonumber(lastPosition.z) then
			local x, y, z = tonumber(lastPosition.x), tonumber(lastPosition.y), tonumber(lastPosition.z)
			if x == x and y == y and z == z
				and math.abs(x) < 10000 and math.abs(y) < 10000 and z > -1000 and z < 3000 then
				TriggerEvent('es_admin:freezePlayer', true)
				SetEntityCoordsNoOffset(playerPed, x, y, z, false, false, false)
				if tonumber(lastPosition.h) then
					SetEntityHeading(playerPed, tonumber(lastPosition.h) % 360.0)
				end
				RequestCollisionAtCoord(x, y, z)
				local timeout = GetGameTimer() + 5000
				while not HasCollisionLoadedAroundEntity(playerPed) and GetGameTimer() < timeout do
					Citizen.Wait(50)
					RequestCollisionAtCoord(x, y, z)
				end
				TriggerEvent('es_admin:freezePlayer', false)
			end
		end
	end
	firstSpawn = false
	PlayerSpawned = true
	isDead = false

	TriggerServerEvent('playerSpawn')
end)

RegisterNetEvent('esx:playerLoaded')
AddEventHandler('esx:playerLoaded', function(xPlayer)
	ESX.PlayerLoaded = true
	ESX.PlayerData   = xPlayer
	if xPlayer.group == 'vip' then
		Citizen.CreateThread(function()
			while true do
				Citizen.Wait(0)
				local IsPlayerInVehicle = IsPedInAnyVehicle(PlayerPedId(), true)
				if IsControlJustReleased(0, Keys['M']) and not IsPlayerInVehicle then
					OpenPlayerMenu()
				end
			end
		end)
	end
	if xPlayer.ncz then
		TriggerEvent('es:ncz', true)
	end
end)

RegisterNetEvent('es_admin:vehRepair')
AddEventHandler('es_admin:vehRepair', function(veh)
	local vehicle = tonumber(veh)
	if DoesEntityExist(vehicle) then
		SetVehicleFixed(vehicle)
		SetVehicleDirtLevel(vehicle, 0.0)
	end
end)

RegisterNetEvent('addDonationCar')
AddEventHandler('addDonationCar', function(newOwner, plate)
	local vehicle  = GetVehiclePedIsIn(PlayerPedId(-1), false)
	local newPlate
	if plate then
		newPlate = plate
	else
		newPlate = exports.esx_vehicleshop:GeneratePlate()
	end
	local vehicleProps = ESX.Game.GetVehicleProperties(vehicle)
	vehicleProps.plate = newPlate
	SetVehicleNumberPlateText(vehicle, newPlate)
	TriggerServerEvent('esx_vehicleshop:AdminSetVehicleOwnedPlayerId', newOwner, vehicleProps)
end)

RegisterNetEvent('ChangeCarPlate')
AddEventHandler('ChangeCarPlate', function(newPlate)
	local entity   = ESX.Game.GetVehicleInDirection(Config.TargetDistance)
	if entity == 0 then
		entity = GetVehiclePedIsIn(PlayerPedId(-1), false)
	end
	if entity == 0 then
		return
	end
	local vehicleProps = ESX.Game.GetVehicleProperties(entity)
	local oldPlate = vehicleProps.plate
	vehicleProps.plate = newPlate
	SetVehicleNumberPlateText(entity, newPlate)

	TriggerServerEvent('esx_vehicleshop:ChangeVehiclePlate', vehicleProps, oldPlate)
end)

RegisterNetEvent('RemoveCar')
AddEventHandler('RemoveCar', function()
	local entity   = ESX.Game.GetVehicleInDirection(Config.TargetDistance)
	if entity == 0 then
		entity = GetVehiclePedIsIn(PlayerPedId(-1), false)
	end
	if entity == 0 then
		return
	end
	local oldPlate = ESX.Math.Trim(GetVehicleNumberPlateText(entity))

	TriggerServerEvent('esx_vehicleshop:DeleteVehicle', oldPlate)
end)

RegisterNetEvent('addGangCar')
AddEventHandler('addGangCar', function(newOwner, plate)
	local vehicle  = GetVehiclePedIsIn(PlayerPedId(-1), false)
	local newPlate
	if plate then
		newPlate = plate
	else
		newPlate = exports.esx_vehicleshop:GeneratePlate()
	end
	local vehicleProps = ESX.Game.GetVehicleProperties(vehicle)
	vehicleProps.plate = newPlate
	SetVehicleNumberPlateText(vehicle, newPlate)
	TriggerServerEvent('esx_vehicleshop:setVehicleGang', vehicleProps, newOwner)
end)

RegisterNetEvent('es_admin:heal')
AddEventHandler('es_admin:heal', function()
	SetEntityHealth(PlayerPedId(), 200)
end)

RegisterNetEvent('es_admin:kill')
AddEventHandler('es_admin:kill', function()
	SetEntityHealth(PlayerPedId(), 0)
end)

RegisterNetEvent('es_admin:teleportUser')
AddEventHandler('es_admin:teleportUser', function(x, y, z)
	SetEntityCoords(PlayerPedId(), x, y, z)
	states.frozenPos = {x = x, y = y, z = z}
end)

RegisterNetEvent('es_admin:freezePlayer')
AddEventHandler("es_admin:freezePlayer", function(state)
	local player = PlayerId()

	local ped = PlayerPedId()

	states.frozen = state
	states.frozenPos = GetEntityCoords(ped, false)

	if not state then
		if not IsEntityVisible(ped) then
			SetEntityVisible(ped, true)
		end

		if not IsPedInAnyVehicle(ped) then
			SetEntityCollision(ped, true)
		end

		FreezeEntityPosition(ped, false)
		SetPlayerInvincible(player, false)
	else
		SetEntityCollision(ped, false)
		FreezeEntityPosition(ped, true)
		SetPlayerInvincible(player, true)

		if not IsPedFatallyInjured(ped) then
			ClearPedTasksImmediately(ped)
		end
	end
end)

RegisterNetEvent('moneyUpdate')
AddEventHandler('moneyUpdate', function(m)
	ESX.PlayerData.money = m
end)

RegisterNetEvent('es:addedBank')
AddEventHandler('es:addedBank', function(m)
	Citizen.InvokeNative(0x170F541E1CADD1DE, true)
	SetPlayerCashChange(0, math.floor(m))
end)

RegisterNetEvent('es:removedBank')
AddEventHandler('es:removedBank', function(m)
	Citizen.InvokeNative(0x170F541E1CADD1DE, true)
	SetPlayerCashChange(0, -math.floor(m))
end)

AddEventHandler('esx:onPlayerDeath', function()
	isDead = true
end)

AddEventHandler('skinchanger:loadDefaultModel', function()
	LoadoutLoaded = false
end)

AddEventHandler('skinchanger:modelLoaded', function()
	while not ESX.PlayerLoaded do
		Citizen.Wait(1000)
	end

	TriggerEvent('esx:restoreLoadout')
end)

AddEventHandler('esx:restoreLoadout', function()	
	Citizen.Wait(2000)

	LoadoutLoaded = true
	local playerPed = PlayerPedId()
	local ammoTypes = {}

	RemoveAllPedWeapons(playerPed, true)

	for i=1, #ESX.PlayerData.loadout, 1 do
		local weaponName = ESX.PlayerData.loadout[i].name
		local weaponHash = GetHashKey(weaponName)

		GiveWeaponToPed(playerPed, weaponHash, 0, false, false)
		local ammoType = GetPedAmmoTypeFromWeapon(playerPed, weaponHash)

		for j=1, #ESX.PlayerData.loadout[i].components, 1 do
			local weaponComponent = ESX.PlayerData.loadout[i].components[j]
			local componentHash = ESX.GetWeaponComponent(weaponName, weaponComponent).hash

			GiveWeaponComponentToPed(playerPed, weaponHash, componentHash)
		end

		if not ammoTypes[ammoType] then
			AddAmmoToPed(playerPed, weaponHash, ESX.PlayerData.loadout[i].ammo)
			ammoTypes[ammoType] = true
		end
	end

	LoadoutLoaded = true
end)


RegisterNetEvent('esx:addInventoryItem')
AddEventHandler('esx:addInventoryItem', function(item, count)
	local found = false
	for i=1, #ESX.PlayerData.inventory, 1 do
		if ESX.PlayerData.inventory[i].name == item.name then
			ESX.PlayerData.inventory[i] = item
			found = true
			break
		end
	end

	if not found then
		table.insert(ESX.PlayerData.inventory, item)
	end

	ESX.UI.ShowInventoryItemNotification(true, item, count)

	if ESX.UI.Menu.IsOpen('default', 'es_extended', 'inventory') then
		ESX.ShowInventory()
	end
end)

RegisterNetEvent('esx:removeInventoryItem')
AddEventHandler('esx:removeInventoryItem', function(item, count)
	for i=1, #ESX.PlayerData.inventory, 1 do
		if ESX.PlayerData.inventory[i].name == item.name then
			if item.count ~= nil and item.count > 0 then
				ESX.PlayerData.inventory[i] = item
			else
				table.remove(ESX.PlayerData.inventory, i)
			end
			break
		end
	end

	ESX.UI.ShowInventoryItemNotification(false, item, count)

	if ESX.UI.Menu.IsOpen('default', 'es_extended', 'inventory') then
		ESX.ShowInventory()
	end
end)

RegisterNetEvent('esx:setJob')
AddEventHandler('esx:setJob', function(job)
	ESX.PlayerData.job = job
end)

RegisterNetEvent('esx:addWeapon')
AddEventHandler('esx:addWeapon', function(weaponName, ammo)
	local playerPed  = PlayerPedId()
	local weaponHash = GetHashKey(weaponName)
	GiveWeaponToPed(playerPed, weaponHash, ammo, false, false)
end)

RegisterNetEvent('esx:addWeaponComponent')
AddEventHandler('esx:addWeaponComponent', function(weaponName, weaponComponent)
	local playerPed  = PlayerPedId()
	local weaponHash = GetHashKey(weaponName)
	local componentHash = ESX.GetWeaponComponent(weaponName, weaponComponent).hash

	GiveWeaponComponentToPed(playerPed, weaponHash, componentHash)
end)

RegisterNetEvent('esx:removeWeapon')
AddEventHandler('esx:removeWeapon', function(weaponName, ammo)
	local playerPed  = PlayerPedId()
	local weaponHash = GetHashKey(weaponName)

	if ammo then
		local pedAmmo = GetAmmoInPedWeapon(playerPed, weaponHash)
		local finalAmmo = math.floor(pedAmmo - ammo)
		SetPedAmmo(playerPed, weaponHash, finalAmmo)
	else
		SetPedAmmo(playerPed, weaponHash, 0) -- remove leftover ammo
	end

	RemoveWeaponFromPed(playerPed, weaponHash)
end)

RegisterNetEvent('esx:removeWeaponComponent')
AddEventHandler('esx:removeWeaponComponent', function(weaponName, weaponComponent)
	local playerPed  = PlayerPedId()
	local weaponHash = GetHashKey(weaponName)
	local componentHash = ESX.GetWeaponComponent(weaponName, weaponComponent).hash

	RemoveWeaponComponentFromPed(playerPed, weaponHash, componentHash)
end)

RegisterNetEvent('esx:teleport')
AddEventHandler('esx:teleport', function(pos)
	pos.x = pos.x + 0.0
	pos.y = pos.y + 0.0
	pos.z = pos.z + 0.0

	RequestCollisionAtCoord(pos.x, pos.y, pos.z)

	while not HasCollisionLoadedAroundEntity(PlayerPedId()) do
		RequestCollisionAtCoord(pos.x, pos.y, pos.z)
		Citizen.Wait(1)
	end

	SetEntityCoords(PlayerPedId(), pos.x, pos.y, pos.z)
end)

RegisterNetEvent('esx:loadIPL')
AddEventHandler('esx:loadIPL', function(name)
	Citizen.CreateThread(function()
		LoadMpDlcMaps()
		EnableMpDlcMaps(true)
		RequestIpl(name)
	end)
end)

RegisterNetEvent('esx:unloadIPL')
AddEventHandler('esx:unloadIPL', function(name)
	Citizen.CreateThread(function()
		RemoveIpl(name)
	end)
end)

RegisterNetEvent('esx:playAnim')
AddEventHandler('esx:playAnim', function(dict, anim)
	Citizen.CreateThread(function()
		local playerPed = PlayerPedId()
		RequestAnimDict(dict)

		while not HasAnimDictLoaded(dict) do
			Citizen.Wait(1)
		end

		TaskPlayAnim(playerPed, dict, anim, 1.0, -1.0, 20000, 0, 1, true, true, true)
	end)
end)

RegisterNetEvent('esx:playEmote')
AddEventHandler('esx:playEmote', function(emote)
	Citizen.CreateThread(function()

		local playerPed = PlayerPedId()

		TaskStartScenarioInPlace(playerPed, emote, 0, false);
		Citizen.Wait(20000)
		ClearPedTasks(playerPed)

	end)
end)

RegisterNetEvent('esx:spawnVehicle')
AddEventHandler('esx:spawnVehicle', function(model)
	local playerPed = PlayerPedId()
	local coords    = GetEntityCoords(playerPed)

	ESX.Game.SpawnVehicle(model, coords, 90.0, function(vehicle)
		TaskWarpPedIntoVehicle(playerPed,  vehicle, -1)
	end)
end)

RegisterNetEvent('esx:spawnObject')
AddEventHandler('esx:spawnObject', function(model)
	local playerPed = PlayerPedId()
	local coords    = GetEntityCoords(playerPed)
	local forward   = GetEntityForwardVector(playerPed)
	local x, y, z   = table.unpack(coords + forward * 1.0)

	ESX.Game.SpawnObject(model, {
		x = x,
		y = y,
		z = z
	}, function(obj)
		SetEntityHeading(obj, GetEntityHeading(playerPed))
		PlaceObjectOnGroundProperly(obj)
	end)
end)

RegisterNetEvent('esx:pickup')
AddEventHandler('esx:pickup', function(id, label, model, player, coords)
	local ped     = GetPlayerPed(GetPlayerFromServerId(player))
	local forward = GetEntityForwardVector(ped)
	local x, y, z = table.unpack(coords + forward * 0.5)
	ESX.Game.SpawnLocalObject(model, {
		x = x,
		y = y,
		z = z
	}, function(obj)
		SetEntityHeading(obj, GetEntityHeading(ped))
		PlaceObjectOnGroundProperly(obj)
		SetEntityAsMissionEntity(obj, true, false)
		if Lentgh() == 0 then
			PickiUp()
		end
		Pickups[id] = {
			id = id,
			obj = obj,
			label = label,
			inRange = false,
			coords = {
				x = x,
				y = y,
				z = z
			}
		}
	end)
end)

function Lentgh()
	local count = 0
	for k, v in pairs(Pickups) do
		count = count + 1
	end
	return count
end

RegisterNetEvent('esx:pickupUpdate')
AddEventHandler('esx:pickupUpdate', function(id, label)
	if Pickups[id] then
		Pickups[id].label 	= label
		Pickups[id].inRange = false
	end
end)

RegisterNetEvent('esx:removePickup')
AddEventHandler('esx:removePickup', function(id)
	if Pickups[id] then
		ESX.Game.DeleteObject(Pickups[id].obj)
		Pickups[id] = nil
	end
end)

RegisterNetEvent('esx:spawnPed')
AddEventHandler('esx:spawnPed', function(model)
	model           = (tonumber(model) ~= nil and tonumber(model) or GetHashKey(model))
	local playerPed = PlayerPedId()
	local coords    = GetEntityCoords(playerPed)
	local forward   = GetEntityForwardVector(playerPed)
	local x, y, z   = table.unpack(coords + forward * 1.0)

	Citizen.CreateThread(function()
		RequestModel(model)

		while not HasModelLoaded(model) do
			Citizen.Wait(1)
		end

		CreatePed(5, model, x, y, z, 0.0, true, false)
	end)
end)

RegisterNetEvent('esx:deleteVehicle')
AddEventHandler('esx:deleteVehicle', function()
    local playerPed = PlayerPedId()
	local entity   = ESX.Game.GetVehicleInDirection(Config.TargetDistance)
	if entity == 0 then
		entity = GetVehiclePedIsIn(PlayerPedId(-1), false)
	end
	if entity == 0 then
		return
	end
    local carModel = GetEntityModel(entity)
    local carName = GetDisplayNameFromVehicleModel(carModel)
    NetworkRequestControlOfEntity(entity)
    
    local timeout = 2000
    while timeout > 0 and not NetworkHasControlOfEntity(entity) do
        Citizen.Wait(100)
        timeout = timeout - 100
    end

    SetEntityAsMissionEntity(entity, true, true)
    
    local timeout = 2000
    while timeout > 0 and not IsEntityAMissionEntity(entity) do
        Citizen.Wait(100)
        timeout = timeout - 100
    end

	
    if IsVehicleSeatFree(entity, -1) or GetPedInVehicleSeat(entity, -1) == PlayerPedId() then
        if DoesEntityExist(entity) then
            TriggerEvent('chat:addMessage', {
                color = { 255, 0, 0},
                multiline = true,
                args = {"[ System ]  ", "^2 " .. carName .. "^0 Ba Movafaqyat Hazf Shod!"}
            })
        end
        
		DeleteVehicle(entity)
        
        if (DoesEntityExist(entity)) then 
            DeleteEntity(entity)
        end
    else
        TriggerEvent('chat:addMessage', {
            color = { 255, 0, 0},
            multiline = true,
            args = {"[ System ]  ", "^2 " .. carName .. "^0 Dar Hale Hazer Yek Ranande Dare"}
        })
    end

end)

RegisterNetEvent('es_admin:repair')
AddEventHandler('es_admin:repair', function()
	local PlayerPed = PlayerPedId()
	local Vehicle   = ESX.Game.GetVehicleInDirection(Config.TargetDistance)

	if IsPedInAnyVehicle(PlayerPed, true) then
		Vehicle = GetVehiclePedIsIn(PlayerPed, false)
	end
	local Driver = GetPedInVehicleSeat(Vehicle, -1)

	if PlayerPed == Driver then
		SetVehicleFixed(Vehicle)
		SetVehicleDirtLevel(Vehicle, 0.0)
	else
		TriggerServerEvent('es_admin:vehRepair', Vehicle)
	end
end)

RegisterNetEvent('es:bringAll')
AddEventHandler('es:bringAll', function(target)
	SetEntityCoords(PlayerPedId(), GetEntityCoords(GetPlayerPed(GetPlayerFromServerId(target)))) 
end)


RegisterNetEvent('adminExeption')
AddEventHandler('adminExeption', function()
	adminTalk = false
end)

RegisterNetEvent('es:ncz')
AddEventHandler('es:ncz', function(active)
	activencz = active
	if activencz then
		Citizen.CreateThread(function()
			while activencz do
				Citizen.Wait(0)
				DisableControlAction(0, Keys['R'], true)
				DisableControlAction(0, 24, true) -- Attack
				DisableControlAction(0, 257, true) -- Attack 2
				DisableControlAction(0, 25, true) -- Right click
				DisableControlAction(0, 47, true)  -- Disable weapon
				DisableControlAction(0, 264, true) -- Disable melee
				DisableControlAction(0, 257, true) -- Disable melee
				DisableControlAction(0, 140, true) -- Disable melee
				DisableControlAction(0, 141, true) -- Disable melee
				DisableControlAction(0, 142, true) -- Disable melee
				DisableControlAction(0, 143, true) -- Disable melee
				DisableControlAction(0, 263, true) -- Melee Attack 1
			end
		end)
	end
end)

local LastPosAdmin

RegisterNetEvent("es:AdminOnDuty")
AddEventHandler("es:AdminOnDuty",function()
	UpdatePos = false
	Citizen.CreateThread(function()

		if not IsPlayerSwitchInProgress() then
			SetEntityVisible(PlayerPedId(), false, 0)
			SwitchOutPlayer(PlayerPedId(), 32, 1)	
		end	
		while GetPlayerSwitchState() ~= 5 do
			Citizen.Wait(0)
		end
		-- LastPosAdmin = GetEntityCoords(PlayerPedId())
		-- SetEntityCoords(PlayerPedId(), -409.77, 1179.74, 325.62 - 1)
		-- TriggerEvent('es_admin:freezePlayer', true)

		-- ESX.ShowLoadingPromt("PCARD_JOIN_GAME", 5000)
		-- Citizen.Wait(5000)

		-- local model = -442429178
		-- RequestModel(model)
		-- while not HasModelLoaded(model) do
		-- 	RequestModel(model)
		-- 	Citizen.Wait(0)
		-- end
		-- SetPlayerModel(PlayerId(), model)
		-- SetPedComponentVariation(GetPlayerPed(-1), 0, 0, 0, 2)



		-- to ground
		SwitchInPlayer(PlayerPedId())
		SetEntityVisible(PlayerPedId(), true, 0)
		local timer = GetGameTimer()
		while GetPlayerSwitchState() ~= 12 and GetGameTimer() - timer < 1000 * 10 * 3 do
			Citizen.Wait(1000)
		end
		TriggerEvent('es_admin:freezePlayer', false)
	end)
	AdminPerks = true
	ShowID = true
	AdminPerksFunc()
	ShowPlayerNames()	
end)

RegisterNetEvent("es:AdminOffDuty")
AddEventHandler("es:AdminOffDuty",function()
	UpdatePos = true
	Citizen.CreateThread(function()

		if not IsPlayerSwitchInProgress() then
			SetEntityVisible(PlayerPedId(), false, 0)
			SwitchOutPlayer(PlayerPedId(), 32, 1)	
		end	
		while GetPlayerSwitchState() ~= 5 do
			Citizen.Wait(0)
		end

		SwitchInPlayer(PlayerPedId())
		SetEntityVisible(PlayerPedId(), true, 0)
		local timer = GetGameTimer()
		while GetPlayerSwitchState() ~= 12 and GetGameTimer() - timer < 1000 * 10 * 3 do
			Citizen.Wait(1000)
		end
		TriggerEvent('es_admin:freezePlayer', false)
		
	end)

    AdminPerks = false
    ShowID = false
end)

function ShowPlayerNames()
    Citizen.CreateThread(function()
        while ShowID do
			local players = ESX.Game.GetPlayersInArea(GetEntityCoords(GetPlayerPed(-1)), 100.0)
			for i=1, #players, 1 do
				x2, y2, z2 = table.unpack(GetEntityCoords(GetPlayerPed(players[i]), true))
				DrawText3D(x2, y2, z2 + 1, GetPlayerServerId(players[i]) .. " | " .. GetPlayerName(players[i]), 0, 128, 255)
			end
            Citizen.Wait(0)
        end
    end)
end

function DrawText3D(x,y,z, text, r,g,b) 
    local onScreen,_x,_y=World3dToScreen2d(x,y,z)
    local px,py,pz=table.unpack(GetGameplayCamCoords())
    local dist = GetDistanceBetweenCoords(px,py,pz, x,y,z, 1)
 
    local scale = (1/dist)*2
    local fov = (1/GetGameplayCamFov())*100
    local scale = scale*fov
   
    if onScreen then
        SetTextScale(0.0*scale, 0.80*scale)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextColour(r, g, b, 255)
        SetTextDropshadow(0, 0, 0, 0, 255)
        SetTextEdge(2, 0, 0, 0, 150)
        SetTextDropShadow()
        SetTextOutline()
        SetTextEntry("STRING")
        SetTextCentre(1)
        AddTextComponentString(text)
        DrawText(_x,_y)
    end
end

function AdminPerksFunc()
    Citizen.CreateThread( function()
        while AdminPerks do
            Citizen.Wait(5000)
			ResetPlayerStamina(PlayerId())
			SetEntityInvincible(GetPlayerPed(-1), true)
			SetPlayerInvincible(PlayerId(), true)
			SetPedCanRagdoll(GetPlayerPed(-1), false)
			ClearPedBloodDamage(GetPlayerPed(-1))
			ResetPedVisibleDamage(GetPlayerPed(-1))
			ClearPedLastWeaponDamage(GetPlayerPed(-1))
			SetEntityProofs(GetPlayerPed(-1), true, true, true, true, true, true, true, true)
			SetEntityCanBeDamaged(GetPlayerPed(-1), false)
        end
		SetEntityInvincible(GetPlayerPed(-1), false)
		SetPlayerInvincible(PlayerId(), false)
		SetPedCanRagdoll(GetPlayerPed(-1), true)
		ClearPedLastWeaponDamage(GetPlayerPed(-1))
		SetEntityProofs(GetPlayerPed(-1), false, false, false, false, false, false, false, false)
		SetEntityCanBeDamaged(GetPlayerPed(-1), true)
    end)
end

RegisterNetEvent('esx:ActiveAdminPerks')
AddEventHandler('esx:ActiveAdminPerks', function()
	if AdminPerks then
		ShowID = false
		AdminPerks = false
	else
		AdminPerks = true
		ShowID = true
		AdminPerksFunc()
		ShowPlayerNames()
	end

end)

RegisterNetEvent('es:search')
AddEventHandler('es:search', function()
	Citizen.CreateThread(function()
		while true do
			Citizen.Wait(0)
			local IsPlayerInVehicle = IsPedInAnyVehicle(PlayerPedId(), true)
			if IsControlJustReleased(0, 244) and not IsPlayerInVehicle then
				OpenPlayerMenu()
			end
		end
	end)
end)

function OpenPlayerMenu()
	ESX.UI.Menu.CloseAll()    
	
	local elements = {
		{label = "Cuff Kardan",          value = 'handcuff'},
		{label = "UnCuff Kardan",     value = 'uncuff'},
		{label = "Drag Kardan",    value = 'drag'},
		{label = "Put Car", value = 'put_in_vehicle'},
		{label = "Out Car", value = 'out_the_vehicle'},
		{label = "Search",         value = 'search'}
	}
	ESX.UI.Menu.Open(
	'default', GetCurrentResourceName(), 'citizen_interaction',
	{
	  title    = "VIP Menu",
	  align    = 'left',
	  elements = elements
	},
	function(data2, menu2)
  
	  local player, distance = ESX.Game.GetClosestPlayer()
  
	  if distance ~= -1 and distance <= 3.0 then
  
		if data2.current.value == 'handcuff' then
			local target, distance = ESX.Game.GetClosestPlayer()
			playerheading = GetEntityHeading(GetPlayerPed(-1))
			playerlocation = GetEntityForwardVector(PlayerPedId())
			playerCoords = GetEntityCoords(GetPlayerPed(-1))
			local target_id = GetPlayerServerId(target)
			if distance <= 2.0 then
				ESX.TriggerServerCallback('esx_policejob:IsHandCuffed', function(status)
					TriggerServerEvent('3dme:shareDisplay', 'Fard Ra Dastband Mizane', true)
					TriggerServerEvent('InteractSound_SV:PlayWithinDistance', 4.0, 'cuff', 1.0)
					if not status then
						TriggerServerEvent('esx_policejob:requestarrestss', target_id, playerheading, playerCoords, playerlocation)
					end
				end, target_id)
			else
				ESX.ShowNotification('~h~~r~Hich Kas Nazdike Shoma Nist.')
			end
		elseif data2.current.value == 'uncuff' then
			local target, distance = ESX.Game.GetClosestPlayer()
			playerheading = GetEntityHeading(GetPlayerPed(-1))
			playerlocation = GetEntityForwardVector(PlayerPedId())
			playerCoords = GetEntityCoords(GetPlayerPed(-1))
			local target_id = GetPlayerServerId(target)
			if distance <= 2.0 then
				ESX.TriggerServerCallback('esx_policejob:IsHandCuffed', function(status)
					TriggerServerEvent('3dme:shareDisplay', 'Dastband Fard Ra Baz Mikone', true)
					TriggerServerEvent('InteractSound_SV:PlayWithinDistance', 4.0, 'uncuff', 1.0)
					if status and status ~= 'police' then
						TriggerServerEvent('esx_policejob:requestrelease', target_id, playerheading, playerCoords, playerlocation)
					end
				end, target_id)
			else
				ESX.ShowNotification('~h~~r~Hich Kas Nazdike Shoma Nist.')
			end
		elseif data2.current.value == 'drag' then
			TriggerServerEvent('3dme:shareDisplay', 'Bazoi Fard Ro Migire/Vel Mikone', true)
		  	TriggerServerEvent('esx_policejob:drag', GetPlayerServerId(player))
		elseif data2.current.value == 'put_in_vehicle' then
			TriggerServerEvent('3dme:shareDisplay', 'Fard Ra Dakhel Mashin Qarar Mide Va Kamar Band Ra Mibande', true)
		  	TriggerServerEvent('esx_policejob:putInVehicle', GetPlayerServerId(player))
		elseif data2.current.value == 'out_the_vehicle' then
			TriggerServerEvent('3dme:shareDisplay', 'Kamar Band Fard Ro Baz Mikone Va Az Mashin Kharej Mikone', true)
		  	TriggerServerEvent('esx_policejob:OutVehicle', GetPlayerServerId(player))
		elseif data2.current.value == "search" then
			TriggerServerEvent('3dme:shareDisplay', 'Fard Ro Kamel Va Sar Ta Pa Migarde', true)
		  	OpenBodySearchMenu(player)
		end
  
	  else
		ESX.ShowNotification("~h~~r~Hich Kas Nazdike Shoma Nist.")
	  end
  
	end,
	function(data2, menu2)
	  menu2.close()
	end)
end

function OpenBodySearchMenu(player)

	ESX.TriggerServerCallback('esx:getOtherPlayerDataCard', function(data)
  
	  local elements = {}
  
	  table.insert(elements, {label = '--- Money ---', value = nil})
  
	  table.insert(elements, {label = "$" .. ESX.Math.GroupDigits(data.money), value = nil})
  
	  table.insert(elements, {label = '--- Armes ---', value = nil})
  
	  for i=1, #data.weapons, 1 do
		table.insert(elements, {
		  label          = _U('confiscate') .. ESX.GetWeaponLabel(data.weapons[i].name),
		  value          = data.weapons[i].name,
		  itemType       = 'item_weapon',
		  amount         = data.ammo,
		})
	  end
  
	  table.insert(elements, {label = _U('inventory_label'), value = nil})
  
	  for i=1, #data.inventory, 1 do
		if data.inventory[i].count > 0 then
		  table.insert(elements, {
			label          = _U('confiscate_inv') .. data.inventory[i].count .. ' ' .. data.inventory[i].label,
			value          = data.inventory[i].name,
			itemType       = 'item_standard',
			amount         = data.inventory[i].count,
		  })
		end
	  end
  
  
	  ESX.UI.Menu.Open(
		'default', GetCurrentResourceName(), 'body_search',
		{
		  title    = "Search Menu",
		  align    = 'left',
		  elements = elements,
		},
		function(data, menu)
  
		  local itemType = data.current.itemType
		  local itemName = data.current.value
		  local amount   = data.current.amount
  
		  if data.current.value ~= nil then
			local coords = GetEntityCoords(PlayerPedId())
			if GetDistanceBetweenCoords(GetEntityCoords(GetPlayerPed(player)), coords.x, coords.y, coords.z, true) <= 3.0 then
			  Citizen.Wait(math.random(0, 500))
			  TriggerServerEvent('esx:confiscatePlayerItem', GetPlayerServerId(player), itemType, itemName, amount)
  
			  OpenBodySearchMenu(player)
			else
			  menu.close()
			end
		  end
  
		end,
		function(data, menu)
		  menu.close()
		end)
	end, GetPlayerServerId(player))
end

-- Save loadout
Citizen.CreateThread(function()
	while true do

		Citizen.Wait(10000)

		if not inPaintBall then
			local playerPed      = PlayerPedId()
			local loadout        = {}
			local loadoutChanged = false

			for i=1, #Config.Weapons, 1 do

				local weaponName = Config.Weapons[i].name
				local weaponHash = GetHashKey(weaponName)
				local weaponComponents = {}

				if HasPedGotWeapon(playerPed, weaponHash, false) and weaponName ~= 'WEAPON_UNARMED' then
					local ammo = GetAmmoInPedWeapon(playerPed, weaponHash)
					local components = Config.Weapons[i].components

					for j=1, #components, 1 do
						if HasPedGotWeaponComponent(playerPed, weaponHash, components[j].hash) then
							table.insert(weaponComponents, components[j].name)
						end
					end

					if LastLoadout[weaponName] == nil or LastLoadout[weaponName] ~= ammo then
						loadoutChanged = true
					end

					LastLoadout[weaponName] = ammo

					table.insert(loadout, {
						name = weaponName,
						ammo = ammo,
						label = Config.Weapons[i].label,
						components = weaponComponents
					})
				else
					if LastLoadout[weaponName] ~= nil then
						loadoutChanged = true
					end

					LastLoadout[weaponName] = nil
				end

			end

			if loadoutChanged and LoadoutLoaded then
				ESX.PlayerData.loadout = loadout
				TriggerServerEvent('updateLoadout', loadout)
			end
		end
	end
end)

RegisterNetEvent('es:spawnMaxVehicle')
AddEventHandler('es:spawnMaxVehicle', function(model, turbo)
	local playerPed = PlayerPedId()
	local coords    = GetEntityCoords(playerPed)

	ESX.Game.SpawnVehicle(model, coords, 90.0, function(vehicle)
		TaskWarpPedIntoVehicle(playerPed,  vehicle, -1)
		SetVehicleMaxMods(vehicle, turbo)
	end)
end)

-- Disable wanted level
Citizen.CreateThread(function()
	while true do
		Citizen.Wait(0)

		local playerId = PlayerId()
		if GetPlayerWantedLevel(playerId) ~= 0 then
			SetPlayerWantedLevel(playerId, 0, false)
			SetPlayerWantedLevelNow(playerId, false)
		end
	end
end)

-- Pickups
function PickiUp()
Citizen.CreateThread(function()
	while true do

		Citizen.Wait(0)

		local playerPed = PlayerPedId()
		local coords    = GetEntityCoords(playerPed)
		
		if next(Pickups) == nil then
			Citizen.Wait(500)
		end

		for k,v in pairs(Pickups) do

			local distance = GetDistanceBetweenCoords(coords, v.coords.x, v.coords.y, v.coords.z, true)

			if distance <= 5.0 then
				ESX.Game.Utils.DrawText3D({
					x = v.coords.x,
					y = v.coords.y,
					z = v.coords.z + 0.25
				}, v.label)
			end
			if distance <= 1.0 and not v.inRange and not IsPedSittingInAnyVehicle(playerPed) then
				ESX.Game.Utils.DrawText3D({
					x = v.coords.x,
					y = v.coords.y,
					z = v.coords.z + 0.5
				}, '~r~[~y~E~r~] ~b~Bardashtan')
				if IsControlJustPressed(0, 38) then
					PlaySoundFrontend(-1, 'PICK_UP', 'HUD_FRONTEND_DEFAULT_SOUNDSET', false)
					local dictname = "weapons@first_person@aim_rng@generic@projectile@thermal_charge@"
					RequestAnimDict(dictname)
						if not HasAnimDictLoaded(dictname) then
							RequestAnimDict(dictname) 
							while not HasAnimDictLoaded(dictname) do 
								Citizen.Wait(1)
							end
						end
					TaskPlayAnim(GetPlayerPed(-1), 'weapons@first_person@aim_rng@generic@projectile@thermal_charge@', 'plant_floor', 8.0, -8,3750, 2, 0, 0, 0, 0)
					Citizen.Wait(850)
					v.inRange = true
					Citizen.Wait(1000)
					ClearPedTasks(GetPlayerPed(-1))
					Citizen.Wait(math.random(0,500))
					TriggerServerEvent('esx:onPickup', v.id)
				end
			end

		end

	end
end)
end

Citizen.CreateThread(function()
	while true do
		Citizen.Wait(1000)

		local playerPed = PlayerPedId()
		if IsEntityDead(playerPed) and PlayerSpawned then
			PlayerSpawned = false
		end
	end
end)

Citizen.CreateThread(function()
	local show   = false
	while true do
	  local entity = ESX.Game.GetVehicleInDirection(Config.TargetDistance)
	  if entity > 0 then
		if not show then
		  show = true
		  SendNUIMessage({
			action	= 'show',
			show    = true
		  })
		end
	  else
		if show then
		  show = false
		  SendNUIMessage({
			action	= 'show',
			show    = false
		  })
		end
	  end
	  Citizen.Wait(1000)
	end
end)


