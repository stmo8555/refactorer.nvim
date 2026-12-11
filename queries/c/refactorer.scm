(translation_unit (type_definition
  type: (struct_specifier)
  declarator: (type_identifier) @name
  )  @start)

(translation_unit (struct_specifier
  name: (type_identifier) @name
  )  @start)

(translation_unit (type_definition
  type: (enum_specifier)
  declarator: (type_identifier) @name
  )  @start)

(translation_unit (enum_specifier
  name: (type_identifier) @name
  )  @start)

(translation_unit 
  (declaration 
    (storage_class_specifier)? @name 
    type: (_) @name 
    declarator: (_) @name) 
   @start)

(translation_unit 
  (function_definition 
    type: (_) @name 
    declarator: (_) @name
    ) 
   @start)
