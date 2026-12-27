# Belatuk RethinkDB

A Dart driver for [RethinkDB](https://rethinkdb.com/), the open-source database for the realtime web. It is a fork of [RethinkDB Driver](https://github.com/G0mb/rethink_db), updated for Dart 3.

## Getting started

1. Start a RethinkDB server, for example [in a container](doc/deployment/README.md).

2. Add the package to your project:

    ```bash
    dart pub add belatuk_rethinkdb
    ```

3. Connect and run queries:

    ```dart
    import 'package:belatuk_rethinkdb/belatuk_rethinkdb.dart';

    void main() async {
      final r = RethinkDb();

      // The defaults are localhost:28015, user admin and no password.
      final conn = await r.connect(db: 'test');

      await r.tableCreate('tv_shows').run(conn);
      await r.table('tv_shows').wait().run(conn);

      await r.table('tv_shows').insert([
        {'id': 1, 'name': 'Star Trek TNG', 'episodes': 178},
        {'id': 2, 'name': 'Battlestar Galactica', 'episodes': 75},
      ]).run(conn);

      print(await r.table('tv_shows').get(1).run(conn));

      conn.close();
    }
    ```

To connect with TLS, pass `ssl: {'ca': 'path/to/ca.pem'}` to `connect()`, or `ssl: {}` if the system already trusts the server's certificate.

The queries follow the [RethinkDB JavaScript API](https://rethinkdb.com/api/javascript/).
