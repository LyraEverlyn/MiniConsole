-- Run from the repository root with Lua 5.4. stdout is a replayable IPC log.
local source = assert(io.open("MiniConsole/LuaScripts/Script.lua")):read("*a")
source = source:gsub("F:/Mini World Items/Blocks.json", "sparse.json")
    :gsub("START_ID = 1", "START_ID = 101"):gsub("END_ID = 600000", "END_ID = 100100")
local emit, scanned, found, batches, last = print, 0, 0, 0, 0
threadpool = {work = function(_, run) run() end, wait = function(_, t) assert(t == 0) end}
Block = {}
function Block:GetBlockDefName(id)
    scanned = scanned + 1
    assert(id == scanned + 100)
    if id % 50 == 0 then return 0, "Đá~~|雪" end
    return 1
end
function Block:GetBlockDefDesc(id)
    assert(id % 50 == 0)
    return 0, 'a\t"b"\n'
end
function print(line)
    local payload = line:match("^@@JSON_BATCH|Blocks|(.+)$")
    if payload then
        assert(#payload <= 900)
        batches = batches + 1
        for id in payload:gmatch('"id":(%d+)') do
            found = found + 1
            assert(tonumber(id) == 100 + found * 50)
        end
    end
    local n, count = line:match("^@@PROG|(%d+)|100000|(%d+)|")
    if n then
        assert(tonumber(n) == scanned and scanned - last <= 5000 and tonumber(count) == found)
        last = scanned
    end
    emit(line)
end
assert(load(source))()
assert(last == 100000 and found == 2000 and batches < 300)
