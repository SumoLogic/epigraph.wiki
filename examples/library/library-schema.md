# Library schema

Schema module contains just one source file,
`src/main/epigraph/ws/epigraph/examples/library/library.epigraph`

Lets go over it section by section

## Namespace
Schema files always starts with a namespace declaration
```
namespace ws.epigraph.examples.library
```
This is a common namespace for all data types and services
defined in this file. This namespace will also be used
by the Java code generator as a package name.

Namespace naming conventions follow
[Java package naming conventions](https://docs.oracle.com/javase/tutorial/java/package/namingpkgs.html).

`epigraph` namespace is used by Epigraph itself and should not be used
by any other schemas.

## Book types
Book types definitions are
```
entity Book {
  id: BookId
  `record`: BookRecord
}

long BookId

record BookRecord {
  title: String
  author: Author
  text: Text
}
```
`entity` is an Epigraph-specific thing which defines an "entity" type
with multiple possible representations.
See [entity-types](schema-overview#entity-types) in schema overview for more
details and motivation.

Entity type contains a set of tags and corresponding types. In our case
we have two tags: `id` with a type of `BookId` and `record` with a type
of `BookRecord`. Notice how `record` is escaped with backticks because
it also happens to be a keyword.

`BookId` is a primitive `long` type

`BookRecord` is a record with three fields, `title`, `author` and
`text`. `title` has type `String` which actually is a built-in
`epigraph.String` type (all types from the `epigraph` namespace
are always implicitly imported). `Author` and `Text` types are described
below.

## Author types
Author types follow the same entity type based design pattern
```
entity Author {
  id: AuthorId
  `record`: AuthorRecord
}

long AuthorId

record AuthorRecord {
  firstName: String
  middleName: String
  lastName: String
}
```

## Text types
Text types are a bit more interesting
```
entity Text {
  plain: PlainText
}

string PlainText meta PlainTextRange

record PlainTextRange {
  offset: Long,
  count: Long
}
```
`Text` is a entity type because we want to allow a book to have multiple
formats. For now it's only a plain text, but we could also have
`html`, `pdf`, `epub` or `mobi`.

`PlainText` is a string primitive type, but it has a meta-data of
type `PlainTextRange` attached to it. We want to be able to request
only a certain range of plain text and need some way to get
pagination information back from the service. `PlainTextRange`
acts as an optional side-band data attached the actual text.

See also [metadata](schema-overview#metadata) in schema overview.

## Resource declaration
Epigraph service is a collection of resources. Each resource is attached
to a root field of certain type and contains a number of operations
associated with this field. We will start with just one resource
containing a single read operation.
```
resource books: map[BookId, BookRecord] {
  read {                               // default read operation
    outputProjection [ required ] (    // map keys are required
      +title,                          // `+` makes it part of default
      author :(                        //     projection
        id,
        `record` (+firstName, middleName, +lastName)
      ),
      text :plain {
        ;offset: Long,                 // input parameter
        ;count: Long { default : 100 },// input parameter with default
        meta: (offset, count)          // supported meta-data projection
      }
    )
  }
}
```
In our case we have `books` resource which will get registered
under `/books` root field of type `map[BookId,BookRecord]`.

There is only one operation for now, a default `read` operation which
will be invoked for HTTP GET requests on `/books`. Operation declaration
contains a single element, output projection. This is a formal contract
telling what an operation is capable of producing and what is the input.

Output projection correspons to the resource `map` type and starts by
telling that map keys are requried, meaning they must be provided in the
request, for example `/books/123` or `/books[1,2,3]` but not `/books` or
`/books[*]`.

Then goes map elements projection which tells which of the `BookRecord`
fields are supported. `title` is a primitive and requries no further
details. `author` is a entity type, and both of it's tags are supported,
with explicit set of fields for the `record` tag.

For `text` the only `plain` tag is supported, and for this tag two input
parameters for `offset` and `count` are declared, plus projection for
the meta-data.

Fuelds marked with `+` sign become part of the default projection.
Default projection is used when clients don't specify what do they want
to get back, i.e. don't provide a request output projection. It is
advised to be explicit and specify request projections, but sometimes
it's easier to deal with the defaults, for example when exploring an
API.

## Installing
If using Maven, schema must be compiled and installed before
`library-service` can use it:
```
mvn -pl library-schema install
```

Next section: [service module](library-service)

<!-- vim: set spell foldlevel=3 tw=120 cc=121: -->
