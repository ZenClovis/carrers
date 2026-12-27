local S = carrers.S

function carrers.join_job(player_name, job_id)
    local jdef = carrers.jobs[job_id]
    if not jdef then
        minetest.chat_send_player(player_name, S("Métier inconnu : @1", job_id))
        return
    end
    if jdef.permission and not minetest.check_player_privs(player_name, { [jdef.permission] = true }) then
        minetest.chat_send_player(player_name, S("Vous n'avez pas la permission pour ce métier."))
        return
    end

    local pdata = carrers.get_player_data(player_name)
    if pdata.jobs[job_id] then
        minetest.chat_send_player(player_name, S("Vous exercez déjà ce métier :") .. " " .. jdef.name)
        return
    end

    local count = 0
    for _ in pairs(pdata.jobs) do count = count + 1 end
    if count >= carrers.config.max_jobs_per_player then
        minetest.chat_send_player(player_name, S("Limite atteinte (@1 métiers maximum).", carrers.config.max_jobs_per_player))
        return
    end

    pdata.jobs[job_id] = { level = 1, xp = 0 }
    pdata.claimed_packs = pdata.claimed_packs or {}

    if jdef.starter_pack and not pdata.claimed_packs[job_id] then
        local player = minetest.get_player_by_name(player_name)
        if player then
            local inv = player:get_inventory()
            for _, item_str in ipairs(jdef.starter_pack) do
                local stack = ItemStack(item_str)
                if inv:room_for_item("main", stack) then
                    inv:add_item("main", stack)
                else
                    minetest.add_item(player:get_pos(), stack)
                end
            end
            pdata.claimed_packs[job_id] = true
            minetest.chat_send_player(player_name, S("Pack de démarrage reçu pour :") .. " " .. jdef.name)
        end
    end

    carrers.save_player_data(player_name)
    minetest.chat_send_player(player_name, S("Vous avez rejoint le métier :") .. " " .. jdef.name)
end


function carrers.leave_job(player_name, job_id)
    local pdata = carrers.get_player_data(player_name)
    if not pdata.jobs[job_id] then
        minetest.chat_send_player(player_name, S("Vous n'exercez pas ce métier."))
        return
    end
    pdata.jobs[job_id] = nil
    if pdata.active_title == job_id then pdata.active_title = nil end
    carrers.save_player_data(player_name)
    minetest.chat_send_player(player_name, S("Vous avez quitté le métier : @1.", job_id))
end

minetest.register_chatcommand("carrers", {
    params = "[join|leave|stats|top|convert|admin|help] [arguments]",
    description = S("Commandes principales du système de métiers Carrers"),
    func = function(name, param)
        local args = param:split(" ")
        local sub = (args[1] or ""):lower()

        if sub == "" then
            carrers.show_gui(name, "stats")
            return true
        elseif sub == "help" then
            return true, S("Aide Carrers : /carrers (GUI), /carrers join <métier>, /carrers leave <métier>, /carrers info <métier>, /carrers stats, /carrers top <métier>, /carrers convert <montant>")
        elseif sub == "join" and args[2] then
            carrers.join_job(name, args[2]:lower())
            return true
        elseif sub == "leave" and args[2] then
            carrers.leave_job(name, args[2]:lower())
            return true
        elseif sub == "stats" then
            carrers.show_gui(name, "stats")
            return true
        elseif sub == "top" then
            carrers.show_gui(name, "top", (args[2] or "mineur"):lower())
            return true
        elseif sub == "info" then
            local jid = (args[2] or ""):lower()
            local jdef = carrers.jobs[jid]
            if not jdef then
                return false, S("Précisez un métier valide. Exemple : /carrers info mineur")
            end

            local sym = carrers.config.economy.currency_symbol
            minetest.chat_send_player(name, minetest.colorize(jdef.color or "#FFFFFF",
                S("=== Infos Métier : @1 (Niv. Max : @2) ===", jdef.name, jdef.max_level or 100)))
            minetest.chat_send_player(name, jdef.description)

            if jdef.starter_pack and #jdef.starter_pack > 0 then
                minetest.chat_send_player(name, S("Pack de démarrage : @1", table.concat(jdef.starter_pack, ", ")))
            end

            for action_name, targets in pairs(jdef.actions or {}) do
                minetest.chat_send_player(name, minetest.colorize("#FFD700", " [" .. action_name .. "]"))
                for target, reward in pairs(targets) do
                    local lvl_req = ""
                    if reward.min_level and reward.min_level > 1 then
                        lvl_req = S(" (Niv. @1+)", reward.min_level)
                    end
                    local excl_tag = ""
                    if reward.exclusive then
                        excl_tag = " " .. minetest.colorize("#FF5555", S("[Exclusif]"))
                    end
                    minetest.chat_send_player(name, string.format("  - %s : %+.1f XP | %+.2f %s%s%s",
                        target, reward.xp or 0, reward.money or 0, sym, lvl_req, excl_tag))
                end
            end
            return true
        elseif sub == "convert" and args[2] then
            local player = minetest.get_player_by_name(name)
            local ok, msg = carrers.economy.convert_to_external(player, args[2])
            return ok, msg
        elseif (sub == "admin" or sub == "modo") then
            local is_admin = minetest.check_player_privs(name, { carrers_admin = true })
            local is_modo = is_admin or minetest.check_player_privs(name, { carrers_modo = true })

            if not is_modo then
                return false, S("Vous n'avez pas la permission d'utiliser les commandes de modération.")
            end

            local action = (args[2] or ""):lower()

            -- =================================================================
            -- COMMANDES MODÉRATEURS & ADMINS (carrers_modo / carrers_admin)
            -- =================================================================

            -- 1. Retirer de l'XP avec motif obligatoire et log :
            -- /carrers modo removexp <joueur> <métier> <montant> <motif...>
            if action == "removexp" and args[3] and args[4] and args[5] then
                local target, jid, amount = args[3], args[4]:lower(), tonumber(args[5])
                local reason = table.concat(args, " ", 6)
                if not amount or amount <= 0 then
                    return false, S("Montant d'XP invalide.")
                end
                if not reason or reason:trim() == "" then
                    return false, S("Motif obligatoire. Exemple : /carrers modo removexp @1 @2 @3 <motif>", target, jid, amount)
                end
                local pdata = carrers.get_player_data(target)
                local jdef = carrers.jobs[jid]
                if not jdef or not pdata.jobs[jid] then
                    return false, S("Le joueur @1 n'exerce pas le métier @2.", target, jid)
                end
                local prog = pdata.jobs[jid]
                prog.xp = math.max(0, prog.xp - amount)
                carrers.save_player_data(target)

                minetest.log("action", string.format(
                    "[Carrers Modo] %s a retiré %.1f XP à %s (%s) | Motif: %s",
                    name, amount, target, jid, reason
                ))
                if minetest.get_player_by_name(target) then
                    minetest.chat_send_player(target, S("[Carrers] @1 XP retirés en @2 (Motif : @3).", amount, jdef.name, reason))
                end
                return true, S("Retiré @1 XP à @2 (@3 - XP restant : @4).", amount, target, jdef.name, prog.xp)

            -- 2. Bloquer la progression d'un joueur avec motif obligatoire et log :
            -- /carrers modo freeze <joueur> <minutes> <motif...>
            elseif action == "freeze" and args[3] and args[4] then
                local target = args[3]
                local minutes = tonumber(args[4])
                local reason = table.concat(args, " ", 5)
                if not minutes or minutes < 0 then
                    return false, S("Durée invalide (indiquez un nombre de minutes, ou 0 pour débloquer).")
                end
                if not reason or reason:trim() == "" then
                    return false, S("Motif obligatoire. Exemple : /carrers modo freeze @1 @2 <motif>", target, minutes)
                end
                local pdata = carrers.get_player_data(target)
                if minutes == 0 then
                    pdata.frozen_until = nil
                    carrers.save_player_data(target)
                    minetest.log("action", string.format("[Carrers Modo] %s a débloqué %s | Motif: %s", name, target, reason))
                    if minetest.get_player_by_name(target) then
                        minetest.chat_send_player(target, S("[Carrers] Votre progression a été débloquée (Motif : @1).", reason))
                    end
                    return true, S("La progression de @1 a été débloquée.", target)
                else
                    pdata.frozen_until = os.time() + math.floor(minutes * 60)
                    carrers.save_player_data(target)
                    minetest.log("action", string.format("[Carrers Modo] %s a bloqué %s pendant %d min | Motif: %s", name, target, minutes, reason))
                    if minetest.get_player_by_name(target) then
                        minetest.chat_send_player(target, S("[Carrers] Votre progression est bloquée pendant @1 min (Motif : @2).", minutes, reason))
                    end
                    return true, S("La progression de @1 est bloquée pendant @2 minute(s).", target, minutes)
                end

            -- 3. Appliquer une amende (takemoney) avec motif obligatoire et log :
            -- /carrers modo takemoney <joueur> <montant> <motif...>
            elseif action == "takemoney" and args[3] and args[4] then
                local target = args[3]
                local amount = tonumber(args[4])
                local reason = table.concat(args, " ", 5)
                if not amount or amount <= 0 then
                    return false, S("Montant invalide (doit être supérieur à 0).")
                end
                if not reason or reason:trim() == "" then
                    return false, S("Motif obligatoire. Exemple : /carrers modo takemoney @1 @2 <motif>", target, amount)
                end
                local new_balance = carrers.economy.add_money(target, -amount)
                local sym = carrers.config.economy.currency_symbol

                minetest.log("action", string.format(
                    "[Carrers Modo] %s -> %s (-%.2f %s) | Nouveau solde: %.2f | Motif: %s",
                    name, target, amount, sym, new_balance, reason
                ))
                if minetest.get_player_by_name(target) then
                    minetest.chat_send_player(target, S("[Carrers] Amende de @1 @2 appliquée (Motif : @3).", amount, sym, reason))
                end
                return true, S("Amende enregistrée pour @1 (-@2 @3). Nouveau solde : @4 @5.", target, amount, sym, new_balance, sym)

            -- 4. Consulter le classement des soldes :
            -- /carrers modo topmoney
            elseif action == "topmoney" then
                local richest = carrers.get_richest_players()
                local sym = carrers.config.economy.currency_symbol
                if #richest == 0 then
                    return true, S("Aucun compte joueur enregistré.")
                end
                minetest.chat_send_player(name, S("=== Classement des soldes Carrers ==="))
                for i, entry in ipairs(richest) do
                    minetest.chat_send_player(name, string.format("#%d - %s : %.2f %s", i, entry.name, entry.balance, sym))
                end
                return true
            end
            -- =================================================================
            -- COMMANDES ADMINISTRATEURS UNIQUEMENT (carrers_admin)
            -- =================================================================
            if not is_admin then
                return false, S("Action réservée aux administrateurs (privilège carrers_admin requis).")
            end

            if action == "setreward" and args[3] and args[4] and args[5] and args[6] and args[7] then
                if #minetest.get_connected_players() > 1 then
                    return false, S("Action annulée : d'autres joueurs sont connectés.")
                end
                local jid, act, node, xp, mon = args[3], args[4], args[5], tonumber(args[6]), tonumber(args[7])
                if carrers.jobs[jid] then
                    carrers.jobs[jid].actions[act] = carrers.jobs[jid].actions[act] or {}
                    carrers.jobs[jid].actions[act][node] = { xp = xp, money = mon }
                    carrers.save_jobs_config()
                    minetest.log("action", string.format("[Carrers Admin] %s a modifié la récompense %s/%s de '%s'.", name, act, node, jid))
                    return true, S("Récompense mise à jour pour @1 (@2 -> @3).", jid, act, node)
                end

            elseif action == "addxp" and args[3] and args[4] and args[5] then
                local target, jid, amount = args[3], args[4]:lower(), tonumber(args[5])
                if not amount or amount <= 0 then return false, S("Montant d'XP invalide.") end
                local pdata = carrers.get_player_data(target)
                local jdef = carrers.jobs[jid]
                if not jdef or not pdata.jobs[jid] then
                    return false, S("Le joueur @1 n'exerce pas le métier @2.", target, jid)
                end
                local prog = pdata.jobs[jid]
                prog.xp = prog.xp + amount
                local req = carrers.config.get_required_xp(jid, prog.level)
                while prog.xp >= req and prog.level < (jdef.max_level or 100) do
                    prog.xp = prog.xp - req
                    prog.level = prog.level + 1
                    req = carrers.config.get_required_xp(jid, prog.level)
                end
                carrers.save_player_data(target)
                return true, S("Ajouté @1 XP à @2 (@3 - Niv. @4).", amount, target, jdef.name, prog.level)

            elseif action == "setlevel" and args[3] and args[4] and args[5] then
                local target, jid, new_lvl = args[3], args[4]:lower(), math.floor(tonumber(args[5]) or 0)
                local jdef = carrers.jobs[jid]
                local pdata = carrers.get_player_data(target)
                if not jdef or not pdata.jobs[jid] then
                    return false, S("Le joueur @1 n'exerce pas le métier @2.", target, jid)
                end
                if new_lvl < 1 or new_lvl > (jdef.max_level or 100) then
                    return false, S("Niveau invalide (entre 1 et @1).", jdef.max_level or 100)
                end
                pdata.jobs[jid].level = new_lvl
                pdata.jobs[jid].xp = 0
                carrers.save_player_data(target)
                return true, S("Le niveau de @1 en @2 a été fixé à @3.", target, jdef.name, new_lvl)

            elseif action == "setxpcurve" and args[3] and args[4] and args[5] then
                if #minetest.get_connected_players() > 1 then
                    return false, S("Action annulée : d'autres joueurs sont connectés.")
                end
                local jid, mode = args[3]:lower(), args[4]:lower()
                local jdef = carrers.jobs[jid]
                if not jdef then return false, S("Métier inconnu.") end
                if mode == "fixed" then
                    jdef.xp_mode = "fixed"
                    jdef.xp_fixed_amount = tonumber(args[5]) or 100
                    carrers.save_jobs_config()
                    minetest.log("action", string.format("[Carrers Admin] %s a réglé '%s' en XP fixe (%d).", name, jid, jdef.xp_fixed_amount))
                    return true, S("@1 utilise désormais un palier fixe de @2 XP/niveau.", jdef.name, jdef.xp_fixed_amount)
                elseif mode == "formula" then
                    jdef.xp_mode = "formula"
                    jdef.xp_base = tonumber(args[5]) or 100
                    jdef.xp_multiplier = tonumber(args[6]) or 1.35
                    carrers.save_jobs_config()
                    minetest.log("action", string.format("[Carrers Admin] %s a réglé '%s' en XP formule (%d ^ %.2f).", name, jid, jdef.xp_base, jdef.xp_multiplier))
                    return true, S("@1 utilise désormais la formule : @2 * (niveau ^ @3).", jdef.name, jdef.xp_base, jdef.xp_multiplier)
                end

            elseif action == "givemoney" and args[3] and args[4] then
                local target = args[3]
                local amount = tonumber(args[4])
                local reason = table.concat(args, " ", 5)
                if not amount or amount <= 0 then return false, S("Montant invalide (doit être supérieur à 0).") end
                if not reason or reason:trim() == "" then
                    return false, S("Motif obligatoire. Exemple : /carrers admin givemoney @1 @2 <motif>", target, amount)
                end
                local new_balance = carrers.economy.add_money(target, amount)
                local sym = carrers.config.economy.currency_symbol
                minetest.log("action", string.format(
                    "[Carrers Admin] %s -> %s (+%.2f %s) | Nouveau solde: %.2f | Motif: %s",
                    name, target, amount, sym, new_balance, reason
                ))
                if minetest.get_player_by_name(target) then
                    minetest.chat_send_player(target, S("[Carrers] Vous avez reçu @1 @2 (Motif : @3).", amount, sym, reason))
                end
                return true, S("Transaction enregistrée pour @1 (+@2 @3). Nouveau solde : @4 @5.", target, amount, sym, new_balance, sym)

            elseif action == "resetpack" and args[3] and args[4] then
                local target = args[3]
                local jid = args[4]:lower()
                local pdata = carrers.get_player_data(target)
                pdata.claimed_packs = pdata.claimed_packs or {}
                if jid == "all" then
                    pdata.claimed_packs = {}
                    carrers.save_player_data(target)
                    return true, S("Tous les packs de démarrage de @1 ont été réinitialisés.", target)
                elseif carrers.jobs[jid] then
                    pdata.claimed_packs[jid] = nil
                    carrers.save_player_data(target)
                    return true, S("Le pack de démarrage '@1' de @2 a été réinitialisé.", jid, target)
                else
                    return false, S("Métier inconnu : @1 (utilisez un ID de métier ou 'all').", jid)
                end
            end

            carrers.show_gui(name, "admin", "mineur")
            return true
        end

        return false, S("Commande invalide. Tapez /carrers help.")
    end
})