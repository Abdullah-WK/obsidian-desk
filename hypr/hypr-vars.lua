-- Obsidian desk: overrides for the Caelestia dots' hypr/variables.lua.
-- Installed as ~/.config/caelestia/hypr-vars.lua (read by hyprland.lua before the dots' modules).
local scheme = require("scheme.current")

local home = os.getenv("HOME")
local cfg  = os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")
local f = io.open(cfg .. "/onyx/.lock-verified", "r")
local lockVerified = f ~= nil
if f then f:close() end

return {
    cursorTheme                = "Bibata-Modern-Ice",

    -- Smoke deck: black glass. Blur is on for anything translucent (the terminal sets its own
    -- background alpha in foot.ini; the shell's capsules and panels are translucent layers).
    -- Other app windows stay fully opaque: window opacity would fade their text too.
    windowOpacity              = 1.0,
    blurEnabled                = true,
    blurSize                   = 8,
    blurPasses                 = 3,
    blurPopups                 = false,
    shadowEnabled              = true,
    shadowRange                = 24,
    shadowRenderPower          = 3,
    shadowColour               = "rgba(00000099)",

    -- Geometry: gaps 5 / 10, rounding 22, 2 px border
    windowGapsIn               = 5,
    windowGapsOut              = 10,
    singleWindowGapsOut        = 10,
    windowRounding             = 22,
    windowRoundingPower        = 2,
    windowBorderSize           = 2,
    -- focused window: the iridescent sweep (same stops as the Arch glyph); unfocused: a faint hairline
    activeWindowBorderColour   = { colors = { "rgba(8cd4e2ff)", "rgba(9b8ce2ff)", "rgba(e28cd4ff)", "rgba(e2c58cff)" }, angle = 20 },
    inactiveWindowBorderColour = "rgba(ffffff1c)",

    -- Caelestia's own lock keeps a key, but moves off Super+L once the companion lock owns it
    kbLock                     = lockVerified and "SUPER + CTRL + L" or "SUPER + L",
    -- Caelestia's session drawer moves off Ctrl+Alt+Del; the onyx session screen owns it and Super+Esc
    kbSession                  = "SUPER + CTRL + Delete",
    -- the onyx launcher owns the Super tap; Caelestia's launcher stays on Super+Ctrl+Space
    kbLauncher                 = "SUPER + CTRL + Space",
}
