# Domain model
Almost every system design starts with defining domain models, what do they
consist of and how they relate to each other. This is the language PMs and
customers understand and it allows to set up universal dictionary for interfaces
and implementations. So lets start with a few abstract entities:

[[img/entities.png]]

Every entity can be described by multiple representations: ID, URI, record or
even binary data like images. We can capture this concept by introducing
_multi-types_, collections of types that can act as different representations of
the same entity. They are described in details below.

[[img/entities-inheritance.png]]

## Semantic types
Imagine that `UserId`, `FileId` and `EnterpriseId` are just `long` values. It is
possible to simply use `long` type instead, but creating special-purpose types
has a number of benefits:
- Clarity. Meaning of the value follows from it's type
- Safety. You can add up two `long` values, but adding `UserId` to `FileId`
    would make no sense
- Computers can reason about it too. If there is an automatic conversion from
    `UserId` to `UserRecord` then we can try to apply it to a given `UserId`
    instance. We couldn't do the same for an arbitrary `long` value.

Such special-purpose types are called _sematic types_, and usually they are
based on one of the primitive types.

## Multi-types
`User` is a multi-type that can be either `UserId` or `UserRecord`, `File` can
be either `FileId` or `FileRecord` and so on.

Now we have records, fields and field types. `FileRecord.name` is probably
a string, but what’s the type of `FileRecord.owner`? Before deciding on it lets
step back and think about the nature of a field. Fields define relationships
between entities and field names hint at their semantics. We don’t care about
implementation details at this point, all we want to say is that a `File` has an
owner which is a `User`

[[img/file-has-owner.png]]

`owner` field can hold any representation of a `User`, and so it's type should
naturally be `User`. But what happens when a client asks to fetch a file record
with name and owner fields without specifying which representation of the owner
to build? Should we fail or build a random one? This uncertainty can be solved
by adding one more property to the multi-type, a default type.

_todo: default type should also be overridable on a per-field basis, either on
the schema or IDL level. Update this doc when refined_

So now we can say that `User` is a multi-type which can be either a `UserId` or
a `UserRecord`, and by default it is going to be a `UserId`

Multi-type is a collection of types that can act as different representations of
the same entity type. This is not always an "is-a" relationship, so we can't
model it as inheritance, this is more of "can-be".

Instances of multi-types are called _multi-values_ and are modelled as records,
with field names being type aliases. For example `FileRecord.owner` of type
`User` can contain
```JavaScript
{
  'userId' : data
}
```
or
```JavaScript
{
  'userRecord' : data
}
```
or even both at the same time:
```JavaScript
{
  'userId' : data,
  'userRecord' : data
}
```

Fields that have multi-types are called _pivotable_.

This feature will be used by the federator, but it also helps to deal with
backwards-incompatible changes in the models. Imagine `File.owner` was
erroneously typed as `UserId` disallowing any representations other than
`UserId`. Changing it’s type to `UserRecord` would be an incompatible change,
but making it a `User` with default model of `UserId` won’t break any existing
clients but will make it pivotable.

<!--- vim: set spell foldlevel=3: -->
