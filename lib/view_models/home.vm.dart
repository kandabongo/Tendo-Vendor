import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fuodz/models/vendor.dart';
import 'package:fuodz/services/app.service.dart';
import 'package:fuodz/services/auth.service.dart';
import 'package:fuodz/services/in_app_order_notification.service.dart';
import 'package:fuodz/services/setup.service.dart';
import 'package:fuodz/requests/package_type_pricing.request.dart';
import 'package:fuodz/views/pages/package_types/courier_category_setup.page.dart';
import 'package:fuodz/view_models/base.view_model.dart';

class HomeViewModel extends MyBaseViewModel {
  //
  HomeViewModel(BuildContext context) {
    this.viewContext = context;
  }

  //
  int currentIndex = 0;
  PageController pageViewController = PageController(initialPage: 0);
  int totalCartItems = 0;
  StreamSubscription? homePageChangeStream;
  Vendor? currentVendor;

  @override
  void initialise() async {
    //
    InAppOrderNotificationService().handleBringAppToForeground(viewContext);
    //
    currentVendor = await AuthServices.getCurrentVendor(force: true);
    notifyListeners();
    //
    // SendIt only: a brand-new parcel courier must register at least one
    // package category (submitted for admin approval) before using the app.
    // Guarded by isPackageType, so Eats/Market/MediDrop/etc. are never gated.
    // Non-blocking on error — never trap a courier out of their dashboard.
    if (currentVendor?.isPackageType == true) {
      try {
        final pricings = await PackageTypePricingRequest().getPricings();
        if (pricings.isEmpty) {
          await Navigator.of(viewContext).push(
            MaterialPageRoute(
              builder: (_) => const CourierCategorySetupPage(),
            ),
          );
        }
      } catch (_) {}
    }

    //
    homePageChangeStream = AppService().homePageIndex.stream.listen((index) {
      //
      onTabChange(index);
    });

    //
    await SetupService.init();
  }

  //
  dispose() {
    super.dispose();
    homePageChangeStream?.cancel();
  }

  //
  onPageChanged(int index) {
    currentIndex = index;
    notifyListeners();
  }

  //
  onTabChange(int index) {
    currentIndex = index;
    pageViewController.animateToPage(
      currentIndex,
      duration: Duration(microseconds: 5),
      curve: Curves.bounceInOut,
    );
    notifyListeners();
  }

  //getter
  bool get canViewReport {
    return AuthServices.currentUser?.allPermissions.contains(
          "view_report_on_app",
        ) ??
        true;
  }
}
