import 'package:flutter/material.dart';
import 'package:fuodz/models/assist_offering.dart';
import 'package:fuodz/requests/assist_service.request.dart';
import 'package:fuodz/view_models/base.view_model.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// ASSIST multi-service (vendor app) — manage the canonical services a provider
/// offers (pivot-aware), with independent price/availability and admin approval.
class AssistServicesViewModel extends MyBaseViewModel {
  AssistServicesViewModel(BuildContext context) {
    viewContext = context;
  }

  final AssistServiceRequest _request = AssistServiceRequest();

  List<AssistOffering> offerings = [];
  final Set<int> _busy = {};

  bool isBusyOffering(int id) => _busy.contains(id);

  void initialise() => loadOfferings();

  Future<void> loadOfferings() async {
    setBusy(true);
    try {
      offerings = await _request.myOfferings();
      clearErrors();
    } catch (error) {
      setError(error);
    }
    setBusy(false);
    notifyListeners();
  }

  /// Returns the canonical services the provider can still add.
  Future<List<AssistCatalogueService>> fetchCatalogue() async {
    try {
      return await _request.catalogue();
    } catch (_) {
      return [];
    }
  }

  Future<void> addOffering({
    required int serviceId,
    required String priceType,
    double? price,
    double? minPrice,
    double? maxPrice,
    double? inspectionFee,
    bool isAvailable = true,
  }) async {
    setBusy(true);
    try {
      final res = await _request.addService(
        serviceId: serviceId,
        priceType: priceType,
        price: price,
        minPrice: minPrice,
        maxPrice: maxPrice,
        inspectionFee: inspectionFee,
        isAvailable: isAvailable,
      );
      if (res.allGood) {
        toastSuccessful(
            res.message ?? "Service added. Pending approval.".tr());
        await loadOfferings();
      } else {
        toastError(res.message ?? "Could not add service".tr());
      }
    } catch (error) {
      toastError("$error");
    }
    setBusy(false);
  }

  Future<void> toggleAvailability(AssistOffering o) async {
    if (isBusyOffering(o.offeringId)) return;
    _busy.add(o.offeringId);
    notifyListeners();
    try {
      final res =
          await _request.updateService(o.offeringId, isAvailable: !o.isAvailable);
      if (res.allGood) {
        await loadOfferings();
      } else {
        toastError(res.message ?? "Could not update".tr());
      }
    } catch (error) {
      toastError("$error");
    }
    _busy.remove(o.offeringId);
    notifyListeners();
  }

  Future<void> updatePrice(
    AssistOffering o, {
    required String priceType,
    double? price,
    double? minPrice,
    double? maxPrice,
  }) async {
    setBusy(true);
    try {
      final res = await _request.updateService(
        o.offeringId,
        priceType: priceType,
        price: price,
        minPrice: minPrice,
        maxPrice: maxPrice,
      );
      if (res.allGood) {
        toastSuccessful("Price updated".tr());
        await loadOfferings();
      } else {
        toastError(res.message ?? "Could not update".tr());
      }
    } catch (error) {
      toastError("$error");
    }
    setBusy(false);
  }

  Future<void> removeOffering(AssistOffering o) async {
    if (isBusyOffering(o.offeringId)) return;
    _busy.add(o.offeringId);
    notifyListeners();
    try {
      final res = await _request.removeService(o.offeringId);
      if (res.allGood) {
        toastSuccessful("Service removed".tr());
        offerings.removeWhere((e) => e.offeringId == o.offeringId);
      } else {
        toastError(res.message ?? "Could not remove".tr());
      }
    } catch (error) {
      toastError("$error");
    }
    _busy.remove(o.offeringId);
    notifyListeners();
  }
}
