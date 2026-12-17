import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/logger.dart';
import '../../../../config/injector_conf.dart';
import '../../../../routes/app_route_path.dart';
import '../../bloc/support/support_tickets_bloc.dart';
import '../../bloc/support/support_tickets_event.dart';
import '../../bloc/support/support_tickets_state.dart';
import '../../../../widgets/shimmer_placeholder.dart';
import '../../../../core/utils/snackbar_utils.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final SupportTicketsBloc _supportTicketsBloc;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _supportTicketsBloc = getIt<SupportTicketsBloc>()..add(const FetchSupportTicketsEvent());
    _tabController = TabController(length: 2, vsync: this, initialIndex: 0);
    _tabController.addListener(() {
      if (_tabController.index == 1 && !_tabController.indexIsChanging) {
        logger.i("🛠️ HelpSupportScreen: Switched to My Complaints tab, refreshing tickets");
        _supportTicketsBloc.add(const FetchSupportTicketsEvent());
      }
    });
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      final state = _supportTicketsBloc.state;
      if (state is SupportTicketsLoaded && !state.hasReachedMax && !state.isFetchingMore) {
        logger.i("🛠️ HelpSupportScreen: Reached bottom, fetching next page");
        _supportTicketsBloc.add(const LoadMoreSupportTicketsEvent(limit: 10));
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _tabController.dispose();
    _supportTicketsBloc.close();
    super.dispose();
  }

  String _formatDateTime(String dateStr) {
    try {
      final dt = DateTime.parse(dateStr).toLocal();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final day = dt.day.toString().padLeft(2, '0');
      final month = months[dt.month - 1];
      final year = dt.year;

      int hour = dt.hour;
      final minute = dt.minute.toString().padLeft(2, '0');
      final period = hour >= 12 ? 'PM' : 'AM';
      if (hour == 0) {
        hour = 12;
      } else if (hour > 12) {
        hour -= 12;
      }
      final hourStr = hour.toString().padLeft(2, '0');

      return '$day $month $year, $hourStr:$minute $period';
    } catch (e) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _supportTicketsBloc,
      child: BlocListener<SupportTicketsBloc, SupportTicketsState>(
        listener: (context, state) {
          if (state is SupportTicketsError) {
            SnackbarUtils.showErrorSnackbar(context, state.message);
          }
        },
        child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
            onPressed: () {
              logger.i("🛠️ HelpSupportScreen: Back pressed");
              context.pop();
            },
          ),
          title: Text(
            'Help & Support',
            style: TextStyle(
              color: Colors.black,
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(48.h),
            child: Container(
              color: Colors.white,
              child: TabBar(
                controller: _tabController,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.label,
                indicator: UnderlineTabIndicator(
                  borderSide: BorderSide(
                    width: 3.5.h,
                    color: const Color(0xFFFC8019),
                  ),
                  borderRadius: BorderRadius.circular(2.h),
                ),
                labelColor: const Color(0xFFFC8019),
                unselectedLabelColor: const Color(0xFF64748B),
                labelStyle: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w800,
                ),
                unselectedLabelStyle: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                ),
                tabs: const [
                  Tab(text: 'Raise Complaint'),
                  Tab(text: 'My Complaints'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            // Tab 1: Raise Complaint
            SingleChildScrollView(
              padding: EdgeInsets.all(16.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Complaint Related To',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 12.h),
                  // Card 1: Order Related
                  GestureDetector(
                    onTap: () async {
                      logger.i("🛠️ HelpSupportScreen: Order Related clicked");
                      await context.push(AppRoutePath.raiseOrderComplaint);
                      _supportTicketsBloc.add(const FetchSupportTicketsEvent());
                    },
                    child: Container(
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.w),
                        border: Border.all(
                          color: Colors.grey.shade200,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48.w,
                            height: 48.h,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFC8019).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.shopping_bag_outlined,
                              color: Color(0xFFFC8019),
                            ),
                          ),
                          SizedBox(width: 16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Order Related',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  'Select an order from your recent orders',
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  // Card 2: General Complaint
                  GestureDetector(
                    onTap: () async {
                      logger.i("🛠️ HelpSupportScreen: General Complaint clicked");
                      await context.push(AppRoutePath.raiseGeneralComplaint);
                      _supportTicketsBloc.add(const FetchSupportTicketsEvent());
                    },
                    child: Container(
                      padding: EdgeInsets.all(16.w),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.w),
                        border: Border.all(
                          color: Colors.grey.shade200,
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48.w,
                            height: 48.h,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFC8019).withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: Color(0xFFFC8019),
                            ),
                          ),
                          SizedBox(width: 16.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'General Complaint',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  'Not related to any specific order',
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Tab 2: My Complaints
            RefreshIndicator(
              color: const Color(0xFFFC8019),
              onRefresh: () async {
                logger.i("🛠️ HelpSupportScreen: Refreshing complaints list via pull-to-refresh");
                _supportTicketsBloc.add(const FetchSupportTicketsEvent());
                await _supportTicketsBloc.stream.firstWhere((state) => state is! SupportTicketsLoading);
              },
              child: SingleChildScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    BlocBuilder<SupportTicketsBloc, SupportTicketsState>(
                      builder: (context, state) {
                        if (state is SupportTicketsLoading || state is SupportTicketsInitial) {
                          return _buildShimmerTicketsList();
                        }

                        if (state is SupportTicketsError) {
                          return Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 40.h),
                              child: Column(
                                children: [
                                  Text(
                                    state.message,
                                    style: TextStyle(fontSize: 14.sp, color: Colors.red),
                                    textAlign: TextAlign.center,
                                  ),
                                  SizedBox(height: 12.h),
                                  ElevatedButton(
                                    onPressed: () {
                                      context.read<SupportTicketsBloc>().add(const FetchSupportTicketsEvent());
                                    },
                                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFC8019)),
                                    child: const Text('Retry', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        if (state is SupportTicketsLoaded) {
                          final tickets = state.response.data;
                          final isFetchingMore = state.isFetchingMore;

                          if (tickets.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 60.h),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.support_agent_outlined,
                                      size: 64,
                                      color: Colors.grey.shade300,
                                    ),
                                    SizedBox(height: 16.h),
                                    Text(
                                      'No Complaints Yet',
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    SizedBox(height: 8.h),
                                    Text(
                                      'You have not raised any complaints yet.',
                                      style: TextStyle(
                                        fontSize: 13.sp,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }

                          return Column(
                            children: [
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: tickets.length,
                                separatorBuilder: (context, index) => SizedBox(height: 12.h),
                                itemBuilder: (context, index) {
                                  final ticket = tickets[index];
                                  final isOpen = ticket.status.toLowerCase() == 'open';
                                  final isRejected = ticket.status.toLowerCase() == 'rejected';
                                  return GestureDetector(
                                    onTap: () async {
                                      logger.i("🛠️ HelpSupportScreen: Tapped ticket ${ticket.ticketNumber}");
                                      await context.push('${AppRoutePath.supportTicketDetails}/${ticket.ticketNumber}');
                                      logger.i("🛠️ HelpSupportScreen: Returned from ticket details, refreshing complaints list with shimmer");
                                      _supportTicketsBloc.add(const FetchSupportTicketsEvent());
                                    },
                                    child: Container(
                                      padding: EdgeInsets.all(16.w),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(16.w),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.03),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                        border: Border.all(color: Colors.grey.shade200),
                                      ),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 48.w,
                                            height: 48.h,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFC8019).withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(
                                              Icons.support_agent_outlined,
                                              color: Color(0xFFFC8019),
                                              size: 24,
                                            ),
                                          ),
                                          SizedBox(width: 14.w),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                // Status badge above ticket ID
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 8.w,
                                                    vertical: 2.h,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: (isRejected
                                                            ? Colors.red
                                                            : (isOpen ? Colors.orange : Colors.green))
                                                        .withValues(alpha: 0.1),
                                                    borderRadius: BorderRadius.circular(6.w),
                                                  ),
                                                  child: Text(
                                                    ticket.status.replaceAll('_', ' ').toUpperCase(),
                                                    style: TextStyle(
                                                      fontSize: 11.sp,
                                                      fontWeight: FontWeight.bold,
                                                      color: isRejected
                                                          ? Colors.red.shade800
                                                          : (isOpen ? Colors.orange.shade800 : Colors.green),
                                                    ),
                                                  ),
                                                ),
                                                SizedBox(height: 6.h),
                                                Text(
                                                  ticket.ticketNumber,
                                                  style: TextStyle(
                                                    fontSize: 14.sp,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                                SizedBox(height: 6.h),
                                                // Category
                                                Text(
                                                  ticket.categoryName,
                                                  style: TextStyle(
                                                    fontSize: 13.sp,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.grey.shade700,
                                                  ),
                                                ),
                                                SizedBox(height: 4.h),
                                                // Date & Time
                                                Text(
                                                  _formatDateTime(ticket.createdAt),
                                                  style: TextStyle(
                                                    fontSize: 12.sp,
                                                    color: Colors.grey.shade500,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(width: 8.w),
                                          Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 16,
                                            color: Color(0xFFFC8019),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                              if (isFetchingMore) ...[
                                SizedBox(height: 12.h),
                                _buildSingleShimmerCard(),
                              ],
                            ],
                          );
                        }

                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildShimmerTicketsList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 3,
      separatorBuilder: (context, index) => SizedBox(height: 12.h),
      itemBuilder: (context, index) {
        return _buildSingleShimmerCard();
      },
    );
  }

  Widget _buildSingleShimmerCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.w),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          ShimmerPlaceholder.circular(width: 48.w, height: 48.w),
          SizedBox(width: 14.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerPlaceholder.rounded(height: 14.h, width: 100.w, borderRadius: 4.w),
                    ShimmerPlaceholder.rounded(height: 20.h, width: 60.w, borderRadius: 8.w),
                  ],
                ),
                SizedBox(height: 8.h),
                ShimmerPlaceholder.rounded(height: 14.h, width: 140.w, borderRadius: 4.w),
                SizedBox(height: 6.h),
                ShimmerPlaceholder.rounded(height: 12.h, width: 120.w, borderRadius: 4.w),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          ShimmerPlaceholder.rounded(height: 16.h, width: 16.w, borderRadius: 4.w),
        ],
      ),
    );
  }
}
