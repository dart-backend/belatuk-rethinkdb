part of '../belatuk_rethinkdb.dart';

/// How deep the lists and maps in a value can be nested, before it is refused
/// with an [RqlDriverError].
const defaultNestingDepth = 20;

/// Splits the arguments of a call into a list of the arguments and, if the last
/// one is a map of options, that map. With [optionsNames], a map with any other
/// key is an argument.
List buildInvocationParams(
  List<dynamic> positionalArguments, [
  List<String>? optionsNames,
]) {
  List argsList = [];
  argsList.addAll(positionalArguments);
  Map? options = {};
  if (argsList.length > 1 && argsList.last is Map) {
    if (optionsNames == null) {
      options = argsList.removeLast();
    } else {
      Map lastArgument = argsList.last;
      bool isOptions = true;
      lastArgument.forEach((key, _) {
        if (!optionsNames.contains(key)) {
          isOptions = false;
        }
      });
      if (isOptions) {
        options = argsList.removeLast();
      }
    }
  }
  List invocationParams = [argsList];
  if (options!.isNotEmpty) {
    invocationParams.add(options);
  }
  return invocationParams;
}

// TODO: handle index.
// TODO: handle multi.
/// The callable that [RqlQuery.group] returns, which lets it take any number of
/// arguments.
class GroupFunction {
  final RqlQuery? _rqlQuery;

  GroupFunction([this._rqlQuery]);

  Group call(dynamic args) {
    if (args is List) {
      return Group(_rqlQuery, args, null);
    } else {
      return Group(_rqlQuery, [args], null);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    positionalArguments.addAll(invocation.positionalArguments);
    List invocationParams = buildInvocationParams(positionalArguments, [
      'index',
      'multi',
    ]);
    return Group(
      _rqlQuery,
      invocationParams[0],
      invocationParams.length == 2 ? invocationParams[1] : null,
    );
  }
}

/// The callable that [RqlQuery.hasFields] returns, which lets it take any
/// number of arguments.
class HasFieldsFunction {
  final RqlQuery? _rqlQuery;

  HasFieldsFunction([this._rqlQuery]);

  HasFields call(dynamic items) {
    return HasFields(_rqlQuery, items);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    positionalArguments.addAll(invocation.positionalArguments);
    return HasFields(_rqlQuery, buildInvocationParams(positionalArguments));
  }
}

/// The callable that [RqlQuery.merge] returns, which lets it take any number of
/// arguments.
class MergeFunction {
  final RqlQuery? _rqlQuery;

  MergeFunction([this._rqlQuery]);

  Merge call(dynamic obj) {
    return Merge([_rqlQuery, obj]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    positionalArguments.add(_rqlQuery);
    positionalArguments.addAll(invocation.positionalArguments);
    return Merge(positionalArguments);
  }
}

/// The callable that [RqlQuery.pluck] returns, which lets it take any number of
/// arguments.
class PluckFunction {
  final RqlQuery? _rqlQuery;

  PluckFunction([this._rqlQuery]);

  Pluck call(dynamic args) {
    return Pluck(_rqlQuery!._listify(args, _rqlQuery));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    positionalArguments.addAll(invocation.positionalArguments);
    return Pluck(
      _rqlQuery!._listify(
        buildInvocationParams(positionalArguments),
        _rqlQuery,
      ),
    );
  }
}

/// The callable that [RqlQuery.union] returns, which lets it take any number of
/// arguments.
class UnionFunction {
  final RqlQuery? _rqlQuery;

  UnionFunction([this._rqlQuery]);

  Union call(dynamic sequence) {
    return Union(_rqlQuery, [sequence]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    positionalArguments.addAll(invocation.positionalArguments);
    List invocationParams = buildInvocationParams(positionalArguments, [
      'interleave',
    ]);
    return Union(
      _rqlQuery,
      invocationParams[0],
      invocationParams.length == 2 ? invocationParams[1] : null,
    );
  }
}

/// The callable that [RqlQuery.without] returns, which lets it take any number
/// of arguments.
class WithoutFunction {
  final RqlQuery? _rqlQuery;

  WithoutFunction([this._rqlQuery]);

  Without call(dynamic items) {
    return Without(_rqlQuery!._listify(items, _rqlQuery));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    positionalArguments.addAll(invocation.positionalArguments);
    return Without(
      _rqlQuery!._listify(
        buildInvocationParams(positionalArguments),
        _rqlQuery,
      ),
    );
  }
}

/// The callable that [RqlQuery.withFields] returns, which lets it take any
/// number of arguments.
class WithFieldsFunction {
  final RqlQuery? _rqlQuery;

  WithFieldsFunction([this._rqlQuery]);

  WithFields call(dynamic items) {
    return WithFields(_rqlQuery, items);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List positionalArguments = [];
    positionalArguments.addAll(invocation.positionalArguments);
    return WithFields(_rqlQuery, buildInvocationParams(positionalArguments));
  }
}

/// The callable that [RqlQuery.map] returns, which lets it take more sequences
/// before the function.
class RqlMapFunction {
  final RqlQuery _rqlQuery;

  RqlMapFunction(this._rqlQuery);

  RqlMap call(dynamic mappingFunction) {
    if (mappingFunction is List) {
      mappingFunction.insert(0, _rqlQuery);
      var item = _rqlQuery._funcWrap(
        mappingFunction.removeLast(),
        mappingFunction.length,
      );
      return RqlMap(mappingFunction, item);
    }
    return RqlMap([_rqlQuery], mappingFunction);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List mappingFunction = List.from(invocation.positionalArguments);
    mappingFunction.insert(0, _rqlQuery);
    var item = _rqlQuery._funcWrap(
      mappingFunction.removeLast(),
      mappingFunction.length,
    );
    return RqlMap(mappingFunction, item);
  }
}

/// A query, or a part of one. Each method returns a new query that applies a
/// command to this one, and [run] sends it.
///
/// The classes that extend this one are the terms of the query language. They
/// are made by the methods here and in [RethinkDb], and are rarely needed by
/// themselves.
///
/// An argument that is `null` is left out of the query, but not one in a list or
/// a map. To send a `null` as an argument, use `r.expr(null)`. The members that return `dynamic`, such as [add] and
/// [pluck], are called like methods and take any number of arguments.
class RqlQuery {
  /// The type of this term in the protocol.
  p.Term_TermType get tt => p.Term_TermType.ERROR;

  /// The arguments of this term, each a query.
  List args = [];

  /// The options of this term by name, each a query.
  Map optargs = {};

  /// Creates a term from [args] and [optargs], converting each to a query as
  /// [RethinkDb.expr] does. Arguments that are `null` are left out.
  RqlQuery([List? args, Map? optargs]) {
    if (args != null) {
      for (var e in args) {
        if (_checkIfOptions(e, tt)) {
          optargs ??= e;
        } else if (e != null) {
          this.args.add(_expr(e));
        }
      }
    }

    if (optargs != null) {
      optargs.forEach((k, v) {
        if ((k == "conflict") && (v is Function)) {
          this.optargs[k] = _expr(v, defaultNestingDepth, 3);
        } else if ((k == "page") && (v is Function)) {
          this.optargs[k] = _expr(v, defaultNestingDepth, 1);
        } else {
          this.optargs[k] = _expr(v);
        }
      });
    }
  }

  dynamic _expr(
    dynamic val, [
    dynamic nestingDepth = defaultNestingDepth,
    int argsCount = 0,
  ]) {
    //var t_name = val.toString();
    //print("=== Func: $t_name ===-");

    if (nestingDepth <= 0) {
      throw RqlDriverError("Nesting depth limit exceeded");
    }

    if (nestingDepth is int == false) {
      throw RqlDriverError("Second argument to `r.expr` must be a number.");
    }

    if (val is RqlQuery) {
      return val;
    } else if (val is List) {
      for (var v in val) {
        v = _expr(v, nestingDepth - 1, argsCount);
      }

      return MakeArray(val);
    } else if (val is Map) {
      Map obj = {};

      val.forEach((k, v) {
        obj[k] = _expr(v, nestingDepth - 1, argsCount);
      });

      return MakeObj(obj);
    } else if (val is Function) {
      return Func(val, argsCount);
    } else if (val is DateTime) {
      return Time(
        Args([
          val.year,
          val.month,
          val.day,
          val.hour,
          val.minute,
          val.second,
          _formatTimeZoneOffset(val),
        ]),
      );
    }
    return Datum(val);
  }

  String _formatTimeZoneOffset(DateTime val) {
    String tz = val.timeZoneOffset.inHours.toString();

    if (!val.timeZoneOffset.inHours.isNegative) {
      tz = "+$tz";
    }

    if (tz.length == 2) {
      tz = tz.replaceRange(0, 1, "${tz[0]}0");
    }

    return tz;
  }

  /// Sends this query on the connection [c], and completes with its result.
  ///
  /// A sequence of a table is a [Cursor], and a changefeed is a [Feed] or a
  /// similar class. An array is a [List], an object is a [Map], a time is a
  /// local [DateTime], and binary data is a list of bytes.
  ///
  /// [globalOptargs] is a map of options:
  ///
  /// * `db`: the name of the database, instead of the connection's.
  /// * `noreply`: when `true`, the server sends no reply. The future completes
  ///   with `null` once the query is sent, and an error of the query is lost.
  ///   [Connection.noreplyWait] waits until such queries are done.
  /// * `profile`: when `true`, the result is a map with the `value` and its
  ///   `profile`.
  /// * `read_mode`, `durability`, `array_limit` and the other options that the
  ///   server handles.
  ///
  /// Fails with an [RqlError] if the server returns an error, or an
  /// [RqlDriverError] if the connection is closed.
  Future? run(Connection c, [dynamic globalOptargs]) {
    //if (c == null) {
    //  throw RqlDriverError("RqlQuery.run must be given a connection to run.");
    //}

    return c._start(this, globalOptargs);
  }

  //since a term that may take multiple options can now be passed
  //one or two, we can't know if the final argument in a query
  //is actually an option or just another arg.  _check_if_options
  //checks if all of the keys in the object are in options
  dynamic _checkIfOptions(dynamic obj, p.Term_TermType? tt) {
    if (obj is Map == false) {
      return false;
    } else {
      List? options = _RqlAllOptions(tt).options;

      return obj.keys.every(options!.contains);
    }
  }

  /// This query in the form that is sent to the server as JSON.
  dynamic build() {
    List res = [];

    res.add(tt.value);

    List argList = [];
    for (var arg in args) {
      if (arg != null) {
        argList.add(arg.build());
      }
    }
    res.add(argList);

    if (optargs.isNotEmpty) {
      Map optArgsMap = {};
      optargs.forEach((k, v) {
        optArgsMap[k] = v.build();
      });
      res.add(optArgsMap);
    }
    return res;
  }

  dynamic _recursivelyConvertPseudotypes(dynamic obj, formatOpts) {
    if (obj is Map) {
      obj.forEach((k, v) {
        (obj as Map)[k] = _recursivelyConvertPseudotypes(v, formatOpts);
      });
      obj = _convertPseudotype(obj, formatOpts);
    } else if (obj is List) {
      for (int i = 0; i < obj.length; i++) {
        obj[i] = _recursivelyConvertPseudotypes(obj[i], formatOpts);
      }
    }
    return obj;
  }

  List _listify(Object? args, [parg]) {
    if (args is List) {
      args.insert(0, parg);
      return args;
    } else {
      if (args != null) {
        if (parg != null) {
          return [parg, args];
        } else {
          return [args];
        }
      } else {
        return [];
      }
    }
  }

  bool _ivarScan(dynamic query) {
    if (query is! RqlQuery) {
      return false;
    }

    if (query is ImplicitVar) {
      return true;
    }
    if (query.args.any(_ivarScan)) {
      return true;
    }

    var optArgKeys = query.optargs.values;

    if (optArgKeys.any(_ivarScan)) {
      return true;
    }
    return false;
  }

  // Called on arguments that should be functions
  dynamic _funcWrap(dynamic val, [int argsCount = 0]) {
    val = _expr(val, defaultNestingDepth, argsCount);
    if (_ivarScan(val)) {
      return Func((x) => val, argsCount);
    }
    return val;
  }

  DateTime _reqlTypeTimeToDatetime(Map obj) {
    if (obj["epoch_time"] == null) {
      throw RqlDriverError(
        'pseudo-type TIME object $obj does not have expected field "epoch_time".',
      );
    } else {
      String s = obj["epoch_time"].toString();
      if (s.contains(".")) {
        List l = s.split('.');
        while (l[1].length < 3) {
          l[1] = l[1] + "0";
        }
        s = l.join("");
      } else {
        s += "000";
      }
      return DateTime.fromMillisecondsSinceEpoch(int.parse(s));
    }
  }

  Map _reqlTypeGroupedDataToObject(Map obj) {
    if (obj['data'] == null) {
      throw RqlDriverError(
        'pseudo-type GROUPED_DATA object $obj does not have the expected field "data".',
      );
    }

    Map retObj = {};
    obj['data'].forEach((e) {
      retObj[e[0]] = e[1];
    });
    return retObj;
  }

  dynamic _convertPseudotype(Map obj, Map? formatOpts) {
    String? reqlType = obj['\$reql_type\$'];
    if (reqlType != null) {
      if (reqlType == 'TIME') {
        if (formatOpts == null || formatOpts.isEmpty) {
          formatOpts = {"time_format": "native"};
        }
        String timeFormat = formatOpts['time_format'];
        if (timeFormat == 'native') {
          // Convert to native dart DateTime
          return _reqlTypeTimeToDatetime(obj);
        } else if (timeFormat != 'raw') {
          throw RqlDriverError("Unknown time_format run option $timeFormat.");
        }
      } else if (reqlType == 'GROUPED_DATA') {
        if (formatOpts == null ||
            formatOpts.isEmpty ||
            formatOpts['group_format'] == 'native') {
          return _reqlTypeGroupedDataToObject(obj);
        } else if (formatOpts['group_format'] != 'raw') {
          throw RqlDriverError(
            "Unknown group_format run option ${formatOpts['group_format']}.",
          );
        }
      } else if (reqlType == "BINARY") {
        if (formatOpts == null ||
            formatOpts.isEmpty ||
            formatOpts["binary_format"] == "native") {
          return _reqlTypeBinaryToBytes(obj);
        } else {
          throw RqlDriverError(
            "Unknown binary_format run option: ${formatOpts["binary_format"]}",
          );
        }
      } else if (reqlType == "GEOMETRY") {
        obj.remove('\$reql_type\$');
        return obj;
      } else {
        throw RqlDriverError("Unknown pseudo-type $reqlType");
      }
    }

    return obj;
  }

  Uint8List _reqlTypeBinaryToBytes(Map obj) {
    // The server breaks long data into lines.
    return base64.decode(obj['data'].replaceAll(RegExp(r'\s'), ''));
  }

  /// Changes the documents of this table or selection.
  ///
  /// [args] is a map of the fields to change, or a function from a document to
  /// that map. [options] can have `durability`, `return_changes` and
  /// `non_atomic`.
  ///
  /// The result counts the documents that were `replaced`, `unchanged`,
  /// `skipped` and so on.
  Update update(dynamic args, [options]) =>
      Update(this, _funcWrap(args, 1), options);

  // Comparison operators
  /// Whether this value is equal to the ones given: `x.eq(y)`.
  ///
  /// An argument that is `null` is left out: compare with `r.expr(null)`
  /// instead.
  dynamic get eq => EqFunction(this);

  /// Whether this value is different from the one given: `x.ne(y)`. For `null`,
  /// give `r.expr(null)`.
  dynamic get ne => NeFunction(this);

  /// Whether this value is less than the one given: `x.lt(y)`.
  dynamic get lt => LtFunction(this);

  /// Whether this value is less than or equal to the one given: `x.le(y)`.
  dynamic get le => LeFunction(this);

  /// Whether this value is greater than the one given: `x.gt(y)`.
  dynamic get gt => GtFunction(this);

  /// Whether this value is greater than or equal to the one given: `x.ge(y)`.
  dynamic get ge => GeFunction(this);

  // Numeric operators
  /// The logical inverse of this value.
  Not not() => Not(this);

  /// Adds the values given to this number or time, or joins them to this string
  /// or array: `x.add(y)`.
  dynamic get add => AddFunction(this);

  /// Subtracts the values given from this number or time: `x.sub(y)`.
  dynamic get sub => SubFunction(this);

  /// Multiplies this number by the values given, or repeats this array:
  /// `x.mul(y)`.
  dynamic get mul => MulFunction(this);

  /// Divides this number by the values given: `x.div(y)`.
  dynamic get div => DivFunction(this);

  /// The remainder of dividing this number by [other].
  Mod mod(dynamic other) => Mod(this, other);

  /// Whether this value and all the ones given are true: `x.and(y)`.
  dynamic get and => AndFunction(this);

  /// Whether this value or any of the ones given is true: `x.or(y)`.
  dynamic get or => OrFunction(this);

  /// Whether this sequence has the item [args], or an item for which the
  /// function [args] is true.
  ///
  /// A list is one item: it is not a list of items to look for.
  Contains contains(dynamic args) => Contains(this, _funcWrap(args, 1));

  /// Whether this object has all the fields given, with values other than
  /// `null`. On a sequence, it keeps the objects that have them:
  /// `x.hasFields('name', 'age')`.
  dynamic get hasFields => HasFieldsFunction(this);

  /// The objects of this sequence that have all the fields given, with only
  /// those fields: `x.withFields('name', 'age')`.
  dynamic get withFields => WithFieldsFunction(this);

  /// The field names of this object.
  Keys keys() => Keys(this);

  /// The field values of this object.
  Values values() => Values(this);

  /// A changefeed of this table, document or selection: a stream that gets each
  /// change as a map with its `old_val` and `new_val`.
  ///
  /// [opts] can have `squash`, `changefeed_queue_size`, `include_initial`,
  /// `include_states`, `include_types` and, after an [orderBy] with a [limit],
  /// `include_offsets`.
  Changes changes([Map? opts]) => Changes(this, opts);

  // Polymorphic object/sequence operations
  /// Only the given fields of this object, or of each object of this sequence:
  /// `x.pluck('name', 'age')`.
  dynamic get pluck => PluckFunction(this);

  /// This object, or each object of this sequence, without the given fields:
  /// `x.without('name', 'age')`.
  dynamic get without => WithoutFunction(this);

  /// Passes this value to the function [arg], and returns its result.
  ///
  /// To pass more values, give them as a `List<dynamic>` in [arg], and the
  /// function as [expression]:
  ///
  /// ```dart
  /// r.expr(3).rqlDo(<dynamic>[4], (x, y) => x.add(y)) // 7
  /// ```
  FunCall rqlDo(dynamic arg, [expression]) {
    if (expression == null) {
      return FunCall(this, _funcWrap(arg, 1));
    } else {
      return FunCall(_listify(arg, this), _funcWrap(expression, arg.length));
    }
  }

  /// The list [args], if this value is `null` or a field it needs is missing.
  Default rqlDefault(List args) => Default(this, args);

  /// Replaces the documents of this table or selection with new ones, which
  /// keep their primary keys.
  ///
  /// [expr] is the new document, or a function from the old one to it.
  /// [options] can have `durability`, `return_changes` and `non_atomic`.
  Replace replace(dynamic expr, [options]) =>
      Replace(this, _funcWrap(expr, 1), options);

  /// Deletes the documents of this table or selection. [options] can have
  /// `durability` and `return_changes`.
  Delete delete([Map? options]) => Delete(this, options);

  // Rql type inspection
  /// Converts this value to [type], such as `string`, `number`, `array`,
  /// `object` or `binary`.
  CoerceTo coerceTo(String type) => CoerceTo(this, type);

  /// Turns grouped data into an array of objects, each with its `group` and
  /// `reduction`, so that later commands apply to the groups.
  Ungroup ungroup() => Ungroup(this);

  /// The name of the type of this value, such as `NUMBER` or `TABLE`.
  TypeOf typeOf() => TypeOf(this);

  /// This object with the fields of the objects given: `x.merge(y)`. A later
  /// field wins, and objects in fields are merged too.
  ///
  /// A Dart function is not supported here, unless it is wrapped in a [Func].
  dynamic get merge => MergeFunction(this);

  /// This array with [val] added at its end.
  Append append(dynamic val) => Append(this, val);

  /// This number rounded down.
  Floor floor() => Floor(this);

  /// This number rounded up.
  Ceil ceil() => Ceil(this);

  /// This number rounded to the nearest whole number.
  Round round() => Round(this);

  /// This array with [val] added at its start.
  Prepend prepend(dynamic val) => Prepend(this, val);

  /// This array without the items that are in [ar].
  Difference difference(List ar) => Difference(this, ar);

  /// The distinct items of this array, with [val] added.
  SetInsert setInsert(dynamic val) => SetInsert(this, val);

  /// The distinct items of this array and of [ar].
  SetUnion setUnion(dynamic ar) => SetUnion(this, ar);

  /// The distinct items that are both in this array and in [ar].
  SetIntersection setIntersection(dynamic ar) => SetIntersection(this, ar);

  /// The distinct items of this array that are not in [ar].
  SetDifference setDifference(dynamic ar) => SetDifference(this, ar);

  /// The field [index] of this object, or of each object of this sequence that
  /// has it.
  GetField getField(dynamic index) => GetField(this, index);

  /// The item at [index] of this sequence, counted from 0, or from the end when
  /// it is negative.
  Nth nth(int index) => Nth(this, index);

  /// Matches this string with the regular expression [regex], in RE2 syntax.
  ///
  /// The result is `null` without a match, or a map with the `str` that
  /// matched, its `start` and `end`, and its `groups`.
  Match match(String regex) => Match(this, regex);

  /// Splits this string at each [seperator], a space by default, at most
  /// [maxSplits] times.
  Split split([String seperator = " ", maxSplits]) =>
      Split(this, seperator, maxSplits);

  /// This string in upper case.
  Upcase upcase() => Upcase(this);

  /// This string in lower case.
  Downcase downcase() => Downcase(this);

  /// Whether this sequence has no items.
  IsEmpty isEmpty() => IsEmpty(this);

  /// The items of this sequence from [start] up to, but not including, [end],
  /// or to its end.
  ///
  /// [options] can have a `left_bound` and a `right_bound`, each `open` or
  /// `closed`.
  Slice slice(int start, [end, Map? options]) =>
      Slice(this, start, end, options);

  /// Combines the items of this sequence in order, starting with [base].
  ///
  /// [function] takes the value so far and an item, and returns the next value.
  /// It must be wrapped in a [Func]:
  ///
  /// ```dart
  /// r.expr([3, 1, 2]).fold(0, Func((acc, x) => acc.add(x), 2)) // 6
  /// ```
  ///
  /// [options] can have the functions `emit` and `final_emit`, wrapped in the
  /// same way.
  Fold fold(dynamic base, dynamic function, [Map? options]) =>
      Fold(this, base, function, options);

  /// This sequence without its first [i] items.
  Skip skip(int i) => Skip(this, i);

  /// The first [i] items of this sequence.
  Limit limit(int i) => Limit(this, i);

  /// Combines the items of this sequence into one value.
  ///
  /// [reductionFunction] takes two items, or results of itself, in any order,
  /// and returns their combination. [base] is a map of options, and the server
  /// ignores a `base` in it.
  Reduce reduce(dynamic reductionFunction, [base]) =>
      Reduce(this, _funcWrap(reductionFunction, 2), base);

  /// The sum of this sequence of numbers.
  ///
  /// For a field, use `x('age').sum()`: RethinkDB 2.4 refuses the field names
  /// in [args] with a [ReqlQueryLogicError].
  Sum sum([List? args]) => Sum(this, args);

  /// The average of this sequence of numbers.
  ///
  /// For a field, use `x('age').avg()`: RethinkDB 2.4 refuses the field names
  /// in [args] with a [ReqlQueryLogicError].
  Avg avg([List? args]) => Avg(this, args);

  /// The lowest item of this sequence.
  ///
  /// For a field, use `x('age').min()`: RethinkDB 2.4 refuses the field names
  /// in [args] with a [ReqlQueryLogicError].
  Min min([List? args]) => Min(this, args);

  /// The highest item of this sequence.
  ///
  /// For a field, use `x('age').max()`: RethinkDB 2.4 refuses the field names
  /// in [args] with a [ReqlQueryLogicError].
  Max max([List? args]) => Max(this, args);

  /// Applies a function to each item of this sequence, and returns the results:
  /// `x.map((item) => item.mul(2))`.
  dynamic get map => RqlMapFunction(this);

  /// The items of this sequence that match [expr].
  ///
  /// [expr] is a map of fields and their values, a function from an item to
  /// whether it matches, or an expression with [RethinkDb.row]. [options] can
  /// have a `default`, which tells whether an item that lacks a field matches.
  Filter filter(dynamic expr, [Map? options]) =>
      Filter(this, _funcWrap(expr, 1), options);

  /// Applies [mappingFunction], which returns a sequence, to each item of this
  /// sequence, and joins the results into one sequence.
  ConcatMap concatMap(dynamic mappingFunction) =>
      ConcatMap(this, _funcWrap(mappingFunction, 1));

  /// The document of this table whose primary key is [id], or `null` if there
  /// is none.
  Get get(dynamic id) => Get(this, id);

  /// Sorts this sequence.
  ///
  /// [attrs] is a field name, an [RethinkDb.asc] or [RethinkDb.desc], or a
  /// growable list of these. A function must be wrapped in a [Func].
  ///
  /// To sort a table by an index, which is faster and has no limit on its size,
  /// give the index as a map in [attrs] or in [index]:
  ///
  /// ```dart
  /// r.table('users').orderBy({'index': r.desc('age')})
  /// ```
  OrderBy orderBy(dynamic attrs, [index]) {
    if (attrs is Map && attrs.containsKey("index")) {
      index = attrs;
      attrs = [];

      index.forEach((k, ob) {
        if (ob is Asc || ob is Desc) {
          //do nothing
        } else {
          ob = _funcWrap(ob, 1);
        }
      });
    } else if (attrs is List) {
      if (index is Map == false && index != null) {
        attrs.add(index);
        index = null;
      }
      for (var ob in attrs) {
        if (ob is Asc || ob is Desc) {
          //do nothing
        } else {
          ob = _funcWrap(ob, 1);
        }
      }
    } else {
      List tmp = [];
      tmp.add(attrs);
      if (index is Map == false && index != null) {
        tmp.add(index);
        index = null;
      }
      attrs = tmp;
    }

    return OrderBy(_listify(attrs, this), index);
  }

  /// The same as [add].
  dynamic operator +(dynamic other) => add(other);

  /// The same as [sub].
  dynamic operator -(dynamic other) => sub(other);

  /// The same as [mul].
  dynamic operator *(dynamic other) => mul(other);

  /// The same as [div].
  dynamic operator /(dynamic other) => div(other);
  // TODO see if we can still do this. != isn't assignable so maybe
  // it makes more sense not to do == anyway.
  //operator ==(other) => this.eq(other);
  /// The same as [le].
  dynamic operator <=(dynamic other) => le(other);

  /// The same as [ge].
  dynamic operator >=(dynamic other) => ge(other);

  /// The same as [lt].
  dynamic operator <(dynamic other) => lt(other);

  /// The same as [gt].
  dynamic operator >(dynamic other) => gt(other);

  /// The same as [mod], but [other] must be a [Mod]. For a number, use [mod].
  Mod operator %(Mod other) => mod(other);

  /// The same as [pluck]: an object with only the field [attr]. For the value
  /// of the field, use [getField], or call this query as in `x('name')`.
  dynamic operator [](dynamic attr) => pluck(attr);

  /// The documents of this table whose keys are from [lowerKey] up to, but not
  /// including, [upperKey].
  ///
  /// [RethinkDb.minval] and [RethinkDb.maxval] leave out a limit. [options] can
  /// have an `index` to use instead of the primary key, and a `left_bound` and
  /// a `right_bound`, each `open` or `closed`.
  Between between(dynamic lowerKey, [dynamic upperKey, Map? options]) =>
      Between(this, lowerKey, upperKey, options);

  /// The items of this sequence without duplicates.
  Distinct distinct() => Distinct(this);

  /// The number of items in this sequence, or of those that match [filter],
  /// which is a value or a function.
  Count count([dynamic filter]) {
    if (filter == null) return Count(this);
    return Count(this, _funcWrap(filter, 1));
  }

  /// The items of this sequence and of the ones given: `x.union(y, z)`.
  ///
  /// An argument is a table, another query for a sequence, or a list. A map or
  /// another plain value is added as one item.
  ///
  /// The last argument can be the option `interleave`: `false` keeps the
  /// sequences in order, and a field name merges sequences sorted by it.
  dynamic get union => UnionFunction(this);

  /// The pairs of an item of this sequence and one of [otherSequence] for which
  /// [predicate] is true, each as a map with a `left` and a `right`.
  ///
  /// [predicate] takes the two items, and must be wrapped in a [Func], as in
  /// `Func((x, y) => x('id').eq(y('id')), 2)`. [eqJoin] is faster.
  InnerJoin innerJoin(dynamic otherSequence, [dynamic predicate]) =>
      InnerJoin(this, otherSequence, predicate);

  /// The same as [innerJoin], with the items of this sequence that match none
  /// too, without a `right`.
  OuterJoin outerJoin(dynamic otherSequence, [dynamic predicate]) =>
      OuterJoin(this, otherSequence, predicate);

  /// Joins the items of this sequence to the documents of [otherTable] whose
  /// primary key is the value of [leftAttr].
  ///
  /// [leftAttr] is a field name or a function. [options] can have an `index` of
  /// [otherTable] to use instead of its primary key, and `ordered`. Each result
  /// is a map with a `left` and a `right`, which [zip] merges.
  EqJoin eqJoin(dynamic leftAttr, [dynamic otherTable, Map? options]) =>
      EqJoin(this, _funcWrap(leftAttr, 1), otherTable, options);

  /// Merges the `left` and the `right` of each result of a join into one
  /// object.
  Zip zip() => Zip(this);

  /// Groups this sequence by one or more fields: `x.group('type', 'player')`.
  ///
  /// The commands after it apply to each group, and the result is a map from
  /// each group to its value. To group by an index, give `{'index': name}`. A
  /// function must be wrapped in a [Func].
  dynamic get group => GroupFunction(this);

  /// Runs the write that the function [writeQuery] returns for each item of
  /// this sequence, and returns their total counts.
  ForEach forEach(dynamic writeQuery) =>
      ForEach(this, _funcWrap(writeQuery, 1));

  /// Information about this value, such as its type, or the indexes of a table.
  Info info() => Info(this);

  //Array only operations

  /// This array with [value] inserted at [index].
  InsertAt insertAt(int index, [dynamic value]) => InsertAt(this, index, value);

  /// This array with the items of [ar] inserted at [index].
  SpliceAt spliceAt(int index, [dynamic ar]) => SpliceAt(this, index, ar);

  /// This array without the item at [index], or without those from [index] up
  /// to, but not including, [end].
  DeleteAt deleteAt(int index, [int? end]) => DeleteAt(this, index, end);

  /// This array with its item at [index] replaced with [value].
  ChangeAt changeAt(int index, [dynamic value]) => ChangeAt(this, index, value);

  /// A random choice of [i] items of this sequence, without repeats.
  Sample sample(int i) => Sample(this, i);

  // Time support
  /// This time as a string in ISO 8601 format.
  ToISO8601 toISO8601() => ToISO8601(this);

  /// This time as the seconds since 1 January 1970 UTC.
  ToEpochTime toEpochTime() => ToEpochTime(this);

  /// Whether this time is from [start] up to, but not including, [end].
  ///
  /// Both are needed, and each is a [DateTime] or a query for a time. [options]
  /// can have a `left_bound` and a `right_bound`, each `open` or `closed`.
  During during(dynamic start, [dynamic end, Map? options]) =>
      During(this, start, end, options);

  /// Midnight of the day of this time, in its time zone.
  Date date() => Date(this);

  /// The seconds from midnight to this time.
  TimeOfDay timeOfDay() => TimeOfDay(this);

  /// The time zone of this time, as an offset such as `+08:00`.
  Timezone timezone() => Timezone(this);

  /// The year of this time.
  Year year() => Year(this);

  /// The month of this time, from 1 to 12.
  Month month() => Month(this);

  /// The day of the month of this time, from 1 to 31.
  Day day() => Day(this);

  /// The day of the week of this time, from 1 for Monday to 7 for Sunday.
  DayOfWeek dayOfWeek() => DayOfWeek(this);

  /// The day of the year of this time, from 1 to 366.
  DayOfYear dayOfYear() => DayOfYear(this);

  /// The hour of this time, from 0 to 23.
  Hours hours() => Hours(this);

  /// The minute of this time, from 0 to 59.
  Minutes minutes() => Minutes(this);

  /// The seconds of this time, from 0 to 59, with their fraction.
  Seconds seconds() => Seconds(this);

  /// The same moment as this time in the time zone [tz], an offset such as
  /// `+08:00`.
  InTimezone inTimezone(dynamic tz) => InTimezone(this, tz);

  /// Binary [data], as [RethinkDb.binary] makes it. It does not use this value.
  Binary binary(dynamic data) => Binary(data);

  /// The shortest distance from this geometry to [geo], which must be a
  /// [Circle].
  ///
  /// [opts] can have a `unit` and a `geo_system`, as in [RethinkDb.distance].
  Distance distance(dynamic geo, [Map? opts]) => Distance(this, geo, opts);

  /// The polygon that this closed line surrounds.
  Fill fill() => Fill(this);

  /// This geometry as a GeoJSON object.
  ToGeoJson toGeojson() => ToGeoJson(this);

  /// The documents of this table whose geometry shares a point with [geo].
  /// [options] must have the `index`, which is a geospatial one.
  GetIntersecting getIntersecting(dynamic geo, Map? options) =>
      GetIntersecting(this, geo, options);

  /// The documents of this table nearest to [point], as a list of maps with the
  /// `dist` and the `doc`, nearest first.
  ///
  /// [options] must have the `index`, which is a geospatial one, and can have
  /// `max_results` (100 by default), `max_dist` (100 km by default), `unit` and
  /// `geo_system`.
  GetNearest getNearest(Point point, [Map? options]) =>
      GetNearest(this, point, options);

  /// Whether [geo] is completely inside this geometry. On a sequence, it keeps
  /// the geometries that include it.
  Includes includes(dynamic geo) => Includes(this, geo);

  /// Whether this geometry shares a point with [geo]. On a sequence, it keeps
  /// the geometries that do.
  Intersects intersects(dynamic geo) => Intersects(this, geo);

  /// This polygon with the polygon [poly], which must be inside it, cut out.
  PolygonSub polygonSub(dynamic poly) => PolygonSub(this, poly);

  /// The configuration of this table or database, such as its shards and
  /// replicas.
  Config config() => Config(this);

  /// Spreads the documents of this table, or of each table of this database,
  /// evenly over its shards.
  Rebalance rebalance() => Rebalance(this);

  /// Changes the shards and replicas of this table, or of each table of this
  /// database. [options] can have `shards`, `replicas`, `primary_replica_tag`,
  /// `dry_run` and `emergency_repair`.
  Reconfigure reconfigure(Map? options) => Reconfigure(this, options);

  /// The status of this table, such as whether its replicas are ready.
  Status status() => Status(this);

  /// Waits until this table, or each table of this database, is ready to use.
  /// Run it after creating a table.
  ///
  /// [options] can have `wait_for`, such as `ready_for_writes` or
  /// `all_replicas_ready`, and a `timeout` in seconds.
  Wait wait([Map? options]) => Wait(this, options);

  /// The field [attr] of this object, or of each object of this sequence that
  /// has it: `x('name')`.
  dynamic call(dynamic attr) {
    return GetField(this, attr);
  }
}

//TODO write pretty compose functions
/// A term that combines booleans, such as [And].
class RqlBoolOperQuery extends RqlQuery {
  RqlBoolOperQuery([super.args, super.optargs]);
}

/// A term that combines values with an operator, such as [Add].
class RqlBiOperQuery extends RqlQuery {
  RqlBiOperQuery([super.args, super.optargs]);
}

/// A term that compares values, such as [Eq].
class RqlBiCompareOperQuery extends RqlBiOperQuery {
  RqlBiCompareOperQuery([super.args, super.optargs]);
}

/// A term that starts a query, such as [Now].
class RqlTopLevelQuery extends RqlQuery {
  RqlTopLevelQuery([super.args, super.optargs]);
}

/// A term that applies a command to another query, such as [Filter].
class RqlMethodQuery extends RqlQuery {
  RqlMethodQuery([super.args, super.optargs]);
}

/// A term that takes a part of another query, such as [GetField].
class RqlBracketQuery extends RqlMethodQuery {
  RqlBracketQuery([super.args, super.optargs]);
}

/// A plain value: `null`, a bool, a number or a string.
class Datum extends RqlQuery {
  /// The value.
  dynamic data;

  /// Wraps the value [val].
  Datum(dynamic val) : super(null, null) {
    data = val;
  }

  @override
  build() {
    return data;
  }
}

/// An array, from a Dart list in [RethinkDb.expr].
class MakeArray extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MAKE_ARRAY;

  MakeArray(List? args) {
    // Not passed to super, which leaves out an argument that is null, and takes
    // an empty map for options: here they are items.
    for (var item in args ?? []) {
      this.args.add(_expr(item));
    }
  }
}

/// An object, from a Dart map in [RethinkDb.expr].
class MakeObj extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MAKE_OBJ;

  MakeObj(dynamic objDict) : super(null, objDict);

  @override
  build() {
    var res = {};
    optargs.forEach((k, v) {
      res[k is RqlQuery ? k.build() : k] = v is RqlQuery ? v.build() : v;
    });
    return res;
  }
}

/// An argument of a [Func].
class Var extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.VAR;

  Var(dynamic args) : super([args]);

  @override
  call(dynamic attr) => GetField(this, attr);
}

/// The term of [RethinkDb.js].
class JavaScript extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.JAVASCRIPT;

  JavaScript(dynamic args, [Map? optargs]) : super([args], optargs);
}

/// The term of [RethinkDb.http].
class Http extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.HTTP;

  Http(dynamic args, [Map? optargs]) : super([args], optargs);
}

/// The term of [RethinkDb.error].
class UserError extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ERROR;

  UserError(dynamic args, [Map? optargs]) : super([args], optargs);
}

/// The term of [RethinkDb.random].
class Random extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.RANDOM;

  Random(Map? optargs) : super(null, optargs ?? {});

  /// A random number from 0 up to [left].
  Random.leftBound(dynamic left, Map? optargs) : super([left], optargs ?? {});

  /// A random number from [left] up to [right].
  Random.rightBound(dynamic left, dynamic right, Map? optargs)
    : super([left, right], optargs ?? {});
}

/// The term of [RqlQuery.changes].
class Changes extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.CHANGES;

  Changes([dynamic arg, Map? opts]) : super([arg], opts);
}

/// The term of [RqlQuery.fold].
class Fold extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.FOLD;

  Fold(dynamic seq, dynamic base, dynamic func, [Map? opts])
    : super([seq, base, func], opts);
}

/// The term of [DB.grant] and [Table.grant].
class Grant extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GRANT;

  Grant([dynamic scope, dynamic user, Map? options])
    // The permissions are an argument of the command, not options.
    : super([scope, user, options == null ? null : MakeObj(options)]);
}

/// The term of [RqlQuery.rqlDefault].
class Default extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DEFAULT;

  Default(dynamic obj, dynamic value) : super([obj, value]);
}

/// The term of [RethinkDb.row].
class ImplicitVar extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.IMPLICIT_VAR;

  ImplicitVar() : super();

  @override
  call(dynamic attr) => GetField(this, attr);
}

/// The term of [RethinkDb.eq] and [RqlQuery.eq].
class Eq extends RqlBiCompareOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.EQ;

  Eq(super.numbers);
}

/// The term of [RethinkDb.ne] and [RqlQuery.ne].
class Ne extends RqlBiCompareOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.NE;

  Ne(super.numbers);
}

/// The term of [RethinkDb.lt] and [RqlQuery.lt].
class Lt extends RqlBiCompareOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.LT;

  Lt(super.numbers);
}

/// The term of [RethinkDb.le] and [RqlQuery.le].
class Le extends RqlBiCompareOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.LE;

  Le(super.numbers);
}

/// The term of [RethinkDb.gt] and [RqlQuery.gt].
class Gt extends RqlBiCompareOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GT;

  Gt(super.numbers);
}

/// The term of [RethinkDb.ge] and [RqlQuery.ge].
class Ge extends RqlBiCompareOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GE;

  Ge(super.numbers);
}

/// The term of [RethinkDb.not] and [RqlQuery.not].
class Not extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.NOT;

  Not([dynamic args]) : super([args]);
}

/// The term of [RethinkDb.add] and [RqlQuery.add].
class Add extends RqlBiOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ADD;

  Add(super.objects);
}

/// The term of [RethinkDb.sub] and [RqlQuery.sub].
class Sub extends RqlBiOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SUB;

  Sub(super.numbers);
}

/// The term of [RethinkDb.mul] and [RqlQuery.mul].
class Mul extends RqlBiOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MUL;

  Mul(super.numbers);
}

/// The term of [RethinkDb.div] and [RqlQuery.div].
class Div extends RqlBiOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DIV;

  Div(super.numbers);
}

/// The term of [RqlQuery.mod].
class Mod extends RqlBiOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MOD;

  Mod(dynamic modable, dynamic obj) : super([modable, obj]);
}

/// The term of [RqlQuery.append].
class Append extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.APPEND;

  Append(dynamic ar, dynamic val) : super([ar, val]);
}

/// The term of [RqlQuery.floor].
class Floor extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.FLOOR;

  Floor(dynamic ar) : super([ar]);
}

/// The term of [RqlQuery.ceil].
class Ceil extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.CEIL;

  Ceil(dynamic ar) : super([ar]);
}

/// The term of [RqlQuery.round].
class Round extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ROUND;

  Round(dynamic ar) : super([ar]);
}

/// The term of [RqlQuery.prepend].
class Prepend extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.PREPEND;

  Prepend(dynamic ar, dynamic val) : super([ar, val]);
}

/// The term of [RqlQuery.difference].
class Difference extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DIFFERENCE;

  Difference(dynamic diffable, dynamic ar) : super([diffable, ar]);
}

/// The term of [RqlQuery.setInsert].
class SetInsert extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SET_INSERT;

  SetInsert(dynamic ar, dynamic val) : super([ar, val]);
}

/// The term of [RqlQuery.setUnion].
class SetUnion extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SET_UNION;

  SetUnion(dynamic un, dynamic val) : super([un, val]);
}

/// The term of [RqlQuery.setIntersection].
class SetIntersection extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SET_INTERSECTION;

  SetIntersection(dynamic inter, dynamic ar) : super([inter, ar]);
}

/// The term of [RqlQuery.setDifference].
class SetDifference extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SET_DIFFERENCE;

  SetDifference(dynamic diff, dynamic ar) : super([diff, ar]);
}

/// The term of [RqlQuery.slice].
class Slice extends RqlBracketQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SLICE;

  Slice(dynamic selection, int start, [int? end, Map? options])
    : super([selection, start, end], options);
}

/// The term of [RqlQuery.skip].
class Skip extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SKIP;

  Skip(dynamic selection, int number) : super([selection, number]);
}

/// The term of [RqlQuery.limit].
class Limit extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.LIMIT;

  Limit(dynamic selection, int number) : super([selection, number]);
}

/// The term of [RqlQuery.getField].
class GetField extends RqlBracketQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.BRACKET;

  GetField(dynamic obj, dynamic field) : super([obj, field]);
}

/// The term of [RqlQuery.contains].
class Contains extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.CONTAINS;

  Contains(dynamic tbl, dynamic items) : super([tbl, items]);
}

/// The term of [RqlQuery.hasFields].
class HasFields extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.HAS_FIELDS;

  HasFields(dynamic obj, dynamic items) : super([obj, items]);
}

/// The term of [RqlQuery.withFields].
class WithFields extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.WITH_FIELDS;

  WithFields(dynamic obj, dynamic fields) : super([obj, fields]);
}

/// The term of [RqlQuery.keys].
class Keys extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.KEYS;

  Keys(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.values].
class Values extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.VALUES;

  Values(dynamic obj) : super([obj]);
}

/// The term of [RethinkDb.object].
class RqlObject extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.OBJECT;

  RqlObject(super.args);
}

/// The term of [RqlQuery.pluck].
class Pluck extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.PLUCK;

  Pluck(super.items);
}

/// The term of [RqlQuery.without].
class Without extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.WITHOUT;

  Without(super.items);
}

/// The term of [RqlQuery.merge].
class Merge extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MERGE;

  Merge(super.objects);
}

/// The term of [RqlQuery.between].
class Between extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.BETWEEN;

  Between(dynamic tbl, dynamic lower, dynamic upper, [Map? options])
    : super([tbl, lower, upper], options);
}

/// A database, from [RethinkDb.db].
class DB extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DB;

  DB(String dbName) : super([dbName]);

  /// Lists the names of the tables of this database.
  TableList tableList() => TableList(this);

  /// Creates the table [tableName] in this database. See
  /// [RethinkDb.tableCreate].
  TableCreate tableCreate(String tableName, [Map? options]) =>
      TableCreate.fromDB(this, tableName, options);

  /// Deletes the table [tableName] of this database with all its data.
  TableDrop tableDrop(String tableName) => TableDrop.fromDB(this, tableName);

  /// References the table [tableName] of this database. See [RethinkDb.table].
  Table table(String tableName, [Map? options]) =>
      Table.fromDB(this, tableName, options);

  /// Sets the permissions of [user] on this database.
  ///
  /// [options] are the permissions: `read`, `write` and `config`, each `true`,
  /// `false`, or `null` to use the permission of the user on all databases.
  ///
  /// The result has `granted: 1` and the `permissions_changes`.
  Grant grant(String user, [Map? options]) => Grant(this, user, options);
}

/// The term of [RethinkDb.rqlDo] and [RqlQuery.rqlDo].
class FunCall extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.FUNCALL;

  FunCall(dynamic argslist, dynamic expression) : super() {
    List temp = [];
    temp.add(expression);
    int argsCount;
    if (argslist is List) {
      argsCount = argslist.length;
      temp.addAll(argslist);
    } else {
      argsCount = 1;
      temp.add(argslist);
    }

    args.addAll(
      temp.map((arg) {
        return _expr(arg, defaultNestingDepth, argsCount);
      }),
    );
  }
}

/// The callable that [Table.getAll] returns, which lets it take any number of
/// arguments.
class GetAllFunction extends RqlQuery {
  final Table _table;

  GetAllFunction(this._table);

  @override
  dynamic call(dynamic attr, [options]) {
    if (options != null && options is Map == false) {
      attr = _listify(attr, _table);
      options = attr.add(options);
      return GetAll(attr, options);
    }
    return GetAll(_listify(attr, _table), options);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List argsList = [];
    argsList.addAll(invocation.positionalArguments);
    return Function.apply(call, [argsList]);
  }
}

/// The callable that [Table.indexStatus] returns, which lets it take any number
/// of arguments.
class IndexStatusFunction extends RqlQuery {
  final Table _table;

  IndexStatusFunction(this._table);

  @override
  IndexStatus call([attr]) {
    if (attr == null) {
      return IndexStatus.all(_table);
    }
    return IndexStatus(_table, attr);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List argsList = [];
    argsList.addAll(invocation.positionalArguments);
    return Function.apply(call, [argsList]);
  }
}

/// The callable that [Table.indexWait] returns, which lets it take any number
/// of arguments.
class IndexWaitFunction extends RqlQuery {
  final Table _table;

  IndexWaitFunction(this._table);

  @override
  IndexWait call([attr]) {
    if (attr == null) {
      return IndexWait.all(_table);
    }
    return IndexWait(_table, attr);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    List argsList = [];
    argsList.addAll(invocation.positionalArguments);
    return Function.apply(call, [argsList]);
  }
}

/// A table, from [RethinkDb.table] or [DB.table].
class Table extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TABLE;

  Table(String tableName, [Map? options]) : super([tableName], options);

  /// References the table [tableName] of the database [db].
  Table.fromDB(DB db, String tableName, [Map? options])
    : super([db, tableName], options);

  /// Inserts [records], a document or a list of them, into this table. A
  /// document without a primary key gets a random UUID, listed in the
  /// `generated_keys` of the result.
  ///
  /// [options] can have `durability`, `return_changes` and `conflict`, which
  /// tells what to do when a document with the same key exists: `error` (the
  /// default), `replace`, `update`, or a function of the key, the old and the
  /// new document that returns the one to store.
  ///
  /// The result counts the documents that were `inserted`, `replaced`, `errors`
  /// and so on. A key that exists is an error in the result, not an exception.
  Insert insert(dynamic records, [Map? options]) =>
      Insert(this, records, options);

  /// Sets the permissions of [user] on this table.
  ///
  /// [options] are the permissions: `read`, `write` and `config`,
  /// each `true`, `false`, or `null` to use the permission of the user on its
  /// database.
  ///
  /// The result has `granted: 1` and the `permissions_changes`.
  Grant grant(dynamic user, [Map? options]) => Grant(this, user, options);

  /// Lists the names of the secondary indexes of this table.
  IndexList indexList() => IndexList(this);

  /// Creates the secondary index [indexName] on this table.
  ///
  /// It indexes the field [indexName], unless [indexFunction] gives other
  /// values: a function of the document, an expression with [RethinkDb.row], or
  /// a list of these for a compound index. [options], which can take the place
  /// of [indexFunction], can have `multi` and `geo`.
  ///
  /// The index is built in the background: run [indexWait] before using it.
  IndexCreate indexCreate(
    String indexName, [
    dynamic indexFunction,
    Map? options,
  ]) {
    if (indexFunction == null && options == null) {
      return IndexCreate(this, indexName);
    } else if (indexFunction != null && indexFunction is Map) {
      return IndexCreate(this, indexName, indexFunction);
    }
    return IndexCreate.withIndexFunction(
      this,
      indexName,
      _funcWrap(indexFunction, 1),
      options,
    );
  }

  /// Deletes the secondary index [indexName] of this table.
  IndexDrop indexDrop(String indexName) => IndexDrop(this, indexName);

  /// Renames the secondary index [oldName] of this table to [newName]. With
  /// `overwrite: true` in [options], it replaces an index that has that name.
  IndexRename indexRename(String oldName, String newName, [Map? options]) =>
      IndexRename(this, oldName, newName, options);

  /// The status of the indexes given, or of all indexes of this table:
  /// `x.indexStatus('age')`. Each has a `ready`.
  dynamic get indexStatus => IndexStatusFunction(this);

  /// Waits until the indexes given, or all indexes of this table, are ready,
  /// and returns their status: `x.indexWait('age')`.
  dynamic get indexWait => IndexWaitFunction(this);

  @override
  Update update(args, [options]) => Update(this, _funcWrap(args, 1), options);

  /// Waits until the writes to this table with `soft` durability are on disk.
  Sync sync() => Sync(this);

  /// The documents with any of the keys given, as in `x.getAll(1, 2)`. To use a
  /// secondary index, give it last:
  ///
  /// ```dart
  /// r.table('users').getAll(20, 30, {'index': 'age'})
  /// ```
  dynamic get getAll => GetAllFunction(this);

  @override
  InnerJoin innerJoin(otherSequence, [predicate]) =>
      InnerJoin(this, otherSequence, predicate);
}

/// The term of [RqlQuery.get].
class Get extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GET;

  Get(dynamic table, dynamic key) : super([table, key]);

  @override
  call(attr) {
    return GetField(this, attr);
  }
}

/// The term of [Table.getAll].
class GetAll extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GET_ALL;

  GetAll(super.keys, [super.options]);

  @override
  call(attr) {
    return GetField(this, attr);
  }
}

/// The term of [RqlQuery.reduce].
class Reduce extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.REDUCE;

  Reduce(dynamic seq, dynamic reductionFunction, [Map? base])
    : super([seq, reductionFunction], base);
}

/// The term of [RethinkDb.sum] and [RqlQuery.sum].
class Sum extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SUM;

  Sum(dynamic obj, List? args) : super([obj, args]);
}

/// The term of [RethinkDb.avg] and [RqlQuery.avg].
class Avg extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.AVG;

  Avg(dynamic obj, List? args) : super([obj, args]);
}

/// The term of [RqlQuery.min].
class Min extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MIN;

  Min(dynamic obj, List? args) : super([obj, args]);
}

/// The term of [RqlQuery.max].
class Max extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MAX;

  Max(dynamic obj, List? args) : super([obj, args]);
}

/// The term of [RethinkDb.map] and [RqlQuery.map].
class RqlMap extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MAP;

  RqlMap(dynamic argslist, dynamic expression) : super() {
    int argsCount = argslist.length;
    List temp = [];
    temp.addAll(argslist);
    temp.add(_funcWrap(expression, argsCount));
    args.addAll(
      temp.map((arg) {
        return _expr(arg, defaultNestingDepth, argsCount);
      }),
    );
  }
}

/// The term of [RqlQuery.filter].
class Filter extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.FILTER;

  Filter(dynamic selection, dynamic predicate, [Map? options])
    : super([selection, predicate], options);
}

/// The term of [RqlQuery.concatMap].
class ConcatMap extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.CONCAT_MAP;

  ConcatMap(dynamic seq, dynamic mappingFunction)
    : super([seq, mappingFunction]);
}

/// The term of [RqlQuery.orderBy].
class OrderBy extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ORDER_BY;

  OrderBy(super.args, [super.options]);
}

/// The term of [RqlQuery.distinct].
class Distinct extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DISTINCT;

  Distinct(dynamic sequence) : super([sequence]);
}

/// The term of [RqlQuery.count].
class Count extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.COUNT;

  Count([dynamic seq, dynamic filter]) : super([seq, filter]);
}

/// The term of [RqlQuery.union].
class Union extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.UNION;

  /// Joins [first] and the sequences in the list [others].
  Union(dynamic first, List others, [Map? options])
    : super([first, ..._sequences(others)], options);

  /// The arguments of a union as sequences: those that are plain values, such
  /// as documents, are put in a list.
  static List _sequences(List others) {
    List sequences = [];
    List? values;
    for (var other in others) {
      if (other is List ||
          (other is RqlQuery && other is! Datum && other is! MakeObj)) {
        sequences.add(other);
        values = null;
      } else if (values == null) {
        sequences.add(values = [other]);
      } else {
        values.add(other);
      }
    }
    return sequences;
  }
}

/// The term of [RqlQuery.nth].
class Nth extends RqlBracketQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.NTH;

  Nth(dynamic selection, int? index) : super([selection, index]);
}

/// The term of [RqlQuery.match].
class Match extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MATCH;

  Match(dynamic obj, dynamic regex) : super([obj, regex]);
}

/// The term of [RqlQuery.split].
class Split extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SPLIT;

  Split(dynamic tbl, [dynamic obj, int? maxSplits])
    : super([tbl, obj, maxSplits]);
}

/// The term of [RqlQuery.upcase].
class Upcase extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.UPCASE;

  Upcase(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.downcase].
class Downcase extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DOWNCASE;

  Downcase(dynamic obj) : super([obj]);
}

/// The positions of an item in a sequence. No method makes this term.
class OffsetsOf extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.OFFSETS_OF;

  OffsetsOf(int? seq, int? index) : super([seq, index]);
}

/// The term of [RqlQuery.isEmpty].
class IsEmpty extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.IS_EMPTY;

  IsEmpty(dynamic selection) : super([selection]);
}

/// The term of [RqlQuery.group].
class Group extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GROUP;

  Group(dynamic obj, dynamic groups, [Map? options])
    : super([obj, ...groups], options);
}

/// The term of [RqlQuery.innerJoin].
class InnerJoin extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INNER_JOIN;

  InnerJoin(dynamic first, dynamic second, dynamic predicate)
    : super([first, second, predicate]);
}

/// The term of [RqlQuery.outerJoin].
class OuterJoin extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.OUTER_JOIN;

  OuterJoin(dynamic first, dynamic second, dynamic predicate)
    : super([first, second, predicate]);
}

/// The term of [RqlQuery.eqJoin].
class EqJoin extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.EQ_JOIN;

  EqJoin(dynamic first, dynamic second, dynamic predicate, [Map? options])
    : super([first, second, predicate], options);
}

/// The term of [RqlQuery.zip].
class Zip extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ZIP;

  Zip(dynamic seq) : super([seq]);
}

/// The term of [RqlQuery.coerceTo].
class CoerceTo extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.COERCE_TO;

  CoerceTo(dynamic obj, String type) : super([obj, type]);
}

/// The term of [RqlQuery.ungroup].
class Ungroup extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.UNGROUP;

  Ungroup(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.typeOf].
class TypeOf extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TYPE_OF;

  TypeOf(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.update].
class Update extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.UPDATE;

  Update(dynamic tbl, dynamic expression, [Map? options])
    : super([tbl, expression], options);
}

/// The term of [RqlQuery.delete].
class Delete extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DELETE;

  Delete(dynamic selection, [Map? options]) : super([selection], options);
}

/// The term of [RqlQuery.replace].
class Replace extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.REPLACE;

  Replace(dynamic table, dynamic expression, [Map? options])
    : super([table, expression], options);
}

/// The term of [Table.insert].
class Insert extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INSERT;

  Insert(dynamic table, dynamic records, [Map? options])
    : super([table, records], options);
}

/// The term of [RethinkDb.dbCreate].
class DbCreate extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DB_CREATE;

  DbCreate(String dbName, [Map? options]) : super([dbName], options);
}

/// The term of [RethinkDb.dbDrop].
class DbDrop extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DB_DROP;

  DbDrop(String dbName, [Map? options]) : super([dbName], options);
}

/// The term of [RethinkDb.dbList].
class DbList extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DB_LIST;

  DbList() : super();
}

/// The term of [RethinkDb.range].
class Range extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.RANGE;

  Range(int end) : super([end]);

  /// A range without an end.
  Range.asStream() : super();

  /// A range from [start] up to [end].
  Range.withStart(dynamic start, dynamic end) : super([start, end]);
}

/// The term of [RethinkDb.tableCreate].
class TableCreate extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TABLE_CREATE;

  TableCreate(dynamic table, [Map? options]) : super([table], options);

  /// Creates [table] in the database [db].
  TableCreate.fromDB(dynamic db, dynamic table, [Map? options])
    : super([db, table], options);
}

/// The term of [RethinkDb.tableDrop].
class TableDrop extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TABLE_DROP;

  TableDrop(dynamic tbl, [Map? options]) : super([tbl], options);

  /// Deletes the table [tbl] of the database [db].
  TableDrop.fromDB(dynamic db, dynamic tbl, [Map? options])
    : super([db, tbl], options);
}

/// The term of [RethinkDb.tableList].
class TableList extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TABLE_LIST;

  TableList([dynamic db]) : super(db == null ? [] : [db]);
}

/// The term of [Table.indexCreate].
class IndexCreate extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INDEX_CREATE;

  IndexCreate(dynamic tbl, String index, [Map? options])
    : super([tbl, index], options);

  /// An index of the values that [indexFunction] gives.
  IndexCreate.withIndexFunction(
    dynamic tbl,
    String index, [
    dynamic indexFunction,
    Map? options,
  ]) : super([tbl, index, indexFunction], options);
}

/// The term of [Table.indexDrop].
class IndexDrop extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INDEX_DROP;

  IndexDrop(dynamic table, String index) : super([table, index]);
}

/// The term of [Table.indexRename].
class IndexRename extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INDEX_RENAME;

  IndexRename(dynamic table, dynamic oldName, dynamic newName, Map? options)
    : super([table, oldName, newName], options);
}

/// The term of [Table.indexList].
class IndexList extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INDEX_LIST;

  IndexList(dynamic table) : super([table]);
}

/// The term of [Table.indexStatus].
class IndexStatus extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INDEX_STATUS;

  IndexStatus(dynamic tbl, dynamic indexList)
    : super([tbl, indexList is List ? Args(indexList) : indexList]);

  /// The status of all indexes of [tbl].
  IndexStatus.all(dynamic tbl) : super([tbl]);
}

/// The term of [Table.indexWait].
class IndexWait extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INDEX_WAIT;

  IndexWait(dynamic tbl, dynamic indexList)
    : super([tbl, indexList is List ? Args(indexList) : indexList]);

  /// Waits for all indexes of [tbl].
  IndexWait.all(dynamic tbl) : super([tbl]);
}

/// The term of [Table.sync].
class Sync extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SYNC;

  Sync(dynamic table) : super([table]);
}

/// The term of [RethinkDb.branch].
class Branch extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.BRANCH;

  Branch(dynamic predicate, dynamic trueBranch, dynamic falseBranch)
    : super([predicate, trueBranch, falseBranch]);

  /// A branch whose tests and values are all in [args].
  Branch.fromArgs(Args args) : super([args]);
}

/// The term of [RethinkDb.or] and [RqlQuery.or].
class Or extends RqlBoolOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.OR;

  Or(super.orables);
}

/// The term of [RethinkDb.and] and [RqlQuery.and].
class And extends RqlBoolOperQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.AND;

  And(super.andables);
}

/// The term of [RqlQuery.forEach].
class ForEach extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.FOR_EACH;

  ForEach(dynamic obj, dynamic writeQuery) : super([obj, writeQuery]);
}

/// The term of [RqlQuery.info].
class Info extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INFO;

  Info(dynamic knowable) : super([knowable]);
}

/// The term of [RqlQuery.insertAt].
class InsertAt extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INSERT_AT;

  InsertAt(dynamic ar, int index, dynamic value) : super([ar, index, value]);
}

/// The term of [RqlQuery.spliceAt].
class SpliceAt extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SPLICE_AT;

  SpliceAt(dynamic ar, int index, dynamic value) : super([ar, index, value]);
}

/// The term of [RqlQuery.deleteAt].
class DeleteAt extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DELETE_AT;

  DeleteAt(dynamic ar, int index, dynamic value) : super([ar, index, value]);
}

/// The term of [RqlQuery.changeAt].
class ChangeAt extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.CHANGE_AT;

  ChangeAt(dynamic ar, int index, dynamic value) : super([ar, index, value]);
}

/// The term of [RqlQuery.sample].
class Sample extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SAMPLE;

  Sample(dynamic selection, int i) : super([selection, i]);
}

/// The term of [RethinkDb.uuid].
class Uuid extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.UUID;
  Uuid(dynamic str) : super(str == null ? [] : [str]);
}

/// The term of [RethinkDb.json].
class Json extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.JSON;

  Json(String jsonString, [Map? options]) : super([jsonString], options);
}

/// The term of [RethinkDb.args] and [RqlQuery.args].
class Args extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ARGS;

  Args(List array) : super([array]);
}

/// The term of [RqlQuery.toISO8601].
class ToISO8601 extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TO_ISO8601;

  ToISO8601(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.during].
class During extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DURING;

  During(dynamic obj, dynamic start, dynamic end, [Map? options])
    : super([obj, start, end], options);
}

/// The term of [RqlQuery.date].
class Date extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DATE;

  Date(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.timeOfDay].
class TimeOfDay extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TIME_OF_DAY;

  TimeOfDay(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.timezone].
class Timezone extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TIMEZONE;

  Timezone(dynamic zone) : super([zone]);
}

/// The term of [RqlQuery.year].
class Year extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.YEAR;

  Year(dynamic year) : super([year]);
}

/// The term of [RqlQuery.month].
class Month extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MONTH;

  Month(dynamic month) : super([month]);
}

/// The term of [RqlQuery.day].
class Day extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DAY;

  Day(dynamic day) : super([day]);
}

/// The term of [RqlQuery.dayOfWeek].
class DayOfWeek extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DAY_OF_WEEK;

  DayOfWeek(dynamic dow) : super([dow]);
}

/// The term of [RqlQuery.dayOfYear].
class DayOfYear extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DAY_OF_YEAR;

  DayOfYear(dynamic doy) : super([doy]);
}

/// The term of [RqlQuery.hours].
class Hours extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.HOURS;

  Hours(dynamic hours) : super([hours]);
}

/// The term of [RqlQuery.minutes].
class Minutes extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.MINUTES;

  Minutes(dynamic minutes) : super([minutes]);
}

/// The term of [RqlQuery.seconds].
class Seconds extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.SECONDS;

  Seconds(dynamic seconds) : super([seconds]);
}

/// The term of [RethinkDb.binary] and [RqlQuery.binary].
class Binary extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.BINARY;
  Binary(dynamic data) : super([data]);
}

/// The term of [RethinkDb.time].
class Time extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TIME;

  Time(Args args) : super([args]);

  /// A time to the hour, which RethinkDB 2.4 refuses: it needs the seconds too.
  Time.withHour(int year, int month, int day, String timezone, int hour)
    : super([year, month, day, hour, timezone]);

  /// A time to the minute, which RethinkDB 2.4 refuses: it needs the seconds
  /// too.
  Time.withMinute(
    int year,
    int month,
    int day,
    String timezone,
    int hour,
    int minute,
  ) : super([year, month, day, hour, minute, timezone]);

  /// A time to the second.
  Time.withSecond(
    int year,
    int month,
    int day,
    String timezone,
    int hour,
    int minute,
    int second,
  ) : super([year, month, day, hour, minute, second, timezone]);
}

/// The term of [RethinkDb.ISO8601].
class RqlISO8601 extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ISO8601;

  RqlISO8601(dynamic strTime, [String defaultTimeZone = "Z"])
    : super([strTime], {"default_timezone": defaultTimeZone});
}

/// The term of [RethinkDb.epochTime].
class EpochTime extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.EPOCH_TIME;

  EpochTime(dynamic eptime) : super([eptime]);
}

/// The term of [RethinkDb.now].
class Now extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.NOW;

  Now() : super();
}

/// The term of [RqlQuery.inTimezone].
class InTimezone extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.IN_TIMEZONE;

  InTimezone(dynamic zoneable, dynamic tz) : super([zoneable, tz]);
}

/// The term of [RqlQuery.toEpochTime].
class ToEpochTime extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TO_EPOCH_TIME;

  ToEpochTime(dynamic obj) : super([obj]);
}

/// A Dart function converted to a function of the query language. It runs once,
/// when the query is built, with queries that stand for its arguments.
///
/// Most methods convert functions by themselves. A few, such as [RqlQuery.fold]
/// and [RqlQuery.innerJoin], need the function to be wrapped in this with its
/// number of arguments:
///
/// ```dart
/// Func((acc, x) => acc.add(x), 2)
/// ```
class Func extends RqlQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.FUNC;

  /// The Dart function, which builds the body from its arguments.
  Function fun;

  /// The number of arguments of [fun].
  int argsCount;

  /// The number of the next argument, as each one in a query needs its own.
  static int nextId = 0;

  /// Converts [fun], which takes [argsCount] arguments.
  Func(this.fun, this.argsCount) : super(null, null) {
    List<Var> vrs = [];
    List<int> vrids = [];

    for (int i = 0; i < argsCount; i++) {
      vrs.add(Var(Func.nextId));
      vrids.add(Func.nextId);
      Func.nextId++;
    }

    args = [MakeArray(vrids), _expr(Function.apply(fun, vrs))];
  }
}

/// The term of [RethinkDb.asc].
class Asc extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.ASC;

  Asc(dynamic obj) : super([obj]);
}

/// The term of [RethinkDb.desc].
class Desc extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DESC;

  Desc(dynamic attr) : super([attr]);
}

/// The term of [RethinkDb.literal].
class Literal extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.LITERAL;

  Literal(dynamic attr) : super([attr]);
}

/// The term of [RethinkDb.circle].
class Circle extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.CIRCLE;

  Circle(dynamic point, int radius, [Map? options])
    : super([point, radius], options);
}

/// The term of [RethinkDb.distance] and [RqlQuery.distance].
class Distance extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.DISTANCE;

  Distance(dynamic obj, Circle geo, [Map? options])
    : super([obj, geo], options);
}

/// The term of [RqlQuery.fill].
class Fill extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.FILL;

  Fill(dynamic obj) : super([obj]);
}

/// The term of [RethinkDb.geojson].
class GeoJson extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GEOJSON;

  GeoJson(Map geoJson) : super([geoJson]);
}

/// The term of [RqlQuery.toGeojson].
class ToGeoJson extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.TO_GEOJSON;

  ToGeoJson(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.getIntersecting].
class GetIntersecting extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GET_INTERSECTING;

  GetIntersecting(dynamic table, dynamic geo, [Map? options])
    : super([table, geo], options);
}

/// The term of [RqlQuery.getNearest].
class GetNearest extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.GET_NEAREST;

  GetNearest(dynamic table, Point point, Map? options)
    : super([table, point], options);
}

/// The term of [RqlQuery.includes].
class Includes extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INCLUDES;

  Includes(dynamic obj, dynamic geo) : super([obj, geo]);
}

/// The term of [RqlQuery.intersects].
class Intersects extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.INTERSECTS;

  Intersects(dynamic obj, dynamic geo) : super([obj, geo]);
}

/// The term of [RethinkDb.line].
class Line extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.LINE;

  Line(super.points);
}

/// The term of [RethinkDb.point].
class Point extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.POINT;

  Point(num long, num lat) : super([long, lat]);
}

/// The term of [RethinkDb.polygon].
class Polygon extends RqlTopLevelQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.POLYGON;

  Polygon(super.points);
}

/// The term of [RqlQuery.polygonSub].
class PolygonSub extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.POLYGON_SUB;

  PolygonSub(dynamic poly1, dynamic poly2) : super([poly1, poly2]);
}

/// The term of [RqlQuery.config].
class Config extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.CONFIG;

  Config(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.rebalance].
class Rebalance extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.REBALANCE;

  Rebalance(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.reconfigure].
class Reconfigure extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.RECONFIGURE;

  Reconfigure(dynamic obj, Map? options) : super([obj], options);
}

/// The term of [RqlQuery.status].
class Status extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.STATUS;

  Status(dynamic obj) : super([obj]);
}

/// The term of [RqlQuery.wait].
class Wait extends RqlMethodQuery {
  @override
  p.Term_TermType get tt => p.Term_TermType.WAIT;

  Wait(dynamic obj, [Map? options]) : super([obj], options);
}

/// A day of the week or a month, such as [RethinkDb.monday].
class RqlTimeName extends RqlQuery {
  final p.Term_TermType? _tt;

  @override
  p.Term_TermType get tt => _tt!;

  RqlTimeName(this._tt) : super();
}

/// The lowest or highest key: [RethinkDb.minval] or [RethinkDb.maxval].
class RqlConstant extends RqlQuery {
  final p.Term_TermType? _tt;

  @override
  p.Term_TermType get tt => _tt!;

  RqlConstant(this._tt) : super();
}

class _RqlAllOptions {
  //list of every option from any term
  List? options;

  _RqlAllOptions(p.Term_TermType? tt) {
    switch (tt) {
      case p.Term_TermType.TABLE_CREATE:
        options = ['primary_key', 'durability', 'datacenter'];
        break;
      case p.Term_TermType.INSERT:
        options = ['durability', 'return_changes', 'conflict'];
        break;
      case p.Term_TermType.UPDATE:
        options = ['durability', 'return_changes', 'non_atomic'];
        break;
      case p.Term_TermType.REPLACE:
        options = ['durability', 'return_changes', 'non_atomic'];
        break;
      case p.Term_TermType.DELETE:
        options = ['durability', 'return_changes'];
        break;
      case p.Term_TermType.TABLE:
        options = ['read_mode'];
        break;
      case p.Term_TermType.INDEX_CREATE:
        options = ["multi"];
        break;
      case p.Term_TermType.GET_ALL:
        options = ['index'];
        break;
      case p.Term_TermType.BETWEEN:
        options = ['index', 'left_bound', 'right_bound'];
        break;
      case p.Term_TermType.FILTER:
        options = ['default'];
        break;
      case p.Term_TermType.CHANGES:
        options = ['includeOffsets', 'includeTypes'];
        break;
      case p.Term_TermType.EQ_JOIN:
        options = ['index', 'ordered'];
        break;
      case p.Term_TermType.UNION:
        options = ['interleave'];
        break;
      case p.Term_TermType.SLICE:
        options = ['left_bound', 'right_bound'];
        break;
      case p.Term_TermType.GROUP:
        options = ['index'];
        break;
      case p.Term_TermType.RANDOM:
        options = ['float'];
        break;
      case p.Term_TermType.ISO8601:
        options = ['default_timezone'];
        break;
      case p.Term_TermType.DURING:
        options = ['left_bound', 'right_bound'];
        break;
      case p.Term_TermType.JAVASCRIPT:
        options = ['timeout'];
        break;
      case p.Term_TermType.HTTP:
        options = [
          'timeout',
          'attempts',
          'redirects',
          'verify',
          'result_format',
          'method',
          'auth',
          'params',
          'header',
          'data',
          'page',
          'page_limit',
        ];
        break;
      case p.Term_TermType.CIRCLE:
        options = ['num_vertices', 'geo_system', 'unit', 'fill'];
        break;
      case p.Term_TermType.GET_NEAREST:
        options = ['index', 'max_results', 'max_dist', 'unit', 'geo_system'];
        break;
      case p.Term_TermType.RECONFIGURE:
        options = [
          'shards',
          'replicas',
          'primary_replica_tag',
          'dry_run',
          "emergency_repair",
        ];
        break;
      case p.Term_TermType.WAIT:
        options = ['wait_for', 'timeout'];
        break;
      default:
        options = [];
    }
  }
}
