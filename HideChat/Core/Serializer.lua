local addonName, ns = ...

---------------------------------------------------------------------------
-- Base64
---------------------------------------------------------------------------
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_INDEX = {}
for i = 1, #B64 do B64_INDEX[B64:sub(i, i)] = i - 1 end

function ns.Base64Encode(str)
    local out = {}
    local pad = (3 - (#str % 3)) % 3
    str = str .. string.rep("\0", pad)
    for i = 1, #str, 3 do
        local a, b, c = str:byte(i, i + 2)
        local n = a * 65536 + b * 256 + c
        local c1 = math.floor(n / 262144) % 64
        local c2 = math.floor(n / 4096) % 64
        local c3 = math.floor(n / 64) % 64
        local c4 = n % 64
        out[#out + 1] = B64:sub(c1 + 1, c1 + 1) .. B64:sub(c2 + 1, c2 + 1)
                     .. B64:sub(c3 + 1, c3 + 1) .. B64:sub(c4 + 1, c4 + 1)
    end
    local s = table.concat(out)
    if pad > 0 then s = s:sub(1, #s - pad) .. string.rep("=", pad) end
    return s
end

function ns.Base64Decode(str)
    str = str:gsub("[^A-Za-z0-9+/]", "")
    local out = {}
    for i = 1, #str, 4 do
        local chunk = str:sub(i, i + 3)
        local n, cnt = 0, #chunk
        if cnt < 2 then break end
        for j = 1, 4 do
            local v = (j <= cnt) and B64_INDEX[chunk:sub(j, j)] or 0
            n = n * 64 + v
        end
        out[#out + 1] = string.char(math.floor(n / 65536) % 256)
        if cnt >= 3 then out[#out + 1] = string.char(math.floor(n / 256) % 256) end
        if cnt >= 4 then out[#out + 1] = string.char(n % 256) end
    end
    return table.concat(out)
end

---------------------------------------------------------------------------
-- Serializer (v2)
--
-- Length-prefixed, so no escaping is needed and nothing a user types
-- (colour codes, pipes, braces) can corrupt it.
--   T / F                booleans
--   n<number>;           numbers
--   s<len>:<bytes>       strings
--   { <key><value> ... } tables (keys are numbers or strings)
---------------------------------------------------------------------------
local MAX_DEPTH, MAX_NODES, MAX_LEN = 6, 4000, 65536

local function Encode(v, out, depth)
    local t = type(v)
    if t == "boolean" then
        out[#out + 1] = v and "T" or "F"
    elseif t == "number" then
        if v ~= v or v == math.huge or v == -math.huge then v = 0 end
        out[#out + 1] = "n" .. string.format("%.14g", v) .. ";"
    elseif t == "string" then
        out[#out + 1] = "s" .. #v .. ":" .. v
    elseif t == "table" then
        if depth >= MAX_DEPTH then out[#out + 1] = "{}"; return end
        out[#out + 1] = "{"
        for k, x in pairs(v) do
            local kt, xt = type(k), type(x)
            if (kt == "string" or kt == "number")
               and (xt == "boolean" or xt == "number" or xt == "string" or xt == "table") then
                Encode(k, out, depth + 1)
                Encode(x, out, depth + 1)
            end
        end
        out[#out + 1] = "}"
    end
end

function ns.Serialize(value)
    local out = {}
    Encode(value, out, 0)
    return table.concat(out)
end

local function Decode(str, pos, depth, state)
    state.nodes = state.nodes + 1
    if state.nodes > MAX_NODES then error("too large") end
    local c = str:sub(pos, pos)
    if c == "T" then return true, pos + 1 end
    if c == "F" then return false, pos + 1 end
    if c == "n" then
        local e = str:find(";", pos, true)
        if not e or e - pos > 40 then error("bad number") end
        local n = tonumber(str:sub(pos + 1, e - 1))
        -- tonumber also accepts "nan" and "inf" on some builds; neither can be
        -- clamped into a setting range later.
        if not n or n ~= n or n == math.huge or n == -math.huge then error("bad number") end
        return n, e + 1
    end
    if c == "s" then
        local colon = str:find(":", pos, true)
        if not colon or colon - pos > 7 then error("bad string") end
        local len = tonumber(str:sub(pos + 1, colon - 1))
        if not len or len < 0 or len > MAX_LEN then error("bad string length") end
        local s = str:sub(colon + 1, colon + len)
        if #s ~= len then error("truncated string") end
        return s, colon + len + 1
    end
    if c == "{" then
        if depth >= MAX_DEPTH then error("too deep") end
        local tbl = {}
        pos = pos + 1
        while true do
            local ch = str:sub(pos, pos)
            if ch == "}" then return tbl, pos + 1 end
            if ch == "" then error("unterminated table") end
            local k, v
            k, pos = Decode(str, pos, depth + 1, state)
            if type(k) ~= "string" and type(k) ~= "number" then error("bad key") end
            v, pos = Decode(str, pos, depth + 1, state)
            tbl[k] = v
        end
    end
    error("unexpected token at " .. pos)
end

function ns.Deserialize(str)
    if type(str) ~= "string" or #str > MAX_LEN * 4 then return false, "too large" end
    local ok, value = pcall(function()
        local v, pos = Decode(str, 1, 0, { nodes = 0 })
        if pos <= #str then error("trailing data") end
        return v
    end)
    if not ok then return false, tostring(value) end
    return true, value
end

---------------------------------------------------------------------------
-- Legacy v1 reader  (strings that start with "HC1:", written by 1.x)
---------------------------------------------------------------------------
local function UnescapeV1(s)
    return (s:gsub("\\r", "}"):gsub("\\l", "{"):gsub("\\e", "="):gsub("\\p", "|"):gsub("\\\\", "\\"))
end

local function DecodeV1(str, depth)
    local tbl, pos = {}, 1
    if depth > 4 then return tbl end
    while pos <= #str do
        local eq = str:find("=", pos, true)
        if not eq then break end
        local key = str:sub(pos, eq - 1)
        if str:sub(eq + 1, eq + 1) == "{" then
            local d, e = 1, eq + 2
            while e <= #str and d > 0 do
                local ch = str:sub(e, e)
                if ch == "{" then d = d + 1 elseif ch == "}" then d = d - 1 end
                e = e + 1
            end
            tbl[key] = DecodeV1(str:sub(eq + 2, e - 2), depth + 1)
            pos = e
            if str:sub(pos, pos) == "|" then pos = pos + 1 end
        else
            local pipe = str:find("|", eq + 1, true)
            local val = pipe and str:sub(eq + 1, pipe - 1) or str:sub(eq + 1)
            if val == "T" then tbl[key] = true
            elseif val == "F" then tbl[key] = false
            elseif val:sub(1, 1) == "S" then tbl[key] = UnescapeV1(val:sub(2))
            else tbl[key] = tonumber(val) end
            pos = pipe and (pipe + 1) or (#str + 1)
        end
    end
    return tbl
end

-- Returns ok, tableOrError
function ns.DecodeExport(str)
    if type(str) ~= "string" then return false, "Invalid import string." end
    str = str:gsub("^%s+", ""):gsub("%s+$", "")
    local tag = str:sub(1, 4)
    if tag == "HC2:" then
        local raw = ns.Base64Decode(str:sub(5))
        if raw == "" then return false, "Failed to decode import string." end
        local ok, data = ns.Deserialize(raw)
        if not ok or type(data) ~= "table" or type(data.data) ~= "table" then
            return false, "Failed to parse import data."
        end
        return true, data.data
    elseif tag == "HC1:" then
        local raw = ns.Base64Decode(str:sub(5))
        if raw == "" then return false, "Failed to decode import string." end
        local ok, tbl = pcall(DecodeV1, raw, 0)
        if not ok or type(tbl) ~= "table" then return false, "Failed to parse import data." end
        return true, tbl
    end
    return false, "Invalid import string."
end

function ns.EncodeExport(profileTable)
    return "HC2:" .. ns.Base64Encode(ns.Serialize({ v = 2, data = profileTable }))
end
