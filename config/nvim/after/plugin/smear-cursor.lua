require("smear_cursor").setup({
    -- colors.lua sets Normal bg to none, so the plugin can't read a background
    -- to blend the smear against. Match Ghostty's Catppuccin Mocha base.
    transparent_bg_fallback_color = "#1e1e2e",

    -- A little snappier than the defaults (0.6 / 0.45) so long jumps still
    -- feel responsive rather than floaty.
    stiffness = 0.7,
    trailing_stiffness = 0.5,
    distance_stop_animating = 0.5,

    -- Smearing on every keystroke while typing is more noise than signal
    smear_insert_mode = false,
})
