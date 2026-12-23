-- AUTOCMDS

local group = vim.api.nvim_create_augroup("auto_reload", { clear = true })

-- Pick up edits made outside nvim. autoread only reloads when something asks
-- nvim to stat the file, so poke it whenever we're idle or (re)focused.
-- updatetime is 50ms (see options.lua), so CursorHold makes this feel instant.
vim.api.nvim_create_autocmd(
    { "FocusGained", "BufEnter", "CursorHold", "CursorHoldI", "TermClose", "TermLeave" },
    {
        group = group,
        callback = function()
            if vim.fn.mode() ~= "c" and vim.bo.buftype == "" then
                vim.cmd("silent! checktime")
            end
        end,
    }
)

-- Say so when a buffer got swapped under us, so a reload is never silent
vim.api.nvim_create_autocmd("FileChangedShellPost", {
    group = group,
    callback = function()
        vim.notify("File changed on disk — buffer reloaded", vim.log.levels.WARN)
    end,
})
