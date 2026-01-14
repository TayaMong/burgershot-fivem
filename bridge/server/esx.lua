if GetResourceState('es_extended') ~= 'started' then return end

local ESX = exports['es_extended']:getSharedObject()
local Config = lib.require('config')

function GetPlayer(id)
    return ESX.GetPlayerFromId(id)
end

function DoNotification(src, text, nType)
    TriggerClientEvent('esx:showNotification', src, text, nType)
end

function GetPlyIdentifier(xPlayer)
    return xPlayer.identifier
end

function GetCharacterName(xPlayer)
    return xPlayer.getName()
end

function itemCount(xPlayer, item, amount)
    local stash = exports.ox_inventory:Inventory('bsfridge')
    if stash then
        local itemData = exports.ox_inventory:GetItem(stash, item, nil, true)
        return (itemData or 0) >= amount
    end
    return false
end

function AddItem(xPlayer, item, amount)
    exports.ox_inventory:AddItem(xPlayer.source, item, amount)
end

function RemoveItem(xPlayer, item, amount)
    local stash = exports.ox_inventory:Inventory('bsfridge')
    if stash then
        exports.ox_inventory:RemoveItem(stash, item, amount)
    end
end

function RemoveItemFromSlot(xPlayer, item, amount, slot)
    exports.ox_inventory:RemoveItem(xPlayer.source, item, amount, nil, slot)
end

function isBurgerShot(xPlayer)
    return xPlayer.job.name == 'burgershot'
end

function ToggleDuty(xPlayer)
    if not xPlayer then return false end
    if xPlayer.job.name ~= 'burgershot' then return false end
    
    -- ESX doesn't have built-in duty system, so we'll use metadata or just notify
    -- You can extend this to use metadata if needed
    local currentDuty = xPlayer.get('onduty') or false
    local newDuty = not currentDuty
    
    xPlayer.set('onduty', newDuty)
    
    if newDuty then
        DoNotification(xPlayer.source, 'You are now on duty', 'success')
    else
        DoNotification(xPlayer.source, 'You are now off duty', 'info')
    end
    
    return true
end

for i = 1, #Config.Zones do
    local v = Config.Zones[i]
    if v.type == 'stash' then
        exports.ox_inventory:RegisterStash(v.stashLabel, v.stashLabel, v.slots, v.weight, false)
    elseif v.type == 'shop' then
        exports.ox_inventory:RegisterShop('Ingredients - Burgershot', {
            name = 'Ingredients - Burgershot',
            inventory = {
                { name = 'burger-bun', price = 0 },
                { name = 'burger-raw', price = 0 },
                { name = 'burger-lettuce', price = 0 },
                { name = 'burger-tomato', price = 0 },
                { name = 'burger-potato', price = 0 },
                { name = 'burger-mshakeformula', price = 0 },
                { name = 'burger-sodasyrup', price = 0 },
            },
        })
    end
end

for k,v in pairs(Config.HungerFill) do
    exports(k, function(event, item, inventory, slot, data)
        if event == 'usingItem' then
            TriggerClientEvent('un_burgershot:client:Eat', inventory.id, k, slot, v.emote)
        end
    end)
end

for k,v in pairs(Config.ThirstFill) do
    exports(k, function(event, item, inventory, slot, data)
        if event == 'usingItem' then
            TriggerClientEvent('un_burgershot:client:Drink', inventory.id, k, slot, v.emote)
        end
    end)
end