local S = carrers.S
local cfg = carrers.config.economy

carrers.economy = {}

function carrers.economy.get_balance(player_name)
    local pdata = carrers.get_player_data(player_name)
    return pdata.balance or 0
end

function carrers.economy.add_money(player_name, amount)
    local pdata = carrers.get_player_data(player_name)
    pdata.balance = (pdata.balance or 0) + amount
    if not cfg.allow_negative_balance and pdata.balance < 0 then
        pdata.balance = 0
    end
    carrers.save_player_data(player_name)
    return pdata.balance
end

function carrers.economy.convert_to_external(player, amount_jobs)
    local name = player:get_player_name()
    amount_jobs = math.floor(tonumber(amount_jobs) or 0)

    if amount_jobs <= 0 then
        return false, S("Montant invalide.")
    end

    local balance = carrers.economy.get_balance(name)
    if balance < amount_jobs then
        return false, S("Solde insuffisant. Vous avez @1 @2.", balance, cfg.currency_symbol)
    end

    local external_amount = math.floor(amount_jobs / cfg.conversion_rate)
    if external_amount < 1 then
        return false, S("Il faut au moins @1 @2 pour obtenir 1 unité externe.", cfg.conversion_rate, cfg.currency_symbol)
    end

    local exact_cost = external_amount * cfg.conversion_rate
    local success = false
    local result_msg = ""

    -- 1. Emerald Bank (MineClonia)
    -- if cfg.external_mod == "emeraldbank" and minetest.get_modpath("emeraldbank") and emeraldbank then
    --    if emeraldbank.add_balance then
    --        emeraldbank.add_balance(name, external_amount)
    --        success = true
    --    elseif emeraldbank.set_balance and emeraldbank.get_balance then
    --        emeraldbank.set_balance(name, (emeraldbank.get_balance(name) or 0) + external_amount)
    --        success = true
    --    end
    --    if success then
    --        result_msg = S("Transféré @1 unité(s) sur votre compte principal.", external_amount)
    --    end

    -- 1. Emerald Bank (MineClonia) - Détection élargie
    -- 1. Emerald Bank (MineClonia) - Crédit direct du compte virtuel
    if cfg.external_mod == "emeraldbank" then
        local eb = rawget(_G, "emeraldbank")
        if eb then
            if eb.credit then
                eb.credit(name, external_amount, "Carrers conversion")
                success = true
            elseif eb.add_emeralds then
                eb.add_emeralds(name, external_amount, "Carrers conversion")
                success = true
            elseif eb.adjust_balance then
                eb.adjust_balance(name, external_amount, "Carrers conversion")
                success = true
            else
                -- Si le nom exact diffère dans votre version, on l'affiche dans le chat
                local funcs = {}
                for k, v in pairs(eb) do
                    if type(v) == "function" then table.insert(funcs, k) end
                end
                return false, "[Debug EmeraldBank] Fonctions : " .. table.concat(funcs, ", ")
            end
        else
            return false, S("Aucun mod d'économie externe compatible n'est activé.")
        end

        if success then
            result_msg = S("Transféré @1 unité(s) sur votre compte principal.", external_amount)
        end

    -- 2. My Money
    elseif cfg.external_mod == "mymoney" and minetest.get_modpath("mymoney") and mymoney then
        if mymoney.add_money then
            mymoney.add_money(name, external_amount)
            success = true
        elseif mymoney.set_money and mymoney.get_money then
            mymoney.set_money(name, (mymoney.get_money(name) or 0) + external_amount)
            success = true
        end
        if success then
            result_msg = S("Transféré @1 unité(s) sur votre compte principal.", external_amount)
        end

    -- 3. Currency (billets Minegeld) ou Objet physique natif (Émeraudes / Or)
    elseif cfg.external_mod == "currency" or cfg.external_mod == "item" then
        if cfg.external_mod == "currency" and not minetest.get_modpath("currency") then
            return false, S("Aucun mod d'économie externe compatible n'est activé.")
        end
        local inv = player:get_inventory()
        local stack = ItemStack(cfg.external_item .. " " .. external_amount)
        if not inv:room_for_item("main", stack) then
            return false, S("Inventaire plein pour recevoir la monnaie.")
        end
        inv:add_item("main", stack)
        success = true
        result_msg = S("Converti @1 @2 en @3 unité(s) externe(s).", exact_cost, cfg.currency_symbol, external_amount)

    -- 4. Mod Money classique
    elseif cfg.external_mod == "money" and minetest.get_modpath("money") and money and money.set_money then
        local current = money.get_money(name) or 0
        money.set_money(name, current + external_amount)
        success = true
        result_msg = S("Transféré @1 unité(s) sur votre compte principal.", external_amount)
    end

    if success then
        local new_bal = carrers.economy.add_money(name, -exact_cost)
        minetest.log("action", string.format(
            "[Carrers Convert] %s a converti %d %s -> %d (%s) | Nouveau solde Carrers: %.2f",
            name, exact_cost, cfg.currency_symbol, external_amount, cfg.external_mod, new_bal
        ))
        return true, result_msg
    end

    return false, S("Aucun mod d'économie externe compatible n'est activé.")
end
