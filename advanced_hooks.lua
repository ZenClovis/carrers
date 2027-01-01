-- Hooks avancés avec vérification d'exclusivité (Mineclonia & VoxeLibre)

-- Interception native du troc villageois (mobs_mc:trade_<joueur>)
local orig_create_detached_trade = minetest.create_detached_inventory
function minetest.create_detached_inventory(inv_name, callbacks, player_name)
    if inv_name and inv_name:find("^mobs_mc:trade_") and type(callbacks) == "table" then
        local orig_allow_take = callbacks.allow_take
        callbacks.allow_take = function(inv, listname, index, stack, player)
            if listname == "output" and player and stack and not stack:is_empty() then
                if not carrers.check_exclusive(player, "VTrade", stack:get_name()) then
                    return 0
                end
            end
            if orig_allow_take then return orig_allow_take(inv, listname, index, stack, player) end
            return stack:get_count()
        end

        local orig_on_take = callbacks.on_take
        callbacks.on_take = function(inv, listname, index, stack, player)
            if listname == "output" and player and stack and not stack:is_empty() then
                carrers.trigger_action(player, "VTrade", stack:get_name())
            end
            if orig_on_take then return orig_on_take(inv, listname, index, stack, player) end
        end

        local orig_on_move = callbacks.on_move
        callbacks.on_move = function(inv, from_list, from_index, to_list, to_index, count, player)
            if from_list == "output" and player and count and count > 0 then
                local p_inv = player:get_inventory()
                local stack = p_inv and p_inv:get_stack(to_list, to_index)
                if stack and not stack:is_empty() then
                    carrers.trigger_action(player, "VTrade", stack:get_name())
                end
            end
            if orig_on_move then return orig_on_move(inv, from_list, from_index, to_list, to_index, count, player) end
        end
    end
    return orig_create_detached_trade(inv_name, callbacks, player_name)
end

minetest.register_on_mods_loaded(function()

    -- =========================================================================
    -- 1. STRIP LOGS (Écorçage des bûches) & COLLECT (Miel, Compost, Baies)
    -- =========================================================================
    for node_name, def in pairs(minetest.registered_nodes) do
        -- Écorçage via clic droit sur les bûches (Mineclonia)
        if (node_name:find("^mcl_trees:tree_") or node_name:find("^mcl_core:.*tree")) and def.on_rightclick then
            local old_rc = def.on_rightclick
            minetest.override_item(node_name, {
                on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
                    local wield = clicker and clicker:is_player() and clicker:get_wielded_item():get_name() or ""
                    if wield:find("axe") then
                        local stripped_guess = node.name:gsub("tree_", "stripped_"):gsub("tree", "stripped_oak")
                        if not carrers.check_exclusive(clicker, "StripLogs", stripped_guess) then
                            return itemstack
                        end
                    end
                    local res = old_rc(pos, node, clicker, itemstack, pointed_thing)
                    local new_node = minetest.get_node(pos)
                    if new_node.name ~= node.name and new_node.name:find("stripped") then
                        carrers.trigger_action(clicker, "StripLogs", new_node.name)
                    end
                    return res
                end
            })
        end

        -- Récolte (Ruches, Composteurs, Buissons à baies)
        if (node_name:find("^mcl_beehives:") or node_name:find("^mcl_composter") or node_name:find("berry_bush")) and def.on_rightclick then
            local old_rc = def.on_rightclick
            minetest.override_item(node_name, {
                on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
                    if not carrers.check_exclusive(clicker, "Collect", node.name) then
                        return itemstack
                    end
                    local before_node = minetest.get_node(pos)
                    local res = old_rc(pos, node, clicker, itemstack, pointed_thing)
                    local after_node = minetest.get_node(pos)
                     if before_node.name ~= after_node.name or before_node.param2 ~= after_node.param2 then
                        local target_name = before_node.name
                        if target_name:find("^mcl_composters:composter") then
                            target_name = "mcl_composters:composter"
                        elseif target_name:find("^mcl_beehives:beehive") then
                            target_name = "mcl_beehives:beehive"
                        elseif target_name:find("^mcl_beehives:bee_nest") then
                            target_name = "mcl_beehives:bee_nest"
                        end
                        carrers.trigger_action(clicker, "Collect", target_name)
                    end
                    return res
                end
            })
        end
    end

    -- Écorçage via clic droit des haches (VoxeLibre)
    for tool_name, def in pairs(minetest.registered_tools) do
        if tool_name:find("axe") and def.on_place then
            local old_place = def.on_place
            minetest.override_item(tool_name, {
                on_place = function(itemstack, placer, pointed_thing)
                    if pointed_thing and pointed_thing.type == "node" then
                        local pos = pointed_thing.under
                        local before = minetest.get_node(pos).name
                        if before:find("tree") then
                            if not carrers.check_exclusive(placer, "StripLogs", "any") then
                                return itemstack
                            end
                        end
                        local res = old_place(itemstack, placer, pointed_thing)
                        local after = minetest.get_node(pos).name
                        if before ~= after and after:find("stripped") then
                            carrers.trigger_action(placer, "StripLogs", after)
                        end
                        return res
                    end
                    return old_place(itemstack, placer, pointed_thing)
                end
            })
        end
    end

    local hooked_funcs = {}

    -- =========================================================================
    -- 2. SMELT & BAKE (Fours, Hauts-fourneaux, Fumoirs - clic normal & Shift-clic)
    -- =========================================================================
    for fname, def in pairs(minetest.registered_nodes) do
        if fname:find("^mcl_furnaces:") or fname:find("^mcl_blast_furnace:") or fname:find("^mcl_smoker:") then
            local orig_allow_take = def.allow_metadata_inventory_take
            local orig_allow_move = def.allow_metadata_inventory_move
            local orig_on_take = def.on_metadata_inventory_take
            local orig_on_move = def.on_metadata_inventory_move

            if not (orig_on_take and hooked_funcs[orig_on_take]) then
                local function get_furnace_action(node_name, item_name)
                    if node_name:find("smoker") or item_name:find("cooked") or item_name:find("bread") or item_name:find("baked") then
                        return "Bake"
                    end
                    return "Smelt"
                end

                local new_allow_take = function(pos, listname, index, stack, player)
                    if listname == "dst" and player and stack and not stack:is_empty() then
                        local item = stack:get_name()
                        if not carrers.check_exclusive(player, get_furnace_action(fname, item), item) then
                            return 0
                        end
                    end
                    if orig_allow_take then return orig_allow_take(pos, listname, index, stack, player) end
                    return stack:get_count()
                end

                local new_allow_move = function(pos, from_list, from_index, to_list, to_index, count, player)
                    if from_list == "dst" and player then
                        local inv = minetest.get_meta(pos):get_inventory()
                        local stack = inv:get_stack(from_list, from_index)
                        if stack and not stack:is_empty() then
                            local item = stack:get_name()
                            if not carrers.check_exclusive(player, get_furnace_action(fname, item), item) then
                                return 0
                            end
                        end
                    end
                    if orig_allow_move then return orig_allow_move(pos, from_list, from_index, to_list, to_index, count, player) end
                    return count
                end

                local new_on_take = function(pos, listname, index, stack, player)
                    if listname == "dst" and player and stack and not stack:is_empty() then
                        local item = stack:get_name()
                        local act = get_furnace_action(fname, item)
                        for _ = 1, stack:get_count() do
                            carrers.trigger_action(player, act, item)
                        end
                    end
                    if orig_on_take then return orig_on_take(pos, listname, index, stack, player) end
                end

                local new_on_move = function(pos, from_list, from_index, to_list, to_index, count, player)
                    if from_list == "dst" and player and count and count > 0 then
                        -- Récupère l'objet qui vient d'être déposé dans l'inventaire du joueur
                        local p_inv = player:get_inventory()
                        local stack = p_inv and p_inv:get_stack(to_list, to_index)
                        if stack and not stack:is_empty() then
                            local item = stack:get_name()
                            local act = get_furnace_action(fname, item)
                            for _ = 1, count do
                                carrers.trigger_action(player, act, item)
                            end
                        end
                    end
                    if orig_on_move then return orig_on_move(pos, from_list, from_index, to_list, to_index, count, player) end
                end

                hooked_funcs[new_on_take] = true
                minetest.override_item(fname, {
                    allow_metadata_inventory_take = new_allow_take,
                    allow_metadata_inventory_move = new_allow_move,
                    on_metadata_inventory_take = new_on_take,
                    on_metadata_inventory_move = new_on_move,
                })
            end
        end
    end

    -- =========================================================================
    -- 3. BREW (Alambic / Potions - toutes les variantes mcl_brewing:stand*)
    -- =========================================================================
    local function is_brewed_potion(item_name)
        if not item_name or item_name == "" then return false end
        -- Exclut les fioles vides et les simples fioles d'eau non infusées
        if item_name:find("glass_bottle") or item_name == "mcl_potions:water" then
            return false
        end
        return item_name:find("^mcl_potions:") ~= nil or item_name:find("potion") ~= nil
    end

    for sname, def in pairs(minetest.registered_nodes) do
        if sname:find("^mcl_brewing:stand") then
            local orig_allow = def.allow_metadata_inventory_take
            local orig_take = def.on_metadata_inventory_take
            if not (orig_take and hooked_funcs[orig_take]) then
                local new_allow = function(pos, listname, index, stack, player)
                    if player and is_brewed_potion(stack:get_name()) then
                        if not carrers.check_exclusive(player, "Brew", stack:get_name()) then
                            return 0
                        end
                    end
                    if orig_allow then return orig_allow(pos, listname, index, stack, player) end
                    return stack:get_count()
                end
                local new_take = function(pos, listname, index, stack, player)
                    if player and is_brewed_potion(stack:get_name()) then
                        carrers.trigger_action(player, "Brew", stack:get_name())
                    end
                    if orig_take then return orig_take(pos, listname, index, stack, player) end
                end
                hooked_funcs[new_take] = true
                minetest.override_item(sname, {
                    allow_metadata_inventory_take = new_allow,
                    on_metadata_inventory_take = new_take,
                })
            end
        end
    end

    -- =========================================================================
    -- 4. ENCHANT & REPAIR (Table d'enchantement & Enclume)
    -- =========================================================================
    local enchant_def = minetest.registered_nodes["mcl_enchanting:table"]
    if enchant_def then
        local orig_rc = enchant_def.on_rightclick
        minetest.override_item("mcl_enchanting:table", {
            on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
                if not carrers.check_exclusive(clicker, "Enchant", "any") then
                    return itemstack
                end
                if orig_rc then return orig_rc(pos, node, clicker, itemstack, pointed_thing) end
            end
        })
    end

    -- Détection synchronisée au clic exact sur les boutons 1, 2 ou 3 de la table d'enchantement
    if minetest.get_modpath("mcl_enchanting") and mcl_enchanting then
        local last_enchant_time = {}

        minetest.register_on_player_receive_fields(function(player, formname, fields)
            if formname:find("enchant") and fields then
                local slot = nil
                for k, _ in pairs(fields) do
                    if k:find("1") then slot = "slot_1" break
                    elseif k:find("2") then slot = "slot_2" break
                    elseif k:find("3") then slot = "slot_3" break
                    end
                end

                if slot then
                    local pname = player:get_player_name()
                    local now = minetest.get_us_time()
                    if not last_enchant_time[pname] or (now - last_enchant_time[pname]) > 300000 then
                        last_enchant_time[pname] = now

                        local inv = minetest.get_inventory({ type = "detached", name = "mcl_enchanting:" .. pname })
                        local item_name = nil
                        if inv then
                            local stack = inv:get_stack("item", 1)
                            if stack and not stack:is_empty() then
                                item_name = stack:get_name():gsub("_enchanted$", "")
                            end
                        end

                        local jdef = carrers.jobs["enchanteur"]
                        local actions = jdef and jdef.actions and jdef.actions["Enchant"]
                        local chosen_target = "any"

                        if actions and actions[slot] then
                            chosen_target = slot
                        elseif actions and item_name and actions[item_name] then
                            chosen_target = item_name
                        end

                        minetest.after(0.05, function()
                            if player and player:is_player() then
                                carrers.trigger_action(player, "Enchant", chosen_target)
                            end
                        end)
                    end
                end
            end
        end)
    end

    -- Enclume : branchement direct sur on_metadata_inventory_take / allow_metadata_inventory_take (Mineclonia & VoxeLibre)
    local anvils = { "mcl_anvils:anvil", "mcl_anvils:anvil_damage_1", "mcl_anvils:anvil_damage_2" }
    for _, aname in ipairs(anvils) do
        local def = minetest.registered_nodes[aname]
        if def then
            local orig_allow_take = def.allow_metadata_inventory_take
            local orig_on_take = def.on_metadata_inventory_take

            if not (orig_on_take and hooked_funcs[orig_on_take]) then
                local new_allow_take = function(pos, listname, index, stack, player)
                    if listname == "output" and player and stack and not stack:is_empty() then
                        local inv = minetest.get_meta(pos):get_inventory()
                        local input1 = inv:get_stack("input", 1)
                        local input2 = inv:get_stack("input", 2)
                        -- Vérifie l'exclusivité uniquement s'il s'agit d'une vraie fusion/réparation (2 entrées)
                        if not input1:is_empty() and not input2:is_empty() then
                            local item_name = stack:get_name()
                            local clean_item = item_name:gsub("_enchanted$", "")
                            local is_book_ench = input1:get_name():find("book") or input2:get_name():find("book")
                            local has_ench = is_book_ench or stack:get_meta():get_string("mcl_enchanting:enchantments") ~= "" or item_name:find("_enchanted")
                            local act = has_ench and "Enchant" or "Repair"
                            if not carrers.check_exclusive(player, act, clean_item) then
                                return 0
                            end
                        end
                    end
                    if orig_allow_take then
                        return orig_allow_take(pos, listname, index, stack, player)
                    end
                    return stack:get_count()
                end

                local new_on_take = function(pos, listname, index, stack, player)
                    if listname == "output" and player and stack and not stack:is_empty() then
                        local meta = minetest.get_meta(pos)
                        local inv = meta:get_inventory()
                        local input1 = inv:get_stack("input", 1)
                        local input2 = inv:get_stack("input", 2)
                        local player_level = mcl_experience and mcl_experience.get_level(player) or 999
                        local anvil_costs = meta:get_int("mcl_anvil:xp_cost")

                        -- Vérifie que le joueur a assez d'XP (ou créatif) et qu'il y a bien 2 objets fusionnés (pas un simple renommage)
                        if (minetest.is_creative_enabled(player:get_player_name()) or player_level >= anvil_costs)
                           and not input1:is_empty() and not input2:is_empty() then
                            local item_name = stack:get_name()
                            local clean_item = item_name:gsub("_enchanted$", "")
                            local is_book_ench = input1:get_name():find("book") or input2:get_name():find("book")
                            local has_ench = is_book_ench or stack:get_meta():get_string("mcl_enchanting:enchantments") ~= "" or item_name:find("_enchanted")
                            local act = has_ench and "Enchant" or "Repair"
                            carrers.trigger_action(player, act, clean_item)
                        end
                    end
                    if orig_on_take then
                        return orig_on_take(pos, listname, index, stack, player)
                    end
                end

                hooked_funcs[new_on_take] = true
                minetest.override_item(aname, {
                    allow_metadata_inventory_take = new_allow_take,
                    on_metadata_inventory_take = new_on_take,
                })
            end
        end
    end

    -- =========================================================================
    -- 5. FISHING (Pêche à la ligne - branchement natif sur ent._dive)
    -- =========================================================================
    for tool_name, def in pairs(minetest.registered_tools) do
        if tool_name:find("fishing_rod") then
            local orig_sec = def.on_secondary_use
            local orig_place = def.on_place

            local function handle_fishing_hook(itemstack, user, pointed_thing, orig_fn)
                if not user or not user:is_player() then
                    return orig_fn and orig_fn(itemstack, user, pointed_thing) or itemstack
                end
                if not carrers.check_exclusive(user, "Fishing", "any") then
                    return itemstack
                end

                local pname = user:get_player_name()
                local pos = user:get_pos()

                -- Vérifie si le flotteur du joueur est en train de mordre (ent._dive == true) JUSTE AVANT d'exécuter fish()
                local was_diving = false
                for _, obj in ipairs(minetest.get_objects_inside_radius(pos, 125)) do
                    local ent = obj:get_luaentity()
                    if ent and ent.objtype == "fishing" and ent.player == pname and ent._dive == true then
                        was_diving = true
                        break
                    end
                end

                -- Mémorise l'inventaire juste avant l'ajout de la prise par fish()
                local before = {}
                if was_diving then
                    for _, s in ipairs(user:get_inventory():get_list("main") or {}) do
                        if not s:is_empty() then
                            local n = s:get_name()
                            before[n] = (before[n] or 0) + s:get_count()
                        end
                    end
                end

                -- Exécute la fonction officielle de pêche du jeu
                local res = orig_fn and orig_fn(itemstack, user, pointed_thing) or itemstack

                -- Si ent._dive était true, le jeu vient d'ajouter la prise exacte dans l'inventaire (ou au sol si plein)
                if was_diving then
                    local caught_item = "any"
                    for _, s in ipairs(user:get_inventory():get_list("main") or {}) do
                        if not s:is_empty() then
                            local n = s:get_name()
                            if n ~= tool_name and s:get_count() > (before[n] or 0) then
                                caught_item = n
                                break
                            end
                        end
                    end
                    carrers.trigger_action(user, "Fishing", caught_item)
                end

                return res
            end

            minetest.override_item(tool_name, {
                on_secondary_use = function(itemstack, user, pointed_thing)
                    return handle_fishing_hook(itemstack, user, pointed_thing, orig_sec)
                end,
                on_place = function(itemstack, placer, pointed_thing)
                    return handle_fishing_hook(itemstack, placer, pointed_thing, orig_place)
                end,
            })
        end
    end

    -- =========================================================================
    -- 6. MOBS : MILK, SHEAR (par couleur), BREED, TAME, VTRADE
    -- =========================================================================
    for ent_name, def in pairs(minetest.registered_entities) do
        if ent_name:find("^mobs_mc:") and def.on_rightclick and not hooked_funcs[def.on_rightclick] then
            local old_rc = def.on_rightclick
            local new_rc = function(self, clicker)
                if not clicker or not clicker:is_player() then
                    return old_rc(self, clicker)
                end
                local ename = tostring((self and self.name) or ent_name or "")
                local wield_item = clicker:get_wielded_item()
                local wield = tostring((wield_item and wield_item:get_name()) or "")

                if ename:find("cow") and wield == "mcl_buckets:bucket_empty" then
                    if not carrers.check_exclusive(clicker, "Milk", "mobs_mc:cow") then return end
                end

                if ename == "mobs_mc:sheep" and wield:find("shears") then
                    local color = self.color or "white"
                    if not carrers.check_exclusive(clicker, "Shear", "mobs_mc:sheep_" .. color)
                       or not carrers.check_exclusive(clicker, "Shear", ename) then
                        return
                    end
                end

                if wield ~= "" then
                    if not carrers.check_exclusive(clicker, "Breed", ename) then return end
                    if not carrers.check_exclusive(clicker, "Tame", ename) then return end
                end

                if ename:find("villager") then
                    if not carrers.check_exclusive(clicker, "VTrade", "any") then return end
                end

                local was_tamed = (self.tamed == true) or (self.owner ~= nil and self.owner ~= "")
                local was_horny = (self.horny == true) or (self._love ~= nil and self._love > 0)
                local res = old_rc(self, clicker)
                local now_tamed = (self.tamed == true) or (self.owner ~= nil and self.owner ~= "")
                local now_horny = (self.horny == true) or (self._love ~= nil and self._love > 0)

                if ename:find("cow") and wield == "mcl_buckets:bucket_empty" then
                    local after_item = clicker:get_wielded_item()
                    local after_wield = tostring((after_item and after_item:get_name()) or "")
                    if after_wield:find("milk") or minetest.is_creative_enabled(clicker:get_player_name()) then
                        carrers.trigger_action(clicker, "Milk", "mobs_mc:cow")
                    end
                end
                if ename == "mobs_mc:sheep" and wield:find("shears") then
                    local color = self.color or "white"
                    carrers.trigger_action(clicker, "Shear", "mobs_mc:sheep_" .. color)
                    carrers.trigger_action(clicker, "Shear", ename)
                end
                if not was_tamed and now_tamed then
                    carrers.trigger_action(clicker, "Tame", ename)
                end
                if not was_horny and now_horny then
                    carrers.trigger_action(clicker, "Breed", ename)
                end

                return res
            end
            hooked_funcs[new_rc] = true
            def.on_rightclick = new_rc
        end
    end

    -- Hook natif Mineclonia pour Tame (tous les animaux + chevaux) et Breed (tous les animaux)
    if minetest.get_modpath("mcl_mobs") and mcl_mobs and mcl_mobs.mob_class then
        local mob_cls = mcl_mobs.mob_class

        -- 1. Apprivoisement universel (loups, chats, perroquets, chevaux, ânes, mules, lamas...)
        if mob_cls.just_tame then
            local orig_just_tame = mob_cls.just_tame
            mob_cls.just_tame = function(self, pos, tamer)
                local res = orig_just_tame(self, pos, tamer)
                if tamer and tamer:is_player() and self.name then
                    carrers.trigger_action(tamer, "Tame", self.name)
                end
                return res
            end
        end

        -- 2. Reproduction universelle (vaches, moutons, cochons, poules, chevaux...)
        if mob_cls.breed_interact then
            local orig_breed = mob_cls.breed_interact
            mob_cls.breed_interact = function(self, ...)
                local res = orig_breed(self, ...)
                if res and self.name and self.object then
                    local pos = self.object:get_pos()
                    -- Cherche le joueur proche qui vient de nourrir l'animal
                    local nearest_player = nil
                    local min_dist = 6
                    for _, p in ipairs(minetest.get_connected_players()) do
                        local d = vector.distance(p:get_pos(), pos)
                        if d < min_dist then
                            min_dist = d
                            nearest_player = p
                        end
                    end
                    if nearest_player then
                        carrers.trigger_action(nearest_player, "Breed", self.name)
                    end
                end
                return res
            end
        end
    end

    -- 4. Hook natif Mineclonia pour l'apprivoisement des chevaux, ânes, mules et lamas (mobs_mc.horse)
    if minetest.get_modpath("mobs_mc") and mobs_mc and mobs_mc.horse then
        local h_cls = mobs_mc.horse
        if h_cls.ai_step then
            local orig_ai = h_cls.ai_step
            h_cls.ai_step = function(self, dtime)
                local was_tamed = (self.tamed == true)
                local res = orig_ai(self, dtime)
                if not was_tamed and self.tamed == true and self.owner and self.owner ~= "" and self.name then
                    local owner_player = minetest.get_player_by_name(self.owner)
                    if owner_player then
                        carrers.trigger_action(owner_player, "Tame", self.name)
                    end
                end
                return res
            end
        end
    end

    -- =========================================================================
    -- 7. TNTBREAK (Destruction de blocs par TNT - Mineclonia & VoxeLibre)
    -- =========================================================================
    local mcl_tnt_mod = rawget(_G, "mcl_tnt")
    if minetest.get_modpath("mcl_tnt") and mcl_tnt_mod and mcl_tnt_mod.ignite then
        local orig_ignite = mcl_tnt_mod.ignite
        mcl_tnt_mod.ignite = function(pos)
            local nearest_player = nil
            local min_dist = 8
            for _, p in ipairs(minetest.get_connected_players()) do
                local d = vector.distance(p:get_pos(), pos)
                if not (d >= min_dist) then
                    min_dist = d
                    nearest_player = p:get_player_name()
                end
            end
            local ent_obj = orig_ignite(pos)
            if ent_obj and nearest_player then
                local luaent = ent_obj:get_luaentity()
                if luaent then
                    luaent._carrers_igniter = nearest_player
                end
            end
            return ent_obj
        end
    end

    if minetest.get_modpath("mcl_explosions") and mcl_explosions and mcl_explosions.explode then
        local orig_explode = mcl_explosions.explode
        mcl_explosions.explode = function(pos, strength, info, source)
            local igniter_name = nil
            if source then
                local luaent = source.get_luaentity and source:get_luaentity()
                if luaent and luaent._carrers_igniter then
                    igniter_name = luaent._carrers_igniter
                elseif source.is_player and source:is_player() then
                    igniter_name = source:get_player_name()
                end
            end

            -- Si allumée par redstone/chaîne sans joueur direct, prend le joueur proche
            if not igniter_name then
                local min_dist = 16
                for _, p in ipairs(minetest.get_connected_players()) do
                    local d = vector.distance(p:get_pos(), pos)
                    if not (d >= min_dist) then
                        min_dist = d
                        igniter_name = p:get_player_name()
                    end
                end
            end

            local r = math.ceil(strength or 4)
            local before_nodes = {}
            if igniter_name then
                for dx = -r, r do
                    for dy = -r, r do
                        for dz = -r, r do
                            local p = vector.offset(pos, dx, dy, dz)
                            local n = minetest.get_node(p).name
                            if n ~= "air" and n ~= "ignore" and not n:find("water") and not n:find("lava") and n ~= "mcl_tnt:tnt" then
                                table.insert(before_nodes, { pos = p, name = n })
                            end
                        end
                    end
                end
            end

            local res = orig_explode(pos, strength, info, source)

            if igniter_name and igniter_name ~= "" then
                local player = minetest.get_player_by_name(igniter_name)
                if player then
                    for _, entry in ipairs(before_nodes) do
                        local after_name = minetest.get_node(entry.pos).name
                        if after_name == "air" or after_name ~= entry.name then
                            carrers.trigger_action(player, "TNTBreak", entry.name)
                        end
                    end
                end
            end

            return res
        end
    end
end)