_This is a very rough description and is subject to change_

A service is a collection of resources. Every resource has a root resource field
such as `/users` and a number of operations on it: `READ`, `UPDATE`, `CREATE`
etc.  All this information is described by the IDL file.

Operation declaration consists of operation type and operation
[projections](projections) that tells the system:

- what exactly an operation can build
- what kind of input data can it receive
- which parameters does it take
- which permissions should be applied

Framework guarantees that

- request projection doesn't ask for anything an operation can't build
- any input data operation implementation receives fits into operation projection
- all the required parameters are provided and their types are correct
- operation output is covered by the request projection, any unnecessary data
    will be trimmed away

Hypothetical IDL example:
```yaml
name: Users service
root field: users, Map[UserId,UserRecord]
doc: Some short doc here
operations:
  - type: read
    doc: operation description
    idempotent: true
    projection:
      params:
        - name: auth
          type: string
          required: false
      models:
        - name: Map[UserId,UserRecord]
          projection:
            keys: required
            values:
              - model: UserRecord
                projection:
                  fields:
                    - name: id
                    - name: firstName
                    - name: lastName
                    - name: bestFriend
                      models:
                        - name: UserId
```
This is quite verbose but shows the idea.


<!--- vim: set spell foldlevel=3: -->
