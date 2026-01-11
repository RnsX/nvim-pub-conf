require("config.lazy")
require("user.lsp")
vim.o.tabstop = 4        -- Number of spaces per tab
vim.o.shiftwidth = 4     -- Number of spaces per indentation level
vim.o.expandtab = true   -- Convert tabs to spaces
vim.o.smartindent = true -- Auto-indent new lines

vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, {
  desc = "Show diagnostic under cursor",
})


-- NOTE: Jump between tabs
vim.keymap.set("n", "1", "1gt", { noremap = true })
vim.keymap.set("n", "2", "2gt", { noremap = true })
vim.keymap.set("n", "3", "3gt", { noremap = true })
vim.keymap.set("n", "4", "4gt", { noremap = true })

-- NOTE: Line numbers

vim.opt.number = true
vim.opt.relativenumber = true

-- NOTE: Highlighting for 'NOTE' 'TODO' 'FIXME'
-- Highlight groups
vim.api.nvim_set_hl(0, "TodoLine",  { bg = "#3a3a00", fg = "#ffffaa", bold = true })
vim.api.nvim_set_hl(0, "FixmeLine", { bg = "#3a0000", fg = "#ffcccc", bold = true })
vim.api.nvim_set_hl(0, "NoteLine",  { bg = "#2f2f2f", fg = "#d0d0d0" })

-- Apply highlights on buffer enter
vim.api.nvim_create_autocmd({ "BufWinEnter", "BufReadPost" }, {
  callback = function()
    vim.fn.matchadd("TodoLine",  [[\v^\s*.*(TODO:).*$]])
    vim.fn.matchadd("FixmeLine", [[\v^\s*.*(FIXME:).*$]])
    vim.fn.matchadd("NoteLine",  [[\v^\s*.*(NOTE:).*$]])
  end,
})


-- NOTE: UNREAL ENGINE TEMPLATER
vim.keymap.set("n", "<leader>m", function()
  require("config.uatemplater").open_menu()
end, { silent = true })

-- NOTE: go lsp
local lspconfig = require("lspconfig")

lspconfig.gopls.setup({
  cmd = { "gopls" },
  filetypes = { "go", "gomod", "gowork", "gotmpl" },
  root_dir = lspconfig.util.root_pattern("go.work", "go.mod", ".git"),
  settings = {
    gopls = {
      analyses = {
        unusedparams = true,
        shadow = true,
      },
      staticcheck = true,
      gofumpt = true,
    },
  },
})

