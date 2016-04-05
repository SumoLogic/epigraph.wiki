#Overview
Projections define contracts on data, for instance what kind of data client
expects from service or what kind of data service expects in the request.

While [schema](schema) already provides a lot of information about data
structures present in the system, this information is not specific enough in
many cases. Lets take simple read operation as an example:
```
GET /users/123
```
It is reasonable to expect that this operation returns some kind of
a `UserRecord`, with all or some of it's fields populated. We don't know which
fields exactly are going to be present without reading operation documentation.
This is going to work well enough until some other client will need another set
of fields, which can be narrower (for performance reasons), or wider, depending
on the use case. Typical solution to this is to introduce another operation or
an operation parameter such as
```
/users/123;view=mini
```
which will limit a set of fields for our specific use case.

More and more such parameters will emerge as system evolves. Some of them will
become outdated, unmaintained, inconsistent or inefficient. Solution here is to
let clients be very specific about what exactly do they want to get back:
```
/users/123(id,firstName,lastName)
```
This makes a pretty clear contract on what kind of response client expects from
the service. This particular kind is called _read projection_.

You can think of read projections as of
[XPath](https://en.wikipedia.org/wiki/XPath) expressions on top of
[data](data containers). If schema defines the whole universe of all possible
data graphs, projections carve specific sub-shapes out of it.

Projections can be recursive (even indefinitely), contain parameters, directives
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
        a `Future[CompanyRecord]`
    - company record must contain company name and small logo URL

Things starting with semicolon such as `;size=small` are called _parameters_ and
are passed to the operation implementation. Things that start with a bang such
as `!async=true` are called _directives_ and are processed by the framework.

URL-like syntax used so far is just an example of how projections can be
encoded, their real state is represented by a tree of projection building
blocks. This tree can contain cycles, so technically it's a graph, but we will
often call it a tree because in vast majority of cases it is indeed a tree.

#Projection kinds
Projection come in different kinds, each built for it's own purpose.
Topologically they are all the same, but they can hold different kinds of
information in their nodes. Some examples:

- read request projections, as shown above. They tell what a client wants from
    an operation
- read operation projections. They tell what an operation can build, for
    instance users read operation might be able to build `UserRecord` objects
    with `id`, `firstName` etc fields, but not with `legacyName` field.
    Framework ensures that read request projection is a subset of read operation
    projection, i.e. that a client never asks for something an operation cannot
    provide
- update body operation projections, specifying what an update operation expects
    in an update body

and so on. _TODO: this should be heavily refined once we get to the actual
implementation._



<!--- vim: set spell foldlevel=3: -->
