# Change Log

## 2.1.0

### New in 2.1.0

* Require dart >= 3.14.0
* Upgraded `hashlib` to 4.2.6

### Fixes in 2.1.0

* **Security:** `connect()` uses TLS whenever `ssl` is given, where it connected without encryption, and without an error, unless `ssl` had a `ca`. Without a `ca`, the server's certificate is checked against the system's trusted certificates. A connection that gives `ssl` without a `ca` now fails if the server does not use TLS, or if the system does not trust its certificate, such as a self-signed one: give its CA certificate as `ca`
* **Security:** Each login sends a new random nonce, where it was always empty, and the driver refuses a server that does not return it or that skips the login exchange, so a recorded login can no longer be replayed to impersonate the server
* **Connections:** A user whose name or password has non-ASCII characters, such as `é`, or whose name ends with a `,` or `=`, can log in, where the login failed or was sent with a different user name. A name with a `,` or `=` before its end is sent correctly, but RethinkDB 2.4 misreads it and refuses the login
* **Connections:** Connecting with TLS no longer opens a second, unencrypted connection to the server
* **Queries:** `union()` joins tables, other queries and lists, where a table was refused and a list was added as a single item. To add a list as one item, put it in another list. A map or another plain value is still added as one item, but a query for a single document must now be put in a list. The `interleave` option works, where it was added as an item
* **Queries:** `run()` with `noreply: true` completes once the query is sent, where it threw a type error or never completed. Its map of options is no longer changed, so it can be used again
* **Queries:** A `null` or an empty map in a list is kept, where it was left out without an error, so that inserting `[1, null, {}, 2]` stored `[1, 2]`
* **Queries:** `during()` takes times, as a `DateTime` or a query, where it took only integers, which the server refused
* **Queries:** `http()` takes the URL as a string, where it took only a list, which the server refused. Its `page` option can be a function
* **Queries:** `grant()` on a database or a table sets the permissions, where the server refused them as unknown options
* **Results:** Times, binary data and grouped data that are items of a list or a cursor are converted, where they were left as maps with a `$reql_type$`. Code that converts these maps itself must now expect a `DateTime`, a list of bytes or a map of groups
* **Results:** Binary data of more than 57 bytes is a list of bytes, as shorter data is, where it was left as Base64 text. This includes the `function` of an index in the result of `indexStatus()` and `indexWait()`
* **Results:** Documents with binary data can be read from a cursor, where it failed with `Unknown binary_format run option`

## 2.0.0

### Breaking changes in 2.0.0

* **Breaking:** A query run on a closed connection throws an `RqlDriverError`, where it returned `null` and the error was uncaught. It is not kept and sent after a `reconnect()`
* **Breaking:** When the server or the network closes the connection, the queries waiting for a reply fail with an `RqlDriverError`, where they never completed. After `close()`, they are dropped as before
* **Breaking:** An error of a cursor, such as a changefeed whose table is dropped, is the server's error and ends the cursor, where it was `Unexpected response type received for cursor` followed by the error message as data
* **Breaking:** `reconnect()` waits for the new connection, where it returned at once and its queries failed with `Connection is closed.`. A `reconnect()` while a connect is in progress replaces it, and the earlier connect fails with an `RqlDriverError`

### Fixes in 2.0.0

* **Cursors:** Closing a cursor, such as a changefeed waiting for changes, stops its query on the server, and a batch that arrives afterwards is not delivered, where it threw an uncaught `StateError`
* **Cursors:** A cursor can be closed while it delivers a batch, where `close()` threw a `StateError`
* **Cursors:** Every batch of a cursor goes to that cursor only, where each one also made a new cursor that held its data until the connection closed
* **Cursors:** Closing a connection while a cursor asks for its next batch no longer causes an uncaught `Connection is closed.` error
* **Connections:** Closing a connection, or the server or the network closing it, ends its open cursors, such as changefeeds waiting for changes, where their streams never ended. A write that fails because the peer closed the socket is no longer an uncaught error
* **Connections:** `connect()` fails with an `RqlDriverError` when the connection closes during the handshake, where it never completed
* **Connections:** A reply to a query the connection no longer waits for is ignored, where it could throw an uncaught error
* **Connections:** `close()` and `server()` no longer leave a query in the send queue, whose result the next query could get instead of its own
* **Queries:** `wait()`, `slice()` and `getNearest()` work without options, where they threw a null-check error

## 1.4.0

* Require dart >= 3.13.0
* Upgraded `protobuf` to 6.0.0

## 1.3.0

* Require dart >= 3.9.0
* Upgraded `protobuf` to 5.0.0

## 1.2.0

* Require dart >= 3.8.0
* Updated `lints` to 6.0.0
* Updated dependencies
* Updated README
* Fixed linter warnings

## 1.1.0

* Require dart >= 3.5.0
* Updated `lints` to 5.0.0
* Updated dependencies
* Updated README
* Fixed linter warnings

## 1.0.1

* Updated README
* Fixed linter warnings

## 1.0.0

* Require dart >= 3.3.0
* Updated dependencies
* Updated README
* Fixed linter warnings
* Added `lints` 4.0.0
* Added `hashlib`
* Removed `pbkdf2ns`

## 0.0.4

* Fix readme info

## 0.0.3

* Remove flutter as a dependency
* Fix failing test

## 0.0.2

* Update dependencies
* Update documentation

## 0.0.1

* Null safety support
* [PBKDF2](https://github.com/G0mb/pbkdf2) dependency update
