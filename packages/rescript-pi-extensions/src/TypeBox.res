// Tasks 3.1–3.2: TypeBox schema bindings
// Binds @sinclair/typebox Type constructors used in tool parameter definitions.

type schema

// Primitive constructors
@module("@sinclair/typebox") @scope("Type")
external string: unit => schema = "String"

@module("@sinclair/typebox") @scope("Type")
external number: unit => schema = "Number"

@module("@sinclair/typebox") @scope("Type")
external boolean: unit => schema = "Boolean"

@module("@sinclair/typebox") @scope("Type")
external integer: unit => schema = "Integer"

// Composite constructors
@module("@sinclair/typebox") @scope("Type")
external object: Dict.t<schema> => schema = "Object"

@module("@sinclair/typebox") @scope("Type")
external array: schema => schema = "Array"

@module("@sinclair/typebox") @scope("Type")
external optional: schema => schema = "Optional"

@module("@sinclair/typebox") @scope("Type")
external literal: string => schema = "Literal"

@module("@sinclair/typebox") @scope("Type")
external literalInt: int => schema = "Literal"

@module("@sinclair/typebox") @scope("Type")
external literalFloat: float => schema = "Literal"

@module("@sinclair/typebox") @scope("Type")
external literalBool: bool => schema = "Literal"

@module("@sinclair/typebox") @scope("Type")
external union: array<schema> => schema = "Union"
