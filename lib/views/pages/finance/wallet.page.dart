import 'package:flutter/material.dart';
import 'package:fuodz/constants/app_colors.dart';
import 'package:fuodz/view_models/wallet.vm.dart';
import 'package:fuodz/widgets/base.page.dart';
import 'package:fuodz/widgets/buttons/custom_button.dart';
import 'package:fuodz/widgets/custom_list_view.dart';
import 'package:localize_and_translate/localize_and_translate.dart';
import 'package:pull_to_refresh_flutter3/pull_to_refresh_flutter3.dart';
import 'package:stacked/stacked.dart';
import 'package:velocity_x/velocity_x.dart';

class WalletPage extends StatelessWidget {
  const WalletPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<WalletViewModel>.reactive(
      viewModelBuilder: () => WalletViewModel(context),
      onViewModelReady: (vm) => vm.initialise(),
      builder: (context, vm, child) {
        return BasePage(
          showAppBar: true,
          showLeadingAction: true,
          title: "Wallet".tr(),
          body: SmartRefresher(
            controller: vm.refreshController,
            enablePullDown: true,
            onRefresh: vm.initialise,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: VStack([
                // Balance card
                VStack([
                  "Wallet Balance".tr().text.white.make(),
                  8.heightBox,
                  "ZMW ${(vm.wallet?.balance ?? 0).toStringAsFixed(2)}"
                      .text
                      .white
                      .xl3
                      .bold
                      .make(),
                ])
                    .p20()
                    .box
                    .color(AppColor.primaryColor)
                    .withRounded(value: 12)
                    .make()
                    .wFull(context),
                20.heightBox,

                // Mobile Money (ZynlePay) top-up
                CustomButton(
                  loading: vm.isBusy,
                  title: "Mobile Money Top-Up".tr(),
                  icon: Icons.smartphone,
                  iconColor: Colors.white,
                  color: AppColor.primaryColor,
                  onPressed: vm.showZynlePayTopUp,
                  shapeRadius: 12,
                ).wFull(context),

                if (vm.zynlepayProcessing) ...[
                  12.heightBox,
                  HStack([
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    8.widthBox,
                    vm.zynlepayStatusMessage.text.make().expand(),
                  ]),
                ],
                24.heightBox,

                "Recent Transactions".tr().text.xl.bold.make().pOnly(bottom: 12),
                CustomListView(
                  noScrollPhysics: true,
                  isLoading: vm.busy(vm.walletTransactions),
                  dataSet: vm.walletTransactions,
                  emptyWidget: "No transactions yet".tr().text.make().centered().p20(),
                  itemBuilder: (context, index) {
                    final tx = vm.walletTransactions[index];
                    final credit = tx.isCredit == 1;
                    return ListTile(
                      leading: Icon(
                        credit ? Icons.arrow_downward : Icons.arrow_upward,
                        color: credit ? Colors.green : Colors.red,
                      ),
                      title: tx.reason.text.make(),
                      subtitle: (tx.formattedDate ?? tx.status).text.sm.make(),
                      trailing: VStack([
                        "${credit ? '+' : '-'}ZMW ${tx.amount.toStringAsFixed(2)}"
                            .text
                            .color(credit ? Colors.green : Colors.red)
                            .make(),
                        tx.status.text.xs.gray500.make(),
                      ], crossAlignment: CrossAxisAlignment.end),
                    );
                  },
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
