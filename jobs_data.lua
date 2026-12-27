local S = carrers.S

carrers.default_jobs = {
    mineur = {
        name = S("Mineur"),
        title = S("Mineur"),
        color = "#55FFFF", -- Bleu clair
        max_level = 50,
        permission = nil, -- Ex: "carrers.vip" si restreint
        description = S("Gagne de l'expérience et de l'argent en extrayant pierres et minerais."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
            "mcl_tools:pick_stone",
            "mcl_torches:torch 16",
            "mcl_farming:bread 4",
        },
        -- Recompenses offertes quand le niveau metier est obtenu : monnaie Carrers (Cr$), items, privilege, affichage d'un message
		level_rewards = {
            [5] = {
                money = 100,
                items = { "mcl_tools:pick_iron", "mcl_torches:torch 32" },
                message = S("Prime de palier Niv.5 : +100Cr$ + 32 torches et une pioche en fer !"),
            },
            [20] = {
                money = 500,
                items = { "mcl_tools:pick_diamond" },
                message = S("Prime de palier Niv.20 : +500Cr$ et une pioche en diamant !"),
            },
            [48] = {
                money = 2000,
                items = { "mcl_core:emerald 5" },
                privs = { "fast" }, -- Optionnel pour accorder un privilège comme "fast"
                message = S("Maître Mineur Niv.80 : +2000Cr$, 5 émeraudes et le privilège 'fast' !"),
            },
        },
        actions = {
            Break = {
            -- Gains pour casser les blocs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier mineur
                ["mcl_core:stone"] = { xp = 1.5, money = 0.5 },
                ["mcl_core:stone_with_coal"] = { xp = 4.0, money = 2.0 },
                ["mcl_core:stone_with_iron"] = { xp = 6.0, money = 3.5, min_level = 5, exclusive = true  }, -- Réservé uniquement aux mineurs
                ["mcl_core:stone_with_gold"] = { xp = 8.0, money = 5.0, min_level = 10, exclusive = true  }, -- Réservé uniquement aux mineurs
                ["mcl_core:stone_with_diamond"] = { xp = 25.0, money = 18.0, min_level = 20, exclusive = true  }, -- Réservé uniquement aux mineurs
                ["mcl_core:stone_with_emerald"] = { xp = 30.0, money = 22.0, min_level = 30 },
                ["mcl_nether:ancient_debris"] = { xp = 50.0, money = 40.0, min_level = 35 },
            },
            TNTBreak = {
                ["mcl_core:stone"] = { xp = 0.5, money = 0.2 },
                ["mcl_nether:netherrack"] = { xp = 0.3, money = 0.1 },
            },
            Place = {
            -- Pénalité (amende) si le mineur pose des minerais bruts pour tricher
                ["mcl_core:stone"] = { xp = -1.5, money = -0.5 },
                ["mcl_core:stone_with_coal"] = { xp = -4.0, money = -2.0 },
                ["mcl_core:stone_with_iron"] = { xp = -6.0, money = -3.5 },
                ["mcl_core:stone_with_gold"] = { xp = -8.0, money = -5.0 },
                ["mcl_core:stone_with_diamond"] = { xp = -25.0, money = -18.0 },
            }
        }
    },

    bucheron = {
        name = S("Bûcheron"),
        title = S("Bûcheron"),
        color = "#00AA00", -- Vert foncé
        max_level = 100,
        description = S("Coupe du bois, écorce des bûches et entretient les forêts."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
            "mcl_tools:axe_stone",
        },
         actions = {
            Break = {
            -- Gains pour casser les blocs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier bucheron
                -- Mineclonia
                ["mcl_trees:tree_oak"] = { xp = 3.0, money = 1.5 },
                ["mcl_trees:tree_birch"] = { xp = 3.0, money = 1.5 },
                ["mcl_trees:tree_spruce"] = { xp = 3.5, money = 1.8 },
                ["mcl_trees:tree_jungle"] = { xp = 4.0, money = 2.0 },
                ["mcl_trees:tree_dark_oak"] = { xp = 4.0, money = 2.0 },
                -- VoxeLibre (MineClone2)
                ["mcl_core:tree"] = { xp = 3.0, money = 1.5 },
                ["mcl_core:birchtree"] = { xp = 3.0, money = 1.5 },
                ["mcl_core:sprucetree"] = { xp = 3.5, money = 1.8 },
                ["mcl_core:jungletree"] = { xp = 4.0, money = 2.0 },
                ["mcl_core:darktree"] = { xp = 4.0, money = 2.0 },
                ["mcl_core:acaciatree"] = { xp = 3.5, money = 1.8 },
            },
            StripLogs = {
            -- Gains pour peler les buches : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier bucheron
                -- Mineclonia
                ["mcl_trees:stripped_oak"] = { xp = 1.5, money = 0.8, exclusive = true },
                ["mcl_trees:stripped_birch"] = { xp = 1.5, money = 0.8, exclusive = true },
                ["mcl_trees:stripped_spruce"] = { xp = 1.5, money = 0.8, exclusive = true },
                -- VoxeLibre
                ["mcl_core:stripped_oak"] = { xp = 1.5, money = 0.8, exclusive = true },
                ["mcl_core:stripped_birch"] = { xp = 1.5, money = 0.8, exclusive = true },
                ["mcl_core:stripped_spruce"] = { xp = 1.5, money = 0.8, exclusive = true },
                ["mcl_core:stripped_jungle"] = { xp = 1.5, money = 0.8, exclusive = true },
                ["mcl_core:stripped_dark_oak"] = { xp = 1.5, money = 0.8, exclusive = true },
                ["mcl_core:stripped_acacia"] = { xp = 1.5, money = 0.8, exclusive = true },
            },
            Place = {
            -- Gains pour poser les blocs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier bucheron
                -- Mineclonia
                ["mcl_trees:sapling_oak"] = { xp = 2.0, money = 1.0 },
                ["mcl_trees:sapling_birch"] = { xp = 2.0, money = 1.0 },
                -- VoxeLibre
                ["mcl_core:sapling"] = { xp = 2.0, money = 1.0 },
                ["mcl_core:birchsapling"] = { xp = 2.0, money = 1.0 },
                ["mcl_core:sprucesapling"] = { xp = 2.0, money = 1.0 },
            }
        }
    },

    fermier = {
        name = S("Fermier"),
        title = S("Fermier"),
        color = "#55FF55", -- Vert clair
        max_level = 100,
        description = S("Cultive les champs, élève les animaux et récolte miel ou baies."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
            "mcl_tools:hoe_stone",
        },
        actions = {
            Break = {
            -- Gains pour récolter les cultures : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier fermier
                ["mcl_farming:wheat"] = { xp = 3.0, money = 1.5 },
                ["mcl_farming:carrot"] = { xp = 3.0, money = 1.5, exclusive = true },
                ["mcl_farming:potato"] = { xp = 3.0, money = 1.5, exclusive = true },
                ["mcl_farming:beetroot"] = { xp = 3.5, money = 1.8, exclusive = true },
            },
            Breed = {
            -- Gains pour reproduire les animaux : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier fermier
                ["mobs_mc:cow"] = { xp = 8.0, money = 4.0 },
                ["mobs_mc:pig"] = { xp = 8.0, money = 4.0 },
                ["mobs_mc:sheep"] = { xp = 8.0, money = 4.0 },
                ["mobs_mc:chicken"] = { xp = 6.0, money = 3.0 },
            },
            Milk = {
            -- Gains pour traire les vaches : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier fermier
                ["mobs_mc:cow"] = { xp = 4.0, money = 2.0 },
            }, 
            Shear = {
            -- Gains pour tonte les moutons : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier fermier
		    -- pour récompenser différement la tonte par couleur ajouter une ligne par couleur ex: "mobs_mc:sheep_white"...
                ["mobs_mc:sheep"] = { xp = 3.5, money = 1.8 },
            },
            Collect = {
                ["mcl_beehives:beehive"] = { xp = 8.0, money = 5.0 },
                ["mcl_beehives:bee_nest"] = { xp = 8.0, money = 5.0 },
                ["mcl_composters:composter"] = { xp = 4.0, money = 2.0 },
                ["mcl_farming:sweet_berry_bush_2"] = { xp = 3.0, money = 1.5 },
                ["mcl_farming:sweet_berry_bush_3"] = { xp = 4.0, money = 2.0 },
            },
        }
    },

    terrassier = {
        name = S("Terrassier"),
        title = S("Terrassier"),
        color = "#AA5500", -- Marron
        max_level = 100,
        description = S("Excave la terre, le sable, le gravier et l'argile."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
            "mcl_tools:pick_stone",
        },
        actions = {
            Break = {
            -- Gains pour casser les blocs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier terrassier
                ["mcl_core:dirt"] = { xp = 1.0, money = 0.4 },
                ["mcl_core:dirt_with_grass"] = { xp = 1.2, money = 0.5 },
                ["mcl_core:sand"] = { xp = 1.2, money = 0.5 },
                ["mcl_core:gravel"] = { xp = 1.5, money = 0.7 },
                ["mcl_core:clay"] = { xp = 3.0, money = 1.5, exclusive = true },
            },
            Place = {
            -- Pénalité (amende) si le terrasier pose des minerais bruts pour tricher
                ["mcl_core:dirt"] = { xp = -1.0, money = -0.4 },
                ["mcl_core:dirt_with_grass"] = { xp = -1.2, money = -0.5 },
                ["mcl_core:sand"] = { xp = -1.2, money = -0.5 },
                ["mcl_core:gravel"] = { xp = -1.5, money = -0.7 },
                ["mcl_core:clay"] = { xp = -3.0, money = -1.5 },
            }
        }
    },

    chasseur = {
        name = S("Chasseur"),
        title = S("Chasseur"),
        color = "#AA0000", -- Rouge foncé
        max_level = 100,
        description = S("Traque les créatures hostiles et apprivoise les animaux."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
            "mcl_tools:sword_stone",
        },
        actions = {
            Kill = {
            -- Gains pour tuer les mobs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier chasseur
                ["mobs_mc:zombie"] = { xp = 8.0, money = 4.0 },
                ["mobs_mc:skeleton"] = { xp = 9.0, money = 4.5 },
                ["mobs_mc:creeper"] = { xp = 12.0, money = 6.0 },
                ["mobs_mc:spider"] = { xp = 8.0, money = 4.0 },
                ["mobs_mc:enderman"] = { xp = 20.0, money = 12.0 },
                ["mobs_mc:enderdragon"] = { xp = 500.0, money = 300.0 },
                ["mobs_mc:wither"] = { xp = 400.0, money = 250.0 },
            },
            Tame = {
            -- Gains pour apprivoiser les animaux : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier chasseur
                ["mobs_mc:wolf"] = { xp = 10.0, money = 5.0 },
                ["mobs_mc:cat"] = { xp = 10.0, money = 5.0 },
                ["mobs_mc:horse"] = { xp = 12.0, money = 6.0 },
                ["mobs_mc:donkey"] = { xp = 12.0, money = 6.0 },
                ["mobs_mc:mule"] = { xp = 12.0, money = 6.0 },
                ["mobs_mc:llama"] = { xp = 12.0, money = 6.0 },
                ["mobs_mc:parrot"] = { xp = 10.0, money = 5.0 },
            },
            CustomKill = {
            -- Prime pour éliminer un joueur d'un métier spécifique
                ["default_player"] = { xp = 1.0, money = 1.0 },
            }
        }
    },

    pecheur = {
        name = S("Pêcheur"),
        title = S("Pêcheur"),
        color = "#00AAAA", -- Cyan
        max_level = 100,
        description = S("Pêche des poissons et trésors aquatiques."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
        },
        actions = {
            Fishing = {
            -- Gains pour pecher les poissons : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier pecheur
                ["mcl_fishing:fish_raw"] = { xp = 10.0, money = 5.0 },
                ["mcl_fishing:salmon_raw"] = { xp = 12.0, money = 6.0 },
                ["mcl_fishing:clownfish_raw"] = { xp = 20.0, money = 12.0 },
                ["mcl_fishing:pufferfish_raw"] = { xp = 18.0, money = 10.0 },
            },
            Bake = {
            -- Gains pour cuire les poissons : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier pecheur
                ["mcl_fishing:fish_cooked"] = { xp = 4.0, money = 2.0 },
                ["mcl_fishing:salmon_cooked"] = { xp = 5.0, money = 2.5 },
            }
        }
    },

    forgeron = {
        name = S("Forgeron"),
        title = S("Forgeron"),
        color = "#AAAAAA", -- Gris clair
        max_level = 100,
        description = S("Fond les minerais, forge armes et armures et répare l'équipement."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
		 starter_pack = {
        },
        actions = {
            Smelt = {
            -- Gains pour fondre les minerais : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier forgeron
                ["mcl_core:iron_ingot"] = { xp = 5.0, money = 2.5 },
                ["mcl_core:gold_ingot"] = { xp = 7.0, money = 3.5 },
                ["mcl_nether:netherite_scrap"] = { xp = 25.0, money = 15.0 },
            },
            Craft = {
            -- Gains pour crafter les blocs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier forgeron
                ["mcl_tools:pick_iron"] = { xp = 8.0, money = 4.0 },
                ["mcl_tools:sword_diamond"] = { xp = 20.0, money = 12.0 },
                ["mcl_armor:chestplate_diamond"] = { xp = 35.0, money = 20.0 },
            },
            Repair = {
            -- Gains pour réparer les outils : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier forgeron
                ["any"] = { xp = 12.0, money = 6.0 },
            }
        }
    },

    enchanteur = {
        name = S("Enchanteur"),
        title = S("Enchanteur"),
        color = "#FF55FF", -- Magenta
        max_level = 100,
        description = S("Imprègne les armes, outils et livres de magie."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
        },
        actions = {
            Enchant = {
            -- Gains pour enchanter les objets : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier enchanteur
                -- Priorité 1 : Par nature d'objet enchanté :
                -- ["mcl_books:book"] = { xp = 20.0, money = 8.0 },
                ["mcl_tools:pick_iron"] = { xp = 20.0, money = 12.0 },
                ["mcl_tools:pick_diamond"] = { xp = 45.0, money = 30.0, min_level = 10 },
                ["mcl_tools:sword_diamond"] = { xp = 45.0, money = 30.0, min_level = 10 },

                -- Priorité 2 : par niveau d'enchantement choisi sur la table (1, 2 ou 3) :
                ["slot_1"] = { xp = 10.0, money = 5.0 },
                ["slot_2"] = { xp = 25.0, money = 15.0 },
                ["slot_3"] = { xp = 50.0, money = 35.0, min_level = 15 },

                -- Priorité 3 : valeur par défaut pour tout autre objet :
                ["any"] = { xp = 15.0, money = 5.0 },
            }
        }
	},

    alchimiste = {
        name = S("Alchimiste"),
        title = S("Alchimiste"),
        color = "#AA00AA", -- Violet
        max_level = 100,
        description = S("Prépare des potions et élixirs sur l'alambic."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
        },
        actions = {
            Brew = {
            -- Gains pour poser les blocs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier alchimie
                ["any"] = { xp = 18.0, money = 10.0 },
            }
        }
    },

    constructeur = {
        name = S("Constructeur"),
        title = S("Constructeur"),
        color = "#FFAA00", -- Or
        max_level = 100,
        description = S("Bâtit des structures en posant des matériaux élaborés."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
        },
        actions = {
            Place = {
            -- Gains pour poser les blocs : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier constructeur
                ["mcl_core:brick_block"] = { xp = 3.0, money = 1.5 },
                ["mcl_core:stonebrick"] = { xp = 2.5, money = 1.2 },
                ["mcl_core:glass"] = { xp = 2.0, money = 1.0 },
                ["mcl_core:quartz_block"] = { xp = 4.0, money = 2.0 },
            },
            Break = {
            -- Pénalité (amende) si le constructeur casse des blocs
                ["mcl_core:brick_block"] = { xp = -3.0, money = -1.5 },
                ["mcl_core:stonebrick"] = { xp = -2.5, money = -1.2 },
                ["mcl_core:glass"] = { xp = -2.0, money = -1.0 },
                ["mcl_core:quartz_block"] = { xp = -4.0, money = -2.0 },
            }
        }
    },

    artisan = {
        name = S("Artisan"),
        title = S("Artisan"),
        color = "#FFFF55", -- Jaune
        max_level = 100,
        description = S("Fabrique des objets, cuisine, teint les armures et commerce avec les villageois."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
        },
        actions = {
            Craft = {
            -- Gains pour crafter : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier artisan
                ["mcl_chests:chest"] = { xp = 3.0, money = 1.5 },
                ["mcl_books:bookshelf"] = { xp = 6.0, money = 3.0 },
            },
            Dye = {
            -- Gains pour teinter les objets : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier artisan
                ["any"] = { xp = 5.0, money = 2.5 },
            },
            Eat = {
            -- Gains pour faire de la nourriture : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier artisan
                ["mcl_farming:bread"] = { xp = 1.5, money = 0.5 },
                ["mcl_core:apple_gold"] = { xp = 10.0, money = 5.0 },
            },
            VTrade = {
            -- Gains pour echanger avec un marchand : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier artisan
                ["any"] = { xp = 12.0, money = 6.0 },
            }
        }
    },

    explorateur = {
        name = S("Explorateur"),
        title = S("Explorateur"),
        color = "#5555FF", -- Bleu royal
        max_level = 100,
        description = S("Découvre de nouveaux territoires inexplorés sur la carte."),
		-- Choix de la quantite d'XP métier pour chaque niveau 
		xp_mode = "fixed", -- "fixed" or "formula"
		xp_fixed_amount = 20, -- si xp_mode="fixed" definir le nombre d'XP
        -- xp_base = 20, --     si xp_mode="formula" definir le nombre xp_base
        -- xp_multiplier = 1.2, -- et si xp_mode="formula" definir le coef xp_multiplier
        -- Le starter pack est offert la toute premiere fois qu'un joueur rejoint la profession
        starter_pack = {
        },
        actions = {
            Explore = {
            -- Gains pour explorer la map : xp métier, monnaie carrers, condition de niveau minimum, option d'exclusivité du métier explorateur
                ["new_chunk"] = { xp = 10.0, money = 5.0 },
            }
        }
    }
}

-- Chargement des modifications effectuées en jeu par les administrateurs
function carrers.load_jobs_config()
    local saved = carrers.storage:get_string("custom_jobs_config")
    if saved ~= "" then
        carrers.jobs = minetest.deserialize(saved)
    else
        carrers.jobs = table.copy(carrers.default_jobs)
    end
end

function carrers.save_jobs_config()
    carrers.storage:set_string("custom_jobs_config", minetest.serialize(carrers.jobs))
end

carrers.load_jobs_config()

