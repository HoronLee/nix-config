-- 仅在无本地图形剪贴板的 Linux 终端（如通过 Rex / SSH 连接服务器）启用 OSC 52；
-- macOS (pbcopy)、Linux 桌面 (wl-copy / xclip)、WSL (win32yank.exe) 与物理 TTY 保持默认行为。
local is_remote_tty = vim.fn.has("linux") == 1
  and vim.fn.has("wsl") == 0
  and not vim.env.DISPLAY
  and not vim.env.WAYLAND_DISPLAY
  and vim.env.TERM ~= "linux"

if not is_remote_tty then
  return
end

local osc52 = require("vim.ui.clipboard.osc52")

-- 仅写入走 OSC 52，读取走会话内缓存：
-- 1) 避免终端出于安全策略禁止 OSC 52 读取时，按 p 等待响应超时卡顿；
-- 2) 避免在 paste 中调用 getreg("") 触发 unnamedplus 递归重入报错，
--    同时保留空行、块选类型与插件通过 setreg("+", ...) 写入的内容。
-- 需要把操作端剪贴板内容粘贴进 Neovim 时，直接使用终端原生粘贴（如 macOS Cmd+V）。
local cache = {
  ["+"] = { {}, "v" },
  ["*"] = { {}, "v" },
}

local function copy(reg)
  local send = osc52.copy(reg)
  return function(lines, regtype)
    cache[reg] = { lines, regtype }
    send(lines, regtype)
  end
end

local function paste(reg)
  return function()
    return cache[reg]
  end
end

vim.g.clipboard = {
  name = "OSC 52 (copy-only)",
  copy = {
    ["+"] = copy("+"),
    ["*"] = copy("*"),
  },
  paste = {
    ["+"] = paste("+"),
    ["*"] = paste("*"),
  },
}

-- LazyVim 在 SSH 会话中默认将 clipboard 置空，显式开启以统一 Rex 与 SSH 下的复制行为。
vim.opt.clipboard = "unnamedplus"
