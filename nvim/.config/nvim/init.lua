--     __             ____        __        __
--    / /_  __  __   / __ )__  __/ /___  __/ /______ ___  __
--   / __ \/ / / /  / __  / / / / __/ / / / //_/ __ `/ / / /
--  / /_/ / /_/ /  / /_/ / /_/ / /_/ /_/ / ,< / /_/ / /_/ /
-- /_.___/\__, /  /_____/\__,_/\__/\__,_/_/|_|\__,_/\__, /
--       /____/                                    /____/
--
-- GitHub: https://github.com/butukay/dotfiles

vim.o.termguicolors = true
vim.o.winborder = 'rounded'

vim.g.mapleader = ' '
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.g.loaded_ruby_provider = 0
vim.g.loaded_perl_provider = 0

local function bootstrap_pckr()
  local pckr_path = vim.fn.stdpath("data") .. "/pckr/pckr.nvim"

  if not vim.uv.fs_stat(pckr_path) then
    local output = vim.fn.system({
      'git', 'clone', "--filter=blob:none", 'https://github.com/lewis6991/pckr.nvim', pckr_path
    })

    if vim.v.shell_error ~= 0 then
      error('Failed to install pckr.nvim: ' .. output)
    end
  end

  vim.opt.rtp:prepend(pckr_path)
end

bootstrap_pckr()

require("pckr").add{
    -- appearance
    { 'folke/tokyonight.nvim' },

    { 'nvim-tree/nvim-web-devicons' },

    -- gui modules
    { 'romgrk/barbar.nvim', requires = 'nvim-tree/nvim-web-devicons' },
    { 'nvim-tree/nvim-tree.lua', requires = 'nvim-tree/nvim-web-devicons' },

    -- helpers
    { "terrortylor/nvim-comment", config = function() require('nvim_comment').setup() end },  -- comment many lines
    { "ntpeters/vim-better-whitespace" }, -- strip white spaces

    -- trouble
    { "folke/trouble.nvim", requires = "nvim-tree/nvim-web-devicons", config = function() require("trouble").setup() end },
    { "folke/todo-comments.nvim", requires = "nvim-lua/plenary.nvim", config = function() require("todo-comments").setup() end },

    -- fuzzy find
    { 'nvim-telescope/telescope.nvim', tag = 'v0.2.2', requires = { 'nvim-lua/plenary.nvim' } },
    { 'nvim-telescope/telescope-fzf-native.nvim', run = 'make', cond = vim.fn.executable 'make' == 1 },

    -- highlight
    {
        'nvim-treesitter/nvim-treesitter',
        branch = 'main',
        run = function() require('nvim-treesitter').update():wait(300000) end,
    },
    {
        'nvim-treesitter/nvim-treesitter-textobjects',
        branch = 'main',
        requires = 'nvim-treesitter/nvim-treesitter',
    },

    -- completion
    { 'hrsh7th/nvim-cmp', requires = { 'hrsh7th/cmp-nvim-lsp', 'saadparwaiz1/cmp_luasnip', 'L3MON4D3/LuaSnip' } },
    { "L3MON4D3/LuaSnip", run = "make install_jsregexp" },

    -- LSP
    { 'neovim/nvim-lspconfig',
        requires = {
            -- Automatically install LSP's to stdpath for neovim
            'mason-org/mason.nvim',
            'mason-org/mason-lspconfig.nvim',

            -- Useful status updates for LSP
            { 'j-hui/fidget.nvim', config = function() require('fidget').setup() end },
        },
    },

    {
        'nvimdev/lspsaga.nvim',
        requires = 'neovim/nvim-lspconfig',
        config = function() require('lspsaga').setup({ lightbulb = { enable = false } }) end,
    },

    -- minuet-ai.nvim disabled 2026-11-17 (freeze investigation; LM Studio endpoint 192.168.1.164 unreachable) — re-enable by removing the block comment
    --[[
    {
        'milanglacier/minuet-ai.nvim',
        requires = 'hrsh7th/nvim-cmp',
        config = function()
            require('minuet').setup {
                virtualtext = {
                    auto_trigger_ft = {},
                    keymap = {
                        -- accept whole completion
                        accept = '<C-j>',
                        -- accept one line
                        accept_line = '<C-l>',
                        -- accept n lines (prompts for number)
                        -- e.g. "A-z 2 CR" will accept 2 lines
                        accept_n_lines = '<C-z>',
                        -- Cycle to prev completion item, or manually invoke completion
                        prev = '<C-p>',
                        -- Cycle to next completion item, or manually invoke completion
                        next = '<C-e>',
                        dismiss = '<C-h>',
                    },
                },
                provider="openai_fim_compatible",
                provider_options = {
                    openai_fim_compatible = {
                        end_point = 'http://192.168.1.164:1234/v1/completions',
                        model = 'qwen/qwen2.5-coder-14b',
                        api_key = function() return vim.env.LM_STUDIO_API_KEY or 'lm-studio' end,
                        stream = true,
                        name = 'LM Studio',
                    }
                },
                request_timeout=10
            }
        end
    },
    ]]

    -- GLSL
    { 'tikhomirov/vim-glsl' },
    {
        'timtro/glslView-nvim',
        requires = 'tikhomirov/vim-glsl',
        cond = require('pckr.loader.event')('FileType', 'glsl'),
        config = function() require('glslView').setup({ viewer_path = 'glslViewer' }) end,
    },
}

vim.cmd.colorscheme('graphite-lavender')
vim.o.cursorline = true

vim.o.clipboard = "unnamedplus"
vim.o.ignorecase = true

vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = "yes:1"

vim.o.expandtab = true
vim.o.tabstop = 4
vim.o.shiftwidth = 4

vim.o.scrolloff = 10
vim.o.updatetime = 1000

vim.o.splitbelow = true
vim.o.splitright = true

vim.o.mouse = ""

vim.o.spelllang = 'en_us'

if #vim.api.nvim_get_runtime_file('spell/ru.utf-8.spl', false) > 0 then
    vim.opt.spelllang:append('ru_ru')
end

vim.o.spell = true

vim.o.foldmethod = 'marker'
vim.o.foldenable = true
vim.o.foldnestmax = 1

-- keybindings {{{1
vim.keymap.set("n", "<Leader>w", "<C-w>k")
vim.keymap.set("n", "<Leader>a", "<C-w>h")
vim.keymap.set("n", "<Leader>s", "<C-w>j")
vim.keymap.set("n", "<Leader>d", "<C-w>l")

local keymap_opts = { noremap = true, silent = true }

vim.keymap.set("n", "<Leader>j", ":bprevious<CR>", { silent = true })
vim.keymap.set("n", "<Leader>k", ":bnext<CR>", { silent = true })
vim.keymap.set("n", "<Leader>q", ":bprevious<CR>:bdelete #<CR>", { silent = true })
vim.keymap.set("n", "<Leader>y", ":%y<CR>")

vim.keymap.set("n", "<Leader>v", ":vsplit term://bash <CR>", { silent = true })
vim.keymap.set("n", "<Leader>ts", ":split term://bash <CR>", { silent = true })
vim.keymap.set("n", "<Leader>tv", ":vsplit term://bash <CR>", { silent = true })
vim.keymap.set("t", "<Esc>", "<C-\\><C-n>")

vim.keymap.set("n", "<F5>", ":edit ~/.config/nvim/init.lua<CR>", { silent = true })

vim.keymap.set('n', '<Leader>e', ":NvimTreeToggle<CR>", keymap_opts)
vim.keymap.set('n', '<Leader>f', ":Telescope find_files<CR>", keymap_opts)

vim.keymap.set('n', '<Leader>-', ":split<CR>", keymap_opts)
vim.keymap.set('n', '<Leader>|', ":vsplit<CR>", keymap_opts)

vim.keymap.set('n', '<Space>,', '<Cmd>BufferPrevious<CR>', keymap_opts)
vim.keymap.set('n', '<Space>.', '<Cmd>BufferNext<CR>', keymap_opts)
vim.keymap.set('n', '<Space><', '<Cmd>BufferMovePrevious<CR>', keymap_opts)
vim.keymap.set('n', '<Space>>', '<Cmd>BufferMoveNext<CR>', keymap_opts)
vim.keymap.set('n', '<Space>1', '<Cmd>BufferGoto 1<CR>', keymap_opts)
vim.keymap.set('n', '<Space>2', '<Cmd>BufferGoto 2<CR>', keymap_opts)
vim.keymap.set('n', '<Space>3', '<Cmd>BufferGoto 3<CR>', keymap_opts)
vim.keymap.set('n', '<Space>4', '<Cmd>BufferGoto 4<CR>', keymap_opts)
vim.keymap.set('n', '<Space>5', '<Cmd>BufferGoto 5<CR>', keymap_opts)
vim.keymap.set('n', '<Space>6', '<Cmd>BufferGoto 6<CR>', keymap_opts)
vim.keymap.set('n', '<Space>7', '<Cmd>BufferGoto 7<CR>', keymap_opts)
vim.keymap.set('n', '<Space>8', '<Cmd>BufferGoto 8<CR>', keymap_opts)
vim.keymap.set('n', '<Space>9', '<Cmd>BufferGoto 9<CR>', keymap_opts)
vim.keymap.set('n', '<Space>0', '<Cmd>BufferLast<CR>', keymap_opts)
vim.keymap.set('n', '<Space>p', '<Cmd>BufferPin<CR>', keymap_opts)
vim.keymap.set('n', '<Space>c', '<Cmd>BufferClose<CR>', keymap_opts)
vim.keymap.set('n', '<Space>bb', '<Cmd>BufferOrderByBufferNumber<CR>', keymap_opts)
vim.keymap.set('n', '<Space>bd', '<Cmd>BufferOrderByDirectory<CR>', keymap_opts)
vim.keymap.set('n', '<Space>bl', '<Cmd>BufferOrderByLanguage<CR>', keymap_opts)
vim.keymap.set('n', '<Space>bw', '<Cmd>BufferOrderByWindowNumber<CR>', keymap_opts)

-- }}}1

-- nvim-tree {{{1
require('nvim-web-devicons').setup({
    default = true,
    strict = true,
    override_by_extension = {
        ["env"] = {
            icon = "",
            color = "#e2c28c",
            name = "EnvOther"
        }
    },
})

require("nvim-tree").setup({
    sort = { sorter = "extension" },
    view = {
        side = "right",
        width = 50,
    },
    renderer = {
        icons = {
            web_devicons = { file = { color = false } },
        },
    },
    filters = {
        dotfiles = false,
        custom = {".DS_Store", ".git\\>", "__pycache__"},
        exclude = {"[^v]env", "data/*"}
    }
})

-- }}}1

-- LSP configs {{{1
local lsp_servers = {
    'pyright', 'clangd', 'rust_analyzer', 'tailwindcss', 'lua_ls', 'vimls', 'ts_ls', 'jdtls',
}

vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('user-lsp', { clear = true }),
    callback = function(event)
        vim.bo[event.buf].omnifunc = 'v:lua.vim.lsp.omnifunc'

        local opts = { silent = true, buffer = event.buf }

        vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
        vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
        vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)
        vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
        vim.keymap.set('n', 'gr', vim.lsp.buf.references, opts)
        vim.keymap.set('n', 'gt', vim.lsp.buf.type_definition, opts)
        vim.keymap.set('n', '<leader>rn', vim.lsp.buf.rename, opts)
        vim.keymap.set('n', '<leader>ca', vim.lsp.buf.code_action, opts)
        vim.keymap.set('n', '<leader>gk', vim.lsp.buf.format, opts)
        vim.keymap.set('n', '<leader>gl', vim.diagnostic.open_float, opts)
    end,
})

vim.lsp.config('*', {
    capabilities = require('cmp_nvim_lsp').default_capabilities(),
    flags = { debounce_text_changes = 150 },
})

vim.lsp.config('tailwindcss', {
    root_dir = function(bufnr, on_dir)
        -- Plain Markdown does not need Tailwind, even inside a web repository.
        if vim.bo[bufnr].filetype == 'markdown' then
            return
        end

        -- A .git directory alone can select a huge, unrelated source tree.
        local markers = {
            'tailwind.config.js', 'tailwind.config.cjs', 'tailwind.config.mjs', 'tailwind.config.ts',
            'postcss.config.js', 'postcss.config.cjs', 'postcss.config.mjs', 'postcss.config.ts',
            'theme/static_src/tailwind.config.js', 'theme/static_src/tailwind.config.cjs',
            'theme/static_src/tailwind.config.mjs', 'theme/static_src/tailwind.config.ts',
            'theme/static_src/postcss.config.js',
        }
        local util = require('lspconfig.util')
        local fname = vim.api.nvim_buf_get_name(bufnr)
        markers = util.insert_package_json(markers, 'tailwindcss', fname)
        markers = util.root_markers_with_field(markers, { 'mix.lock', 'Gemfile.lock' }, 'tailwind', fname)
        local marker = vim.fs.find(markers, { path = vim.fs.dirname(fname), upward = true })[1]

        if marker then
            on_dir(vim.fs.dirname(marker))
        end
    end,
})

vim.lsp.config('clangd', {
    capabilities = { general = { positionEncodings = { 'utf-16' } } },
    before_init = function(params)
        params.capabilities.offsetEncoding = nil
    end,
})

vim.lsp.config('lua_ls', {
    on_init = function(client)
        local workspace = client.workspace_folders and client.workspace_folders[1]
        local path = workspace and workspace.name

        if path and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc')) then
            return
        end

        client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua or {}, {
            runtime = {
                version = 'LuaJIT',
                path = { 'lua/?.lua', 'lua/?/init.lua' },
            },
            diagnostics = { globals = { 'vim' } },
            workspace = {
                checkThirdParty = false,
                library = { vim.env.VIMRUNTIME },
            },
        })
    end,
})

local jdtls_java_home = vim.env.JDTLS_JAVA_HOME or '/usr/lib/jvm/java-25-openjdk'

if vim.fn.executable(jdtls_java_home .. '/bin/java') == 1 then
    vim.lsp.config('jdtls', {
        cmd_env = { JAVA_HOME = jdtls_java_home },
    })
end

vim.diagnostic.config({
    virtual_text = { prefix = '●' },
    float = {
        border = 'rounded',
        source = 'if_many',
        header = '',
        prefix = ' ',
        suffix = ' ',
    },
})

require('mason').setup()
require('mason-lspconfig').setup({
    ensure_installed = lsp_servers,
    automatic_enable = false,
})

vim.lsp.enable(lsp_servers)

-- }}}1

-- telescope {{{1
require('telescope').setup {
  defaults = {
    file_ignore_patterns = { 'node_modules', '__pycache__', 'venv'},
    mappings = {
      i = {
        ['<C-u>'] = false,
        ['<C-d>'] = false,
      },
    },
  },
  pickers = {
    find_files = {
      follow = true
    }
  },
}

pcall(require('telescope').load_extension, 'fzf') -- Enable telescope fzf native, if installed

vim.keymap.set('n', '<leader><space>', require('telescope.builtin').buffers, { desc = '[ ] Find existing buffers' })

vim.keymap.set('n', '<leader>sf', require('telescope.builtin').find_files, { desc = '[S]earch [F]iles' })
vim.keymap.set('n', '<leader>sr', require('telescope.builtin').oldfiles, { desc = '[?] Find recently opened files' })

vim.keymap.set('n', '<leader>sh', require('telescope.builtin').help_tags, { desc = '[S]earch [H]elp' })
vim.keymap.set('n', '<leader>sw', require('telescope.builtin').grep_string, { desc = '[S]earch current [W]ord' })
vim.keymap.set('n', '<leader>sg', require('telescope.builtin').live_grep, { desc = '[S]earch by [G]rep' })
vim.keymap.set('n', '<leader>sd', require('telescope.builtin').diagnostics, { desc = '[S]earch [D]iagnostics' })

vim.keymap.set('n', '<leader>/', function()
  require('telescope.builtin').current_buffer_fuzzy_find(require('telescope.themes').get_dropdown {
    winblend = 10,
    previewer = false,
  })
end, { desc = '[/] Fuzzily search in current buffer]' })

-- }}}1

-- treesitter {{{1
local treesitter = require('nvim-treesitter')

treesitter.setup({
    install_dir = vim.fn.stdpath('data') .. '/site',
})

require('nvim-treesitter-textobjects').setup({
    select = { lookahead = true },
    move = { set_jumps = true },
})

local function start_treesitter(bufnr)
    if not vim.api.nvim_buf_is_valid(bufnr) or not vim.api.nvim_buf_is_loaded(bufnr) then
        return
    end

    if vim.bo[bufnr].buftype ~= '' or vim.bo[bufnr].filetype == '' then
        return
    end

    local size = vim.api.nvim_buf_get_offset(bufnr, vim.api.nvim_buf_line_count(bufnr))
    if size > 1024 * 1024 then
        vim.treesitter.stop(bufnr)
        return
    end

    for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)) do
        if #line > 300 and vim.fn.strwidth(line) > 300 then
            vim.treesitter.stop(bufnr)
            return
        end
    end

    if not pcall(vim.treesitter.start, bufnr) then
        return
    end

    vim.bo[bufnr].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"

    local opts = { buffer = bufnr, silent = true }

    vim.keymap.set({ 'n', 'x' }, '<C-Space>', function()
        vim.treesitter.select('parent')
    end, opts)

    vim.keymap.set('x', '<C-BS>', function()
        vim.treesitter.select('child')
    end, opts)

    vim.keymap.set('x', '<C-s>', function()
        require('nvim-treesitter-textobjects.select').select_textobject('@local.scope', 'locals')
    end, opts)

    for key, capture in pairs({
        aa = '@parameter.outer',
        ia = '@parameter.inner',
        af = '@function.outer',
        ['if'] = '@function.inner',
        ac = '@class.outer',
        ic = '@class.inner',
    }) do
        vim.keymap.set({ 'x', 'o' }, key, function()
            require('nvim-treesitter-textobjects.select').select_textobject(capture, 'textobjects')
        end, opts)
    end

    for key, target in pairs({
        [']m'] = { 'goto_next_start', '@function.outer' },
        [']]'] = { 'goto_next_start', '@class.outer' },
        [']M'] = { 'goto_next_end', '@function.outer' },
        [']['] = { 'goto_next_end', '@class.outer' },
        ['[m'] = { 'goto_previous_start', '@function.outer' },
        ['[['] = { 'goto_previous_start', '@class.outer' },
        ['[M'] = { 'goto_previous_end', '@function.outer' },
        ['[]'] = { 'goto_previous_end', '@class.outer' },
    }) do
        vim.keymap.set({ 'n', 'x', 'o' }, key, function()
            require('nvim-treesitter-textobjects.move')[target[1]](target[2], 'textobjects')
        end, opts)
    end
end

vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter' }, {
    group = vim.api.nvim_create_augroup('treesitter', { clear = true }),
    callback = function(event)
        start_treesitter(event.buf)
    end,
})

vim.schedule(function()
    if vim.fn.executable('tree-sitter') == 0 then
        vim.notify('Treesitter: install tree-sitter-cli to install language parsers', vim.log.levels.WARN)
        return
    end

    treesitter.install({ 'c', 'cpp', 'python', 'rust', 'lua', 'javascript', 'typescript', 'vim', 'json' })
        :await(vim.schedule_wrap(function(err)
            if err then
                vim.notify('Treesitter: ' .. tostring(err), vim.log.levels.ERROR)
            end

            for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
                start_treesitter(bufnr)
            end
        end))
end)
-- }}}1

-- cmp {{{1
local cmp = require('cmp')
local luasnip = require('luasnip')

cmp.setup {
  snippet = {
    expand = function(args)
      luasnip.lsp_expand(args.body)
    end,
  },
  mapping = cmp.mapping.preset.insert {
    ['<C-d>'] = cmp.mapping.scroll_docs(-4),
    ['<C-f>'] = cmp.mapping.scroll_docs(4),
    ['<C-Space>'] = cmp.mapping.complete(),
    ['<CR>'] = cmp.mapping.confirm {
      behavior = cmp.ConfirmBehavior.Replace,
      select = true,
    },
    ['<Tab>'] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_next_item()
      elseif luasnip.expand_or_jumpable() then
        luasnip.expand_or_jump()
      else
        fallback()
      end
    end, { 'i', 's' }),
    ['<S-Tab>'] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_prev_item()
      elseif luasnip.jumpable(-1) then
        luasnip.jump(-1)
      else
        fallback()
      end
    end, { 'i', 's' }),
  },
  sources = {
    { name = 'nvim_lsp' },
    { name = 'luasnip' },
  },
}

-- }}}1
