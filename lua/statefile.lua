-- Savestate save/load that notices failure. BizHawk 2.x doesn't raise when a
-- state can't be loaded (missing file, not a state, wrong core): load returns
-- false and the emulator keeps running where it was, so a caller that ignores
-- the result reads stale RAM as if it were the requested state.

local M = {}

--- Load a savestate and fail loudly when it didn't load.
---
--- BizHawk's own answer decides. Checking the file first would refuse good
--- states, because io.open can't see non-ASCII paths on Windows, and an
--- unchanged framecount is normal when a state is reloaded at its own frame.
--- @param path string savestate path.
--- @param api table { load(path) -> boolean|nil, framecount() -> integer|nil, exists(path) -> boolean }.
--- @return table { path, framecount_before, framecount }; errors if the state wasn't loaded.
--- @requires nothing beyond `api` (the bridge passes BizHawk's savestate and emu functions).
function M.load(path, api)
    local before = api.framecount()
    local loaded = api.load(path)
    local after = api.framecount()
    -- Older builds return nothing: only call it a failure when nothing moved and there's no file.
    if loaded == nil then loaded = before ~= after or api.exists(path) end
    if not loaded then
        local why = api.exists(path)
            and "the file exists but BizHawk rejected it (not a savestate, or from another ROM, core or version)"
            or "no file found at that path"
        error("savestate not loaded, the emulator is unchanged: " .. why .. ": " .. path, 0)
    end
    return { path = path, framecount_before = before, framecount = after }
end

--- Save a savestate and fail loudly when BizHawk says it couldn't.
--- @param path string savestate path.
--- @param api table { save(path) -> boolean|nil }.
--- @return table { path }; errors if BizHawk returned false.
--- @requires nothing beyond `api`.
function M.save(path, api)
    if api.save(path) == false then
        error("savestate not saved: BizHawk could not write " .. path, 0)
    end
    return { path = path }
end

return M
