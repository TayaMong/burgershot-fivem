local burgerZones = {}
local Config = lib.require('config')
local ox_inv = GetResourceState('ox_inventory') == 'started'
local emoteProp
local emoteProp2
local oxtarget = GetResourceState('ox_target') == 'started'

local PackingItems = {
    { name = 'burger',        label = 'Burger' },
    { name = 'cola',          label = 'Cola' },
    { name = 'greentea',      label = 'Greentea' },
    { name = 'kentanggoreng', label = 'Kentang Goreng' },
    -- { name = 'burger-moneyshot',    label = 'Moneyshot Burger' },
    -- { name = 'burger-torpedo',      label = 'Torpedo Burger' },
    -- { name = 'burger-heartstopper', label = 'Heartstopper Burger' },
    -- { name = 'burger-meatfree',     label = 'Meat-free Burger' },
    -- { name = 'burger-fries',        label = 'Fries' },
    -- { name = 'burger-softdrink',    label = 'Burgershot Soda' },
    -- { name = 'burger-mshake',       label = 'Burgershot Milkshake' },
}

local bs_blip = AddBlipForCoord(Config.BlipCoords)
SetBlipSprite(bs_blip, 106)
SetBlipDisplay(bs_blip, 4)
SetBlipScale(bs_blip, 0.8)
SetBlipAsShortRange(bs_blip, true)
SetBlipColour(bs_blip, 5)
BeginTextCommandSetBlipName('STRING')
AddTextComponentSubstringPlayerName('Burgershot')
EndTextCommandSetBlipName(bs_blip)

local function toggleEmotes(bool, emote)
    if bool then
        local doEmote = Config.Emotes[emote]
        lib.requestAnimDict(doEmote.dict)
        lib.requestModel(doEmote.prop)
        if doEmote.prop then
            emoteProp = CreateObject(doEmote.prop, 0.0, 0.0, 0.0, true, true, false)
            AttachEntityToEntity(emoteProp, cache.ped, GetPedBoneIndex(cache.ped, doEmote.bone), doEmote.coords.x,
                doEmote.coords.y, doEmote.coords.z, doEmote.rot.x, doEmote.rot.y, doEmote.rot.z, true, true, false, true,
                1, true)
        end
        -- Support for second prop (like pencil for notepad)
        if doEmote.prop2 then
            lib.requestModel(doEmote.prop2)
            emoteProp2 = CreateObject(doEmote.prop2, 0.0, 0.0, 0.0, true, true, false)
            AttachEntityToEntity(emoteProp2, cache.ped, GetPedBoneIndex(cache.ped, doEmote.bone2), doEmote.coords2.x,
                doEmote.coords2.y, doEmote.coords2.z, doEmote.rot2.x, doEmote.rot2.y, doEmote.rot2.z, true, true, false,
                true, 1, true)
            SetModelAsNoLongerNeeded(doEmote.prop2)
        end
        TaskPlayAnim(cache.ped, doEmote.dict, doEmote.anim, 8.0, 8.0, -1, 49, 0, 0, 0, 0)
        RemoveAnimDict(doEmote.dict)
        SetModelAsNoLongerNeeded(doEmote.prop)
    else
        ClearPedTasks(cache.ped)
        if emoteProp and DoesEntityExist(emoteProp) then
            DetachEntity(emoteProp, true, false)
            DeleteEntity(emoteProp)
            emoteProp = nil
        end
        if emoteProp2 and DoesEntityExist(emoteProp2) then
            DetachEntity(emoteProp2, true, false)
            DeleteEntity(emoteProp2)
            emoteProp2 = nil
        end
    end
end

local function buildPackingSummary(items)
    local lines = {}
    local hasItems = false
    for _, info in ipairs(PackingItems) do
        local count = items and items[info.name] or 0
        if count > 0 then
            hasItems = true
        end
        lines[#lines + 1] = ('%s: %s'):format(info.label, count)
    end

    return table.concat(lines, '\n'), hasItems
end

local function fetchPackingData()
    local response = lib.callback.await('un_burgershot:server:getPackingData', false)
    if response and response.items then
        return response.items, response.hasItems
    end
    return nil, false
end

local function openPackingManageMenu(items)
    if not items then
        items = select(1, fetchPackingData())
    end
    if not items then return end

    local options = {}
    for _, info in ipairs(PackingItems) do
        local count = items[info.name] or 0
        options[#options + 1] = {
            title = info.label,
            description = ('Dalam paket: %s pcs'):format(count),
            arrow = true,
            onSelect = function()
                lib.registerContext({
                    id = 'bs_pack_item_' .. info.name,
                    menu = 'bs_pack_manage',
                    title = info.label,
                    options = {
                        {
                            title = 'Masukkan',
                            icon = 'fa-solid fa-circle-plus',
                            onSelect = function()
                                local infoData = lib.callback.await('un_burgershot:server:getPackingItemInfo', false,
                                    info.name)
                                if not infoData or infoData.inventory <= 0 then
                                    lib.notify({ description = 'Tidak ada stok di inventori.', type = 'error' })
                                    return
                                end

                                local input = lib.inputDialog(('Masukkan %s'):format(info.label), {
                                    {
                                        type = 'number',
                                        label = ('Jumlah (Maks %s)'):format(infoData.inventory),
                                        min = 1,
                                        max = infoData.inventory,
                                        required = true
                                    }
                                })

                                if not input then return end
                                local result = lib.callback.await('un_burgershot:server:modifyPackingItem', false, 'add',
                                    info.name, input[1])
                                if result and result.success then
                                    lib.notify({ description = result.message or 'Berhasil.', type = 'success' })
                                    openPackingManageMenu(result.items)
                                else
                                    lib.notify({
                                        description = result and result.message or 'Gagal menambahkan.',
                                        type =
                                        'error'
                                    })
                                end
                            end
                        },
                        {
                            title = 'Keluarkan',
                            icon = 'fa-solid fa-circle-minus',
                            onSelect = function()
                                local infoData = lib.callback.await('un_burgershot:server:getPackingItemInfo', false,
                                    info.name)
                                if not infoData or infoData.session <= 0 then
                                    lib.notify({ description = 'Item ini belum ada di paket.', type = 'error' })
                                    return
                                end

                                local input = lib.inputDialog(('Keluarkan %s'):format(info.label), {
                                    {
                                        type = 'number',
                                        label = ('Jumlah (Maks %s)'):format(infoData.session),
                                        min = 1,
                                        max = infoData.session,
                                        required = true
                                    }
                                })

                                if not input then return end
                                local result = lib.callback.await('un_burgershot:server:modifyPackingItem', false, 'add',
                                    info.name, input[1])
                                if result and result.success then
                                    lib.notify({ description = result.message or 'Berhasil.', type = 'success' })
                                    openPackingManageMenu(result.items)
                                else
                                    lib.notify({
                                        description = result and result.message or 'Gagal menambahkan.',
                                        type =
                                        'error'
                                    })
                                end
                            end
                        },
                        {
                            title = 'Kembali',
                            icon = 'fa-solid fa-arrow-left',
                            onSelect = function()
                                openPackingManageMenu(items)
                            end
                        }
                    }
                })
                lib.showContext('bs_pack_item_' .. info.name)
            end
        }
    end

    options[#options + 1] = {
        title = 'Kembali',
        icon = 'fa-solid fa-arrow-left',
        onSelect = function()
            openPackingBuilderMenu()
        end
    }

    lib.registerContext({
        id = 'bs_pack_manage',
        title = 'Masukkan/Keluarkan Item',
        options = options
    })
    lib.showContext('bs_pack_manage')
end

local function openPackingBuilderMenu()
    local items, hasItems = fetchPackingData()
    if not items then return end

    local summary = buildPackingSummary(items)

    local options = {
        {
            title = 'Daftar Item',
            description = summary,
            icon = 'fa-solid fa-clipboard-list',
            disabled = true
        },
        {
            title = 'Masukkan/Keluarkan Item',
            icon = 'fa-solid fa-right-left',
            arrow = true,
            onSelect = function()
                openPackingManageMenu(items)
            end
        }
    }

    if hasItems then
        options[#options + 1] = {
            title = 'Selesaikan Paket',
            icon = 'fa-solid fa-box-open',
            onSelect = function()
                if lib.progressCircle({
                        duration = 3000,
                        label = 'Menyegel paket...',
                        position = 'bottom',
                        useWhileDead = false,
                        canCancel = true,
                        disable = { move = true, car = true, combat = true }
                    }) then
                    local result = lib.callback.await('un_burgershot:server:finalizePacking', false)
                    if result and result.success then
                        lib.notify({ description = result.description or 'Paket berhasil dibuat.', type = 'success' })
                        openPackingBuilderMenu()
                    else
                        lib.notify({ description = result and result.message or 'Gagal membuat paket.', type = 'error' })
                    end
                end
            end
        }
    end

    options[#options + 1] = {
        title = 'Kembali',
        icon = 'fa-solid fa-arrow-left',
        onSelect = function()
            lib.showContext('bs_pack_main')
        end
    }

    lib.registerContext({
        id = 'bs_pack_builder',
        title = 'Buat Paket Makanan',
        options = options
    })
    lib.showContext('bs_pack_builder')
end

local function openPackingMainMenu()
    lib.registerContext({
        id = 'bs_pack_main',
        title = 'Packing Menu',
        options = {
            {
                title = 'Buat Paket Makanan',
                description = 'Rakit paket makanan pelanggan.',
                icon = 'fa-solid fa-boxes-stacked',
                arrow = true,
                onSelect = openPackingBuilderMenu
            }
        }
    })
    lib.showContext('bs_pack_main')
end

function createJobZones()
    for k, v in pairs(Config.Zones) do
        if oxtarget then
            burgerZones[#burgerZones + 1] = exports.ox_target:addSphereZone({
                coords = vec3(v.coords.x, v.coords.y, v.coords.z),
                radius = v.radius,
                debug = false,
                options = {
                    {
                        icon = v.icon,
                        label = v.label,
                        onSelect = function()
                            TriggerEvent(v.event)
                        end,
                        groups = v.job,
                    }
                }
            })
        else
            exports['qb-target']:AddCircleZone('burgerShotZone' .. k, v.coords, v.radius, {
                name = 'burgerShotZone' .. k,
                debugPoly = false,
                useZ = true,
            }, {
                options = {
                    { event = v.event, icon = v.icon, label = v.label, job = v.job, },
                },
                distance = 1.5
            })
            burgerZones[#burgerZones + 1] = 'burgerShotZone' .. k
        end
    end
end

function removeJobZones()
    for i = 1, #burgerZones do
        if oxtarget then
            exports.ox_target:removeZone(burgerZones[i])
        else
            exports['qb-target']:RemoveZone(burgerZones[i])
        end
    end
    table.wipe(burgerZones)
end

AddEventHandler('un_burgershot:client:frontTray', function()
    if ox_inv then
        exports.ox_inventory:openInventory('stash', { id = 'BS_Front_Tray_1' })
    else
        TriggerEvent('inventory:client:SetCurrentStash', 'BS_Front_Tray_1')
        TriggerServerEvent('inventory:server:OpenInventory', 'stash', 'BS_Front_Tray_1', {
            maxweight = 75000,
            slots = 10,
        })
    end
end)

AddEventHandler('un_burgershot:client:frontTray2', function()
    if ox_inv then
        exports.ox_inventory:openInventory('stash', { id = 'BS_Front_Tray_2' })
    else
        TriggerEvent('inventory:client:SetCurrentStash', 'BS_Front_Tray_2')
        TriggerServerEvent('inventory:server:OpenInventory', 'stash', 'BS_Front_Tray_2', {
            maxweight = 75000,
            slots = 10,
        })
    end
end)

AddEventHandler('un_burgershot:client:passThrough', function()
    if ox_inv then
        exports.ox_inventory:openInventory('stash', { id = 'BS_Storage' })
    else
        TriggerEvent('inventory:client:SetCurrentStash', 'BS_Storage')
        TriggerServerEvent('inventory:server:OpenInventory', 'stash', 'BS_Storage', {
            maxweight = 1500000,
            slots = 200,
        })
    end
end)

AddEventHandler('un_burgershot:client:ingredientStore', function()
    if ox_inv then
        exports.ox_inventory:openInventory('shop', { id = 1, type = 'Ingredients - Burgershot' })
    else
        TriggerServerEvent('inventory:server:OpenInventory', 'shop', 'burgershot', Config.Items)
    end
end)

RegisterNetEvent('un_burgershot:client:packingMenu', function()
    openPackingMainMenu()
end)

AddEventHandler('un_burgershot:client:ToggleDuty', function()
    -- Play notepad writing animation
    toggleEmotes(true, 'notepad')

    -- Show progress circle while writing
    if lib.progressCircle({
            duration = 3000,
            position = 'bottom',
            label = 'Signing in/out..',
            useWhileDead = false,
            canCancel = true,
            disable = { move = false, car = false, mouse = false, combat = true, },
        }) then
        -- Use built-in QBX/QB Core toggle duty system
        if GetResourceState('qbx_core') == 'started' or GetResourceState('qb-core') == 'started' then
            TriggerServerEvent('QBCore:ToggleDuty')
        else
            -- ESX doesn't have built-in toggle duty, use custom callback
            lib.callback.await('un_burgershot:server:toggleDuty', false)
        end
    end

    -- Stop animation
    toggleEmotes(false)
end)

RegisterNetEvent('un_burgershot:client:Eat', function(itemName, itemSlot, emote)
    if GetInvokingResource() then return end
    toggleEmotes(true, emote)
    if lib.progressCircle({
            duration = 5000,
            position = 'bottom',
            label = 'Munching..',
            useWhileDead = true,
            canCancel = true,
            disable = { move = false, car = false, mouse = false, combat = true, },
        }) then
        toggleEmotes(false)
        handleStatus('hunger', itemName)
        lib.callback.await('un_burgershot:server:removeConsumable', false, itemName, itemSlot)
    else
        toggleEmotes(false)
    end
end)

RegisterNetEvent('un_burgershot:client:Drink', function(itemName, itemSlot, emote)
    if GetInvokingResource() then return end
    toggleEmotes(true, emote)
    if lib.progressCircle({
            duration = 5000,
            position = 'bottom',
            label = 'Drinking..',
            useWhileDead = true,
            canCancel = true,
            disable = { move = false, car = false, mouse = false, combat = true, },
        }) then
        toggleEmotes(false)
        handleStatus('thirst', itemName)
        lib.callback.await('un_burgershot:server:removeConsumable', false, itemName, itemSlot)
    else
        toggleEmotes(false)
    end
end)

RegisterNetEvent('un_burgershot:client:OpenPackage', function(item, metadata)
    -- Step 1: kirim metadata ke server untuk disimpan
    TriggerServerEvent('un_burgershot:server:setPendingPackage', metadata)

    local success = lib.progressCircle({
        duration = 4000,
        label = 'Membuka paket...',
        position = 'bottom',
        useWhileDead = false,
        canCancel = true,
        disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_player' }
    })

    if success then
        -- Step 3: panggil consumePackage (server akan ambil dari pendingPackages)
        local result, message = lib.callback.await('un_burgershot:server:consumePackage', false)
        if result then
            lib.notify({ description = 'Kamu menerima isi paket.', type = 'success' })
        else
            lib.notify({ description = message or 'Gagal membuka paket.', type = 'error' })
        end
    else
        TriggerServerEvent('un_burgershot:server:cancelPackage')
    end
end)

RegisterNetEvent('un_burgershot:client:makeFood', function()
    if GetInvokingResource() then return end
    toggleEmotes(true, 'bbqf')
    if lib.progressCircle({
            duration = Config.CookDuration,
            position = 'bottom',
            label = 'Making food..',
            useWhileDead = true,
            canCancel = false,
            disable = { move = false, car = false, mouse = false, combat = true, },
        }) then
        toggleEmotes(false)
        TriggerEvent('un_burgershot:client:cookBurgers')
    end
end)

RegisterNetEvent('un_burgershot:client:makeFries', function()
    if GetInvokingResource() then return end
    toggleEmotes(true, 'bbqf')
    if lib.progressCircle({
            duration = Config.CookDuration,
            position = 'bottom',
            label = 'Making some crispy fries..',
            useWhileDead = true,
            canCancel = false,
            disable = { move = false, car = false, mouse = false, combat = true, },
        }) then
        toggleEmotes(false)
        ExecuteCommand('emotecancel')
        TriggerEvent('un_burgershot:client:friesStation')
    end
end)

RegisterNetEvent('un_burgershot:client:makeDrink', function()
    if GetInvokingResource() then return end
    ExecuteCommand('e parkingmeter')
    if lib.progressCircle({
            duration = Config.CookDuration,
            position = 'bottom',
            label = 'Making Drinks..',
            useWhileDead = true,
            canCancel = false,
            disable = { move = false, car = false, mouse = false, combat = true, },
        }) then
        ExecuteCommand('emotecancel')
        TriggerEvent('un_burgershot:client:drinkStation')
    end
end)

local function getItemLabel(itemName)
    if ox_inv then
        local item = exports.ox_inventory:Items(itemName)
        return item and item.label or itemName
    end
    return itemName
end

local function formatDescription(requires, ingredients)
    local stock = lib.callback.await('un_burgershot:server:getStashStock', false, ingredients)
    local stockParts = {}

    for _, ingredient in pairs(ingredients) do
        local count = stock[ingredient.ing] or 0
        local label = getItemLabel(ingredient.ing)
        table.insert(stockParts, count .. 'x ' .. label)
    end

    local stockText = table.concat(stockParts, ' | ')
    return requires .. '\nStock: ' .. stockText
end

AddEventHandler('un_burgershot:client:cookBurgers', function()
    local burgerShot = 'bs_info'
    local burgerBleederIngredients = { { ing = 'burger-bun', amount = 1 }, { ing = 'burger-raw', amount = 1 }, { ing = 'burger-lettuce', amount = 1 }, { ing = 'burger-tomato', amount = 1 } }
    local burgerTorpedoIngredients = { { ing = 'burger-bun', amount = 1 }, { ing = 'burger-raw', amount = 1 } }
    local burgerMeatfreeIngredients = { { ing = 'burger-bun', amount = 1 }, { ing = 'burger-lettuce', amount = 1 }, { ing = 'burger-tomato', amount = 1 } }

    local bsMenu = {
        id = burgerShot,
        title = 'Burger Station',
        options = {
            {
                title = 'Burger',
                description = formatDescription('Requires: 5x Bun | 5x Raw Patty | 5x Lettuce | 5x Tomato',
                    burgerBleederIngredients),
                icon = 'fa-solid fa-burger',
                onSelect = function()
                    lib.callback.await('un_burgershot:server:handleFood', false, 'burger')
                end,
            },
            {
                title = 'Kentang Goreng',
                description = formatDescription('Requires: 5x Bun | 5x Raw Patty | 5x Lettuce | 5x Tomato',
                    burgerBleederIngredients),
                icon = 'fa-solid fa-burger',
                onSelect = function()
                    lib.callback.await('un_burgershot:server:handleFood', false, 'burger')
                end,
            },
            -- {
            --     title = 'Moneyshot Burger',
            --     description = formatDescription('Requires: 1x Bun | 1x Raw Patty | 1x Lettuce | 1x Tomato',
            --         burgerBleederIngredients),
            --     icon = 'fa-solid fa-burger',
            --     onSelect = function()
            --         lib.callback.await('un_burgershot:server:handleFood', false, 'burger-moneyshot')
            --     end,
            -- },
            -- {
            --     title = 'Torpedo Burger',
            --     description = formatDescription('Requires: 1x Bun | 1x Raw Patty', burgerTorpedoIngredients),
            --     icon = 'fa-solid fa-burger',
            --     onSelect = function()
            --         lib.callback.await('un_burgershot:server:handleFood', false, 'burger-torpedo')
            --     end,
            -- },
            -- {
            --     title = 'Heartstopper Burger',
            --     description = formatDescription('Requires: 1x Bun | 1x Raw Patty | 1x Lettuce | 1x Tomato',
            --         burgerBleederIngredients),
            --     icon = 'fa-solid fa-burger',
            --     onSelect = function()
            --         lib.callback.await('un_burgershot:server:handleFood', false, 'burger-heartstopper')
            --     end,
            -- },
            -- {
            --     title = 'Meat-free Burger',
            --     description = formatDescription('Requires: 1x Bun | 1x Lettuce | 1x Tomato', burgerMeatfreeIngredients),
            --     icon = 'fa-solid fa-burger',
            --     onSelect = function()
            --         lib.callback.await('un_burgershot:server:handleFood', false, 'burger-meatfree')
            --     end,
            -- },
        }
    }
    lib.registerContext(bsMenu)
    lib.showContext(burgerShot)
end)

AddEventHandler('un_burgershot:client:drinkStation', function()
    local burgerShot = 'bs_info'
    local sodaIngredients = { { ing = 'burger-sodasyrup', amount = 1 } }
    local milkshakeIngredients = { { ing = 'burger-mshakeformula', amount = 1 } }

    local bsMenu = {
        id = burgerShot,
        title = 'Drink Station',
        options = {
            {
                title = 'Cola',
                description = formatDescription('Requires: 5x Soda Syrup', sodaIngredients),
                icon = 'fa-solid fa-mug-hot',
                onSelect = function()
                    lib.callback.await('un_burgershot:server:handleFood', false, 'cola')
                end,
            },
            {
                title = 'Green Tea',
                description = formatDescription('Requires: 5x Soda Syrup', sodaIngredients),
                icon = 'fa-solid fa-mug-hot',
                onSelect = function()
                    lib.callback.await('un_burgershot:server:handleFood', false, 'greentea')
                end,
            },

        }
    }
    lib.registerContext(bsMenu)
    lib.showContext(burgerShot)
end)

AddEventHandler('un_burgershot:client:friesStation', function()
    local burgerShot = 'bs_info'
    local friesIngredients = { { ing = 'burger-potato', amount = 2 } }

    local bsMenu = {
        id = burgerShot,
        title = 'Fries Station',
        options = {
            {
                title = 'Fries',
                description = formatDescription('Requires: 2x Potato', friesIngredients),
                icon = 'fa-solid fa-fire-burner',
                onSelect = function()
                    lib.callback.await('un_burgershot:server:handleFood', false, 'kentanggoreng')
                end,
            },
        }
    }
    lib.registerContext(bsMenu)
    lib.showContext(burgerShot)
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() == resourceName then
        removeJobZones()
    end
end)
