local S = carrers.S

-- Conversion native de codepoint Unicode vers UTF-8 (compatible LuaJIT / Lua 5.1)
local function codepoint_to_utf8(cp)
    if cp < 0x80 then
        return string.char(cp)
    elseif cp < 0x800 then
        return string.char(0xC0 + math.floor(cp / 0x40), 0x80 + (cp % 0x40))
    elseif cp < 0x10000 then
        return string.char(0xE0 + math.floor(cp / 0x1000), 0x80 + (math.floor(cp / 0x40) % 0x40), 0x80 + (cp % 0x40))
    else
        return string.char(0xF0 + math.floor(cp / 0x40000), 0x80 + (math.floor(cp / 0x1000) % 0x40), 0x80 + (math.floor(cp / 0x40) % 0x40), 0x80 + (cp % 0x40))
    end
end

-- Décodage du format Mineclonia récent (utext = tableau de codepoints UTF-8 sérialisé)
local function decode_utext(raw_utext)
    if not raw_utext or raw_utext == "" then return nil end
    local tbl = minetest.deserialize(raw_utext)
    if type(tbl) == "table" then
        local chars = {}
        for _, code in ipairs(tbl) do
            if type(code) == "number" then
                table.insert(chars, codepoint_to_utf8(code))
            end
        end
        return table.concat(chars)
    end
    return nil
end

-- Lecture universelle (Mineclonia utext, text1..4, ou format standard text)
local function extract_carrers_lines(meta)
    local fields = meta:to_table().fields or {}
    local full_text = nil

    -- 1. Format Mineclonia récent (utext)
    if fields.utext then
        full_text = decode_utext(fields.utext)
    end

    -- 2. Format standard (text)
    if not full_text and fields.text and fields.text ~= "" then
        full_text = fields.text
    end

    -- 3. Format lignes séparées (text1..text4)
    if not full_text and fields.text1 and fields.text1 ~= "" then
        full_text = fields.text1 .. "\n" .. (fields.text2 or "") .. "\n" .. (fields.text3 or "") .. "\n" .. (fields.text4 or "")
    end

    if not full_text then return nil end

    local split = full_text:split("\n", true)
    if (split[1] or ""):lower():trim() == "[carrers]" then
        return {
            (split[1] or ""):trim(),
            (split[2] or ""):trim(),
            (split[3] or ""):trim(),
            (split[4] or ""):trim(),
        }
    end
    return nil
end

local function handle_sign_interaction(pos, node, player)
    if not player or not player:is_player() then return false end
    if not node or not node.name:find("sign") then return false end

    local meta = minetest.get_meta(pos)
    local lines = extract_carrers_lines(meta)
    if not lines then return false end

    local action = (lines[2] or ""):lower()
    local job_id = (lines[3] or ""):lower()
    local name = player:get_player_name()

    if action == "join" and job_id ~= "" then
        carrers.join_job(name, job_id)
    elseif action == "leave" and job_id ~= "" then
        carrers.leave_job(name, job_id)
    elseif action == "stats" then
        carrers.show_gui(name, "stats")
    elseif action == "top" then
        carrers.show_gui(name, "top", job_id ~= "" and job_id or "mineur")
    elseif action == "menu" or action == "" then
        carrers.show_gui(name, "jobs")
    else
        minetest.chat_send_player(name, S("Action de pancarte invalide : @1", action))
    end
    return true
end

minetest.register_on_mods_loaded(function()
    for node_name, def in pairs(minetest.registered_nodes) do
        if node_name:find("sign") then
            local old_rc = def.on_rightclick
            minetest.override_item(node_name, {
                on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
                    if handle_sign_interaction(pos, node, clicker) then
                        return itemstack
                    end
                    if old_rc then
                        return old_rc(pos, node, clicker, itemstack, pointed_thing)
                    end
                end
            })
        end
    end
end)

minetest.register_on_punchnode(function(pos, node, puncher)
    handle_sign_interaction(pos, node, puncher)
end)
