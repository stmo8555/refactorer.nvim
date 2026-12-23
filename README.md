# refactorer.nvim
!!!Not done yet!!!

Plugin to neovim that makes refactoring big files easier


warning this capture will show as all matches when using InspectTree i guess its due to [...]
```scm
(chunk (variable_declaration (assignment_statement
         (expression_list
           value: [(string) (number) (identifier) (true) (false)])
         )) @snippet)
```
The philosofi right now is too make treesitter queries the main driver for
finding top-level statements. I don't want to handle multiple matches
and will use asserts to make sure that does not happen.

To acheive this, the queries to be very explicit. "?" or "*" can be a *problem* if its too broad
