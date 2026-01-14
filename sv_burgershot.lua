local Config = lib.require('config')
local BurgershotFood = {
    ['burger'] = {
        event = 'un_burgershot:client:makeFood',
        remove = { { ing = 'burger-lettuce', amount = 5 }, { ing = 'burger-raw', amount = 1 }, { ing = 'burger-bun', amount = 1 }, { ing = 'burger-tomato', amount = 1 }, }
    },

    ['kentanggoreng'] = {
        event = 'un_burgershot:client:makeFries',
        remove = { { ing = 'burger-potato', amount = 5 }, }
    },
    ['cola'] = {
        event = 'un_burgershot:client:makeDrink',
        remove = { { ing = 'burger-sodasyrup', amount = 5 }, }
    },
    ['greentea'] = {
        event = 'un_burgershot:client:makeDrink',
        remove = { { ing = 'burger-sodasyrup', amount = 5 }, }
    },

}

local PackingDefinitions = {
    ['burger'] = { label = 'Burger' },

    ['kentanggoreng'] = { label = 'Fries' },
    ['cola'] = { label = 'Cola' },
    ['greentea'] = { label = 'Green tea' },

}

local activePackingSessions = {}
local pendingPackages = {}

local function resetPackingSession(src)
    local session = {}
    for itemName in pairs(PackingDefinitions) do
        session[itemName] = 0
    end
    activePackingSessions[src] = session
    return session
end

local function getPackingSession(src)
    return activePackingSessions[src] or resetPackingSession(src)
end

local function sessionHasItems(session)
    for _, count in pairs(session) do
        if count and count > 0 then
            return true
        end
    end
    return false
end

local function deepCopySession(session)
    local copy = {}
    for itemName, amount in pairs(session) do
        copy[itemName] = amount
    end
    return copy
end

lib.callback.register('un_burgershot:server:handleFood', function(source, itemName)
    local src = source
    local Player = GetPlayer(src)

    local food = BurgershotFood[itemName]
    if not food or not isBurgerShot(Player) then return end

    local canMake = true
    for _, ingredient in pairs(food.remove) do
        if not itemCount(Player, ingredient.ing, ingredient.amount) then
            canMake = false
            break
        end
    end

    if not canMake then
        return DoNotification(src, 'You don\'t have all the required ingredients.', 'error')
    end

    for _, ingredient in pairs(food.remove) do
        RemoveItem(Player, ingredient.ing, ingredient.amount)
    end
    TriggerClientEvent(food.event, src)
    SetTimeout(Config.CookDuration, function() AddItem(Player, itemName, 5) end)
end)

lib.callback.register('un_burgershot:server:removeConsumable', function(source, item, slot)
    local src = source
    local Player = GetPlayer(src)
    RemoveItemFromSlot(Player, item, 1, slot)
end)

lib.callback.register('un_burgershot:server:getStashStock', function(source, ingredients)
    local stash = exports.ox_inventory:Inventory('bsfridge')
    if not stash then return {} end

    local stock = {}
    for _, ingredient in pairs(ingredients) do
        local count = exports.ox_inventory:GetItem(stash, ingredient.ing, nil, true) or 0
        stock[ingredient.ing] = count
    end
    return stock
end)

lib.callback.register('un_burgershot:server:getPackingData', function(source)
    local Player = GetPlayer(source)
    if not Player or not isBurgerShot(Player) then return false end

    local session = getPackingSession(source)
    return {
        items = deepCopySession(session),
        hasItems = sessionHasItems(session)
    }
end)

lib.callback.register('un_burgershot:server:getPackingItemInfo', function(source, itemName)
    local Player = GetPlayer(source)
    if not Player or not isBurgerShot(Player) then return false end
    if not PackingDefinitions[itemName] then return false end

    local session = getPackingSession(source)
    local inventoryCount = exports.ox_inventory:GetItemCount(source, itemName, nil, true) or 0
    local current = session[itemName] or 0

    return {
        inventory = inventoryCount,
        session = current
    }
end)

lib.callback.register('un_burgershot:server:modifyPackingItem', function(source, action, itemName, amount)
    local Player = GetPlayer(source)
    if not Player or not isBurgerShot(Player) then
        return { success = false, message = 'Unauthorized' }
    end
    if not PackingDefinitions[itemName] then
        return { success = false, message = 'Item tidak valid.' }
    end

    amount = tonumber(amount)
    if not amount or amount < 1 then
        return { success = false, message = 'Jumlah tidak valid.' }
    end

    local session = getPackingSession(source)

    if action == 'add' then
        -- Ambil semua item dari inventory
        local items = exports.ox_inventory:GetInventoryItems(source, itemName) or {}
        if #items == 0 then
            return { success = false, message = 'Item tidak ditemukan di inventori.' }
        end

        -- Hitung jumlah item yang memenuhi durability ≥ 99
        local validCount = 0
        for _, entry in ipairs(items) do
            local durability = entry.metadata and entry.metadata.durability or 100
            if durability >= 99 then
                validCount = validCount + entry.count
            end
        end

        if validCount < amount then
            return { success = false, message = 'Durability item kurang dari 99, tidak bisa dimasukkan.' }
        end

        -- Remove item dari inventory (ox_inventory akan pilih otomatis)
        local removed = exports.ox_inventory:RemoveItem(source, itemName, amount)
        if not removed then
            return { success = false, message = 'Gagal mengambil item dari inventori.' }
        end

        session[itemName] = (session[itemName] or 0) + amount
    elseif action == 'remove' then
        local current = session[itemName] or 0
        if current < amount then
            return { success = false, message = 'Item dalam paket tidak cukup.' }
        end

        session[itemName] = current - amount
        exports.ox_inventory:AddItem(source, itemName, amount)
    else
        return { success = false, message = 'Aksi tidak valid.' }
    end

    return {
        success = true,
        items = deepCopySession(session),
        message = action == 'add' and 'Item dimasukkan ke paket.' or 'Item dikembalikan ke inventori.'
    }
end)


local function buildPackageMetadata(session)
    local contents = {}
    local descriptionParts = {}

    for itemName, amount in pairs(session) do
        if amount and amount > 0 then
            contents[#contents + 1] = {
                item = itemName,
                count = amount,
                label = PackingDefinitions[itemName].label
            }
            descriptionParts[#descriptionParts + 1] = ('%sx %s'):format(amount, PackingDefinitions[itemName].label)
        end
    end

    return contents, table.concat(descriptionParts, ' | ')
end

lib.callback.register('un_burgershot:server:finalizePacking', function(source)
    local Player = GetPlayer(source)
    if not Player or not isBurgerShot(Player) then return { success = false, message = 'Unauthorized' } end

    local session = getPackingSession(source)
    if not sessionHasItems(session) then
        return { success = false, message = 'Paket masih kosong.' }
    end

    local contents, description = buildPackageMetadata(session)
    local metadata = {
        contents = contents,
        description = description
    }

    print(json.encode(metadata, { indent = true }))

    local success, reason = exports.ox_inventory:AddItem(source, 'paketmakananburgershot', 1, metadata)
    if not success then
        return { success = false, message = reason or 'Inventori penuh.' }
    end

    resetPackingSession(source)
    return { success = true, message = 'Paket selesai dibuat.', description = description }
end)

AddEventHandler('playerDropped', function()
    local src = source
    activePackingSessions[src] = nil
    pendingPackages[src] = nil
end)

AddEventHandler('un_burgershot:server:UsePackage', function(src, slot, metadata)
    if type(src) ~= 'number' then return end
    if not metadata or not metadata.contents then
        DoNotification(src, 'Paket kosong.', 'error')
        return
    end
    pendingPackages[src] = { slot = slot, metadata = metadata }
    TriggerClientEvent('un_burgershot:client:OpenPackage', src)
end)

RegisterNetEvent('un_burgershot:server:cancelPackage', function()
    pendingPackages[source] = nil
end)

-- Step 2: simpan metadata ke pendingPackages
RegisterNetEvent('un_burgershot:server:setPendingPackage', function(metadata)
    local src = source
    pendingPackages[src] = {
        metadata = metadata.metadata, -- isi paket
        slot = metadata.slot          -- slot item
    }
end)

-- Step 4: konsumsi paket
lib.callback.register('un_burgershot:server:consumePackage', function(source)
    local pending = pendingPackages[source]
    if not pending then
        return false, 'Tidak ada paket yang dibuka.'
    end

    pendingPackages[source] = nil -- reset

    local metadata = pending.metadata
    local slot = pending.slot
    local contents = metadata.contents or {}

    if not contents[1] then
        return false, 'Paket kosong.'
    end

    for _, entry in ipairs(contents) do
        if not exports.ox_inventory:CanCarryItem(source, entry.item, entry.count) then
            return false, 'Inventori penuh.'
        end
    end

    local removed = exports.ox_inventory:RemoveItem(source, 'paketmakananburgershot', 1, metadata, slot)
    if not removed then
        return false, 'Paket tidak ditemukan.'
    end

    for _, entry in ipairs(contents) do
        exports.ox_inventory:AddItem(source, entry.item, entry.count)
    end

    return true, contents
end)

-- ESX only: Custom toggle duty callback (QBX/QB Core uses built-in QBCore:ToggleDuty)
lib.callback.register('un_burgershot:server:toggleDuty', function(source)
    local src = source
    local Player = GetPlayer(src)

    if not Player then return false end
    if not isBurgerShot(Player) then
        DoNotification(src, 'You are not a Burgershot employee.', 'error')
        return false
    end

    return ToggleDuty(Player)
end)
