local S = carrers.S

function carrers.get_top_players(job_id)
    local list = {}
    local keys = carrers.storage:get_keys()
    for _, key in ipairs(keys) do
        if key:find("^player:") then
            local pname = key:sub(8)
            local data = minetest.deserialize(carrers.storage:get_string(key))
            if data and data.jobs and data.jobs[job_id] then
                table.insert(list, {
                    name = pname,
                    level = data.jobs[job_id].level,
                    xp = data.jobs[job_id].xp,
                })
            end
        end
    end
    table.sort(list, function(a, b)
        if a.level == b.level then return a.xp > b.xp end
        return a.level > b.level
    end)
    return list
end

function carrers.get_richest_players()
    local list = {}
    local keys = carrers.storage:get_keys()
    for _, key in ipairs(keys) do
        if key:find("^player:") then
            local pname = key:sub(8)
            local data = minetest.deserialize(carrers.storage:get_string(key))
            if data then
                table.insert(list, {
                    name = pname,
                    balance = data.balance or 0,
                })
            end
        end
    end
    table.sort(list, function(a, b)
        return a.balance > b.balance
    end)
    return list
end

function carrers.show_gui(player_name, tab, selected_job)
    tab = tab or "stats"
    selected_job = selected_job or "mineur"
    local pdata = carrers.get_player_data(player_name)
    local is_admin = minetest.check_player_privs(player_name, { carrers_admin = true })

    local fs = {
        "formspec_version[4]",
        "size[12.5,9.4]",
        "no_prepend[]",
        "bgcolor[#181A20EE;true]",
        "style_type[label;font=normal;textcolor=#EAEAEA]",
        "label[0.4,0.45;" .. minetest.formspec_escape(S("Carrers - Gestion des Métiers")) .. "]",
        "label[8.8,0.45;" .. minetest.formspec_escape(S("Solde : @1 @2",
            string.format("%.2f", carrers.economy.get_balance(player_name)),
            carrers.config.economy.currency_symbol)) .. "]",
    }

    -- Style des onglets : effet enfoncé sur l'onglet actif
    local tabs = {
        { id = "stats", btn = "tab_stats", label = S("Mes Stats"),   x = 0.4, w = 2.7 },
        { id = "jobs",  btn = "tab_jobs",  label = S("Métiers"),     x = 3.3, w = 2.7 },
        { id = "top",   btn = "tab_top",   label = S("Classements"), x = 6.2, w = 2.7 },
    }
    if is_admin then
        table.insert(tabs, { id = "admin", btn = "tab_admin", label = S("Admin Config"), x = 9.1, w = 3.0 })
    end

    for _, t in ipairs(tabs) do
        if tab == t.id then
            table.insert(fs, string.format("style[%s;bgcolor=#121419;textcolor=#FFD166;border=true]", t.btn))
            table.insert(fs, string.format("button[%f,0.94;%f,0.72;%s;%s]",
                t.x, t.w, t.btn, minetest.formspec_escape("▼ " .. t.label)))
        else
            table.insert(fs, string.format("style[%s;bgcolor=#2B303B;textcolor=#CCCCCC;border=true]", t.btn))
            table.insert(fs, string.format("button[%f,0.88;%f,0.75;%s;%s]",
                t.x, t.w, t.btn, minetest.formspec_escape(t.label)))
        end
    end

    -- =========================================================================
    -- ONGLET 1 : MES STATS (Tableau sans grille + noms agrandis + carrés XP)
    -- =========================================================================
    if tab == "stats" then
        local y = 2.45
        if pdata.frozen_until and os.time() < pdata.frozen_until then
            local rem = math.ceil((pdata.frozen_until - os.time()) / 60)
            table.insert(fs, string.format("label[0.5,1.9;%s]",
                minetest.formspec_escape(minetest.colorize("#FF5555", S("[BLOQUÉ] Progression gelée pendant encore ~@1 min.", rem)))))
            y = 2.7
        end

        -- En-têtes des colonnes du tableau (sans grille)
        table.insert(fs, "style_type[label;fontsize=-1;textcolor=#9AA3B2]")
        table.insert(fs, string.format("label[0.5,%f;%s]", y - 0.42, minetest.formspec_escape(S("MÉTIER"))))
        table.insert(fs, string.format("label[3.6,%f;%s]", y - 0.42, minetest.formspec_escape(S("NIVEAU"))))
        table.insert(fs, string.format("label[5.2,%f;%s]", y - 0.42, minetest.formspec_escape(S("PROGRESSION XP"))))
        table.insert(fs, string.format("label[9.3,%f;%s]", y - 0.42, minetest.formspec_escape(S("TITRE CHAT"))))
        table.insert(fs, "style_type[label;fontsize=+0;textcolor=#EAEAEA]")

        local has_job = false
        for id, prog in pairs(pdata.jobs) do
            local jdef = carrers.jobs[id]
            if jdef then
                has_job = true
                local req = math.max(1, carrers.config.get_required_xp(id, prog.level))
                local ratio = math.max(0, math.min(1, prog.xp / req))
                local filled_squares = math.floor(ratio * 10 + 0.001)
                local job_color = jdef.color or "#55FF55"
                local is_active_title = (pdata.active_title == id)

                -- Colonne 1 : Nom du métier un peu plus gros et coloré
                table.insert(fs, "style_type[label;fontsize=+3]")
                table.insert(fs, string.format("label[0.5,%f;%s]", y + 0.16,
                    minetest.formspec_escape(minetest.colorize(job_color, jdef.name))))
                table.insert(fs, "style_type[label;fontsize=+0]")

                -- Colonne 2 : Niveau
                table.insert(fs, string.format("label[3.6,%f;%s]", y + 0.16,
                    minetest.formspec_escape(S("Niv. @1", prog.level))))

                -- Colonne 3 : 10 carrés progressifs d'expérience + texte XP
                local sq_x = 5.2
                for s = 1, 10 do
                    local sq_color = (s <= filled_squares) and (job_color .. "EE") or "#2B303B"
                    table.insert(fs, string.format("box[%f,%f;0.22,0.22;%s]", sq_x, y + 0.03, sq_color))
                    sq_x = sq_x + 0.27
                end
                local xp_str = string.format("%.0f / %.0f XP", prog.xp, req)
                table.insert(fs, "style_type[label;fontsize=-1;textcolor=#FFFFFF]")
                table.insert(fs, string.format("label[8.0,%f;%s]", y + 0.15, minetest.formspec_escape(xp_str)))
                table.insert(fs, "style_type[label;fontsize=+0;textcolor=#FFFFFF]")

                -- Colonne 4 : Bouton Titre chat (enfoncé si déjà actif)
                local title_btn = "title_" .. id
                if is_active_title then
                    table.insert(fs, string.format("style[%s;bgcolor=#121419;textcolor=#FFD166]", title_btn))
                    table.insert(fs, string.format("button[9.3,%f;2.8,0.48;%s;%s]", y - 0.08, title_btn,
                        minetest.formspec_escape("✔ " .. S("Titre actif"))))
                else
                    table.insert(fs, string.format("style[%s;bgcolor=#2B303B;textcolor=#EAEAEA]", title_btn))
                    table.insert(fs, string.format("button[9.3,%f;2.8,0.48;%s;%s]", y - 0.08, title_btn,
                        minetest.formspec_escape(S("Définir titre"))))
                end

                y = y + 0.68
            end
        end

        if not has_job then
            table.insert(fs, string.format("label[0.5,%f;%s]", y + 0.2,
                minetest.formspec_escape(S("Vous n'avez encore rejoint aucun métier. Cliquez sur l'onglet « Métiers »."))))
        end

        -- Zone de conversion monétaire en bas
        local rate = carrers.config.economy.conversion_rate
        local sym = carrers.config.economy.currency_symbol
        local current_bal = carrers.economy.get_balance(player_name)

        table.insert(fs, "label[0.5,7.5;" ..
            minetest.formspec_escape(S("Taux : @1 @2 -> 1 unité (Minimum requis : @3 @4)", rate, sym, rate, sym)) .. "]")

        if current_bal >= rate then
            table.insert(fs, "field[0.5,8.05;2.2,0.7;convert_amount;;" .. rate .. "]")
            table.insert(fs, "button[3.0,8.05;3.6,0.7;convert_custom;" ..
                minetest.formspec_escape(S("Convertir ce montant")) .. "]")
            table.insert(fs, "button[6.9,8.05;3.2,0.7;convert_all;" ..
                minetest.formspec_escape(S("Tout convertir")) .. "]")
        else
            table.insert(fs, "style[convert_disabled;bgcolor=#333640;textcolor=#777C8A]")
            table.insert(fs, "button[0.5,8.05;4.5,0.7;convert_disabled;" ..
                minetest.formspec_escape(S("Solde insuffisant")) .. "]")
        end

    -- =========================================================================
    -- ONGLET 2 : MÉTIERS (Rejoindre / Quitter)
    -- =========================================================================
    elseif tab == "jobs" then
        local y = 2.0
        for id, jdef in pairs(carrers.jobs) do
            local joined = pdata.jobs[id] ~= nil
            local btn_label = joined and S("Quitter") or S("Rejoindre")
            local btn_name = (joined and "leave_" or "join_") .. id
            local job_color = jdef.color or "#FFFFFF"
            table.insert(fs, string.format("label[0.5,%f;%s - %s]", y + 0.2,
                minetest.formspec_escape(minetest.colorize(job_color, jdef.name)),
                minetest.formspec_escape(jdef.description)))
            table.insert(fs, string.format("button[9.9,%f;2.2,0.5;%s;%s]", y, btn_name,
                minetest.formspec_escape(btn_label)))
            y = y + 0.56
        end
    -- =========================================================================
    -- ONGLET 3 : CLASSEMENTS
    -- =========================================================================
    elseif tab == "top" then
        local x = 0.4
        local y_btn = 1.85
        for id, jdef in pairs(carrers.jobs) do
            local bname = "topjob_" .. id
            if selected_job == id then
                table.insert(fs, string.format("style[%s;bgcolor=#121419;textcolor=#FFD166]", bname))
            else
                table.insert(fs, string.format("style[%s;bgcolor=#2B303B;textcolor=#CCCCCC]", bname))
            end
            table.insert(fs, string.format("button[%f,%f;1.85,0.5;%s;%s]", x, y_btn, bname,
                minetest.formspec_escape(jdef.name)))
            x = x + 1.92
            if x > 11.0 then
                x = 0.4
                y_btn = y_btn + 0.55
            end
        end
        local jtitle = carrers.jobs[selected_job] and carrers.jobs[selected_job].name or selected_job
        table.insert(fs, "label[0.5,3.25;" .. minetest.formspec_escape(S("Top 10 - @1 :", jtitle)) .. "]")
        local top = carrers.get_top_players(selected_job)
        for i = 1, math.min(10, #top) do
            local entry = top[i]
            local xp_round = string.format("%.0f", entry.xp)
            table.insert(fs, string.format("label[0.5,%f;%s]",
                3.35 + i * 0.5,
                minetest.formspec_escape(S("#@1 - @2 (Niveau @3 - @4 XP)", i, entry.name, entry.level, xp_round))))
        end

    -- =========================================================================
    -- ONGLET 4 : ADMIN CONFIG
    -- =========================================================================
    elseif tab == "admin" and is_admin then
        carrers.admin_selected = carrers.admin_selected or {}
        carrers.admin_selected[player_name] = selected_job

        local players = minetest.get_connected_players()
        local can_edit = (#players <= 1)

        local x = 0.4
        local y_btn = 1.80
        for id, jdef in pairs(carrers.jobs) do
            local bname = "adm_sel_" .. id
            if selected_job == id then
                table.insert(fs, string.format("style[%s;bgcolor=#121419;textcolor=#FFD166]", bname))
            else
                table.insert(fs, string.format("style[%s;bgcolor=#2B303B;textcolor=#CCCCCC]", bname))
            end
            table.insert(fs, string.format("button[%f,%f;1.85,0.45;%s;%s]", x, y_btn, bname,
                minetest.formspec_escape(jdef.name)))
            x = x + 1.92
            if x > 11.0 then
                x = 0.4
                y_btn = y_btn + 0.5
            end
        end

        local jdef = carrers.jobs[selected_job] or carrers.jobs["mineur"]

        if not can_edit then
            table.insert(fs, "label[0.5,3.15;" .. minetest.formspec_escape(
                S("[ÉDITION VERROUILLÉE] @1 joueur(s) connecté(s). Attendez que le serveur soit vide pour modifier les métiers.", #players)) .. "]")
        else
            table.insert(fs, "label[0.5,3.0;" .. minetest.formspec_escape(S("Édition du métier : @1 (ID: @2)", jdef.name, selected_job)) .. "]")
            table.insert(fs, "field[0.5,3.6;2.2,0.6;admin_maxlvl;" .. minetest.formspec_escape(S("Niveau Max")) .. ";" .. (jdef.max_level or 100) .. "]")
            table.insert(fs, "field[2.9,3.6;2.2,0.6;admin_color;" .. minetest.formspec_escape(S("Couleur Hex")) .. ";" .. (jdef.color or "#FFFFFF") .. "]")
            table.insert(fs, "field[5.3,3.6;3.2,0.6;admin_perm;" .. minetest.formspec_escape(S("Permission (optionnel)")) .. ";" .. (jdef.permission or "") .. "]")
            table.insert(fs, "field[8.7,3.6;3.3,0.6;admin_xpmode;" .. minetest.formspec_escape(S("XP Mode (fixed/formula)")) .. ";" .. (jdef.xp_mode or "formula") .. "]")

            table.insert(fs, "field[0.5,4.5;3.8,0.6;admin_xpval;" .. minetest.formspec_escape(S("XP Base ou Fixe")) .. ";" .. (jdef.xp_fixed_amount or jdef.xp_base or 100) .. "]")
            table.insert(fs, "field[4.5,4.5;3.8,0.6;admin_xpmult;" .. minetest.formspec_escape(S("Exposant (si formula)")) .. ";" .. (jdef.xp_multiplier or 1.35) .. "]")

            local pack_str = jdef.starter_pack and table.concat(jdef.starter_pack, ", ") or ""
            table.insert(fs, "field[8.5,4.5;3.5,0.6;admin_pack;" .. minetest.formspec_escape(S("Pack (items séparés par ,)")) .. ";" .. minetest.formspec_escape(pack_str) .. "]")

            table.insert(fs, "button[0.5,5.3;3.8,0.65;admin_save;" .. minetest.formspec_escape(S("Sauvegarder les réglages")) .. "]")
            table.insert(fs, "button[4.5,5.3;3.8,0.65;admin_reset;" .. minetest.formspec_escape(S("Réinitialiser par défaut")) .. "]")
            table.insert(fs, "label[8.5,5.6;" .. minetest.formspec_escape(S("ID : @1", selected_job)) .. "]")
        end

        local sym = carrers.config.economy.currency_symbol
        table.insert(fs, "label[0.5,6.2;" .. minetest.formspec_escape(S("Classement des comptes (Top 5) :")) .. "]")
        local richest = carrers.get_richest_players()
        for i = 1, math.min(5, #richest) do
            local entry = richest[i]
            local bal_str = string.format("%.2f", entry.balance)
            table.insert(fs, string.format("label[0.5,%f;%s]",
                6.25 + i * 0.42,
                minetest.formspec_escape(S("#@1 - @2 : @3 @4", i, entry.name, bal_str, sym))))
        end
    end

    minetest.show_formspec(player_name, "carrers:main", table.concat(fs))
end
minetest.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= "carrers:main" then return end
    local name = player:get_player_name()

    if fields.tab_stats then carrers.show_gui(name, "stats") return end
    if fields.tab_jobs then carrers.show_gui(name, "jobs") return end
    if fields.tab_top then carrers.show_gui(name, "top", "mineur") return end
    if fields.tab_admin then carrers.show_gui(name, "admin", "mineur") return end

    if fields.convert_custom then
        local amount = tonumber(fields.convert_amount) or 0
        local ok, msg = carrers.economy.convert_to_external(player, amount)
        minetest.chat_send_player(name, msg)
        carrers.show_gui(name, "stats")
        return
    end

    if fields.convert_all then
        local bal = carrers.economy.get_balance(name)
        local ok, msg = carrers.economy.convert_to_external(player, bal)
        minetest.chat_send_player(name, msg)
        carrers.show_gui(name, "stats")
        return
    end

    for k, _ in pairs(fields) do
        if k:find("^join_") then
            carrers.join_job(name, k:sub(6))
            carrers.show_gui(name, "jobs")
        elseif k:find("^leave_") then
            carrers.leave_job(name, k:sub(7))
            carrers.show_gui(name, "jobs")
        elseif k:find("^title_") then
            local pdata = carrers.get_player_data(name)
            pdata.active_title = k:sub(7)
            carrers.save_player_data(name)
            minetest.chat_send_player(name, S("Titre actif mis à jour !"))
            carrers.show_gui(name, "stats")
        elseif k:find("^topjob_") then
            carrers.show_gui(name, "top", k:sub(8))
        elseif k:find("^adm_sel_") then
            carrers.show_gui(name, "admin", k:sub(9))
        end
    end

    if fields.admin_save and minetest.check_player_privs(name, { carrers_admin = true }) then
        if #minetest.get_connected_players() > 1 then
            minetest.chat_send_player(name, S("Action annulée : d'autres joueurs sont connectés."))
            carrers.show_gui(name, "admin", (carrers.admin_selected and carrers.admin_selected[name]) or "mineur")
            return
        end

        local jid = (carrers.admin_selected and carrers.admin_selected[name]) or "mineur"
        if jid and carrers.jobs[jid] then
            local jdef = carrers.jobs[jid]
            jdef.max_level = math.max(1, tonumber(fields.admin_maxlvl) or 100)
            jdef.color = (fields.admin_color and fields.admin_color:trim() ~= "") and fields.admin_color:trim() or "#FFFFFF"
            jdef.permission = (fields.admin_perm and fields.admin_perm:trim() ~= "") and fields.admin_perm:trim() or nil

            local mode = (fields.admin_xpmode or "formula"):lower():trim()
            if mode == "fixed" then
                jdef.xp_mode = "fixed"
                jdef.xp_fixed_amount = math.max(1, tonumber(fields.admin_xpval) or 100)
            else
                jdef.xp_mode = "formula"
                jdef.xp_base = math.max(1, tonumber(fields.admin_xpval) or 100)
                jdef.xp_multiplier = tonumber(fields.admin_xpmult) or 1.35
            end

            if fields.admin_pack and fields.admin_pack:trim() ~= "" then
                local new_pack = {}
                for _, item in ipairs(fields.admin_pack:split(",")) do
                    local clean = item:trim()
                    if clean ~= "" then table.insert(new_pack, clean) end
                end
                jdef.starter_pack = (#new_pack > 0) and new_pack or nil
            else
                jdef.starter_pack = nil
            end

            carrers.save_jobs_config()
            minetest.log("action", string.format("[Carrers Admin] %s a modifié la configuration du métier '%s'.", name, jid))
            minetest.chat_send_player(name, S("Configuration du métier @1 sauvegardée.", jid))
            carrers.show_gui(name, "admin", jid)
        end
    elseif fields.admin_reset and minetest.check_player_privs(name, { carrers_admin = true }) then
        if #minetest.get_connected_players() > 1 then
            minetest.chat_send_player(name, S("Action annulée : d'autres joueurs sont connectés."))
            return
        end
        carrers.jobs = table.copy(carrers.default_jobs)
        carrers.save_jobs_config()
        minetest.log("action", string.format("[Carrers Admin] %s a réinitialisé tous les métiers.", name))
        minetest.chat_send_player(name, S("Tous les métiers ont été réinitialisés."))
        carrers.show_gui(name, "admin", "mineur")
    end
end)