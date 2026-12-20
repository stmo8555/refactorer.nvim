((function_declaration
   parameters: (parameters)
   (comment)* @remove
   (block)? @remove
   (comment)* @remove) @snippet
 (#set! body "..."))


(assignment_statement
  (variable_list)?
  (expression_list
    value: (table_constructor
             (comment)* @remove
             (comment)* @remove)
    )?
  ) @snippet

(chunk (function_call) @snippet)
