import 'package:fuodz/constants/api.dart';
import 'package:fuodz/models/api_response.dart';
import 'package:fuodz/models/assist_offering.dart';
import 'package:fuodz/services/http.service.dart';

/// ASSIST multi-service (vendor app) — manage the canonical services a provider
/// offers via the service_vendor pivot. One provider account, many services,
/// independent price/availability, admin approval. Server-authoritative.
class AssistServiceRequest extends HttpService {
  /// The provider's own offerings (with approval status + pricing).
  Future<List<AssistOffering>> myOfferings() async {
    final apiResult = await get(Api.assistProviderServices);
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood && apiResponse.body is Map) {
      final list = (apiResponse.body["services"] as List?) ?? [];
      return list
          .map((e) => AssistOffering.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    throw apiResponse.message ?? "Unable to load your services";
  }

  /// Canonical services the provider can still add (excludes ones they offer).
  Future<List<AssistCatalogueService>> catalogue({int? categoryId}) async {
    final apiResult = await get(
      Api.assistProviderServicesCatalogue,
      queryParameters: categoryId != null ? {"category_id": categoryId} : null,
    );
    final apiResponse = ApiResponse.fromResponse(apiResult);
    if (apiResponse.allGood && apiResponse.body is Map) {
      final list = (apiResponse.body["services"] as List?) ?? [];
      return list
          .map((e) => AssistCatalogueService.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  /// Add a service the provider offers (starts pending admin approval).
  Future<ApiResponse> addService({
    required int serviceId,
    required String priceType,
    double? price,
    double? minPrice,
    double? maxPrice,
    double? inspectionFee,
    bool isAvailable = true,
  }) async {
    return ApiResponse.fromResponse(
      await post(Api.assistProviderServices, {
        "service_id": serviceId,
        "price_type": priceType,
        if (priceType == "fixed") "price": price ?? 0,
        if (priceType == "range") "min_price": minPrice,
        if (priceType == "range") "max_price": maxPrice,
        if (inspectionFee != null) "inspection_fee": inspectionFee,
        "is_available": isAvailable,
      }),
    );
  }

  /// Update the provider's own price / availability for an offering.
  Future<ApiResponse> updateService(
    int offeringId, {
    String? priceType,
    double? price,
    double? minPrice,
    double? maxPrice,
    double? inspectionFee,
    bool? isAvailable,
  }) async {
    return ApiResponse.fromResponse(
      await patch("${Api.assistProviderServices}/$offeringId", {
        if (priceType != null) "price_type": priceType,
        if (price != null) "price": price,
        if (minPrice != null) "min_price": minPrice,
        if (maxPrice != null) "max_price": maxPrice,
        if (inspectionFee != null) "inspection_fee": inspectionFee,
        if (isAvailable != null) "is_available": isAvailable,
      }),
    );
  }

  Future<ApiResponse> removeService(int offeringId) async {
    return ApiResponse.fromResponse(
      await delete("${Api.assistProviderServices}/$offeringId"),
    );
  }
}
