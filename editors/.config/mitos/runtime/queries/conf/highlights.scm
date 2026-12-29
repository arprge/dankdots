; Lightweight dotfiles highlighting using the built-in bash tree-sitter parser

(comment) @comment

[
  (string)
  (raw_string)
  (ansi_c_string)
] @string

[
  "("
  ")"
  "{"
  "}"
  "["
  "]"
] @punctuation.bracket

"=" @operator

(variable_name) @variable.other.member

(command_name
  (word) @variable.other.member)

((number) @constant.numeric)

((word) @constant.numeric
  (#match? @constant.numeric "^[+-]?[0-9]+(\\.[0-9]+)?(px|pt|em|rem|ms|s|m|h|%|deg)?$"))

((word) @constant.language.boolean
  (#match? @constant.language.boolean "^(true|false|yes|no|on|off|enabled|disabled|auto|none|null|default)$"))
