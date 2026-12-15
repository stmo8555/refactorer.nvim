(chunk (function_declaration
    name: (identifier)
    parameters: (parameters)
    body: (_) @remove) @snippet 
       (#set! body "{...}")
       (#set! remove_line_with_prefix "--"))
(chunk local_declaration: (variable_declaration) @snippet )
