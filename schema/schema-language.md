_This is a draft page filled as we go with the language implementation. The
ultimate source of truth for the syntax is `schema.bnf`._

# Overview
Epigraph schema files have an `.epigraph` extension and consist of a namespace
declaration followed by imports followed by type and resource declarations.

# Nomenclature
In the following sections angle brackets will be used for
[non-terminal](https://en.wikipedia.org/wiki/Terminal_and_nonterminal_symbols#Nonterminal_symbols)
parts of the syntax, with optional parts followed by a question mark, for example: 

```
list[< value type>] <type name> <extends clause>?
```

# General syntax

Schema file consists of:
* Mandatory [namespace declaration](#namespace-declaration)
* A list of [imports](#imports)
* Arbitrary number of (type declarations)[#type-declarations], 
  [stand-alone named projections](#stand-alone-projections) and [resource declaraions](#resource-declarations)

General points
* Schema is case-sensitive
* White spaces have no semantics
* Most of the commas are optional, for instance between field or parameter declarations
* C++ style single and multi-line comments are supported


# Namespace declaration
Namespace declaration is mandatory and consists of a `namespace` keyword
followed by a fully-qualified namespace. Fully-qualified namespace is a list of
dot-separated namespace names forming a hierarchy, similar to Java packages.
Namespace names must be lower-cased.

Namespaces are used to organize types and resources into logical groups. They
may also be translated by the code generators into appropriate language
constructs such as packages.

# Imports
There are two kinds of imports: namespace imports and single type imports.

Single type import makes one single type from another package available:
```
import foo.bar.Baz

record R {
  myField: Baz
}
```
Importing types with the same short name from different namespaces is not
allowed:
```
import foo.bar.Baz
import qux.Baz // clash!
```

Namespace import brings given namespace into the scope, so that namespace prefix
can be omitted, except for the last segment:
```
import foo.bar

record R {
  myField: bar.Baz
}
```
Importing namespaces with the same last segment is not allowed:
```
import foo.bar
import qux.bar // clash!
```

## Standard imports
The following imports are always implicitly present:
```
import epigraph.String
import epigraph.Integer
import epigraph.Long
import epigraph.Double
import epigraph.Boolean
```

## Resolution sequence
Type references are resolved in the following order:

1. Using explicit imports
1. Using implicit (standard) imports
1. Types from the same (current) namespace

See [References implementation](References-implementation) for more technical details.

# Keywords

Here's a full list of reserved keywords that can't be used as type names, field names, parameter
names etc. 

`CREATE`
`CUSTOM`
`DELETE`
`GET`
`POST`
`PUT`
`READ`
`UPDATE`
`abstract`
`boolean`
`default`
`deleteProjection`
`double`
`enum`
`extends`
`forbidden`
`import`
`inputProjection`
`inputType`
`integer`
`integer`
`list`
`long`
`map`
`meta`
`method`
`namespace`
`outputProjection`
`outputType`
`override`
`path`
`projection`
`record`
`required`
`resource`
`string`
`supplement`
`supplements`
`transformer`
`vartype`
`with`

# Annotations

Annotations are pieces of data attached to various schema parts: types, fields, operations etc. Annotations
are identified by their types. Any schema type can act as an annotation. General syntax is:
```
@<type reference> <data expression>
```
Where [type reference](#type-reference) is annotation type reference and [data expression](schema-data) is annotation
value. Only one annotation of any given type can be attached to any schema part.

`epigraph.annotations` namespace contains a few built-in annotations such as `Doc` and `Deprecated`.

Annotation value is optional, type-specific default will be substituted if it's missing:
- empty object for records/maps/lists
- `true` for booleans
- zero for numeric types
- empty string for strings

Examples:
```
record UserRecord {
  @Doc "User data"
  
  name: Name
  firstName: String {
    @Deprecated { message: "use `name` instead", since: "1.3", replaceWith: "name" }
  }
  lastName: String { @Deprecated /* go figure why */ }
}
```

# Type Declarations

Type declarations allow to define new custom named types. Custom type can be one of the following supported *kinds*:
- entity
- record
- map
- list
- primitive
- enum (*unimiplemented as of writing*)

Further definitions will be using a few building blocks:

#### Type name
Type name is either a
- string that starts with an upper case letter, only contains letters or digits and is not one of the [keywords](#keywords)
- or an arbitrary string of any characters except backticks, enclosed in backticks

Keep in mind that codegens may not be happy if you go too creative with the latter case.
 
#### Type reference
Type reference is a [type name](#type-name) that can be [resolved](#resolution-sequence), for instance
`String` or `foo.bar.Baz`

#### Value type
Value type is an entity [type reference](#type-reference) or [model value type](#model-value-type).
It describes a field, map entry or a list element type: it can be a either a type
reference, or an inline anonymous map or list declaration. 

#### Model value type
Model value type is a model [type reference](#type-reference) or an [anonymous map](#anonymous-map) or an 
[anonymous list](#anonymous-list).
It is a subset of a [value type](#value-type) that can't
resolve to an entity type and is used for entity tags. This is important because entity types can't act as
each others entity models.

#### Anonymous list 
Is an inline list declaration without a name. Syntax is
```
list[<value type>]
```
Examples:
```
list[String]
list[some.Type]
list[list[list[Boolean]]]
```

#### Anonymous map
Is an inline map declaration without a name. Syntax is
```
map[<model value type>, <value type>]
```
Notable limitation here is that only model types can act as map keys, entity types are not allowed. Keys are also 
disallowed to have [metadata](#metadata) associated with them.

Examples:
```
map[String, String]
map[some.UserId, some.UserRecord]
```


## Entity Type
Entity types describe entities that may have multiple representations, or models. Models are identified
by unique named tags and their values are [model value types](#model-value-type). This means that entity
types can't act as other entity models.

Entity type declaration syntax:
```
entity <type name> <extends>? <supplements>? <meta>? <body>?
```
Where `extends` is [extends clause](#extends-clause), `supplements` is [supplements clause](#supplements clause), 
`meta` is [metadata clause](#metadata).
Optional body is a list of [annotations](#annotations) and tag declarations enclosed in curly braces.

Tag declaration syntax:
```
<override>? <tag name>: <model value type> <tag body>?
```
*tag name* obeys same rules as [type name](#type-name), but must start with a lower-case letter.

Optional tag body is a list of [annotations](#annotations) enclosed in curly braces.

Examples:
```
entity Creature

entity Person extends Creature {
  @Doc "Person entity type"
  id: PersonId
}

entity User extends Person {
  override id: UserId { @Doc "User ID" }
}
```

Entity type inherits all the tags from it's parents and there should be no type conflicts between them. 
Type of the overriding tag must be a sub-type of the overriden tag (or be the same type).
Annotations on overriding tags hide annotations coming from overriden tags.

`override` modifier is optional, but a tag **must** override some other tag if it is present.

## Primitive

Primitive declaration syntax
```
<primitive kind> <type name> <extends>? <supplements>? <meta>? <body>?
```
Where `extends` is [extends clause](#extends-clause), `supplements` is [supplements clause](#supplements clause), 
`meta` is [metadata clause](#metadata).

`primitive kind` is one of `string`, `long`, `integer`, `boolean`, `double`.

Optional body is a list of annotations in curly braces.

Primitive types can only inherit other primitive types of the same *pimitive kind*, i.e a `long` can only extend
another `long` and can't extend a `double`.

Examples:
```
long PersonId
long UserId extends PersonId { @Doc "User ID" }
```

## Record
Record type declaration syntax:
```
record <type name> <extends>? <supplements>? <meta>? <body>?
```
Where `extends` is [extends clause](#extends-clause), `supplements` is [supplements clause](#supplements clause), 
`meta` is [metadata clause](#metadata).
Optional body is a list of [annotations](#annotations) and field declarations enclosed in curly braces.

Field declaration syntax:
```
<override>? <field name>: <value type> <field body>?
```
*field name* obeys same rules as [type name](#type-name), but must start with a lower-case letter.

Optional field body is a list of [annotations](#annotations) enclosed in curly braces.

Examples:
```
record PersonRecord {
  @Doc "Person record type"
  id: PersonId
  name: String
}

record UserRecord extends PersonRecord {
  override id: UserId
  profile: Url { @Doc "User profile URL" }
}
```

Record type inherits all the fields from it's parents and there should be no type conflicts between them. 
Type of the overriding field must be a sub-type of the overriden field (or be the same type).
Annotations on overriding fields hide annotations coming from overriden fields.

`override` modifier is optional, but a tag **must** override some other tag if it is present.

## Map
Syntax:
```
map[<model value type>, <value type>] <type name> <extends>? <supplements>? <meta>? <body>?
```
Where `extends` is [extends clause](#extends-clause), `supplements` is [supplements clause](#supplements clause), 
`meta` is [metadata clause](#metadata).
Optional body is a list of [annotations](#annotations) enclosed in curly braces.

Limitations:
- only model types can act as map keys, entity types not allowed
- map keys may not have [metadata](#metadata) associated with them
- maps can only inherit maps with the same key/value types

Examples:
```
map[UserId, UserRecord] UserMap meta Pagination {
  @Doc "Users map"
}
```

## List
Syntax:
```
list[<value type>] <type name> <extends>? <supplements>? <meta>? <body>?
```
Where `extends` is [extends clause](#extends-clause), `supplements` is [supplements clause](#supplements clause), 
`meta` is [metadata clause](#metadata).
Optional body is a list of [annotations](#annotations) enclosed in curly braces.

Lists can only inherit lists with the same element types.

Examples:
```
list[User] UsersList Pagination { @Doc "Users list" }
```

## Inheritance
Most of custom types support inheritance. Common limitation is that only type of the same *kind* may be inherited,
for instance a record can extend another record but can't extend a primitive. Specific kinds impose their own
additional constraints which are discussed in corresponding sections.

Multiple inheritance is supported. Circular inheritance is not allowed. Linearization algorithm
similar to Scala [trait linearization](https://www.trivento.io/trait-linearization/) is used to flatten
out inheritance hierarchies and resolve diamond problem.

Inheritance relationship can be initiated by both child side (using `extends` clause) and parent side
(using `supplements` clause). It can also be declared using standalone `supplement` statement. This means that
in addition to traditional way of defining subtypes, it is also possible to *inject* supertypes into already
existing types.
<!-- not sure this is needed, kind of obvious
More formally, type `A` inherits type `B` if they are of the same kind and one of the following
is true:
- `A` extends `B`
- `B` supplements `A`
- `A` inherits `T`, and `T` inherits `B` (transitivity)
-->
Any [annotations](#annotations) specified for child types hide annotations of the same type coming from parent types.

#### Extends clause
Extends clause provides a list of types that are inherited by a given type. Every list element is a
[type reference](#type-reference) of the same *kind*.
Examples:
```
extends String
extends foo.Bar, bar.Baz
```

#### Supplements clause
Supplements clause specifies a list of type that will inherit a given type. Every list element is a
[type reference](#type-reference) of the same *kind*.
Examples:
```
supplements some.UserRecord, some.other.PersonRecord
```

#### Supplement statement
Supplement statement allows to establish inheritance between types defined somewhere else. General syntax is
```
supplement <comma-separated list of type references> with <type reference>
```
For example
```
supplement some.UserRecord with twitter.WithTwitterAccount
```

## Metadata
All custom named names can have metadata type associated with them using `meta <type reference>` clause. This allows
actual data to have optional metadata associated with it at run time. Usual use case is passing pagination information
such as cursors around.

Some limitations: metadata types can only be model types (no entity types) and it must be *compatible* with parent
types metadata. "Compatible" means that metadata types should form a hierarchy and our meta type should be
at the bottom of it, i.e. be more specific than any of the parents.

# Projections
Projections act as stencils on types limiting them to specific shapes. For every type kind there exists a projection
kind, meaning there are [entity projections](#entity-projection) and [model projections](#model-projection).
Model projection is either a record, a map, a list or a primitive projection.

Projections always apply to some types which are either explicitly specified, as in
[stand-alone projections](#stand-alone-projections), or follow from the context, for instance from a field or
list element type.


### Entity projection
Entity projection applies to an [entity type](#entity-type) and contains a list of tags with their model projections.
Syntax is:
```
:( <tags> )
```
Where `<tags>` is a list of tag projections separated by optional commas. Tag projection is a tag name
followed by model projection, corresponding to tag model. For example:
```
:( id, `record` /* record projection goes here */ )
```
`id` is a primitive, so no further projection is specified. `record` is a keyword, so it has to be escaped.

There's a simplified version if only one tag is needed: `:<tag projection>`, which allows to skip parenthesis. Example:
```
:`record` /* record projection here */
```

*TODO*: entity projections should have [body blocks](#projection-body-block) similar to model projections.
This is currently missing from the framework.

### Model projection
Model projection is one of [record projection](#record-projection), [map projection](#map-projectin),
[list projection](#list-projection) or [primitive projection](#primitive-projection). Each of them can be followed
by a [body block](#projection-body-block) which contains projection properties. 

### Record projection
Record projection is a list of field projections in parenthesis. Field projection is a field name followed by
entity or model projection, corresponding to field type.

Example:
```
( id, firstName, lastName )
```

### Map projection
Map projection syntax is
```
[ <key> ] ( <value projection> )
```
Braces around `value projection` are optional and are sometimes needed for clarity.

`<key>` is a list of key specifications separated by optional commas. Each element is one of:
* `required`, meaning that map keys are required and must be provided in the request
* `forbidden`, meaning that map keys must not be explicitly specified in the request
* [annotation](#annotations)
* [parameter](#parameters)
* key projection, specified using `projection` keyword followed by colon and key model projection. 
Needed in rare cases when map key is a complex type and only some subset of this type is actually respected. Most
prominent use case is deriving federation [transformers](transformers) from operations, in which case key projection
becomes transformer input projection.

### List projection
### Primitive projection

### Projection body block
Projection body block is a list of projection properties, enclosed in curly braces. Supported properties
depend on projection kind, full list is:
* [Annotations](#annotations)
* [Parameters](#parameters)
* [Metadata](#metadata) value projection, for model projections. Specified using `meta` keyword followed
by colon and metadata model projection
* Default values, currently for input projections only. Specified using `default` keyword
followed by colon and [data expression](schema-data).

Example:
```
( id, firstName, lastName ) {
  @Doc "User record projection. Only allowed to be requested by members"
  @AllowedRoles [ "member" ]
  
  ;authToken: String  // optional parameter
  
  default: { firstName: "Alfred", lastName: "Hitchcock" }
}
```

### Named projections

### Parameters

## Polymorphic tails

## Projection annotations

## Stand-alone Projections

## Output, Input and Delete Projections

## Paths

# Resource Declarations

<!--- vim: set spell foldlevel=3: -->
