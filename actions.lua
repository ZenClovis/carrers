local S = carrers.S
local placed_cache = {}

local function pos_key(pos)
    return pos.x .. "," .. pos.y .. "," .. pos.z
end

-- Vérifie si une action est marquée "exclusive = true" dans un métier que le joueur ne possède pas
function carrers.check_exclusive(player, action_type, target_name)
    if not player or not player:is_player() then return true end
    local name = player:get_player_name()
    if minetest.check_player_privs(name, { carrers_admin = true }) then
        return true
    end

    local pdata = carrers.get_player_data(name)
    local required_job_name = nil
    local required_level = 1
    local has_job_but_low_level = false

    for job_id, job_def in pairs(carrers.jobs) do
        if job_def.actions and job_def.actions[action_type] then
            local reward = job_def.actions[action_type][target_name] or job_def.actions[action_type]["any"]
            if reward and reward.exclusive == true then
                local prog = pdata.jobs[job_id]
                local min_lvl = reward.min_level or 1
                if prog then
                    if prog.level >= min_lvl then
                        return true
                    else
                        has_job_but_low_level = true
                        required_job_name = job_def.name
                        required_level = min_lvl
                    end
                else
                    required_job_name = job_def.name
                    required_level = min_lvl
                end
            end
        end
    end

    if required_job_name then
        if has_job_but_low_level then
            minetest.chat_send_player(name, minetest.colorize("#FFAA00",
                S("[Carrers] Niveau insuffisant : disponible au niveau @1 pour le métier :", required_level) .. " " .. required_job_name))
        elseif required_level > 1 then
            minetest.chat_send_player(name, minetest.colorize("#FF5555",
                S("[Carrers] Action réservée au niveau @1 du métier :", required_level) .. " " .. required_job_name))
        else
            minetest.chat_send_player(name, minetest.colorize("#FF5555",
                S("[Carrers] Action réservée au métier :") .. " " .. required_job_name))
        end
        return false
    end

    return true
end

function carrers.trigger_action(player, action_type, target_name)
    if not player or not player:is_player() then return end
    local pos = player:get_pos()
    if not carrers.is_world_enabled(pos) then return end

    local name = player:get_player_name()
    local pdata = carrers.get_player_data(name)
    local cfg = carrers.config

    if pdata.frozen_until then
        if os.time() < pdata.frozen_until then
            return
        else
            pdata.frozen_until = nil
            carrers.save_player_data(name)
        end
    end

    for job_id, job_progress in pairs(pdata.jobs) do
        local job_def = carrers.jobs[job_id]
        if job_def and job_def.actions and job_def.actions[action_type] then
            local reward = job_def.actions[action_type][target_name] or job_def.actions[action_type]["any"]
            local lvl = job_progress.level
            if reward and (not reward.min_level or lvl >= reward.min_level) then
                local money_gain = reward.money
                local xp_gain = reward.xp
                if money_gain > 0 then
                    money_gain = money_gain * (1 + (lvl - 1) * cfg.income_level_multiplier)
                end
                if xp_gain > 0 then
                    xp_gain = xp_gain * (1 + (lvl - 1) * cfg.xp_level_multiplier)
                end

                money_gain = math.floor(money_gain * 100) / 100
                xp_gain = math.floor(xp_gain * 100) / 100

                carrers.economy.add_money(name, money_gain)
                job_progress.xp = math.max(0, job_progress.xp + xp_gain)

                local req_xp = cfg.get_required_xp(job_id, lvl)
                while job_progress.xp >= req_xp and lvl < (job_def.max_level or 100) do
                    job_progress.xp = job_progress.xp - req_xp
                    lvl = lvl + 1
                    job_progress.level = lvl
                    req_xp = cfg.get_required_xp(job_id, lvl)

                    if job_def.level_rewards and job_def.level_rewards[lvl] then
                        local lrew = job_def.level_rewards[lvl]
                        if lrew.money and lrew.money ~= 0 then
                            pdata.balance = (pdata.balance or 0) + lrew.money
                            carrers.save_player_data(name)
                            local sym = carrers.config.economy.currency_symbol
                            minetest.chat_send_player(name, minetest.colorize("#FFD700",
                                S("[Carrers] Bonus de niveau : +@1 @2 (Nouveau solde : @3 @4)", lrew.money, sym, pdata.balance, sym)))
                        end
                        if lrew.items then
                            local inv = player:get_inventory()
                            for _, item_str in ipairs(lrew.items) do
                                local stack = ItemStack(item_str)
                                if inv:room_for_item("main", stack) then
                                    inv:add_item("main", stack)
                                else
                                    minetest.add_item(player:get_pos(), stack)
                                end
                            end
                        end
                        if lrew.privs then
                            local privs = minetest.get_player_privs(name)
                            for _, p in ipairs(lrew.privs) do
                                privs[p] = true
                            end
                            minetest.set_player_privs(name, privs)
                        end
                        if lrew.message then
                            minetest.chat_send_player(name, minetest.colorize("#55FF55", "[Carrers] " .. lrew.message))
                        end
                    end

                    if cfg.levelup.sound and cfg.levelup.sound ~= "" then
                        minetest.sound_play(cfg.levelup.sound, { to_player = name, gain = 1.0 })
                    end
                    if cfg.levelup.chat_broadcast then
                        local msg_part = S("[Carrers] @1 est passé niveau @2 dans le métier :", name, lvl)
                        minetest.chat_send_all(minetest.colorize(job_def.color, msg_part) .. " " .. job_def.name .. " !")
                    end
                    if cfg.levelup.hud_banner then
                        local banner_part = S("NIVEAU SUPÉRIEUR (Niv. @1)", lvl)
                        local hud_id = player:hud_add({
                            type = "text",
                            position = { x = 0.5, y = 0.25 },
                            text = banner_part .. " : " .. minetest.get_translated_string("fr", job_def.name),
                            number = cfg.levelup.banner_color or 0xFFD700,
                            scale = { x = 2, y = 2 },
                        })
                        minetest.after(4, function()
                            if player and player:is_player() then
                                player:hud_remove(hud_id)
                            end
                        end)
                    end
                end
            end
        end
    end
    carrers.save_player_data(name)
end

-- 1. Place (Pose de blocs avec vérification d'exclusivité)
minetest.register_on_placenode(function(pos, newnode, placer)
    if not placer or not placer:is_player() then return end
    if not carrers.check_exclusive(placer, "Place", newnode.name) then
        minetest.remove_node(pos)
        return true
    end
    if carrers.config.anti_exploit_placed_blocks then
        placed_cache[pos_key(pos)] = true
    end
    carrers.trigger_action(placer, "Place", newnode.name)
end)

-- 2. Break (Cassage de blocs avec vérification d'exclusivité)
local old_node_dig = minetest.node_dig
function minetest.node_dig(pos, node, digger)
    if digger and digger:is_player() then
        local key = pos_key(pos)
        if not (carrers.config.anti_exploit_placed_blocks and placed_cache[key]) then
            if not carrers.check_exclusive(digger, "Break", node.name) then
                return
            end
        end
    end
    return old_node_dig(pos, node, digger)
end

minetest.register_on_dignode(function(pos, oldnode, digger)
    if not digger or not digger:is_player() then return end
    local key = pos_key(pos)
    if carrers.config.anti_exploit_placed_blocks and placed_cache[key] then
        placed_cache[key] = nil
        return
    end
    carrers.trigger_action(digger, "Break", oldnode.name)
end)

-- 3. Craft & Dye (Fabrication et Teinture avec Shift-Clic & exclusivité)
minetest.register_on_craft(function(itemstack, player, old_craft_grid, craft_inv)
    if not player then return end
    local item_name = itemstack:get_name()

    local used_dye = false
    if old_craft_grid then
        for _, grid_stack in ipairs(old_craft_grid) do
            if grid_stack and not grid_stack:is_empty() and grid_stack:get_name():find("dye") then
                used_dye = true
                break
            end
        end
    end

    local allowed_craft = carrers.check_exclusive(player, "Craft", item_name)
    local allowed_dye = (not used_dye) or carrers.check_exclusive(player, "Dye", item_name)

    if not allowed_craft or not allowed_dye then
        for i = 1, craft_inv:get_size("craft") do
            craft_inv:set_stack("craft", i, old_craft_grid[i])
        end
        return ItemStack("")
    end

    local count = math.max(1, itemstack:get_count())
    for _ = 1, count do
        if used_dye then
            carrers.trigger_action(player, "Dye", item_name)
        end
        carrers.trigger_action(player, "Craft", item_name)
    end
end)

-- 4. Eat (Consommation de nourriture)
minetest.register_on_item_eat(function(hp_change, replace_with_item, itemstack, user)
    if user and user:is_player() then
        carrers.trigger_action(user, "Eat", itemstack:get_name())
    end
end)

-- 5. Kill & CustomKill (Joueurs)
minetest.register_on_dieplayer(function(player, reason)
    if reason and reason.object and reason.object:is_player() then
        local killer = reason.object
        local victim_data = carrers.get_player_data(player:get_player_name())
        if next(victim_data.jobs) ~= nil then
            carrers.trigger_action(killer, "CustomKill", "default_player")
        end
        carrers.trigger_action(killer, "Kill", "player")
    end
end)

-- 6. Kill (Créatures - Compatible Mineclonia mob_class & VoxeLibre)
minetest.register_on_mods_loaded(function()
    -- Méthode 1 : Classe centrale mcl_mobs.mob_class (Mineclonia récent)
    if minetest.get_modpath("mcl_mobs") and mcl_mobs and mcl_mobs.mob_class then
        local mob_cls = mcl_mobs.mob_class

        local function register_mob_kill(self, fallback_killer)
            if not self or self._carrers_kill_counted then return end
            self._carrers_kill_counted = true
            local killer = fallback_killer or self._last_attacker or self.last_puncher
                        or (self._last_damage_cause and self._last_damage_cause.puncher)
            if killer and killer:is_player() and self.name then
                carrers.trigger_action(killer, "Kill", self.name)
            end
        end

        if mob_cls.damage then
            local orig_damage = mob_cls.damage
            mob_cls.damage = function(self, amount, reason, ...)
                local direct_killer = nil
                if reason and reason.source and reason.source:is_player() then
                    direct_killer = reason.source
                    self._last_attacker = direct_killer
                elseif reason and reason.puncher and reason.puncher:is_player() then
                    direct_killer = reason.puncher
                    self._last_attacker = direct_killer
                end
                local res = orig_damage(self, amount, reason, ...)
                if self.dead then
                    register_mob_kill(self, direct_killer)
                end
                return res
            end
        end

        if mob_cls.on_punch then
            local orig_punch = mob_cls.on_punch
            mob_cls.on_punch = function(self, puncher, time_from_last_punch, tool_capabilities, dir, damage)
                if puncher and puncher:is_player() then
                    self._last_attacker = puncher
                end
                local res = orig_punch(self, puncher, time_from_last_punch, tool_capabilities, dir, damage)
                if self.dead then
                    register_mob_kill(self, puncher)
                end
                return res
            end
        end

        if mob_cls.check_dying then
            local orig_check_dying = mob_cls.check_dying
            mob_cls.check_dying = function(self, dtime)
                local was_dead = self.dead
                local res = orig_check_dying(self, dtime)
                if not was_dead and self.dead then
                    register_mob_kill(self)
                end
                return res
            end
        end
    end

    -- Méthode 2 : Fallback pour VoxeLibre / anciens mobs_mc
    for name, def in pairs(minetest.registered_entities) do
        if name:find("^mobs_mc:") then
            if def.on_punch then
                local old_punch = def.on_punch
                def.on_punch = function(self, puncher, time_from_last_punch, tool_capabilities, dir, damage)
                    if puncher and puncher:is_player() then
                        self._last_attacker = puncher
                    end
                    return old_punch(self, puncher, time_from_last_punch, tool_capabilities, dir, damage)
                end
            end
            if def.on_die then
                local old_die = def.on_die
                def.on_die = function(self, pos, cmi_cause)
                    if not self._carrers_kill_counted then
                        self._carrers_kill_counted = true
                        local killer = (cmi_cause and cmi_cause.puncher) or self._last_attacker or self.last_puncher
                        if killer and killer:is_player() then
                            carrers.trigger_action(killer, "Kill", name)
                        end
                    end
                    return old_die(self, pos, cmi_cause)
                end
            end
        end
    end
end)

-- 7. Explore (Découverte de nouveaux chunks)
local explored_chunks = {}
local explore_timer = 0
minetest.register_globalstep(function(dtime)
    explore_timer = explore_timer + dtime
    if explore_timer < 3 then return end
    explore_timer = 0

    for _, player in ipairs(minetest.get_connected_players()) do
        local name = player:get_player_name()
        local pos = player:get_pos()
        local cx = math.floor(pos.x / 32)
        local cz = math.floor(pos.z / 32)
        local ckey = cx .. ":" .. cz
        explored_chunks[name] = explored_chunks[name] or {}
        if not explored_chunks[name][ckey] then
            explored_chunks[name][ckey] = true
            carrers.trigger_action(player, "Explore", "new_chunk")
        end
    end
end)

-- 8. Titres colorés dans le chat
minetest.register_on_chat_message(function(name, message)
    if not carrers.config.chat_titles.enabled then return false end
    local pdata = carrers.get_player_data(name)
    local job_id = pdata.active_title or next(pdata.jobs)
    if job_id and carrers.jobs[job_id] then
        local jdef = carrers.jobs[job_id]
        local lvl = pdata.jobs[job_id].level
        local prefix = minetest.colorize(jdef.color, jdef.title .. " Niv." .. lvl)
        local formatted = string.format(carrers.config.chat_titles.format, prefix, name, message)
        minetest.chat_send_all(formatted)
        return true
    end
    return false
end)