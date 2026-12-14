# pg

A PostgreSQL client for Lerta, which speaks PostgreSQL's protocol itself, over std:net, so it needs no client library on the system.

A package takes it as a dependency by `lerta add github.com/lerta-lang/pg`, which writes its newest version to the package's `package.llit`.

```lerta
import PostgreSQL from 'pg'

db := await PostgreSQL.connect('127.0.0.1', user: 'app', password: 'secret', database: 'app')
await db.execute('INSERT INTO people (name) VALUES ($1)', ['ann'])
for row in await db.query('SELECT id, name FROM people WHERE id >= $1', [1])
  print "#{row.int('id')}: #{row.text('name')}"
db.close()
```

| Name | |
|---|---|
| `PostgreSQL.connect(host: String, { port = 5432, user: String, password = '', database: String?, tls = false, trusted: String? }): Promise<PostgreSQL>` | Connects as the user, to the database if one is given, or else to the one of the user's name. With `tls`, the connection goes over TLS, verified for the host as `connect_tls` of std:net verifies it, against the certificates in PEM of `trusted` in place of the system's; `trusted` without `tls` throws a `ValueError`. |
| `db.execute(sql, parameters = []): Promise<Int>` | Runs one statement and gives the rows that it inserted, updated, deleted or selected, as its command tag counts them, or 0 for a statement whose tag counts none. |
| `db.query(sql, parameters = []): Promise<Row[]>` | Runs one statement and gives its rows, as of `SELECT` or `RETURNING`. Columns of one name throw: name them apart with `AS`. |
| `db.transaction(body: (Transaction) -> Promise): Promise` | Runs the body in a transaction, given its handle, which runs its statements: commits it once the body ends, or rolls it back if the body or the commit throws, and throws again. A commit that the server turns into a rollback, as after an error that the body caught, which aborts the transaction, throws a `PostgreSQLError` of `25P02`. One inside another is a savepoint, which rolls back alone. While one is open, the database's own statements throw. It is the only way to begin or end one: a statement that begins with `BEGIN`, `START`, `COMMIT`, `END`, `ROLLBACK`, `ABORT`, `SAVEPOINT`, `RELEASE` or `PREPARE TRANSACTION`, after blanks, comments and `;`, throws a `ValueError`, but for `COMMIT PREPARED` and `ROLLBACK PREPARED`, which finish a prepared transaction outside one. |
| `db.from_transaction<T>(body: (Transaction) -> Promise<T>): Promise<T>` | As `transaction`, giving what the body gives. |
| `db.close(): void` | Closes the connection; the methods throw after it. |
| `Value` | `(Bool \| Int \| Float \| String \| Binary)?`, as below. |
| `Row` | A row, whose columns `bool`, `int`, `float`, `text`, `blob` and `value` read by name, and `names` lists. |
| `PostgreSQLError` | What the server fails a statement or the connection with: `message`, `code`, its SQLSTATE, as `23505` of a duplicate key, `severity`, as `ERROR` or `FATAL`, and `detail`, or nil. |

- **Statements** go with their parameters apart from the SQL, `$1` and on taking each by place, as one statement: two at once are the server's error. A count of parameters that differs is the server's error too. SQL, a user, a password or a database that holds a NUL byte, which ends the protocol's strings, and more than 65535 parameters, throw a `ValueError`.
- **Values.**
  - `boolean` is a `Bool`.
  - `smallint`, `integer`, `bigint` and `oid` are `Int`s.
  - `real` and `double precision` are `Float`s, their infinities too. A NaN, which no `Float` holds, throws a `ValueError`.
  - `bytea` is a `Binary`, in either format of `bytea_output`.
  - The others, as `text`, `numeric`, the dates and times, `uuid`, `json` and arrays, are `String`s, as PostgreSQL writes them.
  - NULL is nil.
- **Parameters.** A `Binary` is sent as `bytea`. The others are sent as text whose type the server infers from where the parameter stands, as libpq sends them, so that a `String` goes to a column of `uuid` or `timestamptz` too. A parameter whose type the server cannot infer, as of `SELECT $1`, is `text`: `$1::int` names another.
- **Authentication** is by SCRAM-SHA-256, the server's default, by a password in the clear, or by none where the server trusts the user. The password goes in the clear only over TLS: without it, the connection throws an `IOError`. md5 throws an `IOError` too.
  - SCRAM checks the server's signature, so that a server that does not know the password cannot pass for one that does.
  - The password is taken as it is, without SASLprep, which only a password of characters that SASLprep maps would need.
- **Not supported:** notifications of `LISTEN`, which are dropped, and `COPY`: `COPY ... FROM STDIN` is failed, the server's error, and what `COPY ... TO STDOUT` sends is dropped, its rows counted.
- **One at a time.** A connection runs one statement at a time: those called meanwhile wait their turn. Cancelling a statement that waits its turn takes it out of the line; cancelling one under way closes the connection, which cannot tell where the server's answer ends.
- The connection talks UTF-8.

## Tests

`compose.yaml` runs PostgreSQL 17 with the users of `tests/data/init.sh`, for the tests that need a server:

```sh
docker compose up -d --wait
PG_TEST_PORT=5433 lerta test tests
```

Without `PG_TEST_PORT`, those tests do not run.

## License

MIT or Apache-2.0, at your option: [LICENSE-MIT](LICENSE-MIT), [LICENSE-APACHE](LICENSE-APACHE).
