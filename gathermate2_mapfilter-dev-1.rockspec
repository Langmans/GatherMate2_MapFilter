-- Development dependencies only: the test tools, pinned. GatherMate2_MapFilter itself is not a rock.
-- `luarocks install --only-deps gathermate2_mapfilter-dev-1.rockspec` installs them, locally
-- (tests/setup-lua.ps1) and in CI alike.
rockspec_format = "3.0"
package = "gathermate2_mapfilter"
version = "dev-1"
source = { url = "git+https://github.com/Langmans/GatherMate2_MapFilter.git" }
description = { summary = "GatherMate2_MapFilter's test tooling", license = "MIT" }
dependencies = {
    "lua ~> 5.1",
    "busted == 2.2.0",
    "luacov == 0.17.0",
    "luacov-reporter-lcov == 0.2",
}
build = { type = "builtin", modules = {} }
