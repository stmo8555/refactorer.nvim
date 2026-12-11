local M = {}

function M.setup(opt)
end

vim.api.nvim_create_user_command("Refactor", function()
    Run()
end, {})

vim.keymap.set("n", "<leader>p", ":Refactor<cr>", {})

local captures = {}
local cut_snippet
local window
local refactor_buf
local plugin_buf

function Run(bufnr)
    if not plugin_buf or not vim.api.nvim_buf_is_valid(plugin_buf) then
        plugin_buf = vim.api.nvim_create_buf(false, true)
        vim.bo[plugin_buf].modifiable = false
        vim.keymap.set("n", "dd", function() cut() end, { buffer = plugin_buf })
        vim.keymap.set("n", "p", function() insert_below() end, { buffer = plugin_buf })
        vim.keymap.set("n", "P", function() insert_above() end, { buffer = plugin_buf })

        vim.keymap.set("n", "<A-j>", function() move("down") end, { buffer = plugin_buf })
        vim.keymap.set("n", "<A-k>", function() move("up") end, { buffer = plugin_buf })
    end

    captures = {} -- TODO: Remove

    bufnr = bufnr or vim.api.nvim_get_current_buf()
    refactor_buf = bufnr

    local parser = vim.treesitter.get_parser(refactor_buf)
    if not parser then
        vim.print("NO PARSER!!!")
        return
    end

    local lang = parser:lang()
    vim.print(lang)
    local tree = parser:parse()[1]
    local query = vim.treesitter.query.get(lang, "refactorer")
    if not query then
        vim.print("NO QUERY!!!")
        return
    end

    for _, match, _ in query:iter_matches(tree:root(), refactor_buf) do
        local name = ""
        for id, nodes in pairs(match) do
            local capture_name = query.captures[id]
            if capture_name == "name" then
                for i, node in ipairs(nodes) do
                    if i > 1 then
                        name = name .. " "
                    end
                    name = name .. vim.treesitter.get_node_text(node, refactor_buf)
                end
            elseif capture_name == "start" then
                assert(#nodes == 1)
                local start_row, _, end_row, _ = nodes[1]:range()
                local capture = {
                    name = name,
                    position = {
                        line_start = start_row,
                        line_end = end_row,
                    }
                }
                table.insert(captures, capture)
            else
                assert(false, "Unreachable")
            end
        end
    end

    render()
end

function render()
    local to_show = {}
    for _, v in ipairs(captures) do
        to_show[#to_show + 1] = v.name
    end

    vim.bo[plugin_buf].modifiable = true
    vim.api.nvim_buf_set_lines(plugin_buf, 0, -1, false, to_show)
    vim.bo[plugin_buf].modifiable = false

    if not window or not vim.api.nvim_win_is_valid(window) then
        window = vim.api.nvim_open_win(plugin_buf, true, { split = "right" })
    end
end

function swap_place_in_buffer(upper, lower)
    local new_lines = {}
    for _ = 1, lower.line_end - upper.line_start do
        new_lines[#new_lines + 1] = ""
    end

    local i = 1

    local lines = vim.api.nvim_buf_get_lines(refactor_buf, lower.line_start, lower.line_end + 1, true)
    for _, line in ipairs(lines) do
        new_lines[i] = line
        i = i + 1
    end

    local step_back = 1
    i = i + lower.line_start - upper.line_end - step_back

    lines = vim.api.nvim_buf_get_lines(refactor_buf, upper.line_start, upper.line_end + 1, true)
    for _, line in ipairs(lines) do
        new_lines[i] = line
        i = i + 1
    end

    assert(i - step_back == #new_lines, "Not all lines were added")

    vim.api.nvim_buf_set_lines(refactor_buf, upper.line_start, lower.line_end + 1, true, new_lines)
end

-- TODO: change place in plugin_buf manually instead of reparse.
function move(direction)
    local rowcol = vim.api.nvim_win_get_cursor(window)
    if direction == "up" then
        if rowcol[1] == 1 then
            return
        end

        local upper = captures[rowcol[1] - 1].position
        local lower = captures[rowcol[1]].position
        swap_place_in_buffer(upper, lower)

        rowcol[1] = rowcol[1] - 1
    elseif direction == "down" then
        if rowcol[1] == #captures then
            return
        end

        local upper = captures[rowcol[1]].position
        local lower = captures[rowcol[1] + 1].position
        swap_place_in_buffer(upper, lower)
        rowcol[1] = rowcol[1] + 1
    else
        assert(false, "Unreachable")
    end

    vim.api.nvim_win_set_cursor(window, rowcol)
    Run(refactor_buf)
end

function insert_below()
    if not cut_snippet then
        vim.notify("Nothing to paste")
        return
    end
    local rowcol = vim.api.nvim_win_get_cursor(window)

    local insert_at = captures[rowcol[1]].position.line_end + 1
    local line_below = vim.api.nvim_buf_get_lines(refactor_buf, insert_at, insert_at + 1, false)[1]
    if line_below == "" then
        table.insert(cut_snippet, 1, "")
    end

    vim.api.nvim_buf_set_lines(refactor_buf, insert_at, insert_at, false, cut_snippet)
    cut_snippet = nil

    Run(refactor_buf)
end

function insert_above()
    if not cut_snippet then
        vim.notify("Nothing to paste")
        return
    end
    local rowcol = vim.api.nvim_win_get_cursor(window)

    local capture_start = captures[rowcol[1]].position.line_start

    if rowcol[1] ~= 1 then
        local line_above = vim.api.nvim_buf_get_lines(refactor_buf, capture_start - 1, capture_start, true)[1]
        if line_above == "" then
            table.insert(cut_snippet, 1, "")
        end
    end

    vim.api.nvim_buf_set_lines(refactor_buf, capture_start, capture_start, false, cut_snippet)
    cut_snippet = nil

    Run(refactor_buf)
end

function cut()
    local rowcol = vim.api.nvim_win_get_cursor(window)
    local capture_pos = captures[rowcol[1]].position
    local rows = vim.api.nvim_buf_line_count(refactor_buf)


    cut_snippet = vim.api.nvim_buf_get_lines(refactor_buf, capture_pos.line_start, capture_pos.line_end + 1, true)

    if rowcol[1] ~= rows - 1 then
        local line_below = vim.api.nvim_buf_get_lines(refactor_buf, capture_pos.line_end + 1, capture_pos.line_end + 2,
            false)[1]
        if line_below == "" then
            capture_pos.line_end = capture_pos.line_end + 1
        end
    end

    vim.api.nvim_buf_set_lines(refactor_buf, capture_pos.line_start, capture_pos.line_end + 1, true, {})

    Run(refactor_buf)
end

return M
