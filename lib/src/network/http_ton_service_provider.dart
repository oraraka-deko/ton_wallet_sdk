import 'package:blockchain_utils/blockchain_utils.dart';
import 'package:http/http.dart' as http;
import 'package:ton_wallet_sdk/src/provider/core/core.dart';
import 'package:ton_wallet_sdk/src/provider/service/service.dart';

/// HTTP transport for Toncenter and TonAPI. API keys are optional and never
/// logged by the SDK.
class HttpTonServiceProvider with TonServiceProvider {
  HttpTonServiceProvider({
    required this.tonCenterUrl,
    required this.tonApiUrl,
    required this.api,
    this.tonCenterApiKey,
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 30),
  }) : _client = client ?? http.Client();

  final String tonCenterUrl;
  final String tonApiUrl;
  final String? tonCenterApiKey;
  final http.Client _client;
  final Duration requestTimeout;

  @override
  final TonApiType api;

  @override
  Future<BaseServiceResponse> doRequest(
    TonRequestDetails params, {
    Duration? timeout,
  }) async {
    final base = params.api.isTonCenter ? tonCenterUrl : tonApiUrl;
    final uri = params.encodeUrl(base);
    final headers = <String, String>{
      ...params.headers,
      if (params.api.isTonCenter && tonCenterApiKey != null)
        'X-API-Key': tonCenterApiKey!,
    };
    final effectiveTimeout = timeout ?? requestTimeout;
    if (params.requestMethod.isPost) {
      final response = await _client
          .post(uri, headers: headers, body: params.encodeBody())
          .timeout(effectiveTimeout);
      return params.toResponse(
        response.bodyBytes,
        statusCode: response.statusCode,
      );
    }
    final response = await _client
        .get(uri, headers: headers)
        .timeout(effectiveTimeout);
    return params.toResponse(
      response.bodyBytes,
      statusCode: response.statusCode,
    );
  }
}