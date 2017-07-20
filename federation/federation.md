# Intro
Imagine we have a `users` service which can build a `UserId -> UserRecord` map

[[img/fed1.png]]

For every map element we can get user id, name and company. `Company` type here
is a mutli-type supporting `CompanyId` and `CompanyRecord` models, and for the
`company` field this operation can only build `CompanyId` representation.

And we also have `companies` service with a similar `read` operation:

[[img/fed2.png]]

Now what if some client wants to get a few users with their current companies
and company CEO information? This would entail making 3 calls to the `users`
service, then 3 calls to `companies` and 3 more calls again to `users`. Ideally
this should be done efficiently taking batching, deduplication and concurrency
into account. And correct error handling too.

This kind of logic will be repeated for every client that needs to assemble
complex data graphs out of multiple simple services.

Federation service removes this burden from the clients, it takes individual
`read` operations and stitches them together into one giant operation that
exposes a transitive superposition of all possible output projections.

Given this two operations it should be possible to expand `company` or `ceo`
fields into full-blown records by invoking corresponding services, and that's
what federation is doing. It should be able to support queries like
```
/users[1,2,3](id,name,company:CompanyRecord(id,name,ceo:UserRecord(name)))
```
with effective execution plan.

# How does it work?
Federation works by combining different _transformers_. A transformer is
a function which transforms one entity representation into another, for example
given a `User` as `UserId` it can return the same user as a record:
```
UserRecord(id, name, company:CompanyId)
```

[[img/trans.png]]

Such transformer can be built from the `users` read operation if we have just
one additional bit of knowledge: that map keys and map values in the `users` map
describe the same entity. This knowledge can be baked into IDL in some way
**TODO**

Given a set of transformers and a set of root fields such as `/users`,
`/companies`, `/me` (that require no input to be built) federator can build
a _master plan_, a big, usually infinitely recursive read operation IDL.

Here's an example given two transformers deduced from our two operations:

[[img/master-blueprint.png]]

Red parts represent `users` transformer, green parts represent `companies`
transformer, underlined labels show transformation points. Both branches loop
indefinitely.

Once we overlay user's request
```
/users[1,2,3](id,name,company:CompanyRecord(id,name,ceo:UserRecord(name)))
```
on top of this master blueprint we roughly get an execution plan: we know which
operations to call in what order.

As another example imagine a `Timestamp` multi-value with two models:
`TimestampMillis` and `FormattedTimestamp`. And we also have a transformer which
converts millis to a formatted date, taking optional `format` parameter.  Now
all the services are free to return time in millis, yet we can ask federator to
prettify them by converting into formatted dates using any format string we
like.

## Injections
Such architecture enables one interesting trick: what if we have a transformer
that takes `User:UserId` and returns same user's twitter account:
`User:UserRecord(twitter:URL)`? If framework allows to do this even though
original `UserRecord` schema doesn't contain `twitter` field, then we can have
third-party operations enriching existing models: every place containing
a `UserRecord` (and having access to `UserId`) will get an additional injected
`twitter` field for free, in a completely decoupled way.

<!--- vim: set spell foldlevel=3: -->
