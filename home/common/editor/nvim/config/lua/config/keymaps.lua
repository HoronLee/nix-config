-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- 项目列表：<leader>fp 使用 Snacks picker
vim.keymap.set("n", "<leader>fp", function()
  Snacks.picker.projects()
end, {
  desc = "Projects",
})

-- 已保存会话：<leader>fs 打开 AutoSession 会话搜索
-- vim.keymap.set("n", "<leader>fs", "<cmd>AutoSession search<cr>", {
--   desc = "Find Sessions",
-- })

-- 使用 zed 类似的按键启用 Hunk Inline
vim.keymap.set("n", "<C-'>", function()
  require("gitsigns").preview_hunk_inline()
end, {
  desc = "Preview Git Hunk Inline",
})
