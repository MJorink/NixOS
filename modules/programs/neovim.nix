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
          roslyn-ls
          csharpier
        ];

        plugins = with pkgs.vimPlugins; [
          plenary-nvim
          telescope-nvim
          telescope-fzf-native-nvim
          nvim-colorizer-lua
          conform-nvim
          roslyn-nvim
          blink-cmp
          (nvim-treesitter.withPlugins (p: [
            p.c_sharp
            p.nix
            p.lua
          ]))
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

          -- treesitter highlighting (no-op for filetypes without a parser)
          vim.api.nvim_create_autocmd("FileType", {
            callback = function() pcall(vim.treesitter.start) end,
          })

          -- completion
          require("blink.cmp").setup({ keymap = { preset = "default" } })

          -- C# LSP (Roslyn); nixpkgs ships the binary as Microsoft.CodeAnalysis.LanguageServer
          vim.lsp.config("roslyn", {
            cmd = {
              "Microsoft.CodeAnalysis.LanguageServer",
              "--logLevel=Information",
              "--extensionLogDirectory=" .. vim.fs.joinpath(vim.uv.os_tmpdir(), "roslyn_ls/logs"),
              "--stdio",
            },
            settings = {
              ["csharp|inlay_hints"] = { csharp_enable_inlay_hints_for_types = true },
              ["csharp|code_lens"] = { dotnet_enable_references_code_lens = true },
            },
          })
          require("roslyn").setup({})

          -- conform (formatting)
          require("conform").setup({
            formatters_by_ft = {
              nix = { "nixfmt" },
              cs = { "csharpier" },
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
