import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_colors.dart';
import 'package:fuodz/models/assist_offering.dart';
import 'package:fuodz/view_models/assist_services.vm.dart';
import 'package:fuodz/widgets/busy_indicator.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:stacked/stacked.dart';

/// ASSIST multi-service (vendor app) — pivot-aware service management.
///
/// A provider manages the canonical services they offer, each with their own
/// price + availability + admin approval status. Replaces the legacy per-vendor
/// service model for Assist providers. Server-authoritative: approval is admin's.
class AssistServicesPage extends StatelessWidget {
  const AssistServicesPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<AssistServicesViewModel>.reactive(
      viewModelBuilder: () => AssistServicesViewModel(context),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return Scaffold(
          appBar: AppBar(title: Text("Assist Services".tr())),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openAddSheet(context, vm),
            icon: const Icon(Icons.add),
            label: Text("Add service".tr()),
          ),
          body: RefreshIndicator(
            onRefresh: () => vm.loadOfferings(),
            child: vm.isBusy && vm.offerings.isEmpty
                ? const Center(child: BusyIndicator())
                : vm.offerings.isEmpty
                    ? _empty(context)
                    : ListView(
                        padding: const EdgeInsets.all(12),
                        children: vm.offerings
                            .map((o) => _offeringCard(context, vm, o))
                            .toList(),
                      ),
          ),
        );
      },
    );
  }

  Widget _empty(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        const Icon(Icons.home_repair_service_outlined, size: 64, color: Colors.grey),
        const SizedBox(height: 12),
        Center(child: Text("You haven't added any services yet.".tr())),
        const SizedBox(height: 6),
        Center(
          child: Text("Tap “Add service” to offer a service.".tr(),
              style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _offeringCard(
      BuildContext context, AssistServicesViewModel vm, AssistOffering o) {
    final busy = vm.isBusyOffering(o.offeringId);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(o.serviceName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                _statusChip(o),
              ],
            ),
            if ((o.categoryName ?? "").isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(o.categoryName!,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ),
            const SizedBox(height: 8),
            Text(_priceLabel(o),
                style: TextStyle(
                    color: AppColor.primaryColor, fontWeight: FontWeight.w600)),
            if (o.isRejected && (o.rejectionReason ?? "").isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text("${'Reason'.tr()}: ${o.rejectionReason}",
                    style: const TextStyle(color: Colors.red, fontSize: 12)),
              ),
            const Divider(height: 20),
            Row(
              children: [
                Text("Available".tr(), style: const TextStyle(fontSize: 13)),
                Switch(
                  value: o.isAvailable,
                  onChanged:
                      busy ? null : (_) => vm.toggleAvailability(o),
                ),
                const Spacer(),
                if (busy)
                  const SizedBox(width: 18, height: 18, child: BusyIndicator())
                else ...[
                  TextButton.icon(
                    onPressed: () => _openEditPriceSheet(context, vm, o),
                    icon: const Icon(Icons.edit, size: 16),
                    label: Text("Price".tr()),
                  ),
                  TextButton.icon(
                    onPressed: () => _confirmRemove(context, vm, o),
                    style: TextButton.styleFrom(foregroundColor: Colors.red),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: Text("Remove".tr()),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _priceLabel(AssistOffering o) {
    switch (o.priceType) {
      case "range":
        return "${'Range'.tr()}: ${o.minPrice?.toStringAsFixed(0) ?? '-'} – ${o.maxPrice?.toStringAsFixed(0) ?? '-'}";
      case "quote":
        return "Quote on inspection".tr();
      default:
        return "${'Fixed'.tr()}: ${o.price.toStringAsFixed(0)}";
    }
  }

  Widget _statusChip(AssistOffering o) {
    Color c;
    String label;
    if (o.isApproved) {
      c = o.isActive ? Colors.green : Colors.orange;
      label = o.isActive ? "Approved" : "Paused";
    } else if (o.isRejected) {
      c = Colors.red;
      label = "Rejected";
    } else {
      c = Colors.blueGrey;
      label = "Pending approval";
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label.tr(),
          style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  void _confirmRemove(
      BuildContext context, AssistServicesViewModel vm, AssistOffering o) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Remove service?".tr()),
        content: Text("${o.serviceName} ${'will be removed from your offerings.'.tr()}"),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text("Cancel".tr())),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              vm.removeOffering(o);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text("Remove".tr()),
          ),
        ],
      ),
    );
  }

  // ---- add flow ---------------------------------------------------------
  void _openAddSheet(BuildContext context, AssistServicesViewModel vm) async {
    final catalogue = await vm.fetchCatalogue();
    if (catalogue.isEmpty) {
      vm.toastError("No more services available to add.".tr());
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _AddServiceForm(vm: vm, catalogue: catalogue),
      ),
    );
  }

  void _openEditPriceSheet(
      BuildContext context, AssistServicesViewModel vm, AssistOffering o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _EditPriceForm(vm: vm, offering: o),
      ),
    );
  }
}

/// Add-a-service form: pick a canonical service + price.
class _AddServiceForm extends StatefulWidget {
  const _AddServiceForm({required this.vm, required this.catalogue, Key? key})
      : super(key: key);
  final AssistServicesViewModel vm;
  final List<AssistCatalogueService> catalogue;

  @override
  State<_AddServiceForm> createState() => _AddServiceFormState();
}

class _AddServiceFormState extends State<_AddServiceForm> {
  int? _serviceId;
  String _priceType = "fixed";
  final _price = TextEditingController();
  final _min = TextEditingController();
  final _max = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _price.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Add a service".tr(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            DropdownButtonFormField<int>(
              value: _serviceId,
              isExpanded: true,
              decoration: InputDecoration(labelText: "Service".tr()),
              items: widget.catalogue
                  .map((s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(
                          s.categoryName != null
                              ? "${s.categoryName} · ${s.name}"
                              : s.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ))
                  .toList(),
              onChanged: (v) => setState(() => _serviceId = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _priceType,
              decoration: InputDecoration(labelText: "Pricing".tr()),
              items: [
                DropdownMenuItem(value: "fixed", child: Text("Fixed price".tr())),
                DropdownMenuItem(value: "range", child: Text("Price range".tr())),
                DropdownMenuItem(value: "quote", child: Text("Quote on inspection".tr())),
              ],
              onChanged: (v) => setState(() => _priceType = v ?? "fixed"),
            ),
            const SizedBox(height: 12),
            if (_priceType == "fixed")
              TextField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: "Price".tr()),
              ),
            if (_priceType == "range")
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _min,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: "Min".tr()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _max,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: "Max".tr()),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 18, width: 18, child: BusyIndicator())
                  : Text("Add service".tr()),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_serviceId == null) {
      widget.vm.toastError("Please choose a service.".tr());
      return;
    }
    setState(() => _submitting = true);
    await widget.vm.addOffering(
      serviceId: _serviceId!,
      priceType: _priceType,
      price: double.tryParse(_price.text.trim()),
      minPrice: double.tryParse(_min.text.trim()),
      maxPrice: double.tryParse(_max.text.trim()),
    );
    if (mounted) {
      setState(() => _submitting = false);
      Navigator.of(context).pop();
    }
  }
}

/// Edit-price form for an existing offering.
class _EditPriceForm extends StatefulWidget {
  const _EditPriceForm({required this.vm, required this.offering, Key? key})
      : super(key: key);
  final AssistServicesViewModel vm;
  final AssistOffering offering;

  @override
  State<_EditPriceForm> createState() => _EditPriceFormState();
}

class _EditPriceFormState extends State<_EditPriceForm> {
  late String _priceType = widget.offering.priceType;
  late final _price =
      TextEditingController(text: widget.offering.price.toStringAsFixed(0));
  late final _min = TextEditingController(
      text: widget.offering.minPrice?.toStringAsFixed(0) ?? "");
  late final _max = TextEditingController(
      text: widget.offering.maxPrice?.toStringAsFixed(0) ?? "");

  @override
  void dispose() {
    _price.dispose();
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text("Update price".tr(),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _priceType,
              decoration: InputDecoration(labelText: "Pricing".tr()),
              items: [
                DropdownMenuItem(value: "fixed", child: Text("Fixed price".tr())),
                DropdownMenuItem(value: "range", child: Text("Price range".tr())),
                DropdownMenuItem(value: "quote", child: Text("Quote on inspection".tr())),
              ],
              onChanged: (v) => setState(() => _priceType = v ?? "fixed"),
            ),
            const SizedBox(height: 12),
            if (_priceType == "fixed")
              TextField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: "Price".tr()),
              ),
            if (_priceType == "range")
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _min,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: "Min".tr()),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _max,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: "Max".tr()),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await widget.vm.updatePrice(
                  widget.offering,
                  priceType: _priceType,
                  price: double.tryParse(_price.text.trim()),
                  minPrice: double.tryParse(_min.text.trim()),
                  maxPrice: double.tryParse(_max.text.trim()),
                );
                if (mounted) Navigator.of(context).pop();
              },
              child: Text("Save".tr()),
            ),
          ],
        ),
      ),
    );
  }
}
