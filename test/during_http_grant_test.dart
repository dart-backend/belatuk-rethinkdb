import 'package:belatuk_rethinkdb/belatuk_rethinkdb.dart';
import 'package:test/test.dart';

void main() {
  RethinkDb r = RethinkDb();
  late Connection connection;

  setUpAll(() async => connection = await r.connect());
  tearDownAll(() => connection.close());

  group("during ->", () {
    final start = DateTime.utc(2020, 1, 1);
    final end = DateTime.utc(2020, 1, 3);

    test("takes DateTimes, without the end by default", () async {
      Future<dynamic> during(DateTime time) async =>
          await r.expr(time).during(start, end).run(connection);
      expect(await during(start), isTrue);
      expect(await during(DateTime.utc(2020, 1, 2)), isTrue);
      expect(await during(end), isFalse);
      expect(await during(DateTime.utc(2019)), isFalse);
    });

    test("takes queries", () async {
      expect(
        await r.now().during(r.now().sub(60), r.now().add(60)).run(connection),
        isTrue,
      );
    });

    test("takes the bounds", () async {
      expect(
        await r
            .expr(end)
            .during(start, end, {'right_bound': 'closed'})
            .run(connection),
        isTrue,
      );
      expect(
        await r
            .expr(start)
            .during(start, end, {'left_bound': 'open'})
            .run(connection),
        isFalse,
      );
    });
  });

  // The server fetches its own administration console, on its default port.
  group("http ->", () {
    const url = 'http://localhost:8080/';

    test("fetches a URL", () async {
      expect(
        await r.http(url).run(connection),
        contains('RethinkDB Administration Console'),
      );
    });

    test("takes options", () async {
      expect(
        await r.http(url, {'result_format': 'binary'}).run(connection),
        isA<List<int>>(),
      );
      // Each page is fetched, up to the limit.
      Cursor pages = await r
          .http(url, {'page': (page) => url, 'page_limit': 2})
          .run(connection);
      expect(await pages.toList(), hasLength(2));
    });

    test("fails if the URL cannot be fetched", () async {
      await expectLater(
        r.http('${url}missing', {'attempts': 1}).run(connection),
        throwsA(isA<ReqlNonExistenceError>()),
      );
    });
  });

  group("grant ->", () {
    late String user;
    late DB db;
    late Connection userConnection;

    setUp(() async {
      String id = await r.uuid().run(connection);
      user = "user_$id";
      String databaseName = "test_database_${id.replaceAll("-", "")}";
      db = r.db(databaseName);
      await r.dbCreate(databaseName).run(connection);
      addTearDown(() => r.dbDrop(databaseName).run(connection));
      await db.tableCreate('items').run(connection);
      await db.table('items').wait().run(connection);

      var users = r.db('rethinkdb').table('users');
      await users.insert({'id': user, 'password': 'secret'}).run(connection);
      addTearDown(() => users.get(user).delete().run(connection));
      userConnection = await r.connect(user: user, password: 'secret');
      addTearDown(userConnection.close);
    });

    Future<dynamic> read() async =>
        await db.table('items').count().run(userConnection);

    final isRefused = throwsA(isA<ReqlPermissionError>());

    test("sets the permissions on a database", () async {
      await expectLater(read(), isRefused);

      Map result = await db.grant(user, {'read': true}).run(connection);
      expect(result['granted'], 1);
      expect(result['permissions_changes'][0]['new_val'], {'read': true});
      expect(await read(), 0);
      await expectLater(
        db.table('items').insert({'id': 1}).run(userConnection),
        isRefused,
      );
    });

    test("sets and removes the permissions on a table", () async {
      await db.grant(user, {'read': true}).run(connection);
      await db.table('items').grant(user, {'read': false}).run(connection);
      await expectLater(read(), isRefused);

      // Without its own permission, the table has that of the database.
      await db.table('items').grant(user, {'read': null}).run(connection);
      expect(await read(), 0);
    });
  });
}
