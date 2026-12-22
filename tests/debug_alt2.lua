local lines = { 'local lambda_func = function() end' }
local buf = vim.api.nvim_create_buf(true, false)
vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
vim.bo[buf].filetype = 'lua'
local root = vim.treesitter.get_parser(buf):parse()[1]:root()

for _, t in ipairs({ 'true', 'false', 'boolean', 'identifier' }) do
  local ok = pcall(vim.treesitter.query.parse, 'lua', '(' .. t .. ') @x')
  print(t .. ': valid=' .. tostring(ok))
end

local q = vim.treesitter.query.parse('lua', '(chunk (variable_declaration (assignment_statement (expression_list value: [(string) (number) (identifier) (true) (false)]))) @snippet)')
local n = 0
for _, match, _ in q:iter_matches(root, buf) do
  n = n + 1
  for id, nodes in pairs(match) do
    for _, node in ipairs(nodes) do
      print('matched: ' .. q.captures[id] .. ' -> ' .. node:type())
    end
  end
end
print('total matches: ' .. n)
vim.api.nvim_buf_delete(buf, { force = true })
