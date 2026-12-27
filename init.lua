local modname = minetest.get_current_modname()
carrers = {
    modpath = minetest.get_modpath(modname) or ("C:/Users/lucas/AppData/Roaming/Minetest/mods/carrers"),
    storage = minetest.get_mod_storage(),
    S = minetest.get_translator(modname),
    player_cache = {},
}

local S = carrers.S

-- Enregistrement du privilège d'administration
minetest.register_privilege("carrers_admin", {
    description = S("Permet de gérer et configurer les métiers en jeu"),
    give_to_singleplayer = true,
})

minetest.register_privilege("carrers_modo", {
    description = S("Permet de modérer les joueurs sur Carrers (freeze, takemoney, removexp, topmoney)"),
    give_to_singleplayer = true,
})

-- Chargement des modules
dofile(carrers.modpath .. "/config.lua")
dofile(carrers.modpath .. "/jobs_data.lua")
dofile(carrers.modpath .. "/economy.lua")
dofile(carrers.modpath .. "/actions.lua")
dofile(carrers.modpath .. "/advanced_hooks.lua")
dofile(carrers.modpath .. "/gui.lua")
dofile(carrers.modpath .. "/signs.lua")
dofile(carrers.modpath .. "/commands.lua")

-- Gestion de la sauvegarde des joueurs
function carrers.get_player_data(player_name)
    if not carrers.player_cache[player_name] then
        local raw = carrers.storage:get_string("player:" .. player_name)
        if raw ~= "" then
            carrers.player_cache[player_name] = minetest.deserialize(raw)
        else
            carrers.player_cache[player_name] = {
                jobs = {},      -- { mineur = { level = 1, xp = 0 }, ... }
                balance = 0,
                active_title = nil,
            }
        end
    end
    return carrers.player_cache[player_name]
end

function carrers.save_player_data(player_name)
    if carrers.player_cache[player_name] then
        carrers.storage:set_string("player:" .. player_name, minetest.serialize(carrers.player_cache[player_name]))
    end
end

minetest.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    carrers.save_player_data(name)
    carrers.player_cache[name] = nil
end)

-- Vérification du monde/dimension actif (Mineclonia & VoxeLibre)
function carrers.is_world_enabled(pos)
    local cfg = carrers.config.enabled_worlds
    if not cfg or next(cfg) == nil then return true end
    if minetest.get_modpath("mcl_worlds") and mcl_worlds.pos_to_dimension then
        local dim = mcl_worlds.pos_to_dimension(pos)
        if dim == "overworld" then return cfg.overworld end
        if dim == "nether" then return cfg.nether end
        if dim == "end" then return cfg.end_dim end
    end
    return true
end
