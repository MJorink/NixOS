{
  flake.modules.homeManager.neovim =
    { pkgs, ... }:
    {
      programs.neovim = {
        enable = true;
        defaultEditor = true;
        viAlias = true;
        vimAlias = true;

        extraPackages = with pkgs; [
          ripgrep
          fd
          nixfmt
        ];

        plugins = with pkgs.vimPlugins; [
          plenary-nvim
          telescope-nvim
          telescope-fzf-native-nvim
          nvim-colorizer-lua
          conform-nvim
        ];

        initLua = ''
          vim.g.mapleader = " "
          vim.g.maplocalleader = " "
          vim.o.termguicolors = true
          vim.o.number = true
          vim.o.relativenumber = true
          vim.o.clipboard = "unnamedplus"
          vim.o.undofile = true
          vim.o.wrap = false

          -- netrw
          vim.keymap.set("n", "<leader>pv", vim.cmd.Ex, { desc = "Netrw: open file explorer" })

          -- telescope
          local telescope = require("telescope")
          telescope.setup({})
          pcall(telescope.load_extension, "fzf")
          local builtin = require("telescope.builtin")
          vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope: find files" })
          vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope: live grep" })

          -- conform (formatting)
          require("conform").setup({
            formatters_by_ft = {
              nix = { "nixfmt" },
            },
          })
          vim.keymap.set({ "n", "v" }, "<leader>lf", function()
            require("conform").format({ async = true })
          end, { desc = "Conform: format buffer" })

          -- nvim-colorizer
          require("colorizer").setup()

          -- yami writes its palette as a colour scheme (~/.config/nvim/colors/yami.lua)
          pcall(vim.cmd.colorscheme, "yami")
        '';
      };
    };
}
