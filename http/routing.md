# HTTP operations routing

HTTP routing is responsible for parsing HTTP request and picking a service and
an operation within this service which will process the request.

First step is determining service name. This is done by looking at the prefix of
the URL, which should look like this:

```
/myService {rest of the URL}
```

In this case `myService` is the name of the service to look up.

Second step is determining HTTP method. Currently it is taken as is, however
`X-HTTP-Method` and `X-HTTP-Method-Override` headers support may be added in the
future.

Third step is determining operation name. Epigraph operation name can be
passed using optional `Epigraph-Operation` HTTP header.

## If operation name is specified
Look up operation by name and HTTP method combination.  Framework guarantees
that there will be no more than one such operation (otherwise schema validation
fails).

Note that this is the only way to invoke custom operations, as they must always
be named.

## If operation name is not specified
In this case operations (both named and unnamed) are sorted by their paths
in descending order and request is applied to them one by one. The first
one that allows to correctly parse the request wins.

In general it is suggested to give meaningful names to operations and
include them in requests, this way routing includes no guesswork.

### read requests
Read requests URL format is

```
/ serviceName outputProjection requestParams
```

Where `outputProjection` is requested output projection, which may
include _path_ part of certain depth. For example:

```
/myFiles/1:record(id,name)
```

Here path part `/1:record` consists of two steps.

Unnamed read operations are sorted by their operation paths in descending order.
First operation such that requested `outputProjection` can be successfully
parsed against it's operation path and operation output projection is the one to
invoke.

In this example best match would be an operation with declared path of
`/. :record` and operation output projection of `(id,name)` or wider.

Second best match would be an operation with declared path of
`/.` and operation output projection of `:(record (id,name))` or wider.

Third would be an operation without declared path
and operation output projection of `[](:(record (id,name)))` or wider.

If there's more than one matching operation with the same path length, then the
first one (by IDL declaration order) wins.

### create, update and delete requests

For all but read operations request path is explicitly separated from request
output projection in the URL.

#### create
```
/ serviceName path > outputProjection
```

#### update and delete
```
/ serviceName path < inputProjection > outputProjection
```

Principle is the same: operation with the longest _path_ match wins.

More formally: operations are sorted by declared operation paths in descending
order and are tried one by one. Operation wins if:

- request path matches operation path (is of the same length, all the required
    parameters are present and so on)
- request output projection matches operation output projection, i.e. it doesn't
    ask for something not supported by the operation, and required parameters
    are present
- request input projection (for `PUT` and `DELETE`) matches operation input
    projection, i.e. client is not trying to modify/delete something not
    supported by the operation


<!--- vim: set spell foldlevel=4: -->
