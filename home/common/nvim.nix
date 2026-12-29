{ pkgs, lib, ... }:
{
  programs.neovim = {
    enable = true;
    withRuby = false;
    withPython3 = false;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    plugins = with pkgs.vimPlugins; [
      (pkgs.vimPlugins.nvim-treesitter.withPlugins (p: [
        p.lua
        p.nix
        p.typescript
        p.tsx
        p.rust
        p.bash
        p.markdown
        p.javascript
      ]))
      {
        plugin = tokyonight-nvim;
        type = "lua";
        config = ''
          require("tokyonight").setup({
            style = "moon",
          })
          vim.cmd.colorscheme("tokyonight")
        '';
      }
      {
        plugin = telescope-nvim;
        type = "lua";
        config = ''
          local actions = require("telescope.actions")
          require("telescope").setup({
            defaults = {
              vimgrep_arguments = {
                "rg",
                "--color=never",
                "--no-heading",
                "--with-filename",
                "--line-number",
                "--column",
                "--smart-case",
              },
              path_display = { "filename_first" },
              mappings = {
                i = {
                  ["<C-j>"] = actions.move_selection_next,
                  ["<C-k>"] = actions.move_selection_previous,
                },
              },
            },
            extensions = {
              fzf = {
                case_mode = "smart_case",
              },
            },
          })
          require("telescope").load_extension("fzf")

          local builtin = require("telescope.builtin")
          vim.keymap.set("n", "<leader>bf", builtin.buffers, { desc = "Find buffer" })
          vim.keymap.set("n", "<leader>sg", builtin.live_grep, { desc = "Grep" })
          vim.keymap.set("n", "<leader>ss", builtin.lsp_document_symbols, { desc = "Document symbols" })
          vim.keymap.set("n", "<leader>sS", builtin.lsp_dynamic_workspace_symbols, { desc = "Workspace symbols" })
          vim.keymap.set("n", "<leader>gb", builtin.git_bcommits, { desc = "File commits (blame)" })
        '';
      }
      telescope-fzf-native-nvim
      {
        plugin = which-key-nvim;
        type = "lua";
        config = ''
          -- the popup appears timeoutlen ms after the prefix; default 1000 is sluggish
          vim.o.timeout = true
          vim.o.timeoutlen = 500
          local wk = require("which-key")
          wk.setup({
            preset = "helix", -- bordered box anchored bottom-right
          })
          -- label the leader prefixes so the popup groups them instead of listing raw keys
          wk.add({
            { "<leader>b", group = "buffer" },
            { "<leader>f", group = "file" },
            { "<leader>g", group = "git" },
            { "<leader>m", group = "markdown" },
            { "<leader>n", group = "notifications" },
            { "<leader>s", group = "search/symbols" },
            { "<leader>y", group = "yank" },
          })
        '';
      }
      plenary-nvim # dependency of telescope and others
      nvim-web-devicons # File icons
      {
        plugin = bufferline-nvim;
        type = "lua";
        config = ''
          require("bufferline").setup({
            options = {
              diagnostics = "nvim_lsp",
              close_command = function(bufnr)
                require("mini.bufremove").delete(bufnr, false)
              end,
              right_mouse_command = function(bufnr)
                require("mini.bufremove").delete(bufnr, false)
              end,
            },
          })

          vim.keymap.set("n", "<S-h>", "<cmd>BufferLineCyclePrev<cr>", { desc = "Previous buffer" })
          vim.keymap.set("n", "<S-l>", "<cmd>BufferLineCycleNext<cr>", { desc = "Next buffer" })
          vim.keymap.set("n", "<leader>bd", function()
            require("mini.bufremove").delete(0, false)
          end, { desc = "Delete buffer" })
        '';
      }
      nui-nvim # UI component library; required dependency of noice
      nvim-notify # popup notification backend that noice routes notifications through
      {
        plugin = noice-nvim;
        type = "lua";
        config = ''
          require("notify").setup({ timeout = 3000 })
          require("noice").setup({})

          require("telescope").load_extension("notify")

          vim.keymap.set("n", "<leader>nd", function()
            require("notify").dismiss({ silent = true, pending = true })
          end, { desc = "Dismiss notifications" })

          vim.keymap.set("n", "<leader>nh", function()
            require("telescope").extensions.notify.notify()
          end, { desc = "Notification history" })
        '';
      }
      {
        plugin = nvim-autopairs;
        type = "lua";
        config = ''
          require("nvim-autopairs").setup({})
          -- when you confirm a function completion in cmp, also insert the ()
          local cmp_autopairs = require("nvim-autopairs.completion.cmp")
          require("cmp").event:on("confirm_done", cmp_autopairs.on_confirm_done())
        '';
      }
      {
        plugin = gitsigns-nvim;
        type = "lua";
        config = ''
          require("gitsigns").setup()
        '';
      }
      {
        plugin = todo-comments-nvim;
        type = "lua";
        config = ''
          require("todo-comments").setup()
        '';
      }
      {
        plugin = grug-far-nvim;
        type = "lua";
        config = ''
          require("grug-far").setup({})
          vim.keymap.set({ "n", "x" }, "<leader>sr", function()
            local grug = require("grug-far")
            local ext = vim.bo.buftype == "" and vim.fn.expand("%:e")
            grug.open({
              transient = true,
              prefills = {
                filesFilter = ext and ext ~= "" and "*." .. ext or nil,
              },
            })
          end, { desc = "Search and replace" })
        '';
      }
      {
        plugin = mini-nvim;
        type = "lua";
        config = ''
          require("mini.files").setup({
            windows = {
              preview = true,
              width_preview = 100,
            },
          })

          vim.keymap.set("n", "<leader>fe", function()
            local buf_path = vim.api.nvim_buf_get_name(0)
            local target = buf_path ~= "" and buf_path or vim.uv.cwd()
            require("mini.files").open(target)
          end, { desc = "File explorer" })

          require("mini.ai").setup({
            custom_textobjects = {
              -- `g` = the whole buffer, so yag/dag/cag/vig act on the entire file
              g = function()
                local from = { line = 1, col = 1 }
                local last = vim.fn.line("$")
                local to = { line = last, col = math.max(vim.fn.getline(last):len(), 1) }
                return { from = from, to = to }
              end,
            },
          })
          require("mini.indentscope").setup({
            symbol = "│",
            draw = {
              delay = 50,
              animation = require("mini.indentscope").gen_animation.quadratic({
                easing = "out",
                duration = 15,
                unit = "step",
              }),
            },
          })
        '';
      }
      {
        # indent-blankline draws guides on every indent level (module name is `ibl`)
        plugin = indent-blankline-nvim;
        type = "lua";
        config = ''
          -- guides on all levels; scope disabled so mini.indentscope owns the current-scope line
          require("ibl").setup({
            scope = { enabled = false },
          })
        '';
      }
      {
        plugin = octo-nvim;
        type = "lua";
        config = ''
          require("octo").setup({
            picker = "telescope", -- use the telescope you already have for octo's lists
          })
          vim.keymap.set("n", "<leader>gr", "<cmd>Octo search is:open is:pr review-requested:@me<cr>", { desc = "PRs awaiting my review (Octo)" })
        '';
      }
      {
        plugin = lazygit-nvim;
        type = "lua";
        config = ''
          -- :LazyGit opens in a floating window over the current buffer by default
          vim.keymap.set("n", "<leader>gg", "<cmd>LazyGit<cr>", { desc = "LazyGit (floating)" })
        '';
      }
      {
        plugin = live-preview-nvim;
        type = "lua";
        config = ''
          require("livepreview.config").set({
            picker = "telescope",
          })
          vim.keymap.set("n", "<leader>mp", "<cmd>LivePreview start<cr>", { desc = "Preview in browser" })
          vim.keymap.set("n", "<leader>mc", "<cmd>LivePreview close<cr>", { desc = "Close preview" })
        '';
      }
      # completion sources — loaded before nvim-cmp so it can find them
      cmp-nvim-lsp # LSP completion (inert until a language server is attached)
      cmp-path # filesystem path completion
      cmp-buffer # words from the current buffer
      {
        plugin = luasnip;
        type = "lua";
        config = ''
          require("luasnip.loaders.from_vscode").lazy_load()

          local ls = require("luasnip")
          -- Tab: jump to the next snippet placeholder if one is active, else a normal Tab
          vim.keymap.set({ "i", "s" }, "<Tab>", function()
            if ls.expand_or_jumpable() then
              ls.expand_or_jump()
            else
              return "<Tab>"
            end
          end, { expr = true, silent = true, desc = "Expand snippet / jump to next placeholder" })
          -- Shift-Tab: jump back to the previous placeholder
          vim.keymap.set({ "i", "s" }, "<S-Tab>", function()
            if ls.jumpable(-1) then
              ls.jump(-1)
            end
          end, { silent = true, desc = "Jump to previous snippet placeholder" })
        '';
      }
      friendly-snippets # pure snippet data (VSCode JSON); LuaSnip's loader reads it
      cmp_luasnip # bridges LuaSnip snippets into the nvim-cmp menu
      {
        plugin = nvim-cmp;
        type = "lua";
        config = ''
          local cmp = require("cmp")
          cmp.setup({
            snippet = {
              -- expand snippets with LuaSnip (so friendly-snippets work + Tab jumping)
              expand = function(args)
                require("luasnip").lsp_expand(args.body)
              end,
            },
            mapping = cmp.mapping.preset.insert({
              ["<C-Space>"] = cmp.mapping.complete(), -- manually trigger completion
              ["<C-e>"] = cmp.mapping.abort(), -- dismiss the menu
              ["<CR>"] = cmp.mapping.confirm({ select = false }), -- confirm (only if explicitly selected)
              ["<C-j>"] = cmp.mapping.select_next_item(),
              ["<C-k>"] = cmp.mapping.select_prev_item(),
            }),
            sources = cmp.config.sources({
              { name = "nvim_lsp" },
              { name = "luasnip" },
              { name = "path" },
            }, {
              { name = "buffer" },
            }),
          })
        '';
      }
      {
        plugin = lualine-nvim;
        type = "lua";
        config = ''
          require("lualine").setup({
            options = {
              theme = "auto",
            },
            sections = {
              -- left: two items
              lualine_a = { "mode" },
              lualine_b = { "branch" },
              lualine_c = {},
              -- right: two items (filetype in the medium "branch" styling,
              -- filename in the bright styling line:col used to have)
              lualine_x = {},
              lualine_y = { "filetype" },
              lualine_z = { "filename" },
            },
          })
        '';
      }
      {
        plugin = telescope-frecency-nvim;
        type = "lua";
        config = ''
          require("telescope").load_extension("frecency")
          -- frecency is now the default file finder, scoped to the current project
          vim.keymap.set("n", "<leader><leader>", function()
            require("mini.files").close()
            require("telescope").extensions.frecency.frecency({ workspace = "CWD" })
          end, { desc = "Find files (frecency)" })
        '';
      }
      {
        plugin = conform-nvim;
        type = "lua";
        config = ''
          -- only the project's own formatter: the TypeScript LSP's style ignores its config
          local js_formatters = { "oxfmt", "biome", stop_after_first = true, lsp_format = "never" }
          require("conform").setup({
            formatters_by_ft = {
              nix = { "nixfmt" },
              python = { "ruff_format" },
              javascript = js_formatters,
              javascriptreact = js_formatters,
              typescript = js_formatters,
              typescriptreact = js_formatters,
            },
            formatters = {
              -- prefer the project's pinned ruff so formatting matches its hooks/CI
              ruff_format = {
                command = require("conform.util").find_executable({ ".venv/bin/ruff" }, "ruff"),
              },
            },
            -- set here, not in format_on_save, which would override js_formatters' "never"
            default_format_opts = { lsp_format = "fallback" },
            format_on_save = { timeout_ms = 2000 },
          })
        '';
      }
      {
        plugin = nvim-lint;
        type = "lua";
        config = ''
          require("lint").linters_by_ft = {
            nix = { "statix", "deadnix" },
            javascript = { "oxlint" },
            javascriptreact = { "oxlint" },
            typescript = { "oxlint" },
            typescriptreact = { "oxlint" },
          }
          -- generic: re-lint on the events where diagnostics should refresh
          vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
            callback = function() require("lint").try_lint() end,
          })
        '';
      }
    ];
    # Tools wrapped onto neovim's own PATH so conform/nvim-lint always find them.
    extraPackages =
      with pkgs;
      [
        ripgrep
        nixfmt
        statix
        deadnix
        nixd # Nix LSP (completion/hover/go-to-def, nixpkgs/flake-aware)
        oxlint # fast JS/TS linter (Rust); nvim-lint has a built-in parser for it
        ty # Python type checker/LSP (Astral); auto-discovers the project's .venv
        ruff # Python linter/formatter; fallback when a project has no .venv ruff
      ]
      # macOS uses pbcopy/pbpaste, which ship with the OS.
      ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ wl-clipboard ];
    initLua = ''
      vim.g.mapleader = " "
      vim.g.maplocalleader = "\\"
      vim.opt.number = true
      vim.opt.relativenumber = true
      vim.opt.termguicolors = true
      vim.opt.ignorecase = true
      vim.opt.smartcase = true
      -- route yanks/deletes/pastes through the system clipboard
      vim.opt.clipboard = "unnamedplus"
      -- herdr panes lack WAYLAND_DISPLAY (its server starts before Hyprland) and herdr
      -- forwards OSC 52 copies but not paste queries, so copy via OSC 52 and paste via wl-paste
      if vim.env.HERDR_ENV and vim.fn.has("linux") == 1 then
        local wayland_display = vim.env.WAYLAND_DISPLAY
        if not wayland_display then
          local socket = vim.fn.glob(vim.env.XDG_RUNTIME_DIR .. "/wayland-[0-9]", false, true)[1]
          if socket then
            wayland_display = vim.fs.basename(socket)
          end
        end

        -- no compositor (e.g. attached remotely while logged out): paste what nvim last yanked
        local paste = function()
          return { vim.fn.split(vim.fn.getreg(""), "\n"), vim.fn.getregtype("") }
        end
        if wayland_display then
          paste = { "env", "WAYLAND_DISPLAY=" .. wayland_display, "wl-paste", "--no-newline" }
        end

        local osc52 = require("vim.ui.clipboard.osc52")
        vim.g.clipboard = {
          name = "herdr",
          copy = { ["+"] = osc52.copy("+"), ["*"] = osc52.copy("*") },
          paste = { ["+"] = paste, ["*"] = paste },
        }
      end
      -- indent with spaces by default (matches what nixfmt/tsserver emit on save)
      vim.opt.expandtab = true
      vim.opt.shiftwidth = 2
      vim.opt.tabstop = 2
      vim.opt.softtabstop = 2

      -- open a new empty buffer in the current window
      vim.keymap.set("n", "<leader>fn", "<cmd>enew<cr>", { desc = "New empty buffer" })

      -- half-page scroll, then recenter the cursor line (zz) so it stays mid-screen
      vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Half page down (centered)" })
      vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Half page up (centered)" })

      -- move between Neovim splits with Ctrl+h/j/k/l (handy for octo review diffs)
      vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Go to left split" })
      vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Go to lower split" })
      vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Go to upper split" })
      vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Go to right split" })

      -- yank file-path info about the current buffer to the system clipboard
      vim.keymap.set("n", "<leader>ya", function()
        local p = vim.fn.expand("%:p") -- absolute path
        vim.fn.setreg("+", p)
        vim.notify("Yanked abs path: " .. p)
      end, { desc = "Yank absolute path" })
      vim.keymap.set("n", "<leader>yr", function()
        local p = vim.fn.expand("%:.") -- path relative to nvim's cwd (launch dir)
        vim.fn.setreg("+", p)
        vim.notify("Yanked relative path: " .. p)
      end, { desc = "Yank relative path" })
      vim.keymap.set("n", "<leader>yf", function()
        local p = vim.fn.expand("%:t") -- filename only (tail)
        vim.fn.setreg("+", p)
        vim.notify("Yanked filename: " .. p)
      end, { desc = "Yank filename" })

      -- briefly flash the yanked text (the LazyVim highlight-on-yank effect)
      vim.api.nvim_create_autocmd("TextYankPost", {
        callback = function()
          vim.hl.on_yank()
        end,
      })

      -- auto-reload buffers when the file changes on disk (e.g. edited by another tool).
      -- autoread does the actual reload; these events poke nvim to re-check the disk.
      vim.opt.autoread = true
      vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI" }, {
        callback = function()
          -- don't fight the command-line window; only check normal buffers
          if vim.fn.getcmdwintype() == "" then
            vim.cmd("checktime")
          end
        end,
      })
      -- tell me when a buffer got reloaded out from under me
      vim.api.nvim_create_autocmd("FileChangedShellPost", {
        callback = function()
          vim.notify("Buffer reloaded — file changed on disk", vim.log.levels.WARN)
        end,
      })

      -- show diagnostic messages inline, at the end of the line
      vim.diagnostic.config({
        virtual_text = true, -- the inline message text
        severity_sort = true, -- errors rank above warnings on shared lines
      })

      local lsp_capabilities = require("cmp_nvim_lsp").default_capabilities()

      vim.lsp.config("tsc", {
        -- absolute path keeps this tsc from shadowing a project's own in :terminal
        cmd = { "${pkgs.typescript}/bin/tsc", "--lsp", "--stdio" },
        filetypes = {
          "javascript",
          "javascriptreact",
          "typescript",
          "typescriptreact",
        },
        -- .git first so a monorepo shares one server instead of one per package
        root_markers = { ".git", "tsconfig.json", "jsconfig.json", "package.json" },
        capabilities = lsp_capabilities,
      })

      vim.lsp.config("nixd", {
        cmd = { "nixd" },
        filetypes = { "nix" },
        root_markers = { "flake.nix", ".git" },
        capabilities = lsp_capabilities,
      })

      vim.lsp.config("ty", {
        cmd = { "ty", "server" },
        filetypes = { "python" },
        root_markers = { "ty.toml", "pyproject.toml", ".git" },
        capabilities = lsp_capabilities,
      })

      vim.lsp.config("ruff", {
        -- prefer the project's pinned ruff so diagnostics match its hooks/CI
        cmd = function(dispatchers, config)
          local ruff = "ruff"
          if config.root_dir then
            local venv_ruff = vim.fs.joinpath(config.root_dir, ".venv/bin/ruff")
            if vim.fn.executable(venv_ruff) == 1 then
              ruff = venv_ruff
            end
          end
          return vim.lsp.rpc.start({ ruff, "server" }, dispatchers, { cwd = config.root_dir })
        end,
        filetypes = { "python" },
        root_markers = { "pyproject.toml", "ruff.toml", ".ruff.toml", ".git" },
        capabilities = lsp_capabilities,
      })

      vim.lsp.enable({ "tsc", "nixd", "ty", "ruff" })

      -- nvim keeps servers alive with no buffers attached; the delay lets :e reattach first
      vim.api.nvim_create_autocmd("LspDetach", {
        callback = function(args)
          vim.defer_fn(function()
            local client = vim.lsp.get_client_by_id(args.data.client_id)
            if client and vim.tbl_isempty(client.attached_buffers) then
              client:stop()
            end
          end, 2000)
        end,
      })

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local opts = { buffer = args.buf }
          local tb = require("telescope.builtin")
          -- open definitions/references in Telescope instead of the quickfix list
          vim.keymap.set("n", "gd", tb.lsp_definitions, opts)
          vim.keymap.set("n", "gr", tb.lsp_references, opts)
        end,
      })
    '';
  };
}
