carrers.config = {
    -- Nombre maximum de métiers simultanés par joueur
    max_jobs_per_player = 2,

    -- Mondes/Dimensions autorisés (sous Mineclonia/VoxeLibre : "overworld", "nether", "end")
    -- Laissez vide {} pour tout autoriser
    enabled_worlds = {
        overworld = true,
        nether = true,
        end_dim = true, -- "end" est un mot-clé réservé en Lua
    },

    -- Formule d'XP par défaut (level = niveau actuel)
    xp_formula = function(level)
        return math.floor(100 * (level ^ 1.35))
    end,

    -- Calculateur d'XP intelligent (supporte une formule ou un palier fixe par métier)
    get_required_xp = function(job_id, level)
        local jdef = carrers.jobs[job_id]
        if jdef and jdef.xp_mode == "fixed" then
            return jdef.xp_fixed_amount or 100
        elseif jdef and jdef.xp_base then
            local mult = jdef.xp_multiplier or 1.35
            return math.floor(jdef.xp_base * (level ^ mult))
        end
        return carrers.config.xp_formula(level)
    end,

    -- Multiplicateur de gain par niveau : Monnaie Carrers(+2% par niveau) et Niveau XP (+1% par niveau)
    income_level_multiplier = 0.02,
    xp_level_multiplier = 0.01,

    -- Effets lors d'un passage de niveau
    levelup = {
        sound = "default_levelup", -- Ou son personnalisé dans /sounds
        chat_broadcast = true,     -- Annoncer dans le chat global
        hud_banner = true,         -- Afficher une bannière visuelle à l'écran
        banner_color = 0xFFD700,   -- Or
    },

    -- Affichage des titres colorés dans le chat
    chat_titles = {
        enabled = true,
        format = "[%s] <%s> %s", -- [Titre Métier] <Joueur> Message
    },

    -- Économie interne & Conversion
    economy = {
        currency_name = "Carrer$",
        currency_symbol = "Cr$",
        allow_negative_balance = true, -- Permet les amendes si action interdite
        -- Taux de conversion : 1 Pièces Carrer$ = 1 unité du mod externe
        conversion_rate = 1,
        -- Si Mod externe avec Moneclonia : "emeraldbank", "currency" ou "item" (émeraudes/or)
        -- Si Mod externe avec Voxelibre : "currency", "item" (émeraudes/or)
        external_mod = "item",
        external_item = "mcl_core:gold_ingot", -- pour le MOD emeraldbank =="mcl_core:emerald", pour Currency == "currency:minegeld", pour item =="mcl_core:gold_ingot" ou "mcl_core:emerald"
    },

    -- Anti-triche : empêche de gagner de l'XP en posant puis cassant un bloc
    anti_exploit_placed_blocks = true,
}