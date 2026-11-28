/// ASSIST multi-service (vendor app) — a provider's offering of one canonical
/// service through the service_vendor pivot, with their own price/availability
/// and the admin approval status. Null-safe parsing throughout.
class AssistOffering {
  final int offeringId;
  final int serviceId;
  final String serviceName;
  final String? categoryName;
  final String? subcategoryName;
  final String priceType; // fixed | range | quote
  final double price;
  final double? minPrice;
  final double? maxPrice;
  final double? inspectionFee;
  final bool isActive;
  final String approvalStatus; // pending | approved | rejected
  final bool isAvailable;
  final String? rejectionReason;

  AssistOffering({
    required this.offeringId,
    required this.serviceId,
    required this.serviceName,
    this.categoryName,
    this.subcategoryName,
    this.priceType = "fixed",
    this.price = 0,
    this.minPrice,
    this.maxPrice,
    this.inspectionFee,
    this.isActive = true,
    this.approvalStatus = "pending",
    this.isAvailable = true,
    this.rejectionReason,
  });

  static int _i(dynamic v, [int d = 0]) =>
      v is num ? v.toInt() : (int.tryParse("$v") ?? d);
  static double? _dn(dynamic v) =>
      v == null ? null : (v is num ? v.toDouble() : double.tryParse("$v"));
  static bool _b(dynamic v) => v == true || v == 1 || v == "1";
  static String _localized(dynamic v) {
    if (v == null) return "";
    if (v is Map) {
      return (v["en"] ?? v.values.first ?? "").toString();
    }
    final s = v.toString();
    // service names may arrive as a JSON string {"en":"Leak Repair"}
    if (s.startsWith('{') && s.contains('"en"')) {
      final match = RegExp('"en"\\s*:\\s*"([^"]*)"').firstMatch(s);
      if (match != null) return match.group(1) ?? s;
    }
    return s;
  }

  factory AssistOffering.fromJson(Map<String, dynamic> json) {
    return AssistOffering(
      offeringId: _i(json["offering_id"] ?? json["id"]),
      serviceId: _i(json["service_id"]),
      serviceName: _localized(json["service_name"]),
      categoryName:
          json["category_name"] == null ? null : _localized(json["category_name"]),
      subcategoryName: json["subcategory_name"] == null
          ? null
          : _localized(json["subcategory_name"]),
      priceType: (json["price_type"] ?? "fixed").toString(),
      price: _dn(json["price"]) ?? 0,
      minPrice: _dn(json["min_price"]),
      maxPrice: _dn(json["max_price"]),
      inspectionFee: _dn(json["inspection_fee"]),
      isActive: _b(json["is_active"]),
      approvalStatus: (json["approval_status"] ?? "pending").toString(),
      isAvailable: _b(json["is_available"]),
      rejectionReason: json["rejection_reason"]?.toString(),
    );
  }

  bool get isApproved => approvalStatus == "approved";
  bool get isPending => approvalStatus == "pending";
  bool get isRejected => approvalStatus == "rejected";
}

/// A canonical catalogue service a provider can add to their offerings.
class AssistCatalogueService {
  final int id;
  final String name;
  final int? categoryId;
  final String? categoryName;
  final double? price;
  final double? minPrice;
  final double? maxPrice;

  AssistCatalogueService({
    required this.id,
    required this.name,
    this.categoryId,
    this.categoryName,
    this.price,
    this.minPrice,
    this.maxPrice,
  });

  factory AssistCatalogueService.fromJson(Map<String, dynamic> json) {
    return AssistCatalogueService(
      id: AssistOffering._i(json["id"]),
      name: AssistOffering._localized(json["name"]),
      categoryId:
          json["category_id"] == null ? null : AssistOffering._i(json["category_id"]),
      categoryName: json["category"] is Map
          ? AssistOffering._localized((json["category"] as Map)["name"])
          : null,
      price: AssistOffering._dn(json["price"]),
      minPrice: AssistOffering._dn(json["min_price"]),
      maxPrice: AssistOffering._dn(json["max_price"]),
    );
  }
}
