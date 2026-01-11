-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Make sure to setup `mapleader` and `maplocalleader` before
-- loading lazy.nvim so that mappings are correct.
-- This is also a good place to setup other settings (vim.opt)
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- Setup lazy.nvim
require("lazy").setup({
  spec = {
					-- github loc | function it runs when plugin loaded
	{"folke/tokyonight.nvim", config = function() vim.cmd.colorscheme "tokyonight" end },
     { "nvim-telescope/telescope.nvim", dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons" },
        config = function()
          local telescope = require("telescope")
          telescope.setup({
            defaults = {
              layout_strategy = "horizontal",
              layout_config = { preview_width = 0.6 },
              sorting_strategy = "ascending",
              color_devicons = true,
      	      }
          })

          local map = vim.keymap.set
          map("n", "ff", "<cmd>Telescope find_files<cr>", { desc = "Find files" })
          map("n", "fg", "<cmd>Telescope live_grep<cr>", { desc = "Live grep" })
          map("n", "fb", "<cmd>Telescope buffers<cr>", { desc = "Buffers" })
          map("n", "fh", "<cmd>Telescope help_tags<cr>", { desc = "Help" })
        end,
      },
      {
          "windwp/nvim-ts-autotag",
          config = function()
            require("nvim-ts-autotag").setup()
          end
        },

	{
	  "nvim-treesitter/nvim-treesitter",
	  build = ":TSUpdate",
	  config = function()
	    require('nvim-treesitter.configs').setup {
		  ensure_installed = { "html", "javascript", "typescript", "tsx" },
		  highlight = { enable = true },
		  autotag = { enable = true },  -- enable autotag module
	    }
	  end
	},
    {
      "windwp/nvim-autopairs",
      config = function()
        require("nvim-autopairs").setup({
          check_ts = true, -- enable Treesitter integration
          ts_config = {
            lua = { "string" }, -- disable autopairs in strings for lua
            javascript = { "string", "template_string" },
            typescript = { "string", "template_string" },
            html = { "string" },
          },
          enable_check_bracket_line = true,
          disable_filetype = { "TelescopePrompt", "vim" },
        })
      end
    },

      {"neovim/nvim-lspconfig"},
    { import = "plugins" },
  },
})
