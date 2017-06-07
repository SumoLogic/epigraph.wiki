# Polymorphic tails

Since Epigraph type system supports polymorphism, there must be a way to change object projection depending on
what type it actually is, similar to type-based pattern matching.

Polymorphic tails is a mechanism to to this. They are lists of type handling specifications attached to types and
allow to elaborate how corresponding value must be processed if it happens to be of some specific type.

For example `(a,b)~C(d)` request projection tells to include fields `a` and `b`, but if data is of type `C` (or a
subtype of `C`), then field `d` should also be included.

Multiple tail projections can be specified. For instance request projection
```
:(id,record(a))~(B:record(b),C:record(c))
```
tells that
- tags `id` and `record` should be returned
- `record` model should include field `a`
- if actual data instance is a (sub)type of `B`, then `record` should also include field `b`
- else if actual data instance is a (sub)type of `C`, then `record` should also include `c`

Notice that only one of `B` or `C` can win. Even if actual instance happen to be of some type `D` which extends
both `B` and `C`, then only `B` branch will be taken into account since it comes first.
This makes sense if polymorphic tails are viewed as type-based pattern matching.

Tails may also be recursive, for example
```
(a)~B(b)~C(c)  ==  (a)~(B(b)~(C(c)))
```
this is a series of specifications which says:
- include field `a`
  - if type happens to be `B`, then also include `b`
    - if type also happens to be `C`, then also include `c`

Most specific fields should be processed first and be properly merged with less specific fields. For example
```
(someField;auth=TokenX)~Foo(someField;auth=TokenY)
```
overrides authentication token passed for `someField` if type happens to be an instance of `Foo`.

Another example:
```
( a(b)~X(x) ) ~B( a(c)~Y(y) )
```
if data is an instance of `B`, then this translates into `a(c, b) ~( Y(y), X(x) )`. Notice what happened to `X` and `Y`.

## Entity and model tails
Polymorphic tails may be attached to both entity and model types (models). Single `~` is used for model tails and double `~~`
is used for entity tails, this is required to keep projections syntax non-ambiguous.
For instance if we have the following schema:
```
entity Person {
  `record`: PersonRecord
}

record PersonRecord {
  name: String
}

entity User extends Person {
  override `record`: UserRecord
}

record UserRecord extends PersonRecord {
  profile: Url
}
```
then the following tail combinations are possible:

1. `:record(name)` -- no tails, simple entity projection with a single model selected
1. `:record(name)~~User:record(profile)` -- entity tail
1. `:record(name)~UserRecord(profile)` -- model projection for `record` tag. Almost the same as `:(record(name)~UserRecord(profile))`
1. `:record(name)~UserRecord(profile)~~User:record(profile)` -- both entity tail for the whole entity and model tail just for the
`record` tag are specified. Can make sense if entity can stay of `Person` type while it's `record` model can still be of
`UserRecord` type.

## Polymorphic tails in request projections
Polymorphic tails in request projections may only reference types mentioned in operation projections. For example if
operation projection is
```
(foo)~Bar(bar)~Baz(baz)
```
then the following request projections are valid:
- `(foo)` : no tails
- `(foo)~Bar(bar)` : single tail. `foo` is always included, `bar` is included if actual type is a (sub)type of `Bar`
- `(foo)~Bar(bar)~Baz(baz)` : nested tail. Works as previous one, but `baz` is included in addition to `bar` if
    data is a `Baz`
- `(foo)~Baz(bar, baz)` : still valid, but this time `bar` will only be included if data is a `Baz`

Notice the last case, it works because operation projection is equivalent to the following expanded version
```
(foo)~Bar(foo, bar)~Baz(foo, bar, baz)
```

## Normalized projections
While polymorphic tails may be expressive and compact for describing requests or operation capabilities,
they could be hard to work with when implementing a service. There are two ways to deal with it: either using normalized
projections, or properly structuring the code to work with the original projections.

This section describes normalized view, and later sections describe proper pattern for processing projections as is.

Normalized projections allow to easily get a full projection view for a specific type, without the need to further process the tails.
For example, `(foo)~Bar(bar)` normalized for type `Bar` becomes just `(foo, bar)`. In Java implementation
such transformation is performed by `GenEntityProjection.normalizedForType(TypeApi)` or
`GenModelProjection.normalizedForType(DatumTypeApi)` method or by calling `...NormalizedTail()`
method on generated request projections.

<!---
Projections constructed by parsers (from IDL or from request URLs) are fully normalized, or normalized for all possible
types (_NB: not true yet_).
For every supported type `T` there is a tail of this type which contains projection normalized for `T`. Some
examples of fully normalized projections:
```
(foo)~Bar(bar(q))~Baz(bar(w))            ->  (foo)~(Bar(bar(q))~Baz(bar(q, w)), Baz(bar(q, w)))
(foo)~Bar(bar(q)~X(x))~Baz(bar(w)~Y(y))  ->  (foo)~(Bar(..)~Baz(..), ~Baz(bar(q, w)~(X(x), Y(y))))
(foo)~Bar(bar(q)~X(x))~Baz(bar(w)~X(y))  ->  (foo)~(Bar(..)~Baz(..), ~Baz(bar(q, w)~X(x, y)))
```
It's easy to see that `normalizedForType(T)` implementation for such fully normalized projections is very simple:
if there exists a tail of type `T` then use it, otherwise use projection itself (without tails).
--->
Here are a few examples given `Baz extends Bar` and `Bar extends Foo`

|Projection|Normalized for|Normalized Projection|
|----------|--------------|---------------------|
|`(foo)~Bar(bar(q))~Baz(bar(w))`|`Foo`|`(foo)~Bar(bar(q))~Baz(bar(w))`|
|`(foo)~Bar(bar(q))~Baz(bar(w))`|`Bar`|`(bar(q), foo)~Baz(bar(w))`|
|`(foo)~Bar(bar(q))~Baz(bar(w))`|`Baz`|`(bar(w, q), foo)`|

## Data processing pattern

Epigraph code dealing with data and projections usually follows the same pattern:
```
processEntityData(type: DataType, data: Data, projection: EntityProjection) {
  foreach (tag, modelProjection) in projection: {
    processModelData(tag.type, data.get(tag), modelProjection)
  }
}

processModelData(type: DatumType, data: Datum, projection: ModelProjection) {
  switch (type.kind) { // (type casts omitted)
    case Record: processRecordModelData(type, data, projection)
    case Map: processMapModelData(type, data, projection)
    case List: processListModelData(type, data, projection)
    case Enum: processEnumModelData(type, data, projection)
    case Primitive: processPrimitiveModelData(type, data, projection)
  }
}

processRecordModelData(type: RecordType, data: RecordDatum, projection: RecordModelProjection) {
  foreach (field, fieldProjection) in projection: {
    processEntityData(field.type, data.get(field), fieldProjection)
  }
}

processMapModelData(type: MapType, data: MapDatum, projection: MapModelProjection) { ... }
processListModelData(type: ListType, data: ListDatum, projection: ListModelProjection) { ... }
processEnumModelData(type: EnumType, data: EnumDatum, projection: EnumModelProjection) { ... }
processPrimitiveModelData(type: PrimitiveType, data: PrimitiveDatum, projection: PrimitiveModelProjection) { ... }
```

Polymorphic tails add a few extra steps to this scheme.

### Tails linearization and effective type
Given a (recursive) list of tails and a type the task is to find matching tail(s) and remove the rest. For example:
```
~(A1~(B11,B12~(C121,C122)),A2~(B21,B22),A3)


     A1        A2       A3
    / \       / \
  B11 B12   B21 B22
      / \
   C121 C122
```
If data type extends `C121`, then linearized tail is `~A1~B12~C121`, the rest is irrelevant.

Effective type is the most specific type of the linearized tail, `C121` in this case.

Linearization algorithm is essentially a depth-first search:

1. init: set `linearizedTails = []`
1. given a list of tails `T1...Tn` and type `X` find first tail `Ti` such that type `X` is `Ti` or is a subtype of `Ti`
    - if such tail can't be found: stop
    - else `linearizedTails.add(Ti)`. If `Ti` defines (recursive) tails `K1..Km` then repeat step 2 for them.

In the end `linearizedTails` will contain linearized tails and it's last element will be the effective type.

Notice that since first match wins, order of arguments matters a lot here. They must be sorted from most to least
specific. For example `~(Foo(a), Foo(b))` should be linearized to `~Foo(a)`, not `~Foo(b)` or `~Foo(a, b)`.

### Data processing
All the data processing functions now receive lists of projections instead of singular projection. Elements are
sorted from most specific to least specific and should be processed in that order. Projection items (fields, tags, keys)
may be present in more than one projection and should be carefully merged, with those coming first taking priority.

### Entity data processing
`processEntityData` now has to start by linearizing `EntityProjection` tails with regard to passed `type`. If result is empty,
then tails are essentially ignored. Otherwise tags are processed from the most specific to least specific tails. For
every tag it's model projections are collected from all the tails and are passed as a list to `processModelData`,
together with the effective type
```
processEntityData(type: DataType, data:Data, projections:List[EntityProjection]) {
  allTails = projections.map(_.tails).flatten // collect all tails into a single list
  linearizedTails = reverse(linearizeTails(data.type, allTails)) // sorted from most to least specific, eg [C121,B12,A1]

 // `data` is now treated as if being of this type:
  effectiveType = linearizeTails.isEmpty ? type : mostSpecific(type, linearizeTails.head.type) // `mostSpecific` returns first argument if types are unrelated
  effectiveProjections = linearizeTails ++ projections // top-level projections are least specific and go to the end

  processedTags: Set[Tag] = []

  foreach projection in effectiveProjections: {
    foreach tag in projection unless processedTags contains tag : {
      processedTags.add(tag)

      // collect all model projections for `tag`
      modelProjections = []
      foreach (projection2 in effectiveProjections)
        modelProjections.append(projection2.get(tag)) if projection2.contains(tag)

      processModelData(effectiveType, data.get(tag), modelProjections)
    }
  }
}
```

### Model data processing
Functions processing model data will now be receiving lists of model projections instead of single projection. They
should be processed as if merged together, with elements coming first taking priority (since they're coming from more
specific tails).

For example, `processRecordModelData` may receive the following arguments:
- `type` is `T`
- `data` is `{a: {x: X, y: Y}, b:B, c:C}`
- `projections` is `[(a(x), b;param1=v1), (a(y), b;param1=v2, c), (c;param2=v3)]`

This tells that `data` must be treated as having type `T`, and output should be `{a: {x: X, y: Y}, b, c}`.
Note that

- `a` projection is `(x, y)`, due to `processEntityData` receiving two projections for `a` field value
- `b` is built with `param1 = v1` which takes priority over `v2`
- `c` is built with `param2 = v3`

Algorithm is similar to entity type processing, including linearization step for model-level tails.
```
processRecordModelData(type: RecordType, data: RecordDatum, projections: List[RecordModelProjection]) {
  allTails = projections.map(_.tails).flatten // collect all tails into a single list
  linearizedTails = reverse(linearizeTails(data.type, allTails)) // sorted from most to least specific

  effectiveType = linearizeTails.isEmpty ? type : mostSpecific(type, linearizeTails.head.type) // `data` is now treated as if being of this type
  effectiveProjections = linearizeTails ++ projections // top-level projections are least specific and go to the end

  processedFields: Set[Field] = []

  foreach projection in effectiveProjections {
    foreach field in projection unless processedFields contains field : {
      processedFields.add(field)

      // collect entity projections for `field`
      fieldProjections = []
      foreach (projection2 in projections)
        fieldProjections.append(projection2.get(field)) if projection2.contains(field)

      processEntityData(field.type, data.get(field), fieldProjections)
    }
  }
}
```

## Polymorphic tails and data serialization
In general data serialization formats should not include type information as it always
follows from the projections and type system. Polymorphic data is a notable exception
as callers don't know in advance which types exactly are coming back. This means
that for every data container (field/map entry/list entry) or a model container (tag)
serialized data must be accompanied by type information if polymorphic tails were
specified in the request projection.

Type must be one of the types used by polymorphic tails, not more specific.

For example if schema contains types
```
A
B extends A
C extends B
```
Request projection is `foo~B(..)` where `foo` is of type `A`, and
actual type of `foo` value is `C`, then serialized data should report it
as having type `B`, because this is the most specific type used by request
projection. This is necessary because there are no guarantees that type `C`
is actually known to the client.

## Diamond problem
Imagine schema contains 4 types:
```
A
B extends A
C extends A
D extends B, C
```
Request projection is `foo~(B(..),C(..))`. What should happen if actual
`foo` type is `D`?

Service implementation can't report it as `D` according to the previous section,
since this type is not in the projection and may be unknown to the client.

Lets try to treat this projection as Scala code. It can be translated to
```
foo match {
  case _ : B => ???
  case _ : C => ???
}
```
Only the first branch will match. Incidentally, same result would be
given by projection normalization for `D`, request projection
becomes `foo~B(..)` and `C` branch should be ignored.

In other words, if multiple alternative branches match actual type, then
the first one wins, in accordance to the tails linearization procedure.

<!-- vim: set spell foldlevel=3 tw=120 cc=121: -->
