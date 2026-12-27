import 'dart:convert';
import 'dart:io';

import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/wrappers/http_wrapper.dart';
import 'package:http/http.dart';

const _log = Log("NetworkUtils");

/// Responses sent when a server is briefly down or overloaded. There's nothing
/// to fix in the app, so these aren't logged as errors. All others are, such as
/// a rejected API key.
const _temporaryServerErrors = {
  HttpStatus.badGateway,
  HttpStatus.serviceUnavailable,
  HttpStatus.gatewayTimeout,
};

Future<Response?> getRest(
  HttpWrapper httpWrapper,
  Uri uri, {
  bool returnNullOnHttpError = true,
}) {
  return _sendRest(
    () => httpWrapper.httpGet(uri),
    uri,
    returnNullOnHttpError: returnNullOnHttpError,
  );
}

Future<Response?> putRest(HttpWrapper httpWrapper, Uri uri, Object? body) {
  return _sendRest(() => httpWrapper.put(uri, body: body), uri);
}

Future<Map<String, dynamic>?> getRestJson(
  HttpWrapper httpWrapper,
  Uri uri, {
  bool returnNullOnHttpError = true,
}) async {
  var response = await getRest(
    httpWrapper,
    uri,
    returnNullOnHttpError: returnNullOnHttpError,
  );

  if (response == null) {
    return null;
  }

  // Catch any parsing errors as a safety measure. We cannot trust that
  // the response object will always be a value JSON string.
  dynamic json;
  try {
    json = jsonDecode(response.body);
  } on Exception {
    json = null;
  }

  if (!isValidJsonMap(json)) {
    return null;
  }

  return json;
}

bool isValidJsonMap(dynamic possibleJson) =>
    possibleJson != null && possibleJson is Map<String, dynamic>;

Future<Response?> _sendRest(
  Future<Response> Function() sender,
  Uri uri, {
  bool returnNullOnHttpError = true,
}) async {
  Response? response;
  try {
    response = await sender();
  } catch (error) {
    // This can happen if there's no network connection.
    _log.w("Error in HTTP request: $error; query=$uri");
    return null;
  }

  if (response.statusCode != HttpStatus.ok && returnNullOnHttpError) {
    var msg =
        "Error in REST response: ${response.statusCode}: ${response.body},"
        " query=$uri";
    if (_temporaryServerErrors.contains(response.statusCode)) {
      _log.d(msg);
    } else {
      _log.e(msg);
    }
    return null;
  }

  return response;
}
