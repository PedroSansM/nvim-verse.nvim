; ===========================================================================
; Verse tree-sitter highlights
; ===========================================================================

; ---------------------------------------------------------------------------
; Comments
; ---------------------------------------------------------------------------

(line_comment) @comment @spell
(block_comment) @comment @spell
(indent_comment) @comment @spell

; ---------------------------------------------------------------------------
; Literals
; ---------------------------------------------------------------------------

(string
  ["\"" "\""] @string)
(string_fragment) @string
(escape_sequence) @string.escape
(string_template
  ["{" "}"] @punctuation.special)
(string_template
  (identifier) @variable)
(char) @string
(integer) @number
(float) @number
(logic_literal) @boolean
(path_literal) @string.special.path

; ---------------------------------------------------------------------------
; Functions and methods
; ---------------------------------------------------------------------------

; Free function declarations
(function_declaration
  name: (identifier) @function
  (#not-match? @function "^(spawn|race|sync|rush|branch|block|defer|dictate|option|loop|using|map|array|profile|not|logic|if|then|else|for|first|do|return|case)$"))

; Method / extension function declared on a receiver:
;   (Receiver: Type).MethodName(...)
(function_declaration
  name: (field_expression
    field: (identifier) @function.method
    (#set! "priority" 200)))

; Constructor-like function (has <constructor> attribute)
(function_declaration
  name: (_) @constructor
  name: (_
    attributes: (attributes
      (identifier) @_attr
      (#eq? @_attr "constructor"))))

; Function calls
(function_call
  function: (identifier) @function.call
  (#not-match? @function.call "^(if|then|else|for|first|loop|do|return|and|or|not|case|spawn|race|sync|rush|branch|block|defer|dictate|option|using|map|array|profile|logic|enum|module|class|interface|struct|tuple|type)$"))

(function_call
  function: (field_expression
    field: (identifier) @function.method.call
    (#set! "priority" 200)))

; (Obj.Method(); expr) — field_expression and argument_list as ERROR-recovery siblings
(ERROR
  (field_expression
    field: (identifier) @function.method.call)
  .
  [(argument_list) (ERROR)]
  (#set! "priority" 200))

; of: method call form: Obj.Method of: ...
(of_expression
  lhs: (field_expression
    field: (identifier) @function.method.call
    (#set! "priority" 200)))

; Struct constructor with qualified name: Module.TypeName{...}
; The macro is a field_expression — both module prefix and constructor name are @function.macro.
(macro_call
  macro: (field_expression
    target: (identifier) @function.macro
    (#set! "priority" 200)))
(macro_call
  macro: (field_expression
    field: (identifier) @function.macro
    (#set! "priority" 200)))

; Parametric types in type_hint position: awaitable(), awaitable(int), etc.
(declaration
  type_hint: (function_call
    function: (identifier) @type))

(declaration
  type_hint: (function_call
    function: (field_expression
      field: (identifier) @type)))

; Optional parametric type hint: ?castable_concrete_subtype(entity)
(declaration
  type_hint: (unary_expression
    operand: (function_call
      function: (identifier) @type
      (#set! "priority" 200))))
(declaration
  type_hint: (unary_expression
    operand: (function_call
      arguments: (argument_list
        (identifier) @type
        (#set! "priority" 200)))))

; Array-of-parametric type hint: []suspendable_closure(...), []awaitable(int), etc.
(declaration
  type_hint: (array_container
    value: (function_call
      function: (identifier) @type
      (#set! "priority" 200))))

; Array of qualified type hint: []Module.type_name
(declaration
  type_hint: (array_container
    value: (field_expression
      target: (identifier) @type
      (#set! "priority" 200))))
(declaration
  type_hint: (array_container
    value: (field_expression
      field: (identifier) @type
      (#set! "priority" 200))))

; Type arguments inside parametric type hints
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (identifier) @type)))

; Qualified type arguments inside parametric type hints: tuple(Module.type_name)
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (field_expression
        target: (identifier) @type
        (#set! "priority" 200)))))
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (field_expression
        field: (identifier) @type
        (#set! "priority" 200)))))

; where clause type parameters: Foo where T: type, U: type
; The lhs of each declaration is a type parameter name
(where_expression
  rhs: (declaration
    lhs: (identifier) @type
    (#set! "priority" 200)))
(where_expression
  rhs: (comma_separated_group
    (declaration
      lhs: (identifier) @type
      (#set! "priority" 200))))

; Type constraint declaration: T: type — where-clause type parameter
; Matches any declaration where type_hint is the Verse "type" keyword
(declaration
  lhs: (identifier) @type
  type_hint: (identifier) @_th
  (#eq? @_th "type")
  (#set! "priority" 200))

; Qualifier keywords: (local:), (public:), (private:), (internal:), etc.
(qualifier
  (identifier) @keyword
  (#set! "priority" 200))

; ---------------------------------------------------------------------------
; Variables and constants
; ---------------------------------------------------------------------------

; Inferred / typed declaration — treat PascalCase as constants, others as vars
(declaration
  (var_keyword) @keyword
  lhs: "("*
  lhs: (identifier) @variable)

; var after @decorator parsed as ERROR — still treat LHS as variable
(declaration
  (ERROR) @keyword
  lhs: (identifier) @variable)

(declaration
  lhs: "("*
  lhs: (identifier) @constant)

; Struct literal field initializer: Type. Field := Value — Field is a named field
; The dot-form macro_call is the lhs; the identifier inside its block is the field name.
(declaration
  lhs: (macro_call
    (block (identifier) @constant))
  (#set! "priority" 200))

; set expression LHS / RHS
(set_expression
  lhs: (identifier) @variable)
(set_expression
  lhs: (field_expression
    field: (identifier) @variable.member))
; rhs: field doesn't propagate through _inline_body inline rule — use child match
(set_expression
  (identifier) @variable)

; Parenthesized identifier, e.g. `= (SomeValue)` or tuple members `(A, B)`
(sequence_expression
  (identifier) @variable)

; Receiver in extension method — (Self: MyClass)
(function_declaration
  name: (field_expression
    target: (_
      (declaration
        lhs: (identifier) @variable.parameter))))

; ---------------------------------------------------------------------------
; Types
; ---------------------------------------------------------------------------

; Type hints in declarations — priority 201 beats keyword captures (200) for names like `logic`
(declaration
  type_hint: (identifier) @type
  (#set! "priority" 201))

; Parenthesized type hint: Foo : (some_type) = ...
(declaration
  type_hint: (sequence_expression
    (identifier) @type)
  (#set! "priority" 201))

; Inline `for. X : Container do Body`: the space-form `do` merges into the
; type_hint, so the loop container is the do_expression's lhs. Highlight it.
(declaration
  type_hint: (do_expression
    lhs: (identifier) @type)
  (#set! "priority" 201))
(declaration
  type_hint: (do_expression
    lhs: (field_expression
      target: (identifier) @type))
  (#set! "priority" 201))

; Anonymous parameters: :BrainrotManager.brainrot_instance (parsed as unary_expression)
(function_declaration
  (unary_expression
    operand: (identifier) @type
    (#set! "priority" 200)))
(function_declaration
  (unary_expression
    operand: (field_expression
      target: (identifier) @type
      (#set! "priority" 200))))
(function_declaration
  (unary_expression
    operand: (field_expression
      field: (identifier) @type
      (#set! "priority" 200))))

; Type hint as qualified path: Bar: Module.type_name  (depth 1)
(declaration
  type_hint: (field_expression
    target: (identifier) @type
    (#set! "priority" 200)))
(declaration
  type_hint: (field_expression
    field: (identifier) @type
    (#set! "priority" 200)))

; Type hint as doubly-qualified path: Bar: A.B.type_name  (depth 2)
; C and D in A.B.C.D are covered by depth-1 patterns above; only A and B need new patterns.
(declaration
  type_hint: (field_expression
    target: (field_expression
      target: (identifier) @type
      (#set! "priority" 200))))
(declaration
  type_hint: (field_expression
    target: (field_expression
      field: (identifier) @type
      (#set! "priority" 200))))

; Depth 3: A.B.C.D.type_name — A and B are new; C/D covered above.
(declaration
  type_hint: (field_expression
    target: (field_expression
      target: (field_expression
        target: (identifier) @type
        (#set! "priority" 200)))))
(declaration
  type_hint: (field_expression
    target: (field_expression
      target: (field_expression
        field: (identifier) @type
        (#set! "priority" 200)))))

; Depth 4: A.B.C.D.E.type_name — A and B are new; C/D/E covered above.
(declaration
  type_hint: (field_expression
    target: (field_expression
      target: (field_expression
        target: (field_expression
          target: (identifier) @type
          (#set! "priority" 200))))))
(declaration
  type_hint: (field_expression
    target: (field_expression
      target: (field_expression
        target: (field_expression
          field: (identifier) @type
          (#set! "priority" 200))))))

; Depth 5: A.B.C.D.E.F.type_name — A and B are new; C/D/E/F covered above.
(declaration
  type_hint: (field_expression
    target: (field_expression
      target: (field_expression
        target: (field_expression
          target: (field_expression
            target: (identifier) @type
            (#set! "priority" 200)))))))
(declaration
  type_hint: (field_expression
    target: (field_expression
      target: (field_expression
        target: (field_expression
          target: (field_expression
            field: (identifier) @type
            (#set! "priority" 200)))))))

; Type hint in parentheses (field query broken for paren case): Foo : (\n  bar) = ...
; Match ":" "(" identifier ")" structurally to avoid capturing lhs-in-parens
(declaration ":" "(" (identifier) @type ")")

; Return types in function declarations
(function_declaration
  ret_type: (identifier) @type)

; Parametric return types: F() : resources(resource_type)
(function_declaration
  ret_type: (function_call
    function: (identifier) @type
    (#set! "priority" 200)))
(function_declaration
  ret_type: (function_call
    arguments: (argument_list
      (identifier) @type
      (#set! "priority" 200))))

; Nested parametric types in ret_type args: tuple(A, resources(B))
(function_declaration
  ret_type: (function_call
    arguments: (argument_list
      (function_call
        function: (identifier) @type
        (#set! "priority" 200)))))
(function_declaration
  ret_type: (function_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (identifier) @type
          (#set! "priority" 200))))))

; Map key/value type annotations  [KeyType]ValueType
(map_container
  key: (identifier) @type)
(map_container
  value: (identifier) @type)

; Array element type  []ElemType
(array_container
  value: (identifier) @type)

; Optional / failure-check type  ?SomeType
(unary_expression
  operator: "?"
  operand: (identifier) @type
  (#set! "priority" 200))

; Type-check unary   :SomeType
(unary_expression
  operator: ":"
  operand: (identifier) @type
  (#set! "priority" 200))

; Built-in primitive types
; (declaration
;   type_hint: (identifier) @type.builtin
;   (#match? @type.builtin "^(void|string|int|float|logic|char|type|agent|player|creative_device|entity|component)$"))
; (function_declaration
;   ret_type: (identifier) @type.builtin
;   (#match? @type.builtin "^(void|string|int|float|logic|char|type|agent|player|creative_device|entity|component)$"))
; (map_container
;   key: (identifier) @type.builtin
;   (#match? @type.builtin "^(void|string|int|float|logic|char|type|agent|player|creative_device|entity|component)$"))
; (map_container
;   value: (identifier) @type.builtin
;   (#match? @type.builtin "^(void|string|int|float|logic|char|type|agent|player|creative_device|entity|component)$"))
; (array_container
;   value: (identifier) @type.builtin
;   (#match? @type.builtin "^(void|string|int|float|logic|char|type|agent|player|creative_device|entity|component)$"))

; ---------------------------------------------------------------------------
; Attributes  <public>, <private>, <internal>, <computes>, <transacts>, …
; ---------------------------------------------------------------------------

(at_attributes
  "@" @attribute
  (identifier) @attribute)

(at_attributes
  "@" @attribute
  (macro_call
    macro: (identifier) @attribute
    (#set! "priority" 200)))

; Type arguments in @editable_number(int), @editable_text(string), etc.
(at_attributes
  (macro_call
    arguments: (argument_list
      (identifier) @type
      (#set! "priority" 200))))

(attributes
  ["<" ">"] @attribute)

(attributes
  (identifier) @attribute)

; macro name inside attributes (e.g. scoped in <scoped{T}>)
(attributes
  (macro_call
    macro: (identifier) @attribute)
  (#set! "priority" 201))

; ---------------------------------------------------------------------------
; "is:" block-assignment keyword
; ---------------------------------------------------------------------------

(is_expression
  lhs: (identifier) @constant)
(is_expression
  (is_keyword) @keyword.operator)

; "of:" operator — same group as is:
(of_expression
  "of" @keyword.operator)
(of_expression
  lhs: (identifier) @function.call)

; "at" array-access operator: Array at index
(at_expression
  "at" @keyword.operator)
(at_expression
  lhs: (identifier) @variable)
(at_expression
  rhs: (identifier) @variable)

; ---------------------------------------------------------------------------
; Type/class definition keywords — used as the RHS of := declarations
; ---------------------------------------------------------------------------

; class, enum, interface, module, struct, tuple, type  (as macro names in := rhs)
(declaration
  lhs: "("*
  lhs: (identifier) @type
  rhs: (macro_call
    macro: (identifier) @_kw
    (#match? @_kw "^(class|enum|interface|module|struct|tuple|type)$")))

(declaration
  rhs: (macro_call
    macro: (identifier) @keyword
    (#match? @keyword "^(class|enum|interface|module|struct|tuple|type)$")))

; Supertype / interface list in arguments — class(MySupertype)
(declaration
  rhs: (macro_call
    macro: (identifier) @_kw
    (#match? @_kw "^(class|enum|interface|struct)$")
    arguments: (argument_list
      (identifier) @type)))

; Enum member declarations — bare identifiers in the body of enum:
(macro_call
  macro: (identifier) @_kw
  (#eq? @_kw "enum")
  (block
    (identifier) @constant))

; Bare expression-statement identifiers in do/then/else/block/option/defer/dictate/array bodies
(macro_call
  macro: (identifier) @_macro
  (#match? @_macro "^(do|then|else|block|option|defer|dictate|array)$")
  (block
    (identifier) @variable))

; return <identifier>
(return_expression
  (identifier) @variable)

; for Index->Item : Array — index is LHS, bound name is RHS
(thin_arrow_expression
  lhs: (identifier) @constant)
(thin_arrow_expression
  rhs: (identifier) @constant)

; General range upper/lower bound: 0..Max, 0..Max-1, Min..Max etc.
(range_expression rhs: (identifier) @variable)
(range_expression lhs: (identifier) @variable)

; for: FloorIndex := 0..LastFloorIndex — upper bound of range is a variable
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (range_expression
      rhs: (identifier) @variable)))
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (range_expression
      lhs: (range_expression
        rhs: (identifier) @variable))))

; for: Item : Collection — collection is a variable, not a type
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (declaration
      type_hint: (identifier) @variable)))

; for: Index->Item : Collection — collection in thin-arrow form
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (thin_arrow_expression
      rhs: (declaration
        type_hint: (identifier) @variable
        (#set! "priority" 300)))))
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (thin_arrow_expression
      rhs: (declaration
        type_hint: (field_expression
          target: (identifier) @variable
          (#set! "priority" 300))))))
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (thin_arrow_expression
      rhs: (declaration
        type_hint: (field_expression
          field: (identifier) @variable.member
          (#set! "priority" 300))))))

; for: Item : Module.Collection — qualified collection, neither part is a type
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (declaration
      type_hint: (field_expression
        target: (identifier) @variable
        (#set! "priority" 300)))))
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (declaration
      type_hint: (field_expression
        field: (identifier) @variable.member
        (#set! "priority" 300)))))

; for: Item : A.B.C — deeper qualified collection path, still variables
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (declaration
      type_hint: (field_expression
        target: (field_expression
          target: (identifier) @variable
          (#set! "priority" 300))))))
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (declaration
      type_hint: (field_expression
        target: (field_expression
          field: (identifier) @variable.member
          (#set! "priority" 300))))))
(macro_call
  macro: (identifier) @_for
  (#match? @_for "^(for|first)$")
  (block
    (declaration
      type_hint: (field_expression
        field: (identifier) @variable.member
        (#set! "priority" 300)))))

; Names imported in using { Name } or using { Name.Sub } (non-field_expression case)
(macro_call
  macro: (identifier) @_using
  (#eq? @_using "using")
  (block (identifier) @type))

; ---------------------------------------------------------------------------
; ERROR recovery — loose tokens when the root ERROR wraps the whole file
; ---------------------------------------------------------------------------

; for: / do: blocks collapse in ERROR context: the for: block becomes empty
; and the binding declaration (SlotItem : SomeCollection) ends up as a sibling
; in the parent block. The type_hint identifier fires @type from the generic
; rule. Override with @variable when the type_hint starts with an uppercase
; letter AND the declaration has no rhs — in Verse, for-loop bindings have no
; rhs, while variable declarations with PascalCase types always have one.
(block
  (declaration
    lhs: _
    type_hint: (identifier) @variable
    !rhs
    (#match? @variable "^[A-Z]")
    (#set! "priority" 250)))

; Uppercase container in inline `for. X : Container do Body` (do merged into type_hint).
(declaration
  type_hint: (do_expression
    lhs: (identifier) @variable
    (#match? @variable "^[A-Z]")
    (#set! "priority" 250)))
(declaration
  type_hint: (do_expression
    lhs: (field_expression
      target: (identifier) @variable
      (#match? @variable "^[A-Z]")
      (#set! "priority" 250))))

; for: multi-binding in ERROR node context (where declarations land inside an ERROR node,
; not a block). Pattern 1: first binding — immediately after empty for: block.
; Pattern 2: last binding — immediately before do: macro_call.
; Each has an (identifier) variant and a (field_expression) variant for qualified collections.
(ERROR
  (macro_call
    macro: (identifier) @_for
    (#match? @_for "^(for|first)$")
    (block))
  .
  (declaration
    type_hint: (identifier) @variable
    (#set! "priority" 300)))
(ERROR
  (macro_call
    macro: (identifier) @_for
    (#match? @_for "^(for|first)$")
    (block))
  .
  (declaration
    type_hint: (field_expression
      target: (identifier) @variable
      (#set! "priority" 300))))
(ERROR
  (macro_call
    macro: (identifier) @_for
    (#match? @_for "^(for|first)$")
    (block))
  .
  (declaration
    type_hint: (field_expression
      field: (identifier) @variable.member
      (#set! "priority" 300))))
(ERROR
  (declaration
    type_hint: (identifier) @variable
    (#set! "priority" 300))
  .
  (macro_call
    macro: (identifier) @_do
    (#eq? @_do "do")))
(ERROR
  (declaration
    type_hint: (field_expression
      target: (identifier) @variable
      (#set! "priority" 300)))
  .
  (macro_call
    macro: (identifier) @_do
    (#eq? @_do "do")))
(ERROR
  (declaration
    type_hint: (field_expression
      field: (identifier) @variable.member
      (#set! "priority" 300)))
  .
  (macro_call
    macro: (identifier) @_do
    (#eq? @_do "do")))

; "Name<attrs> := class/module/etc." inside root ERROR (no anchors — attributes may intervene)
(ERROR
  (identifier) @type
  .
  (attributes)
  .
  ":="
  .
  (identifier) @keyword
  (#match? @keyword "^(module|class|enum|interface|struct|tuple|type)$")
  (#set! "priority" 200))
; Without attributes
(ERROR
  (identifier) @type
  .
  ":="
  .
  (identifier) @keyword
  (#match? @keyword "^(module|class|enum|interface|struct|tuple|type)$")
  (#set! "priority" 200))

; case (State): in ERROR context — bare case identifier + argument_list sibling.
; Override any spurious @type with @variable at higher priority.
(ERROR
  (identifier) @_case
  .
  (argument_list
    (identifier) @variable
    (#set! "priority" 300))
  (#eq? @_case "case"))

; class(plugin) in ERROR context: class/enum/interface/struct identifier followed by argument_list
(ERROR
  (identifier) @_kw
  (#match? @_kw "^(class|enum|interface|struct)$")
  (argument_list
    (identifier) @type
    (#set! "priority" 200)))

; Function name inside ERROR: identifier immediately followed by attributes then "("
(ERROR
  (identifier) @function
  (attributes)
  "(")

; void as a standalone return type token inside ERROR
; (ERROR
;   ":"
;   (identifier) @type.builtin
;   (#eq? @type.builtin "void")
;   "=")

; Any identifier that IS a type-defining keyword, regardless of context
((identifier) @keyword
  (#match? @keyword "^(module|class|enum|interface|struct|tuple|type)$"))

; Any identifier that IS a macro keyword, regardless of context (fires in ERROR recovery
; where the macro_call wrapper is absent; overridden by specific macro_call patterns below)
((identifier) @keyword
  (#match? @keyword "^(spawn|race|sync|rush|branch|block|defer|dictate|option|loop|using|map|array|profile|not|logic)$")
  (#set! "priority" 200))
((identifier) @keyword.conditional
  (#match? @keyword.conditional "^(if|then|else|case)$")
  (#set! "priority" 200))
((identifier) @keyword.repeat
  (#match? @keyword.repeat "^(for|first|loop|do)$")
  (#set! "priority" 200))
; Same patterns for when the keyword is an ERROR leaf node (e.g. `then Expr` without dot)
((ERROR) @keyword
  (#match? @keyword "^(spawn|race|sync|rush|branch|block|defer|dictate|option|loop|using|map|array|profile|not|logic)$")
  (#set! "priority" 200))
((ERROR) @keyword.conditional
  (#match? @keyword.conditional "^(if|then|else|case)$")
  (#set! "priority" 200))
((ERROR) @keyword.repeat
  (#match? @keyword.repeat "^(for|first|loop|do)$")
  (#set! "priority" 200))

; ---------------------------------------------------------------------------
; Macro keywords
; ---------------------------------------------------------------------------

; Concurrency / flow control macros
(macro_call
  macro: (identifier) @keyword
  (#match? @keyword "^\\s*(spawn|race|sync|rush|branch|block|defer|dictate|option|loop|using|map|array|profile|not|logic)$"))

; Conditional macros
(macro_call
  macro: (identifier) @keyword.conditional
  (#match? @keyword.conditional "^(if|then|else|case)$"))
(else_keyword) @keyword.conditional

; Bare identifier as the `else` branch value: `else GiantCandidates`
(else_expression
  (identifier) @variable)

; Inline "then" operator: if. cond then expr — 'then' is a binary operator token
(binary_expression
  operator: "then" @keyword.conditional
  (#set! "priority" 200))
; Inline "else" operator: ... then expr else expr — else_keyword used as binary operator
(binary_expression
  operator: (else_keyword) @keyword.conditional
  (#set! "priority" 200))

; Inline else without dot/block: "else Print("F")" in error-recovery context.
; else_keyword is a sibling of a bare identifier inside an ERROR node.
; Treat the immediately-following identifier as a function call.
(ERROR
  (else_keyword)
  .
  (identifier) @function.call
  (#set! "priority" 200))

; Loop macros
(macro_call
  macro: (identifier) @keyword.repeat
  (#match? @keyword.repeat "^(for|first|loop|do)$"))

; Inline "do" operator: for. Iter do Body
(do_keyword) @keyword.repeat

; Any remaining macro call gets function.macro treatment (excludes keyword macros)
(macro_call
  macro: (identifier) @function.macro
  (#not-match? @function.macro "^\\s*(spawn|race|sync|rush|branch|block|defer|dictate|option|loop|using|map|array|profile|not|logic|if|then|else|case|for|first|do|return|enum|module|class|interface|struct|tuple|type|scoped)$"))

; The ':' in indent-block macro calls.
; The external "macro:" token is zero-length at the position after ':'; use
; #offset! per category so the ':' inherits the same highlight as the macro name.
(macro_call
  macro: (identifier) @_kk
  (block "macro:" @keyword)
  (#match? @_kk "^\\s*(spawn|race|sync|rush|branch|block|defer|dictate|option|loop|using|map|array|profile|not|logic)$")
  (#offset! @keyword 0 -1 0 0))
(macro_call
  macro: (identifier) @_kc
  (block "macro:" @keyword.conditional)
  (#match? @_kc "^\\s*(if|then|else|case)$")
  (#offset! @keyword.conditional 0 -1 0 0))
(macro_call
  macro: (identifier) @_kr
  (block "macro:" @keyword.repeat)
  (#match? @_kr "^\\s*(for|first|loop|do)$")
  (#offset! @keyword.repeat 0 -1 0 0))

; ---------------------------------------------------------------------------
; Statement keywords
; ---------------------------------------------------------------------------

[
  "set"
  "return"
  (continue_expression)
  (break_expression)
  (var_keyword)
] @keyword

; ---------------------------------------------------------------------------
; Operators
; ---------------------------------------------------------------------------

; Arithmetic / comparison / logic
(binary_expression
  operator: _ @operator)

(set_expression
  operator: _ @operator)

(unary_expression
  operator: _ @operator)

[
  "->"
  "=>"
  ".."
  "to"
  "where"
  ":"
  ":="
  "="
] @operator

; and/or/not/of override @operator — must come AFTER the operator patterns
[
  "and"
  "or"
  "not"
  "of"
] @keyword.operator

; ---------------------------------------------------------------------------
; Punctuation
; ---------------------------------------------------------------------------

[
  "{"
  "}"
  "("
  ")"
  "["
  "]"
  ":)"
] @punctuation.bracket

[
  ";"
  ","
  "."
  ". "
] @punctuation.delimiter

; ---------------------------------------------------------------------------
; Field access
; ---------------------------------------------------------------------------

(field_expression
  target: (identifier) @variable)
(field_expression
  field: (identifier) @variable.member)

; RHS bare identifiers (binary/unary exprs, plain args, etc.)
(binary_expression (identifier) @variable)
(do_expression rhs: (identifier) @variable)
; case arm result: Value => Identifier
(fat_arrow_expression rhs: (identifier) @variable)
(unary_expression operand: (identifier) @variable)
(postfix_expression operand: (identifier) @variable)
(postfix_expression operator: "?" @operator)
(argument_list (identifier) @variable)
(argument_list (comma_separated_group (identifier) @variable))
(comma_separated_group (identifier) @variable)
(named_argument "?" @operator)
(named_argument (identifier) @variable)
; Named argument name overrides @variable above
(named_argument
  name: (identifier) @variable.parameter)

(declaration rhs: (identifier) @variable)

; Bare identifier returned by an inline function: GetTitle() : message = MsgTitle
(function_declaration
  ["=" ":="]
  . (identifier) @variable)

; Bare identifier as expression-statement directly in a block (e.g. option result)
(block (identifier) @variable)



; Optional type hint override: Foo : ?type — must come after @variable patterns
(declaration
  type_hint: (unary_expression
    operand: (identifier) @type
    (#set! "priority" 200)))

; Optional qualified type hint: Foo : ?Module.type_name
(declaration
  type_hint: (unary_expression
    operand: (field_expression
      target: (identifier) @type
      (#set! "priority" 200))))
(declaration
  type_hint: (unary_expression
    operand: (field_expression
      field: (identifier) @type
      (#set! "priority" 200))))

; Optional doubly-qualified type hint: Foo : ?A.B.type_name
(declaration
  type_hint: (unary_expression
    operand: (field_expression
      target: (field_expression
        target: (identifier) @type
        (#set! "priority" 200)))))
(declaration
  type_hint: (unary_expression
    operand: (field_expression
      target: (field_expression
        field: (identifier) @type
        (#set! "priority" 200)))))

; Optional return type: F() : ?type
(function_declaration
  ret_type: (unary_expression
    operand: (identifier) @type
    (#set! "priority" 200)))

; Type arguments inside parametric type hints — overrides @variable above
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (identifier) @type
      (#set! "priority" 200))))

; Nested type args: event(tuple(T, U)) — depth-2 function_call inside type_hint
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (identifier) @type
          (#set! "priority" 200))))))

; Depth-2 function name inside type_hint: event(signalable(...))
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (function_call
        function: (identifier) @type
        (#set! "priority" 200)))))

; Depth-3 function name inside type_hint: event(tuple(...signalable(...)))
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (function_call
            function: (identifier) @type
            (#set! "priority" 200)))))))

; Depth-3 identifier args inside type_hint: event(tuple(signalable(T)))
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (function_call
            arguments: (argument_list
              (identifier) @type
              (#set! "priority" 200))))))))

; Depth-4 function name inside type_hint: event(tuple(...signalable(tuple())))
(declaration
  type_hint: (function_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (function_call
            arguments: (argument_list
              (function_call
                function: (identifier) @type
                (#set! "priority" 200)))))))))

; Type constructor rhs: X := event(tuple(T, U)){} — any parametric type call
(declaration
  rhs: (block
    (macro_call
      arguments: (argument_list
        (function_call
          arguments: (argument_list
            (identifier) @type
            (#set! "priority" 200)))))))
(declaration
  rhs: (block
    (macro_call
      arguments: (argument_list
        (function_call
          arguments: (argument_list
            (field_expression
              target: (identifier) @type
              (#set! "priority" 200))))))))
(declaration
  rhs: (block
    (macro_call
      arguments: (argument_list
        (function_call
          arguments: (argument_list
            (field_expression
              field: (identifier) @type
              (#set! "priority" 200))))))))

; Type constructor directly on rhs (no wrapping block): X : event(T) = event(T){}
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (identifier) @type
      (#set! "priority" 200))))
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (field_expression
        target: (identifier) @type
        (#set! "priority" 200)))))
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (field_expression
        field: (identifier) @type
        (#set! "priority" 200)))))
; Optional type in rhs macro_call args: event(?Module.type_name){}
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (unary_expression
        operand: (identifier) @type
        (#set! "priority" 200)))))
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (unary_expression
        operand: (field_expression
          target: (identifier) @type
          (#set! "priority" 200))))))
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (unary_expression
        operand: (field_expression
          field: (identifier) @type
          (#set! "priority" 200))))))
; Depth-2 function name in rhs macro_call: event(signalable(...)){ }
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (function_call
        function: (identifier) @type
        (#set! "priority" 200)))))
; Depth-2 identifier args in rhs macro_call: event(tuple(T, U)){}
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (identifier) @type
          (#set! "priority" 200))))))
; Depth-3 function name in rhs macro_call: event(tuple(...signalable(...))){}
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (function_call
            function: (identifier) @type
            (#set! "priority" 200)))))))
; Depth-3 identifier args in rhs macro_call: event(tuple(signalable(T))){}
(declaration
  rhs: (macro_call
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (function_call
            arguments: (argument_list
              (identifier) @type
              (#set! "priority" 200))))))))

; Standalone type constructor call: event(tuple(T, U)){} parsed outside rhs block
; (occurs in error-recovery context where the rhs block ends up empty)
(macro_call
  macro: (identifier) @_m
  (#match? @_m "^(event|option|array|map)$")
  arguments: (argument_list
    (function_call
      arguments: (argument_list
        (identifier) @type
        (#set! "priority" 200)))))
(macro_call
  macro: (identifier) @_m
  (#match? @_m "^(event|option|array|map)$")
  arguments: (argument_list
    (function_call
      function: (identifier) @type
      (#set! "priority" 200))))
(macro_call
  macro: (identifier) @_m
  (#match? @_m "^(event|option|array|map)$")
  arguments: (argument_list
    (function_call
      arguments: (argument_list
        (function_call
          function: (identifier) @type
          (#set! "priority" 200))))))
(macro_call
  macro: (identifier) @_m
  (#match? @_m "^(event|option|array|map)$")
  arguments: (argument_list
    (function_call
      arguments: (argument_list
        (field_expression
          target: (identifier) @type
          (#set! "priority" 200))))))
(macro_call
  macro: (identifier) @_m
  (#match? @_m "^(event|option|array|map)$")
  arguments: (argument_list
    (function_call
      arguments: (argument_list
        (field_expression
          field: (identifier) @type
          (#set! "priority" 200))))))

; Type arguments inside array-of-tuple type hints: []tuple(A, B)
(declaration
  type_hint: (array_container
    value: (function_call
      arguments: (argument_list
        (identifier) @type
        (#set! "priority" 200)))))

; RHS identifier on next line: Foo :=\n    Bar  (parsed as rhs: block (identifier))
(declaration
  rhs: (block
    (identifier) @variable))

; Class member declared as: SomeMacro. MemberName := value
; Parsed as: declaration lhs:(macro_call (block (identifier)))
(declaration
  lhs: (macro_call
    (block
      (identifier) @variable)))

; Supertype / interface in class(MySupertype) — must be LAST to override @variable
(declaration
  rhs: (macro_call
    macro: (identifier) @_kw
    (#match? @_kw "^(class|enum|interface|struct)$")
    arguments: (argument_list
      (identifier) @type
      (#set! "priority" 200))))

; Parametric supertype: class(awaitable(T)), class(suspendable_closure(T)), etc.
(declaration
  rhs: (macro_call
    macro: (identifier) @_kw
    (#match? @_kw "^(class|enum|interface|struct)$")
    arguments: (argument_list
      (function_call
        function: (identifier) @type
        (#set! "priority" 200)))))
(declaration
  rhs: (macro_call
    macro: (identifier) @_kw
    (#match? @_kw "^(class|enum|interface|struct)$")
    arguments: (argument_list
      (function_call
        arguments: (argument_list
          (identifier) @type
          (#set! "priority" 200))))))

; Type alias with tuple rhs: Foo<public> := tuple(A, B)
; tuple is a language keyword, so matching on it is appropriate
(declaration
  lhs: (identifier) @type
  rhs: (function_call
    function: (identifier) @_fn
    (#eq? @_fn "tuple"))
  (#set! "priority" 200))
(declaration
  rhs: (function_call
    function: (identifier) @_fn
    (#eq? @_fn "tuple")
    arguments: (argument_list
      (identifier) @type))
  (#set! "priority" 200))

; Same but indented block form: Foo :=\n    tuple(A, B)
(declaration
  lhs: (identifier) @type
  rhs: (block
    (function_call
      function: (identifier) @_fn
      (#eq? @_fn "tuple")))
  (#set! "priority" 200))
(declaration
  rhs: (block
    (function_call
      function: (identifier) @_fn
      (#eq? @_fn "tuple")
      arguments: (argument_list
        (identifier) @type)))
  (#set! "priority" 200))

; Parametric class declaration: resources<public>(resource_type: type) := class:
; The function_call on lhs is the class name + type params
(declaration
  lhs: (function_call
    function: (identifier) @type
    (#set! "priority" 200))
  rhs: (macro_call
    macro: (identifier) @_kw
    (#match? @_kw "^(class|enum|interface|struct)$")))

; Type parameters in parametric class: (resource_type: type) — lhs is a type param name
(declaration
  lhs: (function_call
    arguments: (argument_list
      (declaration
        lhs: (identifier) @type
        (#set! "priority" 200))))
  rhs: (macro_call
    macro: (identifier) @_kw
    (#match? @_kw "^(class|enum|interface|struct)$")))

; Type alias declaration: closure<public>() := closure(tuple(), void)
; When lhs is a function_call, the whole declaration is a type alias
(declaration
  lhs: (function_call
    function: (identifier) @type
    (#set! "priority" 200))
  rhs: (function_call))
(declaration
  lhs: (function_call)
  rhs: (function_call
    function: (identifier) @type
    (#set! "priority" 200)))
(declaration
  lhs: (function_call)
  rhs: (function_call
    arguments: (argument_list
      (identifier) @type
      (#set! "priority" 200))))
