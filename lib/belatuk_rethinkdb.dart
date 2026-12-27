/// A driver for [RethinkDB](https://rethinkdb.com/), the open-source database
/// for the realtime web.
///
/// Start with [RethinkDb], whose [RethinkDb.connect] opens a [Connection].
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'src/generated/ql2.pb.dart' as p;

import 'dart:collection';
import 'dart:convert';

import 'package:hashlib/hashlib.dart' as hashlib;
import 'package:crypto/crypto.dart';

import 'dart:math' as math;

part 'src/ast.dart';
part 'src/errors.dart';
part 'src/net.dart';
part 'src/cursor.dart';

/// The callable that [RethinkDb.add] and [RqlQuery.add] return, which lets them
/// take any number of arguments.
class AddFunction {
  final RqlQuery? _rqlQuery;

  AddFunction([this._rqlQuery]);

  Add call(dynamic obj) {
    if (_rqlQuery != null) {
      return Add([_rqlQuery, obj]);
    } else if (obj is Args) {
      return Add([obj]);
    } else {
      throw RqlDriverError("Called add with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Add(positionalArguments);
  }
}

/// The callable that [RethinkDb.and] and [RqlQuery.and] return, which lets them
/// take any number of arguments.
class AndFunction {
  final RqlQuery? _rqlQuery;

  AndFunction([this._rqlQuery]);

  And call(dynamic obj) {
    if (_rqlQuery != null) {
      return And([_rqlQuery, obj]);
    } else {
      throw RqlDriverError("Called and with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return And(positionalArguments);
  }
}

/// The callable that [RethinkDb.branch] returns, which lets it take any number
/// of arguments.
class BranchFunction {
  Branch call(dynamic test, [dynamic trueBranch, dynamic falseBranch]) {
    return Branch(test, trueBranch, falseBranch);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return Branch.fromArgs(Args(invocation.positionalArguments));
  }
}

/// The callable that [RethinkDb.div] and [RqlQuery.div] return, which lets them
/// take any number of arguments.
class DivFunction {
  final RqlQuery? _rqlQuery;

  DivFunction([this._rqlQuery]);

  Div call(dynamic number) {
    if (_rqlQuery != null) {
      return Div([_rqlQuery, number]);
    } else if (number is Args) {
      return Div([number]);
    } else {
      throw RqlDriverError("Called div with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Div(positionalArguments);
  }
}

/// The callable that [RethinkDb.eq] and [RqlQuery.eq] return, which lets them
/// take any number of arguments.
class EqFunction {
  final RqlQuery? _rqlQuery;

  EqFunction([this._rqlQuery]);

  Eq call(dynamic value) {
    if (_rqlQuery != null) {
      return Eq([_rqlQuery, value]);
    } else if (value is Args) {
      return Eq([value]);
    } else {
      throw RqlDriverError("Called eq with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Eq(positionalArguments);
  }
}

/// The callable that [RethinkDb.ge] and [RqlQuery.ge] return, which lets them
/// take any number of arguments.
class GeFunction {
  final RqlQuery? _rqlQuery;

  GeFunction([this._rqlQuery]);

  Ge call(dynamic number) {
    if (_rqlQuery != null) {
      return Ge([_rqlQuery, number]);
    } else if (number is Args) {
      return Ge([number]);
    } else {
      throw RqlDriverError("Called ge with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Ge(positionalArguments);
  }
}

/// The callable that [RethinkDb.gt] and [RqlQuery.gt] return, which lets them
/// take any number of arguments.
class GtFunction {
  final RqlQuery? _rqlQuery;

  GtFunction([this._rqlQuery]);

  Gt call(dynamic number) {
    if (_rqlQuery != null) {
      return Gt([_rqlQuery, number]);
    } else if (number is Args) {
      return Gt([number]);
    } else {
      throw RqlDriverError("Called gt with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Gt(positionalArguments);
  }
}

/// The callable that [RethinkDb.le] and [RqlQuery.le] return, which lets them
/// take any number of arguments.
class LeFunction {
  final RqlQuery? _rqlQuery;

  LeFunction([this._rqlQuery]);

  Le call(dynamic number) {
    if (_rqlQuery != null) {
      return Le([_rqlQuery, number]);
    } else if (number is Args) {
      return Le([number]);
    } else {
      throw RqlDriverError("Called le with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Le(positionalArguments);
  }
}

/// The callable that [RethinkDb.line] returns, which lets it take any number of
/// arguments.
class LineFunction {
  Line call(dynamic point1, dynamic point2) {
    return Line([point1, point2]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return Line(invocation.positionalArguments);
  }
}

/// The callable that [RethinkDb.lt] and [RqlQuery.lt] return, which lets them
/// take any number of arguments.
class LtFunction {
  final RqlQuery? _rqlQuery;

  LtFunction([this._rqlQuery]);

  Lt call(dynamic number) {
    if (_rqlQuery != null) {
      return Lt([_rqlQuery, number]);
    } else if (number is Args) {
      return Lt([number]);
    } else {
      throw RqlDriverError("Called lt with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Lt(positionalArguments);
  }
}

/// The callable that [RethinkDb.map] returns, which lets it take any number of
/// arguments.
class MapFunction {
  RqlMap call(dynamic seq, mappingFunction) {
    return RqlMap([seq], mappingFunction);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List args = List.from(invocation.positionalArguments);
    return RqlMap(args.sublist(0, args.length - 1), args.last);
  }
}

/// The callable that [RethinkDb.mul] and [RqlQuery.mul] return, which lets them
/// take any number of arguments.
class MulFunction {
  final RqlQuery? _rqlQuery;

  MulFunction([this._rqlQuery]);

  Mul call(dynamic number) {
    if (_rqlQuery != null) {
      return Mul([_rqlQuery, number]);
    } else if (number is Args) {
      return Mul([number]);
    } else {
      throw RqlDriverError("Called mul with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Mul(positionalArguments);
  }
}

/// The callable that [RethinkDb.ne] and [RqlQuery.ne] return, which lets them
/// take any number of arguments.
class NeFunction {
  final RqlQuery? _rqlQuery;

  NeFunction([this._rqlQuery]);

  Ne call(dynamic value) {
    if (_rqlQuery != null) {
      return Ne([_rqlQuery, value]);
    } else if (value is Args) {
      return Ne([value]);
    } else {
      throw RqlDriverError("Called ne with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Ne(positionalArguments);
  }
}

/// The callable that [RethinkDb.object] returns, which lets it take any number
/// of arguments.
class ObjectFunction {
  final RethinkDb _rethinkdb;

  ObjectFunction(this._rethinkdb);

  RqlObject call(dynamic args) {
    return RqlObject(args);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return _rethinkdb.object(invocation.positionalArguments);
  }
}

/// The callable that [RethinkDb.or] and [RqlQuery.or] return, which lets them
/// take any number of arguments.
class OrFunction {
  final RqlQuery? _rqlQuery;

  OrFunction([this._rqlQuery]);

  Or call(dynamic number) {
    if (_rqlQuery != null) {
      return Or([_rqlQuery, number]);
    } else {
      throw RqlDriverError("Called or with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Or(positionalArguments);
  }
}

/// The callable that [RethinkDb.polygon] returns, which lets it take any number
/// of arguments.
class PolygonFunction {
  Polygon call(dynamic point1, dynamic point2, dynamic point3) {
    return Polygon([point1, point2, point3]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return Polygon(invocation.positionalArguments);
  }
}

/// The callable that [RethinkDb.rqlDo] returns, which lets it take any number
/// of arguments.
class RqlDoFunction {
  final RethinkDb _rethinkdb;

  RqlDoFunction(this._rethinkdb);

  FunCall call(dynamic arg, [dynamic expr]) {
    return FunCall(arg, expr);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List args = List.from(invocation.positionalArguments);
    return _rethinkdb.rqlDo(args.sublist(0, args.length - 1), args.last);
  }
}

/// The callable that [RethinkDb.sub] and [RqlQuery.sub] return, which lets them
/// take any number of arguments.
class SubFunction {
  final RqlQuery? _rqlQuery;

  SubFunction([this._rqlQuery]);

  Sub call(dynamic number) {
    if (_rqlQuery != null) {
      return Sub([_rqlQuery, number]);
    } else if (number is Args) {
      return Sub([number]);
    } else {
      throw RqlDriverError("Called sub with too few values");
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    if (_rqlQuery != null) {
      positionalArguments.add(_rqlQuery);
    }
    positionalArguments.addAll(invocation.positionalArguments);
    return Sub(positionalArguments);
  }
}

/// The entry point of the driver: it opens connections and starts queries.
///
/// ```dart
/// final r = RethinkDb();
/// final conn = await r.connect(db: 'test');
///
/// await r.table('tv_shows').insert({'id': 1, 'episodes': 178}).run(conn);
/// print(await r.table('tv_shows').get(1).run(conn));
///
/// conn.close(); ```
///
/// A method of this class only builds a query. Nothing is sent to the server
/// until [RqlQuery.run] is called.
///
/// The queries follow the [RethinkDB JavaScript
/// API](https://rethinkdb.com/api/javascript/). The members that return
/// `dynamic`, such as [add] and [map], are called like methods and take any
/// number of arguments.
class RethinkDb {
  // Connection Management
  /// Connects to a RethinkDB server and logs in.
  ///
  /// * [db]: the database of the queries that do not name one.
  /// * [host] and [port]: the address of the server.
  /// * [user] and [password]: the account to log in with.
  /// * [ssl]: connects with TLS when it is given. Its `ca` is the path of the
  ///   CA certificate that the server's certificate is checked against. Without
  ///   a `ca`, as in `ssl: {}`, the system's trusted certificates are used.
  ///
  /// Fails with an [RqlDriverError] if the server cannot be reached or refuses
  /// the login.
  Future<Connection> connect({
    String db = 'test',
    String host = "localhost",
    int port = 28015,
    String user = "admin",
    String password = "",
    Map? ssl,
  }) => Connection(db, host, port, user, password, ssl).reconnect();

  /// References the database [dbName], to run a query on it such as
  /// `r.db('test').tableList()`.
  DB db(String dbName) => DB(dbName);

  /// Creates the database [dbName], whose name can have letters, digits,
  /// underscores and hyphens.
  ///
  /// The result has `dbs_created: 1` and the `config_changes`. Fails with a
  /// [ReqlOpFailedError] if the database exists.
  DbCreate dbCreate(String dbName) => DbCreate(dbName);

  /// Deletes the database [dbName] with all its tables and their data.
  ///
  /// The result has `dbs_dropped: 1`, the number of `tables_dropped` and the
  /// `config_changes`. Fails with a [ReqlOpFailedError] if the database does
  /// not exist.
  DbDrop dbDrop(String dbName) => DbDrop(dbName, {});

  /// Lists the names of all databases.
  DbList dbList() => DbList();

  /// A stream of whole numbers from [start] up to, but not including, [end].
  ///
  /// With one argument, it is the end, and the stream starts at 0. Without
  /// arguments, the stream never ends.
  Range range([dynamic start, dynamic end]) {
    if (start == null) {
      return Range.asStream();
    } else if (end == null) {
      return Range(start);
    } else {
      return Range.withStart(start, end);
    }
  }

  /// References the table [tableName] of the connection's database. Run on its
  /// own, it returns all the documents of the table as a [Cursor].
  ///
  /// [options] can have a `read_mode` of `single`, `majority` or `outdated`.
  /// For a table of another database, use [DB.table].
  Table table(String tableName, [Map? options]) => Table(tableName, options);

  /// Creates the table [tableName] in the connection's database.
  ///
  /// [options] can have `primary_key` (`id` by default), `durability` (`soft`
  /// or `hard`), `shards` and `replicas`.
  ///
  /// The result has `tables_created: 1` and the `config_changes`. Fails with a
  /// [ReqlOpFailedError] if the table exists. The table may not be ready yet
  /// when the query completes: run [RqlQuery.wait] on it first.
  TableCreate tableCreate(String tableName, [Map? options]) =>
      TableCreate(tableName, options);

  /// Lists the names of the tables in the connection's database.
  TableList tableList() => TableList();

  /// Deletes the table [tableName] of the connection's database with all its
  /// data.
  ///
  /// Fails with a [ReqlOpFailedError] if the table does not exist.
  TableDrop tableDrop(String tableName, [Map? options]) =>
      TableDrop(tableName, options);

  /// Orders by the field [attr], lowest first, in [RqlQuery.orderBy].
  Asc asc(String attr) => Asc(attr);

  /// Orders by the field [attr], highest first, in [RqlQuery.orderBy].
  Desc desc(String attr) => Desc(attr);

  /// A time from its parts, in [timezone], which is `Z` for UTC or an offset
  /// such as `+08:00`.
  ///
  /// For a time of day, give [hour], [minute] and [second] together. Without a
  /// [second], [hour] and [minute] are ignored and the time is midnight.
  Time time(
    int year,
    int month,
    int day, {
    String timezone = 'Z',
    int? hour,
    int? minute,
    num? second,
  }) {
    if (second != null) {
      return Time(Args([year, month, day, hour, minute, second, timezone]));
    } else {
      return Time(Args([year, month, day, timezone]));
    }
  }

  /// The time [val], with its offset from UTC in whole hours.
  ///
  /// The time is sent to the second: its milliseconds are dropped.
  Time nativeTime(DateTime val) => expr(val);

  /// Parses [stringTime], a date and time in ISO 8601 format such as
  /// `2013-01-01T01:01:01+00:00`. All its formats except week dates are
  /// supported.
  ///
  /// [defaultTimeZone] is the time zone of a string that has none.
  // ignore: non_constant_identifier_names
  RqlISO8601 ISO8601(String stringTime, [defaultTimeZone = "Z"]) =>
      RqlISO8601(stringTime, defaultTimeZone);

  /// The time [eptime] seconds after 1 January 1970 UTC.
  EpochTime epochTime(int eptime) => EpochTime(eptime);

  /// The time at which the server received the query, in UTC.
  ///
  /// It is the same everywhere in one query.
  Now now() => Now();

  /// Passes one or more values to a function, which is the last argument, and
  /// returns its result.
  ///
  /// ```dart
  /// r.rqlDo(3, 4, (x, y) => x.add(y)) // 7
  /// ```
  dynamic get rqlDo => RqlDoFunction(this);

  /// Chooses a value by a test: `r.branch(test, trueValue, falseValue)`.
  ///
  /// The test fails if it is `false` or `null`. More tests, each followed by
  /// its value, can come before the last value, like `else if`.
  dynamic get branch => BranchFunction();

  /// Throws a [ReqlUserError] with [message] when the server evaluates it, such
  /// as in a [branch].
  UserError error(dynamic message) => UserError(message, {});

  /// Evaluates the JavaScript expression [js] on the server, such as `'1 + 1'`.
  ///
  /// [options] can have a `timeout` in seconds.
  JavaScript js(dynamic js, [Map? options]) => JavaScript(js, options);

  /// Parses the string [json], which holds JSON, on the server.
  Json json(dynamic json) => Json(json, {});

  /// The map `{'COUNT': true}`, kept for compatibility. To count in a query,
  /// use [RqlQuery.count].
  Map count = {"COUNT": true};

  /// The map `{'SUM': attr}`, kept for compatibility. To add up in a query, use
  /// [RqlQuery.sum].
  Map sum(String attr) => {'SUM': attr};

  /// The map `{'AVG': attr}`, kept for compatibility. To average in a query,
  /// use [RqlQuery.avg].
  Map avg(String attr) => {"AVG": attr};

  /// The document that a query is visiting, as a shorter form of a function
  /// with one argument.
  ///
  /// ```dart
  /// r.table('users').filter(r.row('age').gt(17))
  /// ```
  ImplicitVar row = ImplicitVar();

  /// Makes an object from keys and values in turn: `r.object('a', 1, 'b', 2)`.
  dynamic get object => ObjectFunction(this);

  /// Passes the values of the list [args] as separate arguments of a query.
  ///
  /// ```dart
  /// r.table('users').getAll(r.args([1, 2, 3]))
  /// ```
  Args args(List args) => Args(args);

  /// Fetches [url], a string, from the server, and returns its data. JSON is
  /// converted to a value, and other text is a string.
  ///
  /// [optargs] can have:
  ///
  /// * `method`: `GET` by default, `POST`, `PUT`, `PATCH`, `DELETE` or `HEAD`.
  /// * `params`, `header` and `data`: the parameters of the URL, the headers and
  ///   the body, as maps. `data` can also be a string.
  /// * `auth`: a map with a `user` and a `pass`.
  /// * `result_format`: `auto`, `text`, `json`, `jsonp` or `binary`.
  /// * `timeout` in seconds, `attempts`, `redirects` and `verify`.
  /// * `page` and `page_limit`, to fetch several pages: `page` is `link-next`,
  ///   or a function from a map with the `params`, `header` and `body` of a page
  ///   to the URL of the next one, or `null` after the last.
  ///
  /// Fails with a [ReqlNonExistenceError] if the URL cannot be fetched.
  Http http(dynamic url, [optargs]) => Http(url, optargs);

  /// A random number.
  ///
  /// * Without arguments: a fraction from 0 up to 1.
  /// * With [left] only: a whole number from 0 up to [left].
  /// * With [left] and [right]: a whole number from [left] up to [right].
  ///
  /// The upper bound is not included. With `{'float': true}` as [options], the
  /// number is a fraction.
  Random random([int? left, int? right, options]) {
    if (right != null) {
      return Random.rightBound(left, right, options);
    } else if (left != null) {
      return Random.leftBound(left, options);
    } else {
      return Random(options);
    }
  }

  /// The logical inverse of [value], or `false` without one.
  Not not([dynamic value]) => Not(value ?? true);

  /// Applies a function, which is the last argument, to the items of one or
  /// more sequences, and returns the results.
  ///
  /// ```dart
  /// r.map([1, 2], [3, 4], (x, y) => x.add(y)) // [4, 6]
  /// ```
  dynamic get map => MapFunction();

  /// Whether all of two or more values are true: `r.and(a, b, c)`.
  dynamic get and => AndFunction();

  /// Whether any of two or more values is true: `r.or(a, b, c)`.
  dynamic get or => OrFunction();

  /// Replaces a field with [args], in [RqlQuery.merge] or [RqlQuery.update],
  /// where an object would be merged with the field's current value.
  Literal literal(dynamic args) => Literal(args);

  /// Converts the Dart value [val] to a query, so that the methods of
  /// [RqlQuery] can be called on it.
  ///
  /// [val] can be `null`, a bool, a number, a string, a [DateTime], a function,
  /// another query, or a list or map of these.
  dynamic expr(dynamic val) => RqlQuery()._expr(val);

  /// Converts the GeoJSON object [geoJson] to a geometry.
  GeoJson geojson(Map geoJson) => GeoJson(geoJson);

  /// A circle around [point], drawn as a polygon.
  ///
  /// [radius] is in metres unless the `unit` of [options] is `km`, `mi`, `nm`
  /// or `ft`. [options] can also have `num_vertices` (32 by default),
  /// `geo_system` (`WGS84` or `unit_sphere`), and `fill`, which gives a line
  /// instead of a polygon when it is `false`.
  Circle circle(dynamic point, int radius, [Map? options]) =>
      Circle(point, radius, options);

  /// The shortest distance between the point [geo1] and the circle [geo2].
  ///
  /// It is in metres unless the `unit` of [options] is `km`, `mi`, `nm` or
  /// `ft`. [options] can also have a `geo_system`.
  Distance distance(Point geo1, Circle geo2, [Map? options]) =>
      Distance(geo1, geo2, options);

  /// A line through two or more points: `r.line(p1, p2, p3)`. A point is an
  /// [RethinkDb.point] or a list of its longitude and latitude.
  dynamic get line => LineFunction();

  /// A point on the Earth, at the longitude [long] and the latitude [lat] in
  /// degrees.
  Point point(num long, num lat) => Point(long, lat);

  /// A polygon with three or more corners: `r.polygon(p1, p2, p3)`. A corner is
  /// an [RethinkDb.point] or a list of its longitude and latitude.
  dynamic get polygon => PolygonFunction();

  /// Whether two or more values are equal: `r.eq(a, b)`. See [RqlQuery.eq].
  dynamic get eq => EqFunction();

  /// Whether two or more values are not all equal: `r.ne(a, b)`. See
  /// [RqlQuery.ne].
  dynamic get ne => NeFunction();

  /// Whether each value is less than the next one: `r.lt(a, b)`.
  ///
  /// Takes two or more values, or [args] with a list of them. See
  /// [RqlQuery.lt].
  dynamic get lt => LtFunction();

  /// Whether each value is less than or equal to the next one: `r.le(a, b)`.
  ///
  /// Takes two or more values, or [args] with a list of them. See
  /// [RqlQuery.le].
  dynamic get le => LeFunction();

  /// Whether each value is greater than the next one: `r.gt(a, b)`.
  ///
  /// Takes two or more values, or [args] with a list of them. See
  /// [RqlQuery.gt].
  dynamic get gt => GtFunction();

  /// Whether each value is greater than or equal to the next one: `r.ge(a, b)`.
  ///
  /// Takes two or more values, or [args] with a list of them. See
  /// [RqlQuery.ge].
  dynamic get ge => GeFunction();

  /// Adds two or more numbers, or joins strings or arrays: `r.add(1, 2, 3)`.
  /// See [RqlQuery.add].
  dynamic get add => AddFunction();

  /// Subtracts from the first value the ones after it: `r.sub(5, 2)`. See
  /// [RqlQuery.sub].
  dynamic get sub => SubFunction();

  /// Multiplies two or more values: `r.mul(2, 3)`. See [RqlQuery.mul].
  dynamic get mul => MulFunction();

  /// Divides the first number by the ones after it: `r.div(6, 2)`. See
  /// [RqlQuery.div].
  dynamic get div => DivFunction();

  /// Binary [data], to store in a document or compare with. A result that is
  /// binary data is a list of bytes.
  Binary binary(dynamic data) => Binary(data);

  /// Monday, as [RqlQuery.dayOfWeek] gives it: 1.
  RqlTimeName monday = RqlTimeName(p.Term_TermType.MONDAY);

  /// Tuesday, as [RqlQuery.dayOfWeek] gives it: 2.
  RqlTimeName tuesday = RqlTimeName(p.Term_TermType.TUESDAY);

  /// Wednesday, as [RqlQuery.dayOfWeek] gives it: 3.
  RqlTimeName wednesday = RqlTimeName(p.Term_TermType.WEDNESDAY);

  /// Thursday, as [RqlQuery.dayOfWeek] gives it: 4.
  RqlTimeName thursday = RqlTimeName(p.Term_TermType.THURSDAY);

  /// Friday, as [RqlQuery.dayOfWeek] gives it: 5.
  RqlTimeName friday = RqlTimeName(p.Term_TermType.FRIDAY);

  /// Saturday, as [RqlQuery.dayOfWeek] gives it: 6.
  RqlTimeName saturday = RqlTimeName(p.Term_TermType.SATURDAY);

  /// Sunday, as [RqlQuery.dayOfWeek] gives it: 7.
  RqlTimeName sunday = RqlTimeName(p.Term_TermType.SUNDAY);

  /// January, as [RqlQuery.month] gives it: 1.
  RqlTimeName january = RqlTimeName(p.Term_TermType.JANUARY);

  /// February, as [RqlQuery.month] gives it: 2.
  RqlTimeName february = RqlTimeName(p.Term_TermType.FEBRUARY);

  /// March, as [RqlQuery.month] gives it: 3.
  RqlTimeName march = RqlTimeName(p.Term_TermType.MARCH);

  /// April, as [RqlQuery.month] gives it: 4.
  RqlTimeName april = RqlTimeName(p.Term_TermType.APRIL);

  /// May, as [RqlQuery.month] gives it: 5.
  RqlTimeName may = RqlTimeName(p.Term_TermType.MAY);

  /// June, as [RqlQuery.month] gives it: 6.
  RqlTimeName june = RqlTimeName(p.Term_TermType.JUNE);

  /// July, as [RqlQuery.month] gives it: 7.
  RqlTimeName july = RqlTimeName(p.Term_TermType.JULY);

  /// August, as [RqlQuery.month] gives it: 8.
  RqlTimeName august = RqlTimeName(p.Term_TermType.AUGUST);

  /// September, as [RqlQuery.month] gives it: 9.
  RqlTimeName september = RqlTimeName(p.Term_TermType.SEPTEMBER);

  /// October, as [RqlQuery.month] gives it: 10.
  RqlTimeName october = RqlTimeName(p.Term_TermType.OCTOBER);

  /// November, as [RqlQuery.month] gives it: 11.
  RqlTimeName november = RqlTimeName(p.Term_TermType.NOVEMBER);

  /// December, as [RqlQuery.month] gives it: 12.
  RqlTimeName december = RqlTimeName(p.Term_TermType.DECEMBER);

  /// A key lower than any other, for [RqlQuery.between].
  RqlConstant minval = RqlConstant(p.Term_TermType.MINVAL);

  /// A key higher than any other, for [RqlQuery.between].
  RqlConstant maxval = RqlConstant(p.Term_TermType.MAXVAL);

  /// A random UUID, or the UUID that always goes with [str] when it is given.
  Uuid uuid([String? str]) => Uuid(str);
}
