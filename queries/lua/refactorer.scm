(chunk (comment) @snippet)

(chunk (return_statement) @snippet)

(chunk (variable_declaration (variable_list (_))) @snippet)

(chunk (variable_declaration (assignment_statement
         (expression_list
           value: [(string) (number) (identifier) (true) (false) (nil)])
         )) @snippet)

(chunk (variable_declaration (
        assignment_statement
        ( expression_list value: (table_constructor) @remove))) @snippet
       (#set! body "{...}"))

(chunk (variable_declaration (assignment_statement
         (expression_list value:
            (function_call (arguments) @remove))
         )) @snippet (#set! body "(...)"))

(chunk (assignment_statement
         (expression_list value:
            (function_call (arguments) @remove))
         ) @snippet (#set! body "(...)"))

(chunk (assignment_statement
         (expression_list value:
            (table_constructor) @remove)
         ) @snippet (#set! body "{...}"))

(chunk (assignment_statement
         (expression_list value: (function_definition
            (parameters)
            (comment)* @remove
              (block)? @remove
            (comment)* @remove))
         )
       @snippet (#set! body "..."))

(chunk  (assignment_statement
         (expression_list
           value: [(string) (number) (identifier) (true) (false) (nil)])
         ) @snippet)

(chunk (function_declaration
         parameters: (_)
        (comment)* @remove
        (block)? @remove
        (comment)* @remove) @snippet
       (#set! body "..."))

(chunk
  (variable_declaration
    (assignment_statement
      (expression_list
        (function_definition
          parameters: (_)
          (comment)* @remove
          body: (_)? @remove
          (comment)* @remove)
        )
      )
    ) @snippet (#set! body "..."))

(chunk (function_call (arguments (_))? @remove) @snippet (#set! body "(...)"))
