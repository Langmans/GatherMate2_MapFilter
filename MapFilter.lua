local ADDON, ns = ...

-- A button in the world map's button row (Krowi_WorldMapButtons) for GatherMate2's world map icons.
-- A right click shows or hides them all; a left click opens a menu with a submenu per profession,
-- where each node, or all of a profession's nodes at once, can be shown or hidden. It writes the
-- same settings GatherMate2's own Filters page does, and the professions and node names come from
-- that page, so each client gets the list GatherMate2 itself shows there (no gas on Classic Era).

local L = LibStub("AceLocale-3.0"):GetLocale(ADDON)
local GL = LibStub("AceLocale-3.0"):GetLocale("GatherMate2")
local GatherMate = LibStub("AceAddon-3.0"):GetAddon("GatherMate2") --[[@as GatherMate2]]
local MapButtons = LibStub("Krowi_WorldMapButtons-1.4") --[[@as KrowiWorldMapButtons]]
LibStub("AceEvent-3.0"):Embed(ns)

local ICON = "Interface\\AddOns\\GatherMate2\\Artwork\\Icon.tga"
local CONFIG_CHANGED = "GatherMate2ConfigChanged"
-- What a menu line answers after a click: the menu stays open and redraws its ticks.
local REFRESH = MenuResponse.Refresh --[[@as number]]
-- A submenu with more nodes than this scrolls, at this height.
local SCROLL_FROM, SCROLL_HEIGHT = 20, 400

---@type MapFilterButton
local button

---@type MapFilterProfession[]?
local professions

---@param a { name: string }
---@param b { name: string }
---@return boolean
local function ByName(a, b)
    return a.name < b.name
end

---GatherMate2's settings of the active profile.
---@return GatherMate2Profile
local function Profile()
    return GatherMate.db.profile
end

---Tells GatherMate2 its settings changed: it redraws its icons, and this button follows.
local function Changed()
    GatherMate:SendMessage(CONFIG_CHANGED)
end

---The professions on GatherMate2's Filters page, sorted by name, each with its nodes sorted by
---name. Built once: the page does not change after GatherMate2 has loaded.
---@return MapFilterProfession[]
local function Professions()
    if professions then return professions end
    professions = {}
    local page = LibStub("AceConfigRegistry-3.0"):GetOptionsTable("GM2/Filter", "dropdown", ADDON) --[[@as GatherMate2FilterPage]]
    for _, group in pairs(page.args) do
        if group.type == "group" and not group.hidden then
            for _, option in pairs(group.args) do
                if option.type == "multiselect" then
                    local nodeType = option.arg
                    local ids = GatherMate.nodeIDs[nodeType]
                    ---@type MapFilterProfession
                    local profession = { name = group.name, nodeType = nodeType, nodes = {} }
                    for _, value in ipairs(option.values) do
                        -- GatherMate2 strips this prefix too before it looks a name up.
                        local name = value:match("^%(%d+%) (.*)$") or value
                        profession.nodes[#profession.nodes + 1] = { nodeType = nodeType, id = ids[name], name = name }
                    end
                    table.sort(profession.nodes, ByName)
                    professions[#professions + 1] = profession
                end
            end
        end
    end
    table.sort(professions, ByName)
    return professions
end

---@return boolean
local function IsMapShown()
    return Profile().showWorldMap
end

---@return number
local function ToggleMap()
    local profile = Profile()
    profile.showWorldMap = not profile.showWorldMap
    ns.Log("map", profile.showWorldMap and "icons shown" or "icons hidden")
    Changed()
    return REFRESH
end

---@param node MapFilterNode
---@return boolean
local function IsNodeShown(node)
    return Profile().filter[node.nodeType][node.id]
end

---@param node MapFilterNode
---@return number
local function ToggleNode(node)
    local filter = Profile().filter[node.nodeType]
    filter[node.id] = not filter[node.id]
    ns.Log("filter", node.name .. (filter[node.id] and " shown" or " hidden"))
    Changed()
    return REFRESH
end

---How many of a profession's nodes show.
---@param profession MapFilterProfession
---@return number
local function ShownCount(profession)
    local count = 0
    for _, node in ipairs(profession.nodes) do
        if IsNodeShown(node) then count = count + 1 end
    end
    return count
end

---@param profession MapFilterProfession
---@return boolean
local function IsAllShown(profession)
    return ShownCount(profession) == #profession.nodes
end

---Hides every node of the profession when all show, else shows them all.
---@param profession MapFilterProfession
---@return number
local function ToggleAll(profession)
    local show = not IsAllShown(profession)
    local filter = Profile().filter[profession.nodeType]
    for _, node in ipairs(profession.nodes) do
        filter[node.id] = show
    end
    ns.Log("filter", ("all of %s %s"):format(profession.name, show and "shown" or "hidden"))
    Changed()
    return REFRESH
end

---Fills the menu each time it opens.
---@param _ Region the map button
---@param root RootMenuDescriptionProxy
local function Generator(_, root)
    root:CreateCheckbox(GL["World Map Icons"], IsMapShown, ToggleMap, nil)
    root:CreateDivider()
    for _, profession in ipairs(Professions()) do
        local label = ("%s (%d/%d)"):format(profession.name, ShownCount(profession), #profession.nodes)
        local submenu = root:CreateButton(label)
        if #profession.nodes > SCROLL_FROM then submenu:SetScrollMode(SCROLL_HEIGHT) end
        submenu:CreateCheckbox(GL["Select All"], IsAllShown, ToggleAll, profession)
        submenu:CreateDivider()
        for _, node in ipairs(profession.nodes) do
            submenu:CreateCheckbox(node.name, IsNodeShown, ToggleNode, node)
        end
    end
end

---The tooltip: whether the icons show, and what the clicks do.
---@param self Button
local function OnEnter(self)
    local shown = IsMapShown()
    local state = shown and (GREEN_FONT_COLOR_CODE .. GL["Enabled"]) or (GRAY_FONT_COLOR_CODE .. GL["Disabled"])
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText("GatherMate2")
    GameTooltip:AddDoubleLine(GL["World Map Icons"], state .. "|r")
    GameTooltip:AddLine(L.CLICK, 1, 1, 1)
    GameTooltip:AddLine(L.RIGHT_CLICK, 1, 1, 1)
    GameTooltip:Show()
end

local function OnLeave()
    GameTooltip:Hide()
end

---@param self Button
---@param mouseButton string
local function OnClick(self, mouseButton)
    if mouseButton == "RightButton" then
        ToggleMap()
        OnEnter(self)
    else
        MenuUtil.CreateContextMenu(self, Generator)
    end
end

---The icon greyed while the icons are off; also run by the library after every map change.
local function Refresh()
    button.icon:SetDesaturated(not IsMapShown())
end

---A texture of the button, at its size and place from the top-left.
---@param layer DrawLayer
---@param file string
---@param size number
---@param x number
---@param y number
---@return Texture
local function Layer(layer, file, size, x, y)
    local texture = button:CreateTexture(nil, layer)
    texture:SetTexture(file)
    texture:SetSize(size, size)
    texture:SetPoint("TOPLEFT", x, y)
    return texture
end

---Makes the button, in the look of Blizzard's own round map buttons.
function ns:PLAYER_LOGIN()
    button = MapButtons:Add(nil, "Button") --[[@as MapFilterButton]]
    button.Refresh = Refresh
    button:SetSize(32, 32)
    Layer("BACKGROUND", "Interface\\Minimap\\UI-Minimap-Background", 25, 3, -4)
    button.icon = Layer("ARTWORK", ICON, 20, 7, -6)
    Layer("OVERLAY", "Interface\\Minimap\\MiniMap-TrackingBorder", 54, 0, 0)
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:SetScript("OnEnter", OnEnter)
    button:SetScript("OnLeave", OnLeave)
    button:SetScript("OnClick", OnClick)
    Refresh()
    self:RegisterMessage(CONFIG_CHANGED, Refresh)
    self.Log("start", "map button")
end

ns:RegisterEvent("PLAYER_LOGIN")
