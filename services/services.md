_This is a very rough description and is subject to change_

A service is a collection of resources. Every resource has a root resource field
such as `/users` and a number of operations on it: `READ`, `UPDATE`, `CREATE`
etc.  All this information contained in the IDL file.

Operation declaration consists of operation type and operation
[projections](projections) that tells the system:

- what exactly an operation can build
- what kind of input data can it receive
- which parameters does it take
- which permissions should be applied

Framework guarantees that

- request projection doesn't ask for anything an operation can't build
- any input data operation implementation receives fits into operation projection
- operation output is covered by the request projection, any unnecessary data
    will be trimmed away

Hypothetical IDL example:
```yaml
name: Users service
root field: users, Map[UserId,User]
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
        - name: Map[UserId,User]
          projection:
            keys: required
            values:
              models:
                - name: User
                  supported types:
                    - name: UserRecord
                      isDefault: true
                      projection:
                        fields:
                          - name: id
                          - name: firstName
                          - name: lastName
                          - name: bestFriend
                            model: UserId
```
This is too verbose but reflects the idea.


<!--- vim: set spell foldlevel=3: -->
