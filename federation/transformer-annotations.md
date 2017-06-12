# self

```
resource users: map[UserId,User] {
  read {
    trans={ type: "User", input: ":id", output: "" }
    // full transformer projection is a composition of "output" and operation's outputProjection (sans map key)

    outputProjection [](:record(firstName))
  }
}

// derived transformer definition
// how do we determine it's a "User"? By finding the most specific entity types that includes K/V types as tags?
transformer usersRead: User {
  // NB map keys should not be "forbidden"

  inputProjection :id  // keys can't have projections. => "self" only works with primitive keys
  outputProjection :record(firstName)
}
```

```java
// generated implementation sketch
OperationInvocation<ReadOperationRequest, ReadOperationResponse, ?> invocation = .. ;
CompletableFuture<..> transform(Data input, ReqOutputVarProjection outputProjection) {
  // no batching for now
  ReqOutputVarProjection operationOutputProjection = new ReqOutputVarProjection(
    type,
    "self" => new ReqOutputMapModelProjection(
      mapType,
      true,             // required
      Arrays.asList ( new ReqOutputKeyProjection ( input.self ) /* batching goes here */ ),
      true,             // keys required
      outputProjection  // keys projection
    )
  );
  return invocation.invoke(null, operationOutputProjection);
}
```

# another self
```
resource users: map[UserId,UserRecord] {
  read {
    trans={ type: "User", input: ":id", output: ":record" }
    
    // can we safely derive trans type as the most specific type having 'UserId' and 'UserRecord' as models?
    // if we can safely derive all 3 ( fragile? )
    // trans={ }
    
    outputProjection [](firstName)
  }
}
```

# best-friend

## option 1
Separate service

```
resource bestFriend: map[UserId,UserId] {
  read {
    // output = *path* from entity type to operation output projection (without map key)
    trans={ type: "User", input: ":id", output: ":record/bestFriend" } 

    outputProjection []:id
  }
}
```

## option 2
With `users` service and operation path

```
resource users: map[UserId,User] {
  read bestFriend {
    path /.:record/bestFriend
    outputProjection :record(firstName)
    
    // trans={ type: "User", input: ":id", output: ":record/bestFriend" } // BAD: doesn't tell how to construct "path"
    
    trans={ type: "User", input: ":id" } // should be enough
    // "path" ought to start with a map key. Trans outputProjection = path+op. outputProjection, without leading key
  }
}
```

# open questions

- should `trans` be a simple `GData` (no smart editing/refactorings), or be a first-class schema citizen?
