import 'dart:async';

import 'package:belatuk_rethinkdb/belatuk_rethinkdb.dart';
import 'package:test/test.dart';

void main() {
  RethinkDb r = RethinkDb();

  test("connect() connects with defaults if no params are passed", () async {
    Connection c = await r.connect();
    expect(c, isNot(null));
    c.close();
  });

  test("connect() connects with non-default if params are passed", () async {
    Connection conn = await r.connect(
      db: 'testDB',
      host: "localhost",
      port: 28015,
      user: "admin",
      password: "",
    );

    expect(conn, isNot(null));
    conn.close();
  });

  test("connection should run onconnect and onclose listeners", () async {
    int connectCounter = 0;
    int closeCounter = 0;
    f() => connectCounter++;
    fClose() => closeCounter++;
    Connection conn = await r.connect();

    expect(connectCounter, equals(0));
    conn.on('connect', f);
    conn.on('close', fClose);
    expect(closeCounter, equals(0));
    conn.close();
    conn.close();
    expect(closeCounter, equals(1));
    Connection c = await conn.connect();

    expect(connectCounter, equals(1));
    c.close();
  });

  test("connections with noreplywait should return a Future", () async {
    Connection conn = await r.connect();
    var fut = conn.noreplyWait();
    expect(fut is Future, equals(true));
    conn.close();
  });

  test("connections should return server info", () async {
    Connection conn = await r.connect();
    Map m = await conn.server();

    expect(m.keys.length, equals(3));
    expect(m.containsKey('id'), equals(true));
    expect(m.containsKey('name'), equals(true));
    expect(m.containsKey('proxy'), equals(true));
    conn.close();
  });

  group("log in with special characters ->", () {
    for (var (name, password) in [
      ('plain', 'secret'),
      ('password', 'café 密码 🔑'),
      ('josé', 'secret'),
      ('用户', 'secret'),
      // RethinkDB 2.4 drops the character after a ',' or '=' in a user name,
      // so these can only be tested at its end.
      ('comma,', 'p,w=d'),
      ('equals=', 'p,w=d'),
      ('quote"\\', 'quote"\\'),
    ]) {
      test("user $name, password $password", () async {
        Connection admin = await r.connect();
        addTearDown(admin.close);
        // Other runs of this test can use the same server.
        String user = "${await r.uuid().run(admin)}_$name";
        var users = r.db('rethinkdb').table('users');
        await users.insert({'id': user, 'password': password}).run(admin);
        addTearDown(() => users.get(user).delete().run(admin));

        Connection conn = await r.connect(user: user, password: password);
        addTearDown(conn.close);
        expect(await r.expr(2).run(conn), 2);

        await expectLater(
          r.connect(user: user, password: '${password}x'),
          throwsA(
            isA<RqlDriverError>().having(
              (e) => e.message,
              'message',
              contains('Wrong password'),
            ),
          ),
        );
      });
    }
  });
}
