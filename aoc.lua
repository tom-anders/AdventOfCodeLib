local M = {}

M.init = function(day, impl, input)
  require("toggleterm").setup({ shell = '/usr/bin/env zsh -f' })
  vim.cmd.edit(impl)
  vim.cmd 'Copilot disable' -- no spoilers please

  vim.cmd.LualineRenameTab("Main")

  -- Open input in new tab
  vim.cmd.tabedit(input)
  vim.cmd.LualineRenameTab("Input")
  vim.cmd.tabprev()
  vim.cmd.vsplit()
  vim.cmd(string.format(
    "terminal zsh -c 'git ls-files | entr cargo test --package day%d -- --nocapture --test-threads=1'", day))
  vim.cmd 'normal G'   -- Scroll to bottom on new output
  vim.cmd.tabedit('%') -- New tab with only test output
  vim.cmd.LualineRenameTab("Tests")

  -- back to main window
  vim.cmd.tabprev()
  vim.cmd 'wincmd h'
  vim.cmd 'wincmd 10>'

  local function build_and_then(f)
    vim.cmd('wa')
    vim.cmd(string.format('!cargo build --package day%d', day))
    if vim.v.shell_error == 0 then
      vim.fn.feedkeys('<CR>') -- get rid of the press any key prompt
      f()
    end
  end

  -- Debug with real input
  vim.keymap.set('n', '<leader>da',
    function() build_and_then(function() vim.cmd('RustLsp debuggables ' .. input) end) end)
  -- Debug target under cursor
  vim.keymap.set('n', '<leader>dd', function() build_and_then(function() vim.cmd('RustLsp debug') end) end)

  local Terminal = require("toggleterm.terminal").Terminal

  local solve_term
  local function solve(params)
    vim.cmd 'wa'

    -- kill the previous run so reruns don't pile up
    if solve_term then
      solve_term:shutdown()
    end

    local cmd = string.format("cargo run %s--package day%d -- %s",
      params.release and "--release " or "", day, vim.fn.shellescape(params.input))

    solve_term = Terminal:new({
      cmd = cmd,
      direction = "horizontal",
      close_on_exit = false,
      on_open = function(term)
        vim.cmd("stopinsert")
        vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = term.bufnr, silent = true })
        vim.keymap.set("n", "t", "<C-w>T", { buffer = term.bufnr })
      end,
      on_stdout = function(term, _, _, _)
        -- keep following the output
        if term:is_open() and vim.api.nvim_win_is_valid(term.window) then
          local last = vim.api.nvim_buf_line_count(term.bufnr)
          vim.api.nvim_win_set_cursor(term.window, { last, 0 })
        end
      end,
    })
    solve_term:open()
  end

  for _, k in ipairs({ "aa", "ab", "aC", "ac", "ad", "af", "am", "ar" }) do
    pcall(vim.keymap.del, "n", "<leader>" .. k)
  end
  vim.keymap.set('n', '<leader>a', function() solve({ input = input }) end)

  vim.keymap.del('n', '<leader>or')
  vim.keymap.del('n', '<leader>ot')

  vim.keymap.set('n', '<leader>o', function() solve({ input = input, release = true }) end)

  vim.keymap.set('n', '<leader>ca', function()
    vim.cmd(string.format(":!cargo add %s --package day%d", vim.fn.input("package(s) to add: "), day))
  end)
end

return M
