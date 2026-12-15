-- Layer 2: lua/statefile.lua (savestate results). Pure Lua with a fake
-- savestate API, so it runs the same on stock Lua 5.4 and inside BizHawk.

--- Run every check.
--- @return list of `{ name, pass, detail }`.
--- @requires the `statefile` module (lua/statefile.lua).
return function(statefile)
    local results = {}
    local function check(name, pass, detail)
        results[#results + 1] = { name = "statefile: " .. name, pass = pass and true or false, detail = detail }
    end
    --- Run f; pass if it raises an error containing `expect`.
    local function raises(name, expect, f)
        local ok, err = pcall(f)
        check(name, not ok and tostring(err):find(expect, 1, true) ~= nil, ok and "no error" or tostring(err))
    end
    --- A fake emulator at frame 100 whose load/save answer `result` and move to frame `to`.
    local function api(result, to, exists)
        local frame = 100
        local function run() frame = to or frame; return result end
        return { load = run, save = run, framecount = function() return frame end, exists = function() return exists end }
    end

    -- BizHawk 2.x answers true or false.
    local r = statefile.load("a.State", api(true, 40, true))
    check("a good load reports both framecounts", r.path == "a.State" and r.framecount_before == 100 and r.framecount == 40)
    check("reloading at the same frame is not a failure",
          pcall(statefile.load, "a.State", api(true, 100, true)))
    check("true is trusted when io.open can't see the path (non-ASCII names)",
          pcall(statefile.load, "caf\u{e9}.State", api(true, 40, false)))
    raises("a missing file is an error", "no file found", function() statefile.load("a.State", api(false, nil, false)) end)
    raises("a rejected file says so", "rejected it", function() statefile.load("a.State", api(false, nil, true)) end)
    raises("errors name the path", "a.State", function() statefile.load("a.State", api(false, nil, false)) end)

    -- Builds whose load returns nothing: only a missing file with no frame change is a sure failure.
    raises("no result: missing file and same frame is an error", "no file found",
           function() statefile.load("a.State", api(nil, nil, false)) end)
    check("no result: a frame change means it loaded", pcall(statefile.load, "a.State", api(nil, 40, false)))
    check("no result: an existing file passes", pcall(statefile.load, "a.State", api(nil, nil, true)))

    check("a good save returns the path", statefile.save("a.State", api(true)).path == "a.State")
    check("a save with no result passes", pcall(statefile.save, "a.State", api(nil)))
    raises("a failed save is an error", "could not write", function() statefile.save("a.State", api(false)) end)

    return results
end
