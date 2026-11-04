-- A simulated client for the addon: the parts of GatherMate2 it reads (its profile with the filter,
-- the node IDs, the "GM2/Filter" options page, its config message), Ace3's LibStub libraries,
-- Krowi_WorldMapButtons, Blizzard's MenuUtil and the tooltip. NewClient() resets the globals, loads
-- the .toc's files and logs in.

---@class TestClientOptions
---@field showWorldMap boolean? default true
---@field extraHerbs number? this many more herbs, "Herb 1" and on

-- GatherMate2's filter page as its Config.lua builds it on Classic Era: one tab per profession,
-- a multiselect of node names, gas hidden on Era. Treasure's names carry the "(n) " prefix
-- GatherMate2 strips before it looks a name up.
local FILTER_GROUPS = {
    herbs = { "Herbalism", "Herb Gathering", { "Silverleaf", "Peacebloom", "Earthroot" } },
    mines = { "Mining", "Mining", { "Copper Vein", "Tin Vein" } },
    gas = { "Gas Clouds", "Extract Gas", { "Windy Cloud" }, true },
    treasure = { "Treasure", "Treasure", { "(1) Battered Chest", "(2) Giant Clam" } },
}

---The node IDs GatherMate2 keeps per type, by node name.
---@return table<string, table<string, number>>
local function NodeIDs()
    local ids, next_id = {}, 1
    for _, group in pairs(FILTER_GROUPS) do
        local nodeType = group[2]
        ids[nodeType] = ids[nodeType] or {}
        for _, name in ipairs(group[3]) do
            ids[nodeType][name:gsub("^%(%d+%) ", "")] = next_id
            next_id = next_id + 1
        end
    end
    return ids
end

---The "GM2/Filter" options table.
---@return table
local function FilterOptions()
    local args = { heading = { order = 0, type = "description", name = "Filter_Desc" } }
    for key, group in pairs(FILTER_GROUPS) do
        local values = {}
        for i, name in ipairs(group[3]) do
            values[i] = name
        end
        args[key] = {
            type = "group",
            name = group[1],
            hidden = group[4],
            args = {
                select_all = { order = 1, type = "execute", name = "Select All", arg = group[2] },
                list = { order = 3, type = "multiselect", values = values, arg = group[2] },
            },
        }
    end
    return { type = "group", name = "Filters", args = args }
end

---A frame, a button or a texture: what the code calls on one.
---@return table
local function Region()
    local r = { shown = true, scripts = {}, textures = {} }
    function r:SetShown(v)
        self.shown = not not v
    end
    function r:IsShown()
        return self.shown
    end
    function r:SetScript(name, fn)
        self.scripts[name] = fn
    end
    ---Runs a script as the client would: the frame first, then the script's own arguments.
    function r:Run(name, ...)
        local fn = self.scripts[name]
        if fn then fn(self, ...) end
    end
    function r:SetSize() end
    function r:SetPoint() end
    function r:SetTexture(file)
        self.file = file
    end
    function r:SetDesaturated(v)
        self.desaturated = not not v
    end
    function r:CreateTexture(_, layer)
        local t = Region()
        t.layer = layer
        self.textures[#self.textures + 1] = t
        return t
    end
    function r:SetHighlightTexture(file)
        self.highlight = file
    end
    function r:RegisterForClicks(...)
        self.clicks = { ... }
    end
    return r
end

---A menu element as Blizzard's MenuUtil makes one: the generator adds children to it.
---@param kind string
---@param text string?
---@param isSelected function?
---@param setSelected function?
---@param data any
---@return table
local function Element(kind, text, isSelected, setSelected, data)
    local e = { kind = kind, text = text, isSelected = isSelected, setSelected = setSelected, data = data }
    e.children = {}
    local function add(child)
        e.children[#e.children + 1] = child
        return child
    end
    function e:CreateCheckbox(t, is, set, d)
        return add(Element("checkbox", t, is, set, d))
    end
    function e:CreateButton(t)
        return add(Element("button", t))
    end
    function e:CreateTitle(t)
        return add(Element("title", t))
    end
    function e:CreateDivider()
        return add(Element("divider"))
    end
    function e:SetScrollMode(extent)
        self.scrollExtent = extent
    end
    function e:Checked()
        return self.isSelected(self.data)
    end
    function e:Click()
        return self.setSelected(self.data)
    end
    ---The child with this text.
    function e:Find(t)
        for _, child in ipairs(self.children) do
            if child.text == t then return child end
        end
    end
    ---The texts of the children, dividers as "-".
    function e:Texts()
        local texts = {}
        for i, child in ipairs(self.children) do
            texts[i] = child.text or "-"
        end
        return texts
    end
    return e
end

---@param options TestClientOptions?
---@return table client
function NewClient(options)
    options = options or {}
    local client = { messages = {}, events = {}, sent = {} }

    -- AceDB's defaults for GatherMate2's filter: every node shown until set.
    local filter = setmetatable({}, {
        __index = function(t, k)
            local sub = setmetatable({}, {
                __index = function()
                    return true
                end,
            })
            rawset(t, k, sub)
            return sub
        end,
    })
    client.profile = { showWorldMap = options.showWorldMap ~= false, filter = filter }

    local libs = {}
    _G.LibStub = setmetatable({}, {
        __call = function(_, name)
            return assert(libs[name], "no library " .. name)
        end,
    })

    local locales = {}
    libs["AceLocale-3.0"] = {
        NewLocale = function(_, app)
            locales[app] = setmetatable({}, {
                __index = function(_, k)
                    error("missing locale string " .. tostring(k))
                end,
            })
            return locales[app]
        end,
        GetLocale = function(_, app)
            return assert(locales[app], "no locale " .. app)
        end,
    }
    -- GatherMate2's own strings, the English ones.
    locales.GatherMate2 = setmetatable({}, {
        __index = function(_, k)
            return k
        end,
    })

    ---Sends a message to every handler registered for it, as CallbackHandler does.
    local function send(message, ...)
        client.sent[#client.sent + 1] = message
        for _, handler in ipairs(client.messages[message] or {}) do
            handler(message, ...)
        end
    end

    libs["AceEvent-3.0"] = {
        Embed = function(_, target)
            function target:RegisterMessage(message, handler)
                client.messages[message] = client.messages[message] or {}
                table.insert(client.messages[message], function(...)
                    if type(handler) == "string" then return target[handler](target, ...) end
                    return handler(...)
                end)
            end
            -- Without a handler AceEvent calls the method named after the event.
            function target:RegisterEvent(event, handler)
                handler = handler or event
                client.events[event] = function(...)
                    if type(handler) == "string" then return target[handler](target, ...) end
                    return handler(...)
                end
            end
            return target
        end,
    }

    client.GatherMate = {
        db = { profile = client.profile },
        nodeIDs = NodeIDs(),
        SendMessage = function(_, message, ...)
            send(message, ...)
        end,
    }
    libs["AceAddon-3.0"] = {
        GetAddon = function(_, name)
            assert(name == "GatherMate2", "no addon " .. name)
            return client.GatherMate
        end,
    }

    local filterOptions = FilterOptions()
    local herbs = filterOptions.args.herbs.args.list.values
    for i = 1, options.extraHerbs or 0 do
        herbs[#herbs + 1] = "Herb " .. i
        client.GatherMate.nodeIDs["Herb Gathering"]["Herb " .. i] = 1000 + i
    end
    libs["AceConfigRegistry-3.0"] = {
        GetOptionsTable = function(_, app, uiType)
            assert(uiType, "without a uiType AceConfigRegistry returns a function")
            if app == "GM2/Filter" then return filterOptions end
        end,
    }

    client.mapButtons = {}
    libs["Krowi_WorldMapButtons-1.4"] = {
        Add = function(_, template, frameType)
            assert(template == nil and frameType == "Button")
            local button = Region()
            client.mapButtons[#client.mapButtons + 1] = button
            return button
        end,
        SetPoints = function() end,
    }

    _G.MenuResponse = { Open = 1, Refresh = 2, Close = 3, CloseAll = 4 }
    _G.MenuUtil = {
        CreateContextMenu = function(owner, generator)
            client.menuOwner = owner
            client.menu = Element("root")
            generator(owner, client.menu)
        end,
    }

    local tooltip = { lines = {} }
    function tooltip:SetOwner(owner)
        self.owner = owner
        self.lines = {}
    end
    function tooltip:SetText(text)
        self.lines = { text }
    end
    function tooltip:AddLine(text)
        self.lines[#self.lines + 1] = text
    end
    function tooltip:AddDoubleLine(left, right)
        self.lines[#self.lines + 1] = left .. " " .. right
    end
    function tooltip:Show()
        self.shown = true
    end
    function tooltip:Hide()
        self.shown = false
    end
    _G.GameTooltip = tooltip
    client.tooltip = tooltip
    _G.GREEN_FONT_COLOR_CODE = "|cff20ff20"
    _G.GRAY_FONT_COLOR_CODE = "|cff808080"

    local ns = {}
    for _, file in ipairs(TOC_FILES) do
        assert(loadfile(file))("GatherMate2_MapFilter", ns)
    end
    client.ns = ns

    -- The client logs in.
    if client.events.PLAYER_LOGIN then client.events.PLAYER_LOGIN("PLAYER_LOGIN") end
    client.button = client.mapButtons[1]

    ---Opens the menu with a left click, as the client does, and returns its root.
    function client:OpenMenu()
        self.button:Run("OnClick", "LeftButton")
        return self.menu
    end
    ---How many config messages GatherMate2 got.
    function client:ConfigChanges()
        local n = 0
        for _, message in ipairs(self.sent) do
            if message == "GatherMate2ConfigChanged" then n = n + 1 end
        end
        return n
    end

    return client
end
