---@meta
-- Editor-only types: the addon's own tables and the parts of GatherMate2 it reads.

---The map button Krowi_WorldMapButtons makes; the library calls Refresh after every map change.
---@class MapFilterButton: Button
---@field icon Texture
---@field Refresh fun()

---A node on GatherMate2's Filters page.
---@class MapFilterNode
---@field nodeType string GatherMate2's database name, e.g. "Herb Gathering"
---@field id number
---@field name string

---A profession tab of GatherMate2's Filters page.
---@class MapFilterProfession
---@field name string
---@field nodeType string
---@field nodes MapFilterNode[]

---The settings of GatherMate2's active profile this addon reads and writes.
---@class GatherMate2Profile
---@field showWorldMap boolean
---@field filter table<string, table<number, boolean>> node type -> node ID -> shown

---GatherMate2's AceAddon object.
---@class GatherMate2: AceAddon
---@field db { profile: GatherMate2Profile }
---@field nodeIDs table<string, table<string, number>> node type -> node name -> node ID
local GatherMate2 = {}

---@param message string
function GatherMate2:SendMessage(message) end

---GatherMate2's Filters page ("GM2/Filter"): one group per profession.
---@class GatherMate2FilterPage
---@field args table<string, GatherMate2FilterGroup>

---@class GatherMate2FilterGroup
---@field type string
---@field name string
---@field hidden boolean?
---@field args table<string, GatherMate2FilterOption>

---@class GatherMate2FilterOption
---@field type string
---@field arg string the node type
---@field values string[] node names, some with a "(n) " prefix

---Krowi_WorldMapButtons-1.4.
---@class KrowiWorldMapButtons
local KrowiWorldMapButtons = {}

---@param templateName string?
---@param templateType string
---@return Button
function KrowiWorldMapButtons:Add(templateName, templateType) end

---The namespace the addon's files share.
---@class AddonNamespace: AceEvent-3.0
---@field Log fun(category: string, text: string, problem: string?)

---_DebugLog's global (a window of log tabs); nil when it is not loaded.
---@class DebugLogApi
---@field DebugLog fun(tab: string, format: string, ...: string) adds a line to the tab, made on first use

---@type DebugLogApi?
DLAPI = nil
