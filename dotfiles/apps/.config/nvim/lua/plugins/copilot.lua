-- GitHub Copilot: gray suggestions as you type. Sign in once with :Copilot auth. Tab accepts (see blink.lua).
return {
  "zbirenbaum/copilot.lua",
  cond = vim.fn.executable("node") == 1,
  cmd = "Copilot",
  event = "InsertEnter",
  opts = {
    suggestion = { auto_trigger = true, keymap = { accept = false } },
    panel = { enabled = false },
    -- Never send .env files: they usually hold secrets.
    should_attach = function(buf, name)
      return vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and not vim.fs.basename(name):match("^%.env")
    end,
  },
}
