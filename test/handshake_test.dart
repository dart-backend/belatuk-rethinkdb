import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:belatuk_rethinkdb/belatuk_rethinkdb.dart';
import 'package:test/test.dart';

/// These tests use a fake server, so they need no RethinkDB.
void main() {
  RethinkDb r = RethinkDb();

  /// Starts a server that passes each connection to [onConnection].
  Future<int> serve(void Function(Socket socket) onConnection) async {
    var server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(server.close);
    server.listen((socket) {
      addTearDown(socket.destroy);
      socket.done.ignore();
      onConnection(socket);
    });
    return server.port;
  }

  void reply(Socket socket, Map<String, dynamic> message) =>
      socket.add([...utf8.encode(json.encode(message)), 0]);

  /// Starts a server that answers the client's first message, which it
  /// adds to [messages], with [authentication].
  Future<int> serveAuthentication(
    String authentication, {
    List<String>? messages,
  }) => serve((socket) {
    socket.listen((bytes) {
      // The protocol version is 4 bytes, and the message ends with a 0.
      var message = json.decode(
        utf8.decode(bytes.sublist(4, bytes.length - 1)),
      );
      messages?.add(message['authentication']);
      reply(socket, {
        'success': true,
        'min_protocol_version': 0,
        'max_protocol_version': 0,
      });
      reply(socket, {'success': true, 'authentication': authentication});
    }, onError: (_) {});
  });

  Matcher failsWith(String message) => throwsA(
    isA<RqlDriverError>().having(
      (e) => e.toString(),
      'message',
      contains(message),
    ),
  );

  for (var ssl in [
    {},
    {'cert': 'misspelt'},
  ]) {
    test("ssl: $ssl connects with TLS only", () async {
      var firstBytes = <int>[];
      var port = await serve((socket) {
        socket.listen((bytes) {
          firstBytes.add(bytes.first);
          socket.destroy();
        }, onError: (_) {});
      });

      await expectLater(
        r.connect(host: '127.0.0.1', port: port, ssl: ssl),
        failsWith('Could not connect'),
      );
      await Future.delayed(const Duration(milliseconds: 100));
      // 0x16 starts a TLS handshake.
      expect(firstBytes, [0x16]);
    });
  }

  test("each handshake has a new nonce, which the server must use", () async {
    var messages = <String>[];
    var port = await serveAuthentication(
      'r=recorded,s=c2FsdA==,i=1',
      messages: messages,
    );

    for (var i = 0; i < 2; i++) {
      await expectLater(
        r.connect(host: '127.0.0.1', port: port),
        failsWith('Invalid server nonce'),
      );
    }
    var nonces = [for (var message in messages) message.split(',r=').last];
    expect(nonces, hasLength(2));
    expect(nonces.toSet(), hasLength(2));
    expect(
      nonces.map((nonce) => base64.decode(nonce).length),
      everyElement(18),
    );
  });

  test("the user name is sent as UTF-8, with ',' and '=' escaped", () async {
    var messages = <String>[];
    var port = await serveAuthentication(
      'r=recorded,s=c2FsdA==,i=1',
      messages: messages,
    );
    await expectLater(
      r.connect(host: '127.0.0.1', port: port, user: 'é用,b=c=2C'),
      failsWith('Invalid server nonce'),
    );
    expect(messages.single, startsWith('n,,n=é用=2Cb=3Dc=3D2C,r='));
  });

  test("a server that skips the exchange is refused", () async {
    var port = await serveAuthentication('v=c2lnbmF0dXJl');
    await expectLater(
      r.connect(host: '127.0.0.1', port: port),
      failsWith('Invalid server signature'),
    );
  });
}
