---@class RefacoterParser
local M = {}

local state = require("refactorer.session")

-- TODO: Clean up this function. especially the insert space loops
function M.parse()
    state.captures = {}
    if not vim.api.nvim_buf_is_valid(state.refactor_buf) then
        vim.print("NOT a valid buffer!!!")
        return
    end
    local parser = vim.treesitter.get_parser(state.refactor_buf)
    if not parser then
        vim.print("NO PARSER!!!")
        return
    end

    state.lang = parser:lang()
    local tree = parser:parse()[1]
    local query = vim.treesitter.query.get(state.lang, "refactorer")
    if not query then
        vim.print("NO QUERY!!!")
        return
    end


    -- Quantified patterns produce several matches per node; keep only the
    -- match with the most @remove captures for each snippet node.
    local best = {}
    for id, match, metadata in query:iter_matches(tree:root(), state.refactor_buf) do
        local snippet
        local n_remove = 0
        for id, nodes in pairs(match) do
            local capture_name = query.captures[id]
            if capture_name == "snippet" then
                assert(#nodes == 1)
                snippet = nodes[1]
            elseif capture_name == "remove" then
                n_remove = n_remove + #nodes
            end
        end
        if snippet then
            local key = snippet:id()
            if not best[key] then
                best[key] = { id = id, snippet = snippet, match = match, metadata = metadata, n_remove = n_remove }
            elseif not best[key] or n_remove > best[key].n_remove then
                print("--------start---------")
                vim.print(best[key].id)
                vim.print(vim.treesitter.get_node_text(best[key].snippet, state.refactor_buf))
                print("---------------------")
                vim.print(id)
                vim.print(vim.treesitter.get_node_text(snippet, state.refactor_buf))
                print("--------end---------")
                assert(false, "we found multiple matches of the same node type")
                best[key] = { snippet = snippet, match = match, metadata = metadata, n_remove = n_remove }
            end
        end
    end

    local entries = {}
    for _, entry in pairs(best) do
        table.insert(entries, entry)
    end
    table.sort(entries, function(a, b)
        return (a.snippet:start()) < (b.snippet:start())
    end)

    local filtered = {}
    for i, entry in ipairs(entries) do
        local s_row, _, e_row, _ = entry.snippet:range()
        local is_comment = entry.snippet:type() == 'comment'
        local shadowed = false
        for j, other in ipairs(entries) do
            if i ~= j and other.snippet:type() ~= 'comment' then
                local os, _, oe, _ = other.snippet:range()
                if os <= s_row and oe >= e_row then
                    shadowed = true
                    break
                end
            end
        end
        if not (is_comment and shadowed) then
            table.insert(filtered, entry)
        end
    end
    entries = filtered

    for _, entry in ipairs(entries) do
        local match = entry.match
        local metadata = entry.metadata
        ---@type TSNode
        local snippet
        ---@type TSNode[]
        local removes = {}

        for id, nodes in pairs(match) do
            local capture_name = query.captures[id]

            if capture_name == "remove" then
                vim.list_extend(removes, nodes)
            elseif capture_name == "snippet" then
                assert(#nodes == 1)
                snippet = nodes[1]
            end
        end

        assert(snippet)

        local name = vim.treesitter.get_node_text(snippet, state.refactor_buf)
        local new_name = ""
        local _, _, offset = snippet:start()
        if #removes > 0 then
            local _, _, body_start = removes[1]:start()

            -- int a() {};
            --         ^
            --         8

            local pos = body_start - offset
            new_name = name:sub(1, pos) .. (metadata.body or "")

            for _, node in ipairs(removes) do
                local _, _, curr_start = node:start()
                local _, _, curr_end = node:end_()
                if pos ~= curr_start - offset then
                    new_name = new_name .. name:sub(pos, curr_start - offset)
                end

                pos = curr_end - offset + 1
            end

            if pos < #name then
                new_name = new_name .. name:sub(pos, #name)
            end
            name = new_name
        end

        name = name:gsub("%s+", " ")
        name = name .. (metadata.suffix or "")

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

    local first_line = state.captures[1].position.line_start - 1
    for i = first_line, 0, -1 do
        table.insert(state.captures, 1, {
            name = "",
            position = {
                line_start = i,
                line_end = i,
            },
        })
    end

    local last_line = state.captures[#state.captures].position.line_end + 1 -- 0-based
    local total_lines = vim.api.nvim_buf_line_count(state.refactor_buf)
    for i = last_line, total_lines - 1, 1 do
        table.insert(state.captures, {
            name = "",
            position = {
                line_start = i,
                line_end = i,
            },
        })
    end
end

return M
