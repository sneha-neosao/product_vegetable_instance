import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../config/injector_conf.dart';
import '../../../../routes/app_route_path.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../bloc/wallet_bloc.dart';
import '../../bloc/wallet_event.dart';
import '../../bloc/wallet_state.dart';
import 'package:vegetable_product_app/remote/models/wallet_model/wallet_model.dart';
import '../../../../core/utils/snackbar_utils.dart';

class WalletPage extends StatefulWidget {
  const WalletPage({super.key});

  @override
  State<WalletPage> createState() => _WalletPageState();
}

class _WalletPageState extends State<WalletPage> {
  late final WalletBloc _walletBloc;

  @override
  void initState() {
    super.initState();
    _walletBloc = getIt<WalletBloc>();
    _walletBloc.add(FetchWalletSummary());
    _walletBloc.add(const FetchWalletTransactions(page: 1, limit: 20));
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _refresh() {
    _walletBloc.add(FetchWalletSummary());
    _walletBloc.add(const FetchWalletTransactions(page: 1, limit: 20));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<WalletBloc, WalletState>(
      bloc: _walletBloc,
      listenWhen: (_, current) =>
          current is WalletActionSuccess || current is WalletActionError,
      listener: (context, state) {
        if (state is WalletActionSuccess) {
          SnackbarUtils.showSuccessSnackbar(context, state.message);
        } else if (state is WalletActionError) {
          SnackbarUtils.showErrorSnackbar(context, state.message);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFFF7F8FA),
          appBar: AppBar(
            backgroundColor: Colors.white,
            title: Text(
              'My Wallet',
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 18.sp,
              ),
            ),
            centerTitle: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                color: Colors.black,
              ),
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutePath.home);
                }
              },
            ),
          ),
          body: RefreshIndicator(
            onRefresh: () async => _refresh(),
                    child: BlocBuilder<WalletBloc, WalletState>(
                      bloc: _walletBloc,
                      builder: (context, state) {
                        final data = state is WalletDataState
                            ? state
                            : const WalletDataState();
                        final transactions =
                            data.transactionsResponse?.transactions ?? [];
                        final bool isLoading = data.isTransactionsLoading &&
                            data.transactionsResponse == null;
                        final bool isError = data.transactionsError != null &&
                            data.transactionsResponse == null;
                        final bool isEmpty =
                            !isLoading && !isError && transactions.isEmpty;

                        return CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(child: _buildBalanceCard(data)),
                            const SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
                                child: Text(
                                  'Recent Transactions',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            if (isLoading)
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: 40.h,
                                    ),
                                    child: const CircularProgressIndicator(
                                      color: Color(0xFFFC8019),
                                    ),
                                  ),
                                ),
                              )
                            else if (isError)
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24.w),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.receipt_long_outlined,
                                          color: Colors.grey.shade300,
                                          size: 48.w,
                                        ),
                                        SizedBox(height: 12.h),
                                        Text(
                                          'No data found',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.sp,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          data.transactionsError!,
                                          style: TextStyle(
                                            fontSize: 11.5.sp,
                                            color: Colors.grey,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: 16.h),
                                        ElevatedButton(
                                          onPressed: () => _refresh(),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFFFC8019),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8.w),
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 24.w,
                                              vertical: 10.h,
                                            ),
                                          ),
                                          child: Text(
                                            'Retry',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else if (isEmpty)
                              SliverFillRemaining(
                                hasScrollBody: false,
                                child: Center(
                                  child: Padding(
                                    padding: EdgeInsets.all(24.w),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.receipt_long_outlined,
                                          color: Colors.grey.shade300,
                                          size: 48.w,
                                        ),
                                        SizedBox(height: 12.h),
                                        Text(
                                          'No data found',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.sp,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        SizedBox(height: 4.h),
                                        Text(
                                          'No transactions available in your wallet currently.',
                                          style: TextStyle(
                                            fontSize: 11.5.sp,
                                            color: Colors.grey,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                        SizedBox(height: 16.h),
                                        ElevatedButton(
                                          onPressed: () => _refresh(),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFFFC8019),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8.w),
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 24.w,
                                              vertical: 10.h,
                                            ),
                                          ),
                                          child: Text(
                                            'Retry',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.sp,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                sliver: SliverList.builder(
                                  itemCount: transactions.length,
                                  itemBuilder: (context, index) {
                                    final item = transactions[index];
                                    return Padding(
                                      padding: EdgeInsets.only(
                                        bottom: index ==
                                                transactions.length - 1
                                            ? 0
                                            : 12,
                                      ),
                                      child: _buildTransactionItem(item)
                                          .animate()
                                          .fadeIn(delay: (40 * index).ms)
                                          .slideY(begin: 0.08, end: 0),
                                    );
                                  },
                                ),
                              ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 32),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
        ),
      ),
    );
  }

  // ─── Balance Card ────────────────────────────────────────────────────────────

  Widget _buildBalanceCard(WalletDataState data) {
    final summary = data.summary;
    final isLoading = data.isSummaryLoading || (summary == null && data.summaryError == null);
    final error = data.summaryError;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFFC8019), Color(0xFFFFAB40)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFC8019).withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Available Points',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),

          // ── Points on left & Rupees on right ──
          if (isLoading && summary == null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ShimmerPlaceholder.rounded(
                  height: 32.h,
                  width: 80.w,
                  borderRadius: 6.w,
                  baseColor: Colors.white.withValues(alpha: 0.35),
                  highlightColor: Colors.white.withValues(alpha: 0.18),
                ),
                ShimmerPlaceholder.rounded(
                  height: 32.h,
                  width: 100.w,
                  borderRadius: 6.w,
                  baseColor: Colors.white.withValues(alpha: 0.35),
                  highlightColor: Colors.white.withValues(alpha: 0.18),
                ),
              ],
            )
          else if (error != null && summary == null)
            const Text(
              'Failed to load',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  (summary?.walletBalancePoints ?? 0).toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ).animate().fadeIn(duration: 300.ms).slideX(begin: -0.15, end: 0),
                Text(
                  '₹ ${(summary?.walletBalanceRupees ?? 0.0).toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
        ],
      ),
    ).animate().scale(
          delay: 100.ms,
          duration: 400.ms,
          curve: Curves.easeOutBack,
        );
  }

  // Widget _actionChip({
  //   required String label,
  //   required IconData icon,
  //   required VoidCallback onTap,
  // }) {
  //   return GestureDetector(
  //     onTap: onTap,
  //     child: Container(
  //       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
  //       decoration: BoxDecoration(
  //         color: Colors.white.withValues(alpha: 0.25),
  //         borderRadius: BorderRadius.circular(20),
  //       ),
  //       child: Row(
  //         children: [
  //           Icon(icon, color: Colors.white, size: 14),
  //           const SizedBox(width: 4),
  //           Text(
  //             label,
  //             style: const TextStyle(
  //               color: Colors.white,
  //               fontWeight: FontWeight.bold,
  //               fontSize: 12,
  //             ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }



  Widget _buildTransactionItem(WalletTransaction tx) {
    final bool isCredit = tx.transactionType.toUpperCase() == 'CREDIT';
    final DateTime date = DateTime.tryParse(tx.createdAt) ?? DateTime.now();
    final String formattedDate =
        DateFormat('MMM dd, yyyy • hh:mm a').format(date.toLocal());

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          // Icon bubble
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isCredit
                  ? Colors.green.shade50
                  : Colors.red.shade50,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isCredit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: isCredit ? Colors.green : Colors.red,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),

          // Description + date
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.description,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.black87,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: isCredit
                            ? Colors.green.shade50
                            : Colors.red.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tx.transactionType,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: isCredit ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        formattedDate,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Amount + points
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isCredit ? '+' : '-'} ₹${tx.rupees.toStringAsFixed(2)}',
                style: TextStyle(
                  color: isCredit ? Colors.green.shade700 : Colors.red.shade700,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${tx.points} pts',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Dialogs ─────────────────────────────────────────────────────────────────
}
