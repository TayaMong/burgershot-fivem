return {
    CookDuration = 10000,
    BlipCoords = vec3(-1194.66, -894.56, 14.0),
    HungerFill = { -- How much they fill your hunger
        ['burger-bleeder'] = { emote = 'burger', amt = math.random(48, 54) },
        -- ['burger-moneyshot'] = { emote = 'burger', amt = math.random(48, 54) },
        -- ['burger-torpedo'] = { emote = 'burger', amt = math.random(48, 54) },
        -- ['burger-heartstopper'] = { emote = 'burger', amt = math.random(48, 54) },
        -- ['burger-meatfree'] = { emote = 'burger', amt = math.random(48, 54) },
        -- ['burger-fries'] = { emote = 'fries', amt = math.random(48, 54) },
    },
    ThirstFill = { -- How much they fill your thirst.
        ['burger-softdrink'] = { emote = 'bsdrink', amt = math.random(48, 54) },
        ['burger-mshake'] = { emote = 'bsdrink', amt = math.random(48, 54) },
    },
    Zones = {
        { coords = vec3(-1199.2461, -895.1953, 15.1481), radius = 0.5, icon = 'far fa-clipboard',           event = 'un_burgershot:client:ToggleDuty',      label = 'Toggle Duty',  job = 'restorant' },
        { coords = vec3(-1189.6445, -896.6673, 14.3787), radius = 0.5, icon = 'far fa-clipboard',           event = 'un_burgershot:client:frontTray',       label = 'Food Tray',    type = 'stash',    stashLabel = 'BS_Front_Tray_1', slots = 10, weight = 75000 },
        { coords = vec3(-1185.3422, -901.3644, 14.7273), radius = 0.9, icon = 'fa-solid fa-beer-mug-empty', event = 'un_burgershot:client:drinkStation',    label = 'Make Drinks',  job = 'restorant' },
        { coords = vec3(-1186.9186, -902.2254, 14.0258), radius = 0.9, icon = 'fa-solid fa-burger',         event = 'un_burgershot:client:cookBurgers',     label = 'Make Burgers', job = 'restorant' },
        { coords = vec3(-1188.2937, -903.1975, 14.0983), radius = 0.7, icon = 'fa-solid fa-fire-burner',    event = 'un_burgershot:client:friesStation',    label = 'Make Fries',   job = 'restorant' },
        { coords = vec3(-1205.19, -893.75, 14.0),        radius = 0.7, icon = 'fa-solid fa-box-open',       event = 'un_burgershot:client:ingredientStore', label = 'Ingredients',  job = 'restorant', type = 'shop' },
        -- { coords = vec3(-1197.45, -904.15, 14.38),       radius = 0.7, icon = 'far fa-clipboard',           event = 'un_burgershot:client:passThrough',     label = 'Storage',      job = 'restorant', type = 'stash',                 stashLabel = 'BS_Storage', slots = 200,   weight = 1500000 },
        { coords = vec3(-1189.6445, -896.6673, 14.3787), radius = 0.5, icon = 'far fa-clipboard',           event = 'un_burgershot:client:frontTray2',      label = 'Food Tray 2',  type = 'stash',    stashLabel = 'BS_Front_Tray_2', slots = 10, weight = 75000 },
        { coords = vec3(-1182.8375, -897.7396, 14.3894), radius = 0.8, icon = 'fa-solid fa-box-open',       event = 'un_burgershot:client:packingMenu',     label = 'Packing Menu', job = 'restorant' },
    },
    Items = { -- qb-inventory, ew
        label = 'Shop',
        slots = 7,
        items = {
            [1] = { name = 'burger-bun', price = 0, amount = 500, info = {}, type = 'item', slot = 1, },
            [2] = { name = 'burger-raw', price = 0, amount = 500, info = {}, type = 'item', slot = 2, },
            [3] = { name = 'burger-tomato', price = 0, amount = 500, info = {}, type = 'item', slot = 3, },
            [4] = { name = 'burger-lettuce', price = 0, amount = 500, info = {}, type = 'item', slot = 4, },
            [5] = { name = 'burger-potato', price = 0, amount = 500, info = {}, type = 'item', slot = 5, },
            [6] = { name = 'burger-mshakeformula', price = 0, amount = 500, info = {}, type = 'item', slot = 6, },
            [7] = { name = 'burger-sodasyrup', price = 0, amount = 500, info = {}, type = 'item', slot = 7, },
        }
    },
    Emotes = {
        burger = { prop = `prop_cs_burger_01`, bone = 18905, anim = 'mp_player_int_eat_burger', dict = 'mp_player_inteat@burger', coords = vec3(0.130000, 0.050000, 0.020000), rot = vec3(-50.000000, 16.000000, 60.000000) },
        bbqf = { prop = `prop_fish_slice_01`, bone = 28422, anim = 'idle_b', dict = 'amb@prop_human_bbq@male@idle_a', coords = vec3(0.0, 0.0, 0.0), rot = vec3(0.0, 0.0, 0.0) },
        fries = { prop = `prop_food_bs_chips`, bone = 18905, anim = 'mp_player_int_eat_burger_fp', dict = 'mp_player_inteat@burger', coords = vec3(0.090000, -0.060000, 0.050000), rot = vec3(300.000000, 150.000000, 0.000000) },
        bsdrink = { prop = `prop_food_bs_juice02`, bone = 28422, anim = 'idle_c', dict = 'amb@world_human_drinking@coffee@male@idle_a', coords = vec3(0.02, 0.0, -0.10), rot = vec3(0.0, 0.0, -0.50) },
        notepad = { prop = `prop_notepad_01`, bone = 18905, anim = 'base', dict = 'missheistdockssetup1clipboard@base', coords = vec3(0.1, 0.02, 0.05), rot = vec3(10.0, 0.0, 0.0), prop2 = `prop_pencil_01`, bone2 = 58866, coords2 = vec3(0.11, -0.02, 0.001), rot2 = vec3(-120.0, 0.0, 0.0) },
    }
}
