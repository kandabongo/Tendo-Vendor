import 'package:flutter/material.dart';
import 'package:fuodz/models/package_type.dart';
import 'package:fuodz/models/package_type_pricing.dart';
import 'package:fuodz/requests/package_type_pricing.request.dart';
import 'package:localize_and_translate/localize_and_translate.dart';

/// SendIt courier onboarding gate.
///
/// Shown to a parcel (SendIt) courier that has not yet registered any package
/// category. The courier must pick at least one category; each new selection is
/// submitted to the backend, which records it as PENDING admin approval. The
/// courier keeps full dashboard access afterwards while awaiting approval.
///
/// Only reached for SendIt couriers with zero categories (see HomeViewModel);
/// other vendor types never see it.
class CourierCategorySetupPage extends StatefulWidget {
  const CourierCategorySetupPage({Key? key}) : super(key: key);

  @override
  State<CourierCategorySetupPage> createState() =>
      _CourierCategorySetupPageState();
}

class _CourierCategorySetupPageState extends State<CourierCategorySetupPage> {
  final PackageTypePricingRequest _request = PackageTypePricingRequest();

  bool loading = true;
  bool submitting = false;
  String? error;

  List<PackageType> categories = [];
  Set<int> registeredIds = {}; // categories this courier already submitted
  Set<int> selectedIds = {}; // newly ticked categories to submit now

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final types = await _request.getPackageTypes();
      List<PackageTypePricing> pricings = [];
      try {
        pricings = await _request.getPricings();
      } catch (_) {
        // No pricings yet is expected for a brand-new courier.
      }
      setState(() {
        categories = types.where((t) => t.isActive == 1).toList();
        registeredIds = pricings.map((e) => e.packageTypeId).toSet();
        loading = false;
      });
    } catch (e) {
      setState(() {
        error = "$e";
        loading = false;
      });
    }
  }

  // At least one category registered (already or newly selected).
  bool get hasAny => registeredIds.isNotEmpty || selectedIds.isNotEmpty;

  Future<void> _submit() async {
    // Already has categories and nothing new ticked -> just continue.
    if (selectedIds.isEmpty) {
      if (registeredIds.isNotEmpty) {
        Navigator.of(context).pop(true);
      }
      return;
    }

    setState(() {
      submitting = true;
      error = null;
    });
    try {
      for (final id in selectedIds) {
        final res = await _request.newPricing({
          "package_type_id": id,
          "base_price": 0,
          "distance_price": 0,
          "size_price": 0,
          "price_per_km": 1,
          "price_per_kg": 0,
          "max_booking_days": 7,
        });
        if (!res.allGood) {
          throw res.message ?? "Submission failed".tr();
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        submitting = false;
        error = "$e";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      // Cannot leave until at least one category is registered.
      onWillPop: () async => hasAny && !submitting,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text("Select Package Categories".tr()),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      "Choose the package categories your courier service can handle. Your selection is submitted for admin approval. You keep full dashboard access while you wait."
                          .tr(),
                      style:
                          const TextStyle(fontSize: 13, color: Colors.black54),
                    ),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(error!,
                          style: const TextStyle(color: Colors.red)),
                    ),
                  Expanded(
                    child: ListView(
                      children: categories.map((cat) {
                        final already = registeredIds.contains(cat.id);
                        final checked = already || selectedIds.contains(cat.id);
                        return CheckboxListTile(
                          value: checked,
                          onChanged: (already || submitting)
                              ? null
                              : (v) {
                                  setState(() {
                                    if (v == true) {
                                      selectedIds.add(cat.id);
                                    } else {
                                      selectedIds.remove(cat.id);
                                    }
                                  });
                                },
                          title: Text(cat.name),
                          subtitle: already
                              ? Text(
                                  "Already submitted".tr(),
                                  style: const TextStyle(
                                      color: Colors.orange, fontSize: 12),
                                )
                              : Text(cat.description),
                        );
                      }).toList(),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed:
                              (submitting || !hasAny) ? null : _submit,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              submitting
                                  ? "Submitting...".tr()
                                  : (selectedIds.isEmpty
                                      ? "Continue".tr()
                                      : "Submit for approval".tr()),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
