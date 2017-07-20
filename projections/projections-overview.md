# Overview
Projections define contracts on data, for instance what kind of data client
expects from service or what kind of data service expects in the request as an
input.

While type declarations in the [schema](schema) already provide a lot of
information about data structures present in the system, this information is
not specific enough in many cases. Lets take a simple read operation as an
example:
```
GET /users/123
```
It is reasonable to expect that this operation returns some kind of
a `UserRecord`, with all or some of it's fields populated. We don't know which
fields exactly are going to be present without reading operation documentation
or trying it out.  This is going to work well enough until some other client
will need another set of fields, which can be narrower (for performance
reasons), or wider, depending on the use case. Typical solution to this is to
introduce another operation or an operation parameter such as
```
/users/123;view=mini
```
which will limit a set of returned fields for our specific use case.

More and more such parameters will emerge as system evolves. Some of them will
become outdated, unmaintained, inconsistent or inefficient. Proposed solution is to
let clients be very specific about what exactly do they want to get back:
```
/users/123(id,firstName,lastName)
```
This makes a pretty clear contract on what kind of response client expects from
the service. This particular kind of contract is called _read projection_.

You can think of read projections as of
[XPath](https://en.wikipedia.org/wiki/XPath) expressions on top of
[data](data-containers). If schema defines the whole universe of all possible
data graphs, projections carve specific sub-shapes out of it.

Projections can be recursive (even indefinitely), contain parameters, annotations
and projection-kind-specific data. Here's a more involved example:
```
/users/123;auth=XXX(firstName,company:CompanyRecord!async=true(name,logo;size=small))
```
This request could mean:

- give me user with id `123`
- use authentication token `XXX`
- return first name and current company
    - company must be returned as a `CompanyRecord` (not `CompanyId`)
    - company must be resolved asynchronously, so immediate results will contain
        only a `Future[CompanyRecord]`
    - company record must contain company name and small logo URL

Things starting with semicolon such as `;size=small` are called _parameters_ and
are passed to the operation implementation. Things that start with a bang such
as `!async=true` are called _annotations_ and are usually processed by the
framework.

URL-like syntax used so far is just an example of how projections can be
encoded, their real state is represented by a tree of projection building
blocks. This tree can contain cycles, so technically it's a graph, but we will
often call it a tree because in vast majority of cases it is indeed a tree.

# Branching points and selectors
Projection is a recursive structure that allows to drill down into the data. Every
step of this drill-down process is a branching point and involves one or more
selectors specifying which branches to follow.

## Records and fields
For every record type we can specify which fields to pick, with further
structure defined for every field. Fields are selectors, and field projections
are different for all the fields. For example:
```
/users/123(bestFriend:UserRecord(firstName),company:CompanyRecord(name))
```

## Unions and tags
Unions are like records, but with tags instead of fields and a guarantee that
only one tag is populated in the data instance. Therefore structure of the
projection is exactly the same:
```
/folders/123/items(file:FileRecord(name),folder:FolderRecord(name,items))
```
In this example `FolderRecord.items` is a list of `FolderItem` which is a union
with two tags: `file` if it's a file and `folder` if it's a folder and we
specify what to do for each of them.

## Maps
Map keys are selectors and single projection is specified for all the keys, not
per-key. For example:
```
/users[1,2,3](id,name)
```
Here we're saying that for all three keys we're interested only in `id` and
`name` fields.

**Advanced discussion:** This choice of a single projection for all keys is what
people usually expect and it works in most cases but brings asymmetry to the
system and imposes certain problems when parameters are added to the mix.

Imagine that `UserRecord.name` takes a `capitalize` parameter:
```
/users[1,2,3](id,name;capitalize=true)
```
The same value of this parameter will be applied to all three map keys. What if
we want it to be different? One solution is to make it a vector of the same
dimension:
```
/users[1,2,3](id,name;capitalize=[false,false,true])
```
This works, but becomes very complicated once we get nested maps. Parameter
values turn into multi-dimensional matrices, with one dimension added for every
nested map. Same applies to map keys:
```
/magazines[1979,1980][[1,2],[11,12]](id,text;format=[[txt,pdf],[pdf,txt]])
```
Which means that we want some magazine issues:

- year 1979: Jan and Feb issues, in txt and pdf formats respectively, and
- year 1980: Nov and Dec issues, in pdf and txt formats respectively

As you can see, this can quickly become insane. Alternative design is to allow
separate per-key projections. Keys can still be grouped with the same projection
applied, but with no need for matrices:
```
/users/[1,2](id,name;capitalize=false)[3](id,name;capitalize=true)
```
(syntax is subject to change). Problems with this approach is that we have to
repeat (potentially deep) projection for the keys with minimal changes to it,
plus now it's possible to have different map entries with different fields
populated, for better or worse. Clients processing such heterogeneously shaped
maps can get very confused, but on the other hand they will be working with
their own weird request results.

## Lists
We don't allow specifying any selectors for lists, i.e. indices. For instance if
`FolderRecord.items` is a list, then the following is **not** allowed:
```
/folders/123/items[1,2,100](...)
```
This is mostly caused by the amount of confusion it brings. Given the above
request, what should actual data look like? There are 3 options:

1. A list with items 1, 2 and 100 populated and 97 `null`s in between. Huge
   waste of space
1. A list with items 1, 2 and 3 populated, original indices can be reconstructed
   by looking at the projection. Very confusing and makes data unusable without
   this additional 'external' knowledge about the projection.
1. A map with keys 1, 2 and 100 treated as a list. Just use a map then!

Notice that nothing prevents lists from taking parameters, so it's not all bad:
```
/folders/123/items;count=100(...)
/folders/123/items;start=100;count=100(...)
```

## Entity types
Entity types are branching points too, with model aliases being selectors. For example
if a field supports multiple representations, then you can request one or more
of those, with separate projections for each of them:
```
/users/123(owner:(`record`(id,name),legacyRecord(id,oldName)))
```

# Path transition point
What is the difference between the following requests?
```
/users/123/name
```
```
/users/123(name)
```
```
/users[123](name)
```
```
(users[123](name))
```
Answer should become more clear if we know expected responses:

| Projection           | Output                                         |
| -------------------- | ---------------------------------------------- |
| `/users/123/name`    | `'Alfred'`                                     |
| `/users/123(name)`   | `{ 'name' : 'Alfred' }`                        |
| `/users[123](name)`  | `{ 123: { 'name' : 'Alfred' } }`               |
| `(users[123](name))` | `{ 'users' : { 123: { 'name' : 'Alfred' } } }` |

Projection is separated into two parts: path and tree. Path part of the
projection can only have singular selectors: only one record field or only one
map key etc on every step, so it stays linear. Path segments are separated by
slashes. Tree path starts once a plural selectors syntax is spotted, such as
braces for specifying multiple fields or brackets for multiple map keys.

Border between path and tree parts is called _path transition point_. It can be
moved along the projection as in the examples above, up until the first
occurrence of multiple selectors.

Data corresponding to the path part of the projection can be removed from the
responses as in the examples above. It can be reconstructed back by the caller
basing on the request projection.

# Projection kinds
Projection come in different kinds, each built for it's own purpose.
Topologically they are all the same, but they can hold different types of
information in their nodes. Some examples:

- read request projections, as shown above. They tell what a client wants from
    an operation. Additional information in the nodes: parameter values
- read operation projections. They tell what an operation can build, for
    instance users read operation might be able to build `UserRecord` objects
    with `id`, `firstName` etc fields, but not with `legacyName` field.
    Framework ensures that read request projection is a subset of read operation
    projection, i.e. that a client never asks for something an operation cannot
    provide. Additional information in the nodes: permissions, parameter
    declarations (which parameters are supported, what are their types).
- update body operation projections, specifying what an update operation expects
    in an update body

And so on. _TODO: this should be heavily refined once we get to the actual
implementation._

<!--- vim: set spell foldlevel=3: -->
