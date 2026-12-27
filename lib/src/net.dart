part of '../belatuk_rethinkdb.dart';

/// A message to the server: a query with its token, or a request such as the
/// next batch of a cursor. The driver creates these.
class Query extends RqlQuery {
  final p.Query_QueryType _type;
  final int _token;
  final RqlQuery? _term;
  late final Map? _globalOptargs;
  Cursor? _cursor;
  final Completer _queryCompleter = Completer();

  /// Whether the server sends no reply to this query.
  bool get _noreply => _globalOptargs?['noreply'] == true;

  /// Creates a message of a type with its token.
  Query(this._type, this._token, [this._term, this._globalOptargs]);

  /// This message as the JSON text that the server reads.
  String serialize() {
    List res = [_type.value];
    if (_term != null) {
      res.add(_term.build());
    }
    if (_globalOptargs != null) {
      Map optargs = {};
      _globalOptargs.forEach((k, v) {
        optargs[k] = v is RqlQuery ? v.build() : v;
      });

      res.add(optargs);
    }
    return json.encode(res);
  }
}

/// The server's reply to a [Query], with the same token. The driver creates
/// these.
class Response {
  final int _token;
  late int _type;
  dynamic _data;
  dynamic _backtrace;
  dynamic _profile;
  late int? _errorType;
  List? _notes = [];

  /// Reads the reply to the query with this token from the JSON text [jsonStr].
  Response(this._token, String jsonStr) {
    if (jsonStr.isNotEmpty) {
      Map fullResponse = json.decode(jsonStr);
      _type = fullResponse['t'];
      _data = fullResponse['r'];
      _backtrace = fullResponse['b'];
      _profile = fullResponse['p'];
      _notes = fullResponse['n'];
      _errorType = fullResponse['e'];
    }
  }
}

/// A connection to a RethinkDB server, from [RethinkDb.connect].
///
/// It can run several queries at the same time.
class Connection {
  Socket? _socket;
  static int _nextToken = 0;
  final String _host;
  final int _port;
  String _db;
  final String _user;
  final String _password;
  final int _protocolVersion = 0;
  late String _clientFirstMessage;
  late String _clientNonce;

  /// The signature that proves the server knows the password, or null until
  /// the handshake has got that far.
  Digest? _serverSignature;
  late final Map? _sslOpts;

  Completer<Connection> _completer = Completer();

  int _responseLength = 0;
  final List<int> _responseBuffer = [];

  final Map<int, Query> _replyQueries = {};
  final Queue<Query> _sendQueue = Queue<Query>();

  /// The cursors that can still get batches, ended when the connection
  /// closes.
  final Set<Cursor> _cursors = {};

  final Map<String, List> _listeners = <String, List>{};

  /// Creates a connection that is not open yet: call [connect].
  /// [RethinkDb.connect] does both, and describes the values.
  Connection(
    this._db,
    this._host,
    this._port,
    this._user,
    this._password,
    this._sslOpts,
  );

  /// Whether this connection is closed, by [close], the server or the network,
  /// or was never opened.
  // ignore: unnecessary_null_comparison
  bool get isClosed => _socket == null;

  /// Makes [db] the database of the queries that do not name one.
  void use(String db) {
    _db = db;
  }

  /// Information about the server: a map with its `id`, its `name` and whether
  /// it is a `proxy`.
  Future? server() {
    Query query = Query(p.Query_QueryType.SERVER_INFO, _getToken(), null, null);
    return _send(query);
  }

  /// Opens this connection. It is the same as [reconnect].
  Future<Connection> connect([bool noreplyWait = true]) {
    return (reconnect(noreplyWait));
  }

  /// Closes this connection if it is open, as [close] does, and opens it again.
  ///
  /// A connect that is still in progress is replaced, and fails with an
  /// [RqlDriverError].
  Future<Connection> reconnect([bool noreplyWait = true]) {
    close(noreplyWait);
    // A connect still waiting for its socket is replaced by this one.
    if (!_completer.isCompleted) {
      _completer.future.ignore();
      _completer.completeError(
        RqlDriverError("Connecting to $_host:$_port was replaced."),
      );
    }
    // Each connection has its own handshake, which completes this.
    var completer = _completer = Completer<Connection>();

    if (_listeners["connect"] != null) {
      for (var func in _listeners["connect"]!) {
        func();
      }
    }
    Future<Socket> sock;
    if (_sslOpts == null) {
      sock = Socket.connect(_host, _port);
    } else {
      // Any ssl options ask for TLS. Without a CA certificate, the server's
      // is checked against the system's trusted ones.
      SecurityContext? context;
      if (_sslOpts['ca'] != null) {
        context = SecurityContext()..setTrustedCertificates(_sslOpts['ca']);
      }
      sock = SecureSocket.connect(_host, _port, context: context);
    }

    sock
        .then((socket) {
          if (!identical(_completer, completer)) {
            // A later reconnect() replaced this attempt.
            socket.destroy();
            return;
          }
          // ignore: unnecessary_null_comparison
          if (socket != null) {
            _socket = socket;
            // The server or the network can close the socket too. A socket
            // that close() or a reconnect() replaced is not this connection's
            // any more.
            void dropped([_]) {
              if (identical(_socket, socket)) {
                socket.destroy();
                _closed(dropped: true);
              }
            }

            // A write to a socket the peer closed fails on done.
            socket.done.then((_) {}, onError: dropped);
            _socket!.listen(
              _handleResponse,
              onError: dropped,
              onDone: () {
                dropped();
                if (_listeners["close"] != null) {
                  for (var func in _listeners["close"]!) {
                    func();
                  }
                }
              },
            );

            _serverSignature = null;
            _clientNonce = _makeNonce();
            // SCRAM separates its fields with these two characters.
            var user = _user.replaceAll('=', '=3D').replaceAll(',', '=2C');
            _clientFirstMessage = "n=$user,r=$_clientNonce";
            String message = json.encode({
              'protocol_version': _protocolVersion,
              'authentication_method': "SCRAM-SHA-256",
              // ignore: unnecessary_brace_in_string_interps
              'authentication': "n,,${_clientFirstMessage}",
            });
            List<int> handshake =
                List.from(_toBytes(p.VersionDummy_Version.V1_0.value))
                  ..addAll(utf8.encode(message))
                  ..add(0);

            _socket!.add(handshake);
          }
        })
        .catchError((err) {
          if (completer.isCompleted) return;
          completer.completeError(
            RqlDriverError("Could not connect to $_host:$_port.  Error $err"),
          );
        });

    return completer.future;
  }

  void _handleResponse(List<int> bytes) {
    if (!_completer.isCompleted) {
      _handleAuthResponse(bytes);
    } else {
      _readResponse(bytes);
    }
  }

  void _handleAuthResponse(List<int> res) {
    List<int> response = [];
    for (final byte in res) {
      if (byte == 0) {
        _doHandshake(response);
        // The handshake has failed or is over.
        if (_completer.isCompleted) return;
        response.clear();
      } else {
        response.add(byte);
      }
    }
  }

  void _handleAuthError(Exception error) {
    if (_listeners["error"] != null) {
      for (var func in _listeners["error"]!) {
        func(error);
      }
    }
    _completer.completeError(error);
  }

  void _doHandshake(List<int> response) {
    Map responseJSON = json.decode(utf8.decode(response));

    if (responseJSON.containsKey('success') && responseJSON['success']) {
      if (responseJSON.containsKey('max_protocol_version')) {
        int max = responseJSON['max_protocol_version'];
        int min = responseJSON['min_protocol_version'];
        if (min > _protocolVersion || max < _protocolVersion) {
          //We don't actually support changing the protocol yet, so just error.
          _handleAuthError(
            RqlDriverError("""Unsupported protocol version $_protocolVersion,
                  expected between $min and $max."""),
          );
        }
      } else if (responseJSON.containsKey('authentication')) {
        String authString = responseJSON['authentication'];
        Map authMap = {};
        List<String> authPieces = authString.split(',');

        for (var piece in authPieces) {
          int i = piece.indexOf('=');
          String key = piece.substring(0, i);
          String val = piece.substring(i + 1);
          authMap[key] = val;
        }

        if (authMap.containsKey('r')) {
          // The server adds its nonce to the client's. Any other nonce is
          // from another handshake, such as a recorded one.
          if (!authMap['r'].startsWith(_clientNonce)) {
            _handleAuthError(RqlDriverError("Invalid server nonce"));
            close(false);
            return;
          }

          String salt = String.fromCharCodes(base64.decode(authMap['s']));

          int i = int.parse(authMap['i']);
          String clientFinalMessageWithoutProof = "c=biws,r=${authMap['r']}";

          //PBKDF2NS gen = PBKDF2NS(hash: sha256);
          //List<int> saltedPassword = gen.generateKey(_password, salt, i, 32);
          var saltedPassword = hashlib.pbkdf2(
            utf8.encode(_password),
            salt.codeUnits,
            i,
            32,
          );

          Digest clientKey = Hmac(
            sha256,
            saltedPassword.bytes,
          ).convert("Client Key".codeUnits);
          Digest storedKey = sha256.convert(clientKey.bytes);

          String authMessage =
              "$_clientFirstMessage,$authString,$clientFinalMessageWithoutProof";

          Digest clientSignature = Hmac(
            sha256,
            storedKey.bytes,
          ).convert(utf8.encode(authMessage));

          List<int> clientProof = _xOr(clientKey.bytes, clientSignature.bytes);

          Digest serverKey = Hmac(
            sha256,
            saltedPassword.bytes,
          ).convert("Server Key".codeUnits);

          _serverSignature = Hmac(
            sha256,
            serverKey.bytes,
          ).convert(utf8.encode(authMessage));

          String message = json.encode({
            'authentication':
                "$clientFinalMessageWithoutProof,p=${base64.encode(clientProof)}",
          });

          List<int> messageBytes = [...utf8.encode(message), 0];

          _socket!.add(messageBytes);
        } else if (authMap.containsKey('v')) {
          var signature = _serverSignature;
          if (signature == null ||
              base64.encode(signature.bytes) != authMap['v']) {
            _handleAuthError(RqlDriverError("Invalid server signature"));
            close(false);
          } else {
            _completer.complete(this);
          }
        }
      }
    } else {
      _handleAuthError(
        RqlDriverError(
          "Server dropped connection with message: ${responseJSON['error']}",
        ),
      );
    }
  }

  void _handleQueryResponse(Response response) {
    Query query = _replyQueries.remove(response._token)!;

    Exception? hasError = _checkErrorResponse(response, query._term);
    // ignore: unnecessary_null_comparison
    if (hasError != null) {
      query._queryCompleter.completeError(hasError);
    }
    dynamic value;

    if (response._type == p.Response_ResponseType.SUCCESS_PARTIAL.value) {
      _replyQueries[response._token] = query;
      dynamic cursor;
      for (var note in response._notes!) {
        if (note == p.Response_ResponseNote.SEQUENCE_FEED.value) {
          cursor = cursor ?? Feed(this, query, query.optargs);
        } else if (note == p.Response_ResponseNote.UNIONED_FEED.value) {
          cursor = cursor ?? UnionedFeed(this, query, query.optargs);
        } else if (note == p.Response_ResponseNote.ATOM_FEED.value) {
          cursor = cursor ?? AtomFeed(this, query, query.optargs);
        } else if (note == p.Response_ResponseNote.ORDER_BY_LIMIT_FEED.value) {
          cursor = cursor ?? OrderByLimitFeed(this, query, query.optargs);
        }
      }
      cursor = cursor ?? Cursor(this, query, query.optargs);

      value = cursor;
      query._cursor = value;
      value._extend(response);
    } else if (response._type ==
        p.Response_ResponseType.SUCCESS_SEQUENCE.value) {
      value = Cursor(this, query, {});
      query._cursor = value;
      value._extend(response);
    } else if (response._type == p.Response_ResponseType.SUCCESS_ATOM.value) {
      if (response._data.length < 1) {
        value = null;
      }
      value = query._recursivelyConvertPseudotypes(response._data.first, null);
    } else if (response._type == p.Response_ResponseType.WAIT_COMPLETE.value) {
      //Noreply_wait response
      value = null;
    } else if (response._type == p.Response_ResponseType.SERVER_INFO.value) {
      query._queryCompleter.complete(response._data.first);
    } else {
      if (!query._queryCompleter.isCompleted) {
        query._queryCompleter.completeError(
          RqlDriverError("Error: ${response._data}."),
        );
      }
    }

    if (response._profile != null) {
      value = {"value": value, "profile": response._profile};
    }
    if (!query._queryCompleter.isCompleted) {
      query._queryCompleter.complete(value);
    }
  }

  /// Closes this connection, and ends its open cursors.
  ///
  /// The future of a query that is still waiting for its reply never completes.
  /// This does not wait for running queries, even when [noreplyWait] is `true`:
  /// run [Connection.noreplyWait] first if they matter.
  void close([bool noreplyWait = true]) {
    // ignore: unnecessary_null_comparison
    if (_socket != null) {
      // The socket is destroyed right after, so its reply never arrives.
      if (noreplyWait) (this.noreplyWait() as Future).ignore();
      var socket = _socket!;
      // Forgotten first: destroying the socket ends its stream, which must
      // not count as the server or the network closing it.
      _closed(dropped: false);
      try {
        socket.close();
      } catch (err) {
        // TODO: do something with err.
      }

      socket.destroy();
    }
  }

  /// Forgets the socket, whoever closed it. No more batches or replies can
  /// arrive, so the open cursors, such as changefeeds, end, and a connect
  /// waiting for its handshake fails.
  ///
  /// When the server or the network [dropped] the connection, the queries
  /// waiting for a reply fail too. After close(), they are dropped, so that a
  /// query run without waiting for it, such as noreplyWait(), is not an
  /// uncaught error.
  void _closed({required bool dropped}) {
    _socket = null;
    for (var cursor in _cursors.toList()) {
      cursor._connectionClosed();
    }
    _cursors.clear();

    var waiting = _replyQueries.values.toList();
    _replyQueries.clear();
    for (var query in dropped ? waiting : <Query>[]) {
      if (!query._queryCompleter.isCompleted) {
        query._queryCompleter.completeError(
          RqlDriverError("Connection is closed."),
        );
      }
    }

    if (!_completer.isCompleted) {
      _completer.completeError(
        RqlDriverError(
          "Connection to $_host:$_port closed before the handshake completed.",
        ),
      );
    }
    _responseBuffer.clear();
    _responseLength = 0;
  }

  /// The same as [addListener].
  void on(String key, Function val) {
    addListener(key, val);
  }

  /// Calls [val] at each event named [key]:
  ///
  /// * `connect`: a [connect] or [reconnect] starts. [val] takes no arguments.
  /// * `close`: the socket of this connection has closed. [val] takes no
  ///   arguments.
  /// * `error`: the login failed. [val] takes the [Exception].
  void addListener(String key, Function val) {
    List currentListeners = [];
    // ignore: unnecessary_null_comparison
    if (_listeners != null && _listeners[key] != null) {
      for (var element in _listeners[key]!) {
        currentListeners.add(element);
      }
    }

    currentListeners.add(val);
    _listeners[key] = currentListeners;
  }

  int _getToken() {
    return ++_nextToken;
  }

  /// The port that the socket of this connection is bound to on this computer.
  /// Throws if the connection is closed.
  int clientPort() {
    return _socket!.port;
  }

  /// The IP address that the socket of this connection is bound to on this
  /// computer. Throws if the connection is closed.
  String clientAddress() {
    return _socket!.address.address;
  }

  /// Completes once the server has finished the queries of this connection that
  /// it does not reply to.
  dynamic noreplyWait() {
    Query query = Query(
      p.Query_QueryType.NOREPLY_WAIT,
      _getToken(),
      null,
      null,
    );
    return _send(query);
  }

  /// Passes a reply to the cursor of its query. The query is forgotten after
  /// the cursor's last batch.
  void _handleCursorResponse(Query query, Response response) {
    Cursor cursor = query._cursor!;
    cursor._extend(response);
    cursor._outstandingRequests--;

    if (response._type != p.Response_ResponseType.SUCCESS_PARTIAL.value &&
        cursor._outstandingRequests <= 0) {
      _replyQueries.remove(response._token);
    }
  }

  void _readResponse(dynamic res) {
    int responseToken;
    String responseBuf;
    int responseLen;

    _responseBuffer.addAll(List<int>.from(res));

    _responseLength = _responseBuffer.length;

    if (_responseLength >= 12) {
      responseToken = _fromBytes(_responseBuffer.sublist(0, 8));
      responseLen = _fromBytes(_responseBuffer.sublist(8, 12));
      if (_responseLength >= responseLen + 12) {
        responseBuf = utf8.decode(
          _responseBuffer.sublist(12, responseLen + 12),
        );

        _responseBuffer.removeRange(0, responseLen + 12);
        _responseLength = _responseBuffer.length;

        Response response = Response(responseToken, responseBuf);

        Query? query = _replyQueries[response._token];
        if (query == null) {
          // The reply to a query this connection no longer waits for, such
          // as one of a cursor that has ended.
        } else if (query._cursor != null) {
          // A batch of a cursor goes to that cursor only.
          _handleCursorResponse(query, response);
        } else {
          _handleQueryResponse(response);
        }

        if (_responseLength > 0) {
          _readResponse([]);
        }
      }
    }
  }

  RqlError? _checkErrorResponse(Response response, RqlQuery? term) {
    dynamic message;
    dynamic frames;
    if (response._type == p.Response_ResponseType.RUNTIME_ERROR.value) {
      message = response._data.first;
      frames = response._backtrace;
      int? errType = response._errorType;
      if (errType == p.Response_ErrorType.INTERNAL.value) {
        return ReqlInternalError(message, term, frames);
      } else if (errType == p.Response_ErrorType.RESOURCE_LIMIT.value) {
        return ReqlResourceLimitError(message, term, frames);
      } else if (errType == p.Response_ErrorType.QUERY_LOGIC.value) {
        return ReqlQueryLogicError(message, term, frames);
      } else if (errType == p.Response_ErrorType.NON_EXISTENCE.value) {
        return ReqlNonExistenceError(message, term, frames);
      } else if (errType == p.Response_ErrorType.OP_FAILED.value) {
        return ReqlOpFailedError(message, term, frames);
      } else if (errType == p.Response_ErrorType.OP_INDETERMINATE.value) {
        return ReqlOpIndeterminateError(message, term, frames);
      } else if (errType == p.Response_ErrorType.USER.value) {
        return ReqlUserError(message, term, frames);
      } else if (errType == p.Response_ErrorType.PERMISSION_ERROR.value) {
        return ReqlPermissionError(message, term, frames);
      } else {
        return RqlRuntimeError(message, term, frames);
      }
    } else if (response._type == p.Response_ResponseType.COMPILE_ERROR.value) {
      message = response._data.first;
      frames = response._backtrace;
      return RqlCompileError(message, term, frames);
    } else if (response._type == p.Response_ResponseType.CLIENT_ERROR.value) {
      message = response._data.first;
      frames = response._backtrace;
      return RqlClientError(message, term, frames);
    }
    return null;
  }

  /// Queues [query], sends the queue, and returns the future of [query].
  Future _send(Query query) {
    _sendQueue.addLast(query);
    _sendQuery();
    return query._queryCompleter.future;
  }

  /// Sends every queued query, or fails it if this connection is closed, so
  /// that no query is left in the queue for a later connection.
  void _sendQuery() {
    while (_sendQueue.isNotEmpty) {
      Query query = _sendQueue.removeFirst();

      // Error if this connection has closed
      if (_socket == null) {
        query._queryCompleter.completeError(
          RqlDriverError("Connection is closed."),
        );
      } else {
        // Send json
        List<int> queryStr = utf8.encode(query.serialize());
        List<int> queryHeader = List.from(_toBytes8(query._token))
          ..addAll(_toBytes(queryStr.length))
          ..addAll(queryStr);
        _socket!.add(queryHeader);

        if (query._noreply) {
          query._queryCompleter.complete();
        } else {
          _replyQueries[query._token] = query;
        }
      }
    }
  }

  Future? _start(RqlQuery term, [Map? globalOptargs]) {
    // A copy, since the caller's map is not to be changed, and may not be able
    // to hold the database.
    globalOptargs = {...?globalOptargs};
    if (globalOptargs.containsKey('db')) {
      globalOptargs['db'] = DB(globalOptargs['db']);
    } else {
      globalOptargs['db'] = DB(_db);
    }

    Query query = Query(
      p.Query_QueryType.START,
      _getToken(),
      term,
      globalOptargs,
    );
    return _send(query);
  }

  Uint8List _toBytes(int data) {
    ByteBuffer buffer = Uint8List(4).buffer;
    ByteData bdata = ByteData.view(buffer);
    bdata.setInt32(0, data, Endian.little);
    return Uint8List.view(buffer);
  }

  Uint8List _toBytes8(int data) {
    ByteBuffer buffer = Uint8List(8).buffer;
    ByteData bdata = ByteData.view(buffer);
    bdata.setInt32(0, data, Endian.little);
    return Uint8List.view(buffer);
  }

  int _fromBytes(List<int> data) {
    Uint8List buf = Uint8List.fromList(data);
    ByteData bdata = ByteData.view(buf.buffer);
    return bdata.getInt32(0, Endian.little);
  }

  /// A random nonce, new for each handshake.
  String _makeNonce() {
    math.Random random = math.Random.secure();
    return base64.encode(List.generate(18, (_) => random.nextInt(256)));
  }

  List<int> _xOr(List<int> result, List<int> next) {
    for (int i = 0; i < result.length; i++) {
      result[i] ^= next[i];
    }
    return result;
  }
}
