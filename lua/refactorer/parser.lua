local M = {}

local state = require("refactorer.session")

function M.parse()
    state.captures = {}
    if not vim.api.nvim_buf_is_valid(state.refactor_buf) then
        return
    end
    local parser = vim.treesitter.get_parser(state.refactor_buf)
    if not parser then
        vim.print("NO PARSER!!!")
        return
    end

    state.lang = parser:lang()
    vim.bo[state.plugin_buf].filetype = state.lang
    local tree = parser:parse()[1]
    local query = vim.treesitter.query.get(state.lang, "refactorer")
    if not query then
        vim.print("NO QUERY!!!")
        return
    end


    for _, match, metadata in query:iter_matches(tree:root(), state.refactor_buf) do
        local snippet
        local remove

        for id, nodes in pairs(match) do
            assert(#nodes == 1)

            local capture_name = query.captures[id]

            if capture_name == "remove" then
                remove = nodes[1]
            elseif capture_name == "snippet" then
                snippet = nodes[1]
            end
        end

        assert(snippet)

        local name = vim.treesitter.get_node_text(snippet, state.refactor_buf)

        if remove then
            local _, _, offset = snippet:start()
            local _, _, start_byte = remove:start()
            local _, _, end_byte = remove:end_()

            name = name:sub(1, start_byte - offset)
                .. (metadata.body or "")
                .. name:sub(end_byte - offset + 1)
        end

        name = vim.trim(name) .. (metadata.suffix or "")

        local start_row, _, end_row, _ = snippet:range()

        if #state.captures >= 1 then
            local prev = state.captures[#state.captures]
            for i = 1, start_row - prev.position.line_end - 1 do
                table.insert(state.captures, {
                    name = "",
                    position = {
                        line_start = prev.position.line_end + i,
                        line_end = prev.position.line_end + i,
                    },
                })
            end
        end

        table.insert(state.captures, {
            name = name,
            position = {
                line_start = start_row,
                line_end = end_row,
            },
        })
    end
end

return M
