Federation service takes individual `read` operations and stitches them together.
For example if there is a `users` service which can build a
`UserId -> UserRecord` map

[[img/fed1.png]]

For every map element we can get user id, name and company id. `Company` type
here is a mutli-type supporting `CompanyId` and `CompanyRecord` models, and for
the `company` field this operation can only build `CompanyId` representation.

Now imagine we also have `companies` service with a similar `read` operation:

[[img/fed2.png]]

<!--- vim: set spell foldlevel=3: -->
