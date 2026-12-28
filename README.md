# Carrers — Système de Métiers & Économie pour Luanti / Jobs & Economy System
*🇬🇧 English version below — Version anglaise plus bas*

[![État de la traduction](https://hosted.weblate.org/widget/carrers-luanti-mod/svg-badge.svg)](https://hosted.weblate.org/engage/carrers-luanti-mod/)
---

## 🇫🇷 Français

**Carrers** est un mod tout-en-un de métiers *Jobs*, de progression par niveaux et d'économie conçu spécialement pour **Mineclonia** et compatible avec **VoxeLibre** sous **Luanti**. Il permet aux joueurs d'exercer plusieurs professions, de gagner de l'expérience et de l'argent à travers plus de 20 types d'actions, de débloquer des récompenses de paliers et de convertir leurs gains vers la monnaie principale du serveur.

### ✨ Fonctionnalités principales
* **12 métiers pré-configurés :** Mineur, Bûcheron, Terrassier, Fermier, Chasseur, Pêcheur, Forgeron, Enchanteur, Alchimiste, Constructeur, Artisan et Explorateur.
* **21 actions supportées :** Minage, TNT, pose de blocs, tuer, customkill, pêche, craft, fonte/cuisson, alchimie, enchantement (par slot ou objet), réparation, reproduction/apprivoisement, traire, tonte par couleur, teinture, troc villageois, récolte/recycler, écorçage et exploration.
* **Progression & Paliers :** Courbe d'XP personnalisable par métier (formule exponentielle ou palier fixe), déblocage d'actions par niveau (`min_level`), actions exclusives à certains métiers, packs de démarrage uniques et récompenses de paliers (argent, objets, privilèges).
* **Économie intégrée & conversion :** Banque interne par joueur avec amendes possibles, conversion vers **Emerald Bank**, **Currency** ou objets natifs du jeu (`mcl_core:emerald`, lingots d'or).
* **Pancartes :** Rejoindre ou quitter un métier, pancartes interactives `[Carrers]` 
* **Interface graphique (`/carrers`) :** 
  * **Mes Stats | Métiers | Classements Top 10 par métier | Admin config**
  * **Convertisseur de monnaie paramétrable
* **Chat :** Titres colorés dans le chat.
* **Modération & Administration sécurisées :** Séparation des privilèges `carrers_modo` (sanctions avec motif obligatoire et journalisation) et `carrers_admin` (édition en jeu verrouillée lorsque d'autres joueurs sont connectés).

### Commandes principales
* `/carrers` — Ouvre l'interface graphique.
* `/carrers info <métier>` — Afficher la description et les montants gagnés (XP / monnaie) d'un métier.
* `/carrers stats` — Afficher vos métiers actifs, niveaux, XP et solde dans le chat.
* `/carrers top <métier>` — Afficher le classement Top 10 d'un métier.

* **Commandes Administrateur** *(privilège `carrers_admin` requis)* :
  * `/carrers admin addxp <joueur> <métier> <montant>`
  * `/carrers admin removexp <joueur> <métier> <montant>`
  * `/carrers admin setlevel <joueur> <métier> <niveau>`
  * `/carrers admin givemoney <joueur> <montant> <motif>`
  * `/carrers admin takemoney <joueur> <montant> <motif>`
  * `/carrers admin resetpack <joueur> <métier|all>`
  * `/carrers admin topmoney`
  * `/carrers admin freeze <joueur> <minutes>`
  * `/carrers admin setreward <métier> <Action> <bloc/objet> <xp> <argent>`
  
* **Commandes Modérateur** *(privilège `carrers_modo` requis)* :
  * `/carrers modo freeze <joueur> <minutes> <motif obligatoire>`
  * `/carrers modo removexp <joueur> <métier> <montant> <motif obligatoire>`
  * `/carrers modo takemoney <joueur> <montant> <motif obligatoire>`

### 📦 Installation
1. Placez le dossier `carrers` dans le répertoire `mods/` de votre installation Luanti.
2. Activez le mod dans la configuration de votre monde **Mineclonia** ou **VoxeLibre**.
3. Configurez vos préférences dans `config.lua` et `jobs_data.lua`.

### 📚 Documentation incluse dans le mod
* `COMMANDES.txt` — Liste complète des commandes joueurs, modérateurs et administrateurs.
* `PERMISSIONS.txt` — Gestion des privilèges (`carrers_modo`, `carrers_admin` et restrictions par métier).
* `PANCARTES_SIGNS.txt` — Syntaxe des pancartes interactives `[Carrers]`.
* `TITRES_CHAT.txt` — Configuration des préfixes colorés dans le chat.
* `ACTIONS_LISTE.txt` — Référentiel des actions et identifiants Mineclonia/VoxeLibre.
* `JOBS_DATA_ACTIONS.txt` — Liste des objets compatibles ou non avec chaque action.

## 📄 Licence / License
Distribué sous licence **MIT** (voir `LICENSE.txt`) — Créé par **ZenClovis**.

---

## 🇬🇧 English

**Carrers** is a full-featured jobs, leveling progression, and economy mod built for **Mineclonia** and compatible with **VoxeLibre** on **Luanti**. Players can join multiple professions, earn XP and money across more than 20 distinct actions, unlock level milestone rewards, and convert their earnings into your server's primary economy mod.

### ✨ Key Features
* **12 Pre-configured Jobs:** Miner, Woodcutter, Digger, Farmer, Hunter, Fisherman, Blacksmith, Enchanter, Alchemist, Builder, Crafter, and Explorer.
* **20+ Supported Actions:** Mining (`Break`), TNT (`TNTBreak`), building (`Place`), combat (`Kill`, `CustomKill`), fishing (`Fishing`), crafting (`Craft`), smelting/cooking (`Smelt`, `Bake`), brewing (`Brew`), enchanting (`Enchant`), anvil repairs (`Repair`), breeding/taming (`Breed`, `Tame`), milking (`Milk`), color-specific sheep shearing (`Shear`), leather dyeing (`Dye`), villager trading (`VTrade`), harvesting (`Collect`), log stripping (`StripLogs`), and map exploration (`Explore`).
* **Progression & Milestones:** Per-job XP curve (exponential formula or fixed amount), level-gated actions (`min_level`), one-time starter packs, and milestone rewards (money, items, privileges).
* **Built-in Economy & External Bridge:** Internal player accounts supporting fines/penalties, with configurable conversion to **Emerald Bank**, **Currency** (*Minegeld*), **Money**, or native game items (`mcl_core:emerald`, gold ingots).
* **GUI (`/carrers`) & Interactive Signs:** Job browser, personal stats, currency converter, Top 10 job leaderboards, `[Carrers]` interactive signs, and colored chat titles.
* **Safe Moderation & Administration:** Dedicated `carrers_modo` (mandatory reason + server logs for fines, XP removal, and freezes) and `carrers_admin` privileges (in-game job editing automatically locked when other players are online).

### Main commands
* `/carrers` — pen the main GUI.
* `/carrers info <job>` — View detailed XP and money rewards for a job.
* `/carrers stats` — Display your active jobs, levels, XP, and balance in chat.
* `/carrers top <job>` — View the Top 10 leaderboard for a job.

* **Admin Commands** *(requires `carrers_admin` privilege)* :
  * `/carrers admin addxp <player> <job> <amount>`
  * `/carrers admin removexp <player> <job> <amount>`
  * `/carrers admin setlevel <player> <job> <level>`
  * `/carrers admin givemoney <player> <amount> <reason>`
  * `/carrers admin takemoney <player> <amount> <reason>`
  * `/carrers admin resetpack <player> <job|all>`
  * `/carrers admin topmoney`
  * `/carrers admin freeze <player> <minutes>`
  * `/carrers admin setreward <job> <Action> <bloc/object> <xp> <money>`
  
* **Modo Commands** *(requis `carrers_modo` privilege)* :
  * `/carrers modo freeze <player> <minutes> <mandatory reason>`
  * `/carrers modo removexp <player> <job> <money> <mandatory reason>`
  * `/carrers modo takemoney <player> <money> <mandatory reason>`

### 📦 Installation
1. Place the `carrers` folder inside your Luanti `mods/` directory.
2. Enable the mod in your **Mineclonia** or **VoxeLibre** world configuration.
3. Customize settings in `config.lua` and `jobs_data.lua`.

### 📚 Included Documentation
* `COMMANDS_EN.txt` — Full list of player, moderator, and administrator commands.
* `PERMISSIONS_EN.txt` — Privilege setup (`carrers_modo`, `carrers_admin`, and job-specific permissions).
* `SIGNS_EN.txt` — How to create and use `[Carrers]` interactive signs.
* `CHAT_TITLES_EN.txt` — Customizing colored job titles in global chat.
* `ACTIONS_LIST_EN.txt` — Reference list of supported actions and node/entity IDs.

---

## 📄 Licence / License
Distribué sous licence **MIT** (voir `LICENSE.txt`) — Créé par **ZenClovis**.
