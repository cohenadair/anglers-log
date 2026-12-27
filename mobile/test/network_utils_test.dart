import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/utils/network_utils.dart';
import 'package:mockito/mockito.dart';

import 'mocks/mocks.mocks.dart';
import 'mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;

  setUp(() {
    managers = StubbedManagers.create();
  });

  test("getRestJson null response", () async {
    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.badGateway);
    when(response.body).thenReturn("");
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    var json = await getRestJson(
      managers.lib.httpWrapper,
      Uri.parse("www.example.com"),
    );
    expect(json, isNull);
    verify(response.body).called(1);
  });

  test(
    "getRestJson non-null response when returnNullOnHttpError is false",
    () async {
      var response = MockResponse();
      when(response.statusCode).thenReturn(HttpStatus.badGateway);
      when(response.body).thenReturn('{"key": "value"}');
      when(
        managers.lib.httpWrapper.httpGet(any),
      ).thenAnswer((_) => Future.value(response));

      var json = await getRestJson(
        managers.lib.httpWrapper,
        Uri.parse("www.example.com"),
        returnNullOnHttpError: false,
      );

      expect(json, isNotNull);
      expect(json!["key"], "value");
    },
  );

  Future<void> verifyLogLevel(int statusCode, String level) async {
    var response = MockResponse();
    when(response.statusCode).thenReturn(statusCode);
    when(response.body).thenReturn("");
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    await expectLater(
      () => getRest(managers.lib.httpWrapper, Uri.parse("www.example.com")),
      prints(startsWith("$level/")),
    );
  }

  for (var statusCode in [
    HttpStatus.badGateway,
    HttpStatus.serviceUnavailable,
    HttpStatus.gatewayTimeout,
  ]) {
    test("Temporary server error $statusCode is a debug log", () async {
      await verifyLogLevel(statusCode, "D");
    });
  }

  for (var statusCode in [
    HttpStatus.badRequest,
    HttpStatus.unauthorized,
    HttpStatus.forbidden,
    HttpStatus.notFound,
    HttpStatus.tooManyRequests,
    HttpStatus.internalServerError,
  ]) {
    test("HTTP error $statusCode is logged as an error", () async {
      await verifyLogLevel(statusCode, "E");
    });
  }

  test("getRestJson invalid JSON", () async {
    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.ok);
    when(response.body).thenReturn("{not valid JSON}");
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    var json = await getRestJson(
      managers.lib.httpWrapper,
      Uri.parse("www.example.com"),
    );
    expect(json, isNull);
    verify(response.body).called(1);
  });

  test("getRestJson invalid JSON map", () async {
    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.ok);
    when(response.body).thenReturn("10");
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    var json = await getRestJson(
      managers.lib.httpWrapper,
      Uri.parse("www.example.com"),
    );
    expect(json, isNull);
    verify(response.body).called(1);
  });

  test("getRestJson valid response", () async {
    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.ok);
    when(response.body).thenReturn("""{
      "key": "value"
    }""");
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    var json = await getRestJson(
      managers.lib.httpWrapper,
      Uri.parse("www.example.com"),
    );
    expect(json, isNotNull);
    verify(response.body).called(1);
  });

  test("_sendRest throws exception in sender", () async {
    when(managers.lib.httpWrapper.httpGet(any)).thenThrow(Exception());

    var json = await getRestJson(
      managers.lib.httpWrapper,
      Uri.parse("www.example.com"),
    );
    expect(json, isNull);
  });
}
