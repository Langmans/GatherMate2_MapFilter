describe("the map button", function()
    it("joins the row of world map buttons at login, with GatherMate2's icon", function()
        local client = NewClient()
        assert.equal(1, #client.mapButtons)
        local icon = client.button.icon
        assert.equal("Interface\\AddOns\\GatherMate2\\Artwork\\Icon.tga", icon.file)
        assert.same({ "LeftButtonUp", "RightButtonUp" }, client.button.clicks)
    end)

    it("shows or hides all world map icons on a right click", function()
        local client = NewClient()
        client.button:Run("OnClick", "RightButton")
        assert.is_false(client.profile.showWorldMap)
        assert.equal(1, client:ConfigChanges())
        assert.is_true(client.button.icon.desaturated)

        client.button:Run("OnClick", "RightButton")
        assert.is_true(client.profile.showWorldMap)
        assert.is_false(client.button.icon.desaturated)
        assert.is_nil(client.menu)
    end)

    it("greys its icon when the icons are switched off elsewhere (GatherMate2's own keybind)", function()
        local client = NewClient()
        client.profile.showWorldMap = false
        client.GatherMate:SendMessage("GatherMate2ConfigChanged")
        assert.is_true(client.button.icon.desaturated)
    end)

    it("starts greyed when the icons are off", function()
        local client = NewClient({ showWorldMap = false })
        assert.is_true(client.button.icon.desaturated)
    end)

    it("follows a map change the library reports", function()
        local client = NewClient()
        client.profile.showWorldMap = false
        client.button:Refresh()
        assert.is_true(client.button.icon.desaturated)
    end)

    it("says in its tooltip whether the icons show and what a click does", function()
        local client = NewClient()
        client.button:Run("OnEnter")
        assert.equal(client.button, client.tooltip.owner)
        assert.same({
            "GatherMate2",
            "World Map Icons |cff20ff20Enabled|r",
            "Click: choose which nodes show.",
            "Right-click: show or hide all icons.",
        }, client.tooltip.lines)
        client.button:Run("OnLeave")
        assert.is_false(client.tooltip.shown)
    end)

    it("updates the open tooltip after a right click", function()
        local client = NewClient()
        client.button:Run("OnEnter")
        client.button:Run("OnClick", "RightButton")
        assert.equal("World Map Icons |cff808080Disabled|r", client.tooltip.lines[2])
    end)
end)

describe("the menu", function()
    it("opens on a left click, at the button", function()
        local client = NewClient()
        local menu = client:OpenMenu()
        assert.equal(client.button, client.menuOwner)
        assert.same({ "World Map Icons", "-", "Herbalism (3/3)", "Mining (2/2)", "Treasure (2/2)" }, menu:Texts())
    end)

    it("leaves out the professions GatherMate2 hides on this client", function()
        local menu = NewClient():OpenMenu()
        assert.is_nil(menu:Find("Gas Clouds (1/1)"))
    end)

    it("shows or hides all world map icons from its first line", function()
        local client = NewClient()
        local line = client:OpenMenu():Find("World Map Icons")
        assert.is_true(line:Checked())
        assert.equal(MenuResponse.Refresh, line:Click())
        assert.is_false(client.profile.showWorldMap)
        assert.is_false(line:Checked())
        assert.equal(1, client:ConfigChanges())
        assert.is_true(client.button.icon.desaturated)
    end)

    it("lists a profession's nodes by name, after a line for all of them", function()
        local menu = NewClient():OpenMenu()
        local herbs = menu:Find("Herbalism (3/3)")
        assert.same({ "Select All", "-", "Earthroot", "Peacebloom", "Silverleaf" }, herbs:Texts())
    end)

    it("names a node without the number GatherMate2 puts before some names", function()
        local menu = NewClient():OpenMenu()
        assert.same({ "Select All", "-", "Battered Chest", "Giant Clam" }, menu:Find("Treasure (2/2)"):Texts())
    end)

    it("hides one node and shows it again", function()
        local client = NewClient()
        local node = client:OpenMenu():Find("Herbalism (3/3)"):Find("Peacebloom")
        local id = client.GatherMate.nodeIDs["Herb Gathering"]["Peacebloom"]
        assert.is_true(node:Checked())

        assert.equal(MenuResponse.Refresh, node:Click())
        assert.is_false(client.profile.filter["Herb Gathering"][id])
        assert.is_false(node:Checked())
        assert.equal(1, client:ConfigChanges())
        assert.truthy(client:OpenMenu():Find("Herbalism (2/3)"))

        node:Click()
        assert.is_true(client.profile.filter["Herb Gathering"][id])
    end)

    it("hides all of a profession's nodes at once, and shows them all again", function()
        local client = NewClient()
        local all = client:OpenMenu():Find("Mining (2/2)"):Find("Select All")
        assert.is_true(all:Checked())

        assert.equal(MenuResponse.Refresh, all:Click())
        for _, id in pairs(client.GatherMate.nodeIDs["Mining"]) do
            assert.is_false(client.profile.filter["Mining"][id])
        end
        assert.is_false(all:Checked())
        assert.equal(1, client:ConfigChanges())

        all:Click()
        for _, id in pairs(client.GatherMate.nodeIDs["Mining"]) do
            assert.is_true(client.profile.filter["Mining"][id])
        end
    end)

    it("shows all of a profession's nodes when only some are hidden", function()
        local client = NewClient()
        local herbs = client:OpenMenu():Find("Herbalism (3/3)")
        herbs:Find("Earthroot"):Click()
        local all = herbs:Find("Select All")
        assert.is_false(all:Checked())
        all:Click()
        assert.is_true(herbs:Find("Earthroot"):Checked())
    end)

    it("leaves other professions alone", function()
        local client = NewClient()
        client:OpenMenu():Find("Mining (2/2)"):Find("Select All"):Click()
        assert.truthy(client:OpenMenu():Find("Herbalism (3/3)"))
    end)

    it("scrolls a long list of nodes, and not a short one", function()
        local menu = NewClient({ extraHerbs = 30 }):OpenMenu()
        assert.truthy(menu:Find("Herbalism (33/33)").scrollExtent)
        assert.is_nil(menu:Find("Mining (2/2)").scrollExtent)
    end)
end)
