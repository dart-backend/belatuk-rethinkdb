import 'package:belatuk_rethinkdb/belatuk_rethinkdb.dart';
import 'package:test/test.dart';

void main() {
  RethinkDb r = RethinkDb();
  late Connection connection;
  late String databaseName;
  final time = DateTime.utc(2020, 1, 2, 3, 4, 5);

  setUpAll(() async {
    connection = await r.connect();
    String id = await r.uuid().run(connection);
    databaseName = "test_database_${id.replaceAll("-", "")}";
    await r.dbCreate(databaseName).run(connection);
    connection.use(databaseName);
    for (var table in ['items', 'writes']) {
      await r.tableCreate(table).run(connection);
      await r.table(table).wait().run(connection);
    }
    await r
        .table('items')
        .insert([
          for (var id in [1, 2])
            {'id': id, 'time': r.nativeTime(time), 'data': r.binary('bytes')},
        ])
        .run(connection);
  });

  tearDownAll(() async {
    await r.dbDrop(databaseName).run(connection);
    connection.close();
  });

  /// Matches [time] in any time zone.
  final isTime = isA<DateTime>().having((t) => t.toUtc(), 'in UTC', time);

  group("noreply ->", () {
    const timeout = Duration(seconds: 5);

    test("completes without a reply, and the query runs", () async {
      Future write = r.table('writes').insert({'id': 'a'}).run(connection, {
        'noreply': true,
      })!;
      expect(await write.timeout(timeout), isNull);
      await connection.noreplyWait().timeout(timeout);
      expect(await r.table('writes').get('a').run(connection), {'id': 'a'});
    });

    test("replies to other queries still go to them", () async {
      var results = await Future.wait(<Future>[
        for (var i = 0; i < 20; i++)
          r.expr(i).run(connection, {'noreply': i.isEven}) as Future,
      ]).timeout(timeout);
      expect(results, [for (var i = 0; i < 20; i++) i.isEven ? null : i]);
    });

    test("fails on a closed connection", () async {
      Connection closed = await r.connect();
      closed.close();
      await expectLater(
        r.expr(1).run(closed, {'noreply': true}),
        throwsA(isA<RqlDriverError>()),
      );
    });

    test("noreply: false waits for the result", () async {
      expect(await r.expr(1).run(connection, {'noreply': false}), 1);
    });
  });

  test("a map of options is not changed, and can be used again", () async {
    var options = {'db': databaseName};
    for (var i = 0; i < 2; i++) {
      expect(await r.table('items').count().run(connection, options), 2);
    }
    expect(options, {'db': databaseName});
  });

  group("keeps null and empty maps in lists ->", () {
    const list = [
      1,
      null,
      {},
      [null, {}],
      {
        'a': [null, {}],
      },
      [],
      2,
    ];

    test("in an expression", () async {
      expect(await r.expr(list).run(connection), list);
      expect(await r.expr([null]).run(connection), [null]);
      expect(await r.expr([{}]).run(connection), [{}]);
    });

    test("in documents that are stored", () async {
      var writes = r.table('writes');
      await writes
          .insert([
            {'id': 'list', 'list': list},
          ])
          .run(connection);
      expect(await writes.get('list')('list').run(connection), list);

      await writes
          .get('list')
          .update({
            'list': [null, 3],
          })
          .run(connection);
      expect(await writes.get('list')('list').run(connection), [null, 3]);
    });

    test("in arguments of queries", () async {
      expect(await r.expr([1, null]).count().run(connection), 2);
      expect(await r.expr([1]).union([null, {}]).run(connection), [
        1,
        null,
        {},
      ]);
      expect(await r.args([null, 1]).run(connection), [null, 1]);
    });
  });

  group("converts ->", () {
    test("times in lists, at any depth", () async {
      var native = r.nativeTime(time);
      expect(
        await r
            .expr([
              native,
              [native],
              {
                'list': [native],
              },
            ])
            .run(connection),
        [
          isTime,
          [isTime],
          {
            'list': [isTime],
          },
        ],
      );
    });

    test("times and binary data that are the items of a cursor", () async {
      Cursor times = await r.table('items')('time').run(connection);
      expect(await times.toList(), [isTime, isTime]);
      Cursor data = await r.table('items')('data').run(connection);
      expect(await data.toList(), ['bytes'.codeUnits, 'bytes'.codeUnits]);
    });

    test("times and binary data in the documents of a cursor", () async {
      Cursor items = await r.table('items').run(connection);
      expect(
        await items.toList(),
        everyElement(
          allOf(
            containsPair('time', isTime),
            containsPair('data', 'bytes'.codeUnits),
          ),
        ),
      );
    });

    test("binary data of any length", () async {
      for (var length in [0, 1, 57, 58, 1000]) {
        String text = 'x' * length;
        expect(await r.binary(text).run(connection), text.codeUnits);
      }
    });

    test("times that are the groups of grouped data", () async {
      Map groups = await r.table('items').group('time').count().run(connection);
      expect(groups.keys, [isTime]);
      expect(groups.values, [2]);
    });

    test("every batch of a cursor", () async {
      Cursor times = await r
          .range(1000)
          .map((i) => r.epochTime(0).add(i))
          .run(connection);
      expect(await times.toList(), everyElement(isA<DateTime>()));
    });
  });
}
