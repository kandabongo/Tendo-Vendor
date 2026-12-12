import 'dart:convert';

WalletTransaction walletTransactionFromJson(String str) =>
    WalletTransaction.fromJson(json.decode(str));
String walletTransactionToJson(WalletTransaction data) =>
    json.encode(data.toJson());

class WalletTransaction {
  WalletTransaction({
    required this.id,
    required this.amount,
    required this.reason,
    required this.ref,
    required this.status,
    required this.isCredit,
    required this.createdAt,
    this.paymentMethodId,
    this.formattedDate,
  });

  int id;
  double amount;
  String reason;
  String ref;
  String status;
  int isCredit;
  DateTime createdAt;
  String? paymentMethodId;
  String? formattedDate;

  factory WalletTransaction.fromJson(Map<String, dynamic> json) =>
      WalletTransaction(
        id: int.tryParse(json["id"].toString()) ?? 0,
        amount: double.tryParse(json["amount"].toString()) ?? 0.0,
        reason: json["reason"]?.toString() ?? "",
        ref: json["ref"]?.toString() ?? "",
        status: json["status"]?.toString() ?? "",
        isCredit: int.tryParse(json["is_credit"].toString()) ?? 0,
        createdAt: json["created_at"] == null
            ? DateTime.now()
            : DateTime.parse(json["created_at"]),
        paymentMethodId: json["payment_method_id"]?.toString(),
        formattedDate: json["formatted_date"]?.toString(),
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "amount": amount,
        "reason": reason,
        "ref": ref,
        "status": status,
        "is_credit": isCredit,
        "created_at": createdAt.toIso8601String(),
        "payment_method_id": paymentMethodId,
        "formatted_date": formattedDate,
      };
}
