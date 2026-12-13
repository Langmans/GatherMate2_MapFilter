-- The log for _DebugLog (Debug.lua), on a stand-in for that addon's DLAPI.

describe("the debug log", function()
    local lines
    before_each(function()
        lines = {}
        _G.DLAPI = {
            DebugLog = function(tab, format, ...)
                lines[#lines + 1] = tab .. ": " .. format:format(...)
            end,
        }
    end)
    after_each(function()
        _G.DLAPI = nil
    end)

    it("has the button, and what a click shows or hides", function()
        local client = NewClient()
        assert.are.equal("GatherMate2_MapFilter: start~map button", lines[1])
        client.button:Run("OnClick", "RightButton")
        client.button:Run("OnClick", "RightButton")
        assert.are.equal("GatherMate2_MapFilter: map~icons hidden", lines[2])
        assert.are.equal("GatherMate2_MapFilter: map~icons shown", lines[3])
    end)

    it("keeps a | from colouring the line, a ~ from ending a flag, and a % as it is", function()
        local log = NewClient().ns.Log
        lines = {}
        log("skin", "a | b ~8 100%")
        assert.are.same({ "GatherMate2_MapFilter: skin~a || b ≈8 100%" }, lines)
    end)
end)
