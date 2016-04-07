#Intro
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
/users(1,2,3)(id,name,company:CompanyRecord(id,name,ceo:UserRecord(name)))
```
with effective execution plan.

#How does it work?
Federation works by combining different _transformers_. A transformer is
a function which transforms one entity representation into another, for example
given a `User` as `UserId` it can return the same user as a record:
```
UserRecord(id, name, company:CompanyId)
```

[[img/trans.png]]


<!--- vim: set spell foldlevel=3: -->
