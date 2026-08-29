local plugin_dir = os.getenv("DIAGRAM_REPRO_RTP") or vim.fn.getcwd()
local label = os.getenv("DIAGRAM_REPRO_LABEL") or plugin_dir
local expected = tonumber(os.getenv("DIAGRAM_REPRO_EXPECTED")) or 1
local fixture = vim.fn.getcwd() .. "/tests/reproduction/mermaid-race.md"

vim.opt.runtimepath:prepend(plugin_dir)
local treesitter_dir = os.getenv("DIAGRAM_REPRO_TREESITTER_RTP")
  or vim.fn.expand("~/.local/share/nvim/lazy/nvim-treesitter")
if vim.fn.isdirectory(treesitter_dir) == 1 then vim.opt.runtimepath:prepend(treesitter_dir) end

local placements = {}
local clears = {}
local image_api = {}

function image_api.from_file(path, opts)
  local placement = {
    path = path,
    id = opts.id,
    x = opts.x,
    y = opts.y,
  }
  table.insert(placements, placement)

  local image = {}
  function image:render() placement.rendered = true end
  function image:clear()
    placement.cleared = true
    table.insert(clears, placement.id or placement.path)
  end
  return image
end

package.loaded.image = image_api
package.preload.image = function() return image_api end

local lines = vim.fn.readfile(fixture)
local bufnr = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, lines)
vim.bo[bufnr].filetype = "markdown"

local function set_token(token)
  local current = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  for index, line in ipairs(current) do
    if line == "%% RACE_TOKEN" or line:match("^%%%% race%-") then
      current[index] = "%% " .. token
      vim.api.nvim_buf_set_lines(bufnr, 0, -1, false, current)
      return
    end
  end
  error("fixture token not found")
end

set_token("race-initial-" .. vim.uv.hrtime())

local notifications = {}
vim.notify = function(message, level)
  table.insert(notifications, { message = message, level = level })
end

require("diagram").setup({
  integrations = { require("diagram/integrations/markdown") },
})

set_token("race-insert-leave-" .. vim.uv.hrtime())
vim.api.nvim_exec_autocmds("InsertLeave", { buffer = bufnr })
set_token("race-text-changed-" .. vim.uv.hrtime())
vim.api.nvim_exec_autocmds("TextChanged", { buffer = bufnr })

local completed = vim.wait(30000, function()
  local count = 0
  for _, placement in ipairs(placements) do
    if placement.rendered then count = count + 1 end
  end
  return count >= expected
end, 50)

vim.wait(1000, function() return false end, 50)

local rendered = 0
for _, placement in ipairs(placements) do
  if placement.rendered then rendered = rendered + 1 end
end

print(vim.json.encode({
  label = label,
  completed = completed,
  rendered = rendered,
  placements = placements,
  clears = clears,
  notifications = notifications,
}))

if not completed then error("expected at least " .. expected .. " completed render(s), got " .. rendered) end
vim.cmd("qa!")
