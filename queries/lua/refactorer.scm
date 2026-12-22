(chunk (comment) @snippet)

(chunk (variable_declaration (assignment_statement
         (expression_list
           value: [(string) (number) (identifier) (true) (false)])
         )) @snippet)

(chunk (assignment_statement
         (expression_list value: 
            (table_constructor)? @remove)
         ) @snippet (#set! body "{...}")) 

(chunk (variable_declaration (
        assignment_statement 
        ( expression_list value: (table_constructor) @remove))) @snippet
       (#set! body "{...}"))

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

(chunk (function_call) @snippet (#set! body "{...}"))
