local STREAM_KEY = "Blocks"
local OUTPUT_PATH = "F:/Mini World Items/Blocks.json"

local START_ID = 1
local END_ID = 600000

local SCAN_PER_FRAME = 5000
local BATCH_BYTES = 900 -- payload only; send oversized records individually
local BATCHES_PER_FRAME = 16
local REQUIRE_DESC = true      -- Set to false to include blocks/items with empty descriptions

-- 1. Items:
-- local getDefName = function(id) return Item:getItemName(id) end
-- local getDefDesc = function(id) return Item:getItemDesc(id) end

-- 2. Blocks:
local getDefName = function(id) return Block:GetBlockDefName(id) end
local getDefDesc = function(id) return Block:GetBlockDefDesc(id) end

-- 3. Creatures:
-- local getDefName = function(id) return Creature:GetMonsterDefName(id) end
-- local getDefDesc = function(id) return Creature:GetMonsterDefDesc(id) end

local gsub = string.gsub
local format = string.format
local tostring = tostring

local function escapeChar(c)
    if c == '"' or c == '\\' then return '\\' .. c end
    return format("\\u%04x", string.byte(c))
end

local function escapeJSON(value)
    -- Escape ~ so the IPC separator never occurs inside a JSON string.
    return (gsub(tostring(value), '[%z\1-\31"\\~]', escapeChar))
end

local function export()
    assert(END_ID >= START_ID, "Invalid ID range")
    local total = END_ID - START_ID + 1
    local prefix = "@@JSON_BATCH|" .. STREAM_KEY .. "|"
    local batch, bytes, batches = {}, 0, 0
    local found, scanned = 0, 0

    local function flush()
        if bytes == 0 then return end
        print(prefix .. table.concat(batch, "~~"))
        batch, bytes, batches = {}, 0, batches + 1
    end

    local function progress(current, mode)
        print(format("@@PROG|%d|%d|%d|%s|%s", current, total, found, mode, STREAM_KEY))
    end

    print(format("@@OPEN_JSON|%s|%s", STREAM_KEY, OUTPUT_PATH))
    progress(0, "LIVE")
    for id = START_ID, END_ID do
        local code, name = getDefName(id)
        if code == 0 and name and name ~= "" and name ~= "nil" and name ~= "Phiên bản game quá cũ" then
            local result, value = getDefDesc(id)
            local desc = result == 0 and value or ""
            if not REQUIRE_DESC or desc ~= "" then
                local record = format('{"id":%d,"name":"%s","desc":"%s"}',
                    id, escapeJSON(name), escapeJSON(desc))
                if bytes + 2 + #record > BATCH_BYTES then flush() end
                if bytes > 0 then bytes = bytes + 2 end
                batch[#batch + 1] = record
                bytes = bytes + #record
                found = found + 1
            end
        end

        scanned = scanned + 1
        if id < END_ID and (scanned >= SCAN_PER_FRAME or batches >= BATCHES_PER_FRAME - 1) then
            flush()
            progress(id - START_ID + 1, "LIVE")
            threadpool:wait(0)
            scanned, batches = 0, 0
        end
    end
    flush()
    progress(total, "FORCE")
    print("@@CLOSE_JSON|" .. STREAM_KEY)
end

threadpool:work(export)
