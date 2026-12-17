import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/logger.dart';
import '../../../../config/injector_conf.dart';
import '../../bloc/support/support_ticket_details_bloc.dart';
import '../../bloc/support/support_ticket_details_event.dart';
import '../../bloc/support/support_ticket_details_state.dart';
import '../../bloc/support/support_ticket_reply_bloc.dart';
import '../../bloc/support/support_ticket_reply_event.dart';
import '../../bloc/support/support_ticket_reply_state.dart';
import '../../bloc/support/support_ticket_reopen_bloc.dart';
import '../../bloc/support/support_ticket_reopen_event.dart';
import '../../bloc/support/support_ticket_reopen_state.dart';
import '../../bloc/support/support_ticket_close_bloc.dart';
import '../../bloc/support/support_ticket_close_event.dart';
import '../../bloc/support/support_ticket_close_state.dart';
import '../../../../remote/models/support_model/support_ticket_details_model.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/api/api/api_url.dart';
import '../../../../widgets/shimmer_placeholder.dart';

class SupportTicketDetailsScreen extends StatefulWidget {
  final String ticketNumber;

  const SupportTicketDetailsScreen({super.key, required this.ticketNumber});

  @override
  State<SupportTicketDetailsScreen> createState() => _SupportTicketDetailsScreenState();
}

class _SupportTicketDetailsScreenState extends State<SupportTicketDetailsScreen> {
  final TextEditingController _replyController = TextEditingController();
  final List<XFile> _replyAttachments = [];

  @override
  void dispose() {
    _replyController.dispose();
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

  Widget _buildImageWidget(String fileUrl, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    if (fileUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: Colors.grey.shade200,
        child: const Icon(Icons.broken_image, color: Colors.grey),
      );
    }

    if (fileUrl.startsWith('http://') || fileUrl.startsWith('https://')) {
      return Image.network(
        fileUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: Colors.grey.shade200,
          child: const Icon(Icons.broken_image, color: Colors.grey),
        ),
      );
    } else {
      final file = File(fileUrl);
      if (file.existsSync()) {
        return Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => Container(
            width: width,
            height: height,
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image, color: Colors.grey),
          ),
        );
      } else {
        final fullUrl = fileUrl.startsWith('/')
            ? '${ApiUrl.networkChecker}$fileUrl'
            : '${ApiUrl.networkChecker}/$fileUrl';
        return Image.network(
          fullUrl,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) => Container(
            width: width,
            height: height,
            color: Colors.grey.shade200,
            child: const Icon(Icons.broken_image, color: Colors.grey),
          ),
        );
      }
    }
  }

  void _showFullScreenImage(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.9),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: EdgeInsets.all(12.w),
          child: Stack(
            alignment: Alignment.center,
            children: [
              InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12.w),
                  child: _buildImageWidget(
                    imageUrl,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              Positioned(
                top: 10.h,
                right: 10.w,
                child: GestureDetector(
                  onTap: () => Navigator.pop(dialogContext),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    padding: EdgeInsets.all(8.w),
                    child: const Icon(Icons.close, color: Colors.white, size: 22),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showImageSourceBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16.w)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFFFC8019)),
                title: const Text('Take a Picture'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final picker = ImagePicker();
                  final pickedFile = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
                  if (pickedFile != null && _replyAttachments.length < 5) {
                    setState(() {
                      _replyAttachments.add(pickedFile);
                    });
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFFFC8019)),
                title: const Text('Choose from Gallery'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final picker = ImagePicker();
                  final pickedFiles = await picker.pickMultiImage(imageQuality: 85);
                  if (pickedFiles.isNotEmpty) {
                    setState(() {
                      final remaining = 5 - _replyAttachments.length;
                      if (remaining > 0) {
                        _replyAttachments.addAll(pickedFiles.take(remaining));
                      }
                    });
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showReopenDialog(BuildContext outerContext) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: outerContext,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.w),
          ),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Reopen Ticket',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(Icons.close, color: Colors.black54),
                        onPressed: () => Navigator.pop(dialogContext),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    'Reason / Note *',
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  TextFormField(
                    controller: reasonController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Please enter reason for reopening...',
                      hintStyle: TextStyle(fontSize: 13.sp, color: Colors.grey.shade400),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: EdgeInsets.all(12.w),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.w),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.w),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.w),
                        borderSide: const BorderSide(color: Color(0xFFFC8019), width: 1.5),
                      ),
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.w),
                        borderSide: const BorderSide(color: Colors.red, width: 1.5),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Reason is required';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 20.h),
                  SizedBox(
                    width: double.infinity,
                    height: 46.h,
                    child: BlocConsumer<SupportTicketReopenBloc, SupportTicketReopenState>(
                      bloc: outerContext.read<SupportTicketReopenBloc>(),
                      listener: (context, reopenState) {
                        if (reopenState is SupportTicketReopenLoaded) {
                          Navigator.pop(dialogContext);
                          SnackbarUtils.showSuccessSnackbar(outerContext, reopenState.response.message);
                          outerContext.read<SupportTicketDetailsBloc>().add(FetchSupportTicketDetailsEvent(widget.ticketNumber));
                        } else if (reopenState is SupportTicketReopenError) {
                          SnackbarUtils.showErrorSnackbar(outerContext, reopenState.message);
                        }
                      },
                      builder: (context, reopenState) {
                        final isReopening = reopenState is SupportTicketReopenLoading;
                        return ElevatedButton(
                          onPressed: isReopening
                              ? null
                              : () {
                                  if (formKey.currentState?.validate() ?? false) {
                                    logger.i("🛠️ SupportTicketDetailsScreen: Reopen submit clicked");
                                    final params = SupportTicketReopenParams(
                                      ticketNumber: widget.ticketNumber,
                                      reason: reasonController.text.trim(),
                                    );
                                    outerContext.read<SupportTicketReopenBloc>().add(PostSupportTicketReopenEvent(params));
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFC8019),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.w),
                            ),
                          ),
                          child: isReopening
                              ? SizedBox(
                                  width: 20.w,
                                  height: 20.h,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Submit',
                                  style: TextStyle(
                                    fontSize: 15.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => getIt<SupportTicketDetailsBloc>()..add(FetchSupportTicketDetailsEvent(widget.ticketNumber)),
        ),
        BlocProvider(
          create: (context) => getIt<SupportTicketReplyBloc>(),
        ),
        BlocProvider(
          create: (context) => getIt<SupportTicketReopenBloc>(),
        ),
        BlocProvider(
          create: (context) => getIt<SupportTicketCloseBloc>(),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<SupportTicketReplyBloc, SupportTicketReplyState>(
            listener: (context, replyState) {
              if (replyState is SupportTicketReplyLoaded) {
                SnackbarUtils.showSuccessSnackbar(context, replyState.response.message);
                setState(() {
                  _replyController.clear();
                  _replyAttachments.clear();
                });
                context.read<SupportTicketDetailsBloc>().add(FetchSupportTicketDetailsEvent(widget.ticketNumber));
              } else if (replyState is SupportTicketReplyError) {
                SnackbarUtils.showErrorSnackbar(context, replyState.message);
              }
            },
          ),
          BlocListener<SupportTicketCloseBloc, SupportTicketCloseState>(
            listener: (context, closeState) {
              if (closeState is SupportTicketCloseLoaded) {
                SnackbarUtils.showSuccessSnackbar(context, closeState.response.message);
                context.pop(); // Go back to Help & Support screen
              } else if (closeState is SupportTicketCloseError) {
                SnackbarUtils.showErrorSnackbar(context, closeState.message);
              }
            },
          ),
        ],
        child: Scaffold(
          backgroundColor: Colors.grey.shade50,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
              onPressed: () {
                logger.i("🛠️ SupportTicketDetailsScreen: Back pressed");
                context.pop();
              },
            ),
            title: Text(
              widget.ticketNumber,
              style: TextStyle(
                color: Colors.black,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: BlocBuilder<SupportTicketDetailsBloc, SupportTicketDetailsState>(
            builder: (context, state) {
              if (state is SupportTicketDetailsLoading || state is SupportTicketDetailsInitial) {
                return _buildShimmerDetails();
              }

              if (state is SupportTicketDetailsError) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        SizedBox(height: 12.h),
                        Text(
                          state.message,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade700),
                        ),
                        SizedBox(height: 16.h),
                        ElevatedButton(
                          onPressed: () {
                            context.read<SupportTicketDetailsBloc>().add(FetchSupportTicketDetailsEvent(widget.ticketNumber));
                          },
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFC8019)),
                          child: const Text('Retry', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                );
              }

              if (state is SupportTicketDetailsLoaded) {
                final ticket = state.response.data;
                final isClosed = ticket.status.toLowerCase() == 'closed';
                final isResolved = ticket.status.toLowerCase() == 'resolved';

                Color statusColor;
                Color statusBgColor;
                switch (ticket.status.toLowerCase()) {
                  case 'open':
                    statusColor = Colors.orange.shade800;
                    statusBgColor = Colors.orange.withValues(alpha: 0.1);
                    break;
                  case 'in_progress':
                    statusColor = Colors.blue.shade800;
                    statusBgColor = Colors.blue.withValues(alpha: 0.1);
                    break;
                  case 'resolved':
                    statusColor = Colors.green.shade800;
                    statusBgColor = Colors.green.withValues(alpha: 0.1);
                    break;
                  case 'closed':
                    statusColor = Colors.grey.shade700;
                    statusBgColor = Colors.grey.withValues(alpha: 0.1);
                    break;
                  case 'rejected':
                    statusColor = Colors.red.shade800;
                    statusBgColor = Colors.red.withValues(alpha: 0.1);
                    break;
                  default:
                    statusColor = const Color(0xFFFC8019);
                    statusBgColor = const Color(0xFFFC8019).withValues(alpha: 0.1);
                }

                return Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        color: const Color(0xFFFC8019),
                        onRefresh: () async {
                          logger.i("🛠️ SupportTicketDetailsScreen: Refreshing ticket details via pull-to-refresh");
                          final bloc = context.read<SupportTicketDetailsBloc>();
                          bloc.add(FetchSupportTicketDetailsEvent(widget.ticketNumber));
                          await bloc.stream.firstWhere((s) => s is! SupportTicketDetailsLoading);
                        },
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.all(16.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Top Ticket Summary Card
                              Container(
                                padding: EdgeInsets.all(16.w),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16.w),
                                  border: Border.all(color: Colors.grey.shade200),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.03),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Top row: Icon and Ticket Number
                                    Row(
                                      children: [
                                        Container(
                                          width: 36.w,
                                          height: 36.w,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFC8019).withValues(alpha: 0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.support_agent_outlined, size: 18, color: Color(0xFFFC8019)),
                                        ),
                                        SizedBox(width: 10.w),
                                        Text(
                                          ticket.ticketNumber,
                                          style: TextStyle(
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 12.h),
                                    // Second row: Category (Left) and Status Badge (Right)
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            ticket.category?.name ?? 'General Support',
                                            style: TextStyle(
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ),
                                        SizedBox(width: 12.w),
                                        Container(
                                          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                          decoration: BoxDecoration(
                                            color: statusBgColor,
                                            borderRadius: BorderRadius.circular(8.w),
                                          ),
                                          child: Text(
                                            ticket.status.replaceAll('_', ' ').toUpperCase(),
                                            style: TextStyle(
                                              fontSize: 12.sp,
                                              fontWeight: FontWeight.bold,
                                              color: statusColor,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (ticket.orderId != null) ...[
                                      SizedBox(height: 6.h),
                                      Text(
                                        'Order #${ticket.orderSummary?.uuId != null && ticket.orderSummary!.uuId.length >= 6 ? ticket.orderSummary!.uuId.substring(0, 6).toUpperCase() : ticket.orderId}',
                                        style: TextStyle(
                                          fontSize: 13.sp,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                    SizedBox(height: 6.h),
                                    Text(
                                      _formatDateTime(ticket.createdAt),
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: Colors.grey.shade400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 16.h),

                              // 2. Related Order Card (if present, shown above Complaint)
                              if (ticket.orderSummary != null) ...[
                                Text(
                                  'Related Order',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                Container(
                                  padding: EdgeInsets.all(16.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16.w),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44.w,
                                        height: 44.w,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFC8019).withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(10.w),
                                        ),
                                        child: const Icon(Icons.restaurant, color: Color(0xFFFC8019)),
                                      ),
                                      SizedBox(width: 12.w),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Text(
                                                  'Order #${ticket.orderSummary!.uuId.length >= 6 ? ticket.orderSummary!.uuId.substring(0, 6).toUpperCase() : ticket.orderSummary!.uuId}',
                                                  style: TextStyle(
                                                    fontSize: 15.sp,
                                                    fontWeight: FontWeight.bold,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                                Container(
                                                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                                                  decoration: BoxDecoration(
                                                    color: Colors.green.withValues(alpha: 0.1),
                                                    borderRadius: BorderRadius.circular(6.w),
                                                  ),
                                                  child: Text(
                                                    ticket.orderSummary!.orderStatus,
                                                    style: TextStyle(
                                                      fontSize: 11.sp,
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.green,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: 4.h),
                                            Text(
                                              '₹${ticket.orderSummary!.grandTotal} • ${_formatDateTime(ticket.orderSummary!.createdAt)}',
                                              style: TextStyle(
                                                fontSize: 12.sp,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: 16.h),
                              ],

                              // 3. Complaint Card (Always shown)
                              Text(
                                'Complaint',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Container(
                                width: double.infinity,
                                padding: EdgeInsets.all(16.w),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16.w),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (ticket.subject.isNotEmpty) ...[
                                      Text(
                                        ticket.subject,
                                        style: TextStyle(
                                          fontSize: 15.sp,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      SizedBox(height: 6.h),
                                    ],
                                    Text(
                                      ticket.description,
                                      style: TextStyle(
                                        fontSize: 14.sp,
                                        color: Colors.grey.shade700,
                                      ),
                                    ),
                                    if (ticket.attachments.isNotEmpty) ...[
                                      SizedBox(height: 12.h),
                                      Wrap(
                                        spacing: 8.w,
                                        runSpacing: 8.h,
                                        children: ticket.attachments.map((att) {
                                          return GestureDetector(
                                            onTap: () => _showFullScreenImage(context, att.fileUrl),
                                            child: ClipRRect(
                                              borderRadius: BorderRadius.circular(10.w),
                                              child: Container(
                                                width: 80.w,
                                                height: 80.w,
                                                color: Colors.grey.shade100,
                                                child: _buildImageWidget(att.fileUrl, width: 80.w, height: 80.w, fit: BoxFit.cover),
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              SizedBox(height: 16.h),

                              // 4. Messages Section (Always shown if messages present)
                              if (ticket.messages.isNotEmpty || ticket.timeline.isNotEmpty) ...[
                                Text(
                                  'Messages',
                                  style: TextStyle(
                                    fontSize: 16.sp,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                ...ticket.messages.map((msg) {
                                  final isCustomer = msg.senderType.toLowerCase() == 'customer' || msg.senderType.toLowerCase() == 'user';
                                  final senderLabel = isCustomer ? 'You' : 'Admin';

                                  return Align(
                                    alignment: isCustomer ? Alignment.centerRight : Alignment.centerLeft,
                                    child: Container(
                                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                                      margin: EdgeInsets.only(bottom: 10.h),
                                      padding: EdgeInsets.all(12.w),
                                      decoration: BoxDecoration(
                                        color: isCustomer ? const Color(0xFFFC8019) : Colors.white,
                                        borderRadius: BorderRadius.only(
                                          topLeft: Radius.circular(16.w),
                                          topRight: Radius.circular(16.w),
                                          bottomLeft: Radius.circular(isCustomer ? 16.w : 4.w),
                                          bottomRight: Radius.circular(isCustomer ? 4.w : 16.w),
                                        ),
                                        border: Border.all(
                                          color: isCustomer ? Colors.transparent : Colors.grey.shade200,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.03),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            senderLabel,
                                            style: TextStyle(
                                              fontSize: 11.sp,
                                              fontWeight: FontWeight.bold,
                                              color: isCustomer ? Colors.white70 : const Color(0xFFFC8019),
                                            ),
                                          ),
                                          if (msg.message.isNotEmpty && msg.message != 'Attachment') ...[
                                            SizedBox(height: 4.h),
                                            Text(
                                              msg.message,
                                              style: TextStyle(
                                                fontSize: 14.sp,
                                                color: isCustomer ? Colors.white : Colors.black87,
                                              ),
                                            ),
                                          ],
                                          if (msg.attachments.isNotEmpty) ...[
                                            SizedBox(height: 8.h),
                                            Wrap(
                                              spacing: 8.w,
                                              runSpacing: 8.h,
                                              children: msg.attachments.map((att) {
                                                return GestureDetector(
                                                  onTap: () => _showFullScreenImage(context, att.fileUrl),
                                                  child: ClipRRect(
                                                    borderRadius: BorderRadius.circular(10.w),
                                                    child: Container(
                                                      width: 80.w,
                                                      height: 80.w,
                                                      color: isCustomer ? Colors.white24 : Colors.grey.shade100,
                                                      child: _buildImageWidget(att.fileUrl, width: 80.w, height: 80.w, fit: BoxFit.cover),
                                                    ),
                                                  ),
                                                );
                                              }).toList(),
                                            ),
                                          ],
                                          SizedBox(height: 4.h),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              _formatDateTime(msg.createdAt),
                                              style: TextStyle(
                                                fontSize: 10.sp,
                                                color: isCustomer ? Colors.white70 : Colors.grey.shade400,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 5. Bottom Sticky Bar based on status
                    if (isResolved)
                      Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: SafeArea(
                          child: ticket.canReopen
                              ? Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 46.h,
                                        child: BlocBuilder<SupportTicketCloseBloc, SupportTicketCloseState>(
                                          builder: (context, closeState) {
                                            final isClosing = closeState is SupportTicketCloseLoading;
                                            return ElevatedButton(
                                              onPressed: isClosing
                                                  ? null
                                                  : () {
                                                      logger.i("🛠️ SupportTicketDetailsScreen: Close ticket clicked");
                                                      final params = SupportTicketCloseParams(ticketNumber: widget.ticketNumber);
                                                      context.read<SupportTicketCloseBloc>().add(PostSupportTicketCloseEvent(params));
                                                    },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xFFFC8019),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(12.w),
                                                ),
                                              ),
                                              child: isClosing
                                                  ? SizedBox(
                                                      width: 20.w,
                                                      height: 20.h,
                                                      child: const CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                    )
                                                  : Text(
                                                      'Close Ticket',
                                                      style: TextStyle(
                                                        fontSize: 14.sp,
                                                        fontWeight: FontWeight.bold,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 12.w),
                                    Expanded(
                                      child: SizedBox(
                                        height: 46.h,
                                        child: OutlinedButton(
                                          onPressed: () {
                                            logger.i("🛠️ SupportTicketDetailsScreen: Reopen ticket clicked");
                                            _showReopenDialog(context);
                                          },
                                          style: OutlinedButton.styleFrom(
                                            side: const BorderSide(color: Color(0xFFFC8019), width: 1.5),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(12.w),
                                            ),
                                          ),
                                          child: Text(
                                            'Reopen Ticket',
                                            style: TextStyle(
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.bold,
                                              color: const Color(0xFFFC8019),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : SizedBox(
                                  width: double.infinity,
                                  height: 46.h,
                                  child: BlocBuilder<SupportTicketCloseBloc, SupportTicketCloseState>(
                                    builder: (context, closeState) {
                                      final isClosing = closeState is SupportTicketCloseLoading;
                                      return ElevatedButton(
                                        onPressed: isClosing
                                            ? null
                                            : () {
                                                logger.i("🛠️ SupportTicketDetailsScreen: Close ticket clicked");
                                                final params = SupportTicketCloseParams(ticketNumber: widget.ticketNumber);
                                                context.read<SupportTicketCloseBloc>().add(PostSupportTicketCloseEvent(params));
                                              },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFFFC8019),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(12.w),
                                          ),
                                        ),
                                        child: isClosing
                                            ? SizedBox(
                                                width: 20.w,
                                                height: 20.h,
                                                child: const CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Text(
                                                'Close Ticket',
                                                style: TextStyle(
                                                  fontSize: 14.sp,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                      );
                                    },
                                  ),
                                ),
                        ),
                      )
                    else if (!isClosed)
                      // OPEN / IN_PROGRESS: Show type a message, attachment & send button
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: SafeArea(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (_replyAttachments.isNotEmpty) ...[
                                SizedBox(
                                  height: 60.h,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: _replyAttachments.length,
                                    separatorBuilder: (context, index) => SizedBox(width: 8.w),
                                    itemBuilder: (context, index) {
                                      final file = _replyAttachments[index];
                                      return Stack(
                                        alignment: Alignment.topRight,
                                        children: [
                                          ClipRRect(
                                            borderRadius: BorderRadius.circular(8.w),
                                            child: Image.file(
                                              File(file.path),
                                              width: 60.w,
                                              height: 60.h,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () {
                                              setState(() {
                                                _replyAttachments.removeAt(index);
                                              });
                                            },
                                            child: Container(
                                              decoration: const BoxDecoration(
                                                color: Colors.black54,
                                                shape: BoxShape.circle,
                                              ),
                                              padding: EdgeInsets.all(2.w),
                                              child: const Icon(Icons.close, size: 12, color: Colors.white),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                                SizedBox(height: 8.h),
                              ],
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _replyController,
                                      decoration: InputDecoration(
                                        hintText: 'Type a message...',
                                        hintStyle: TextStyle(fontSize: 14.sp, color: Colors.grey.shade400),
                                        filled: true,
                                        fillColor: Colors.grey.shade50,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(24.w),
                                          borderSide: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(24.w),
                                          borderSide: BorderSide(color: Colors.grey.shade200),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(24.w),
                                          borderSide: const BorderSide(color: Color(0xFFFC8019), width: 1.5),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  IconButton(
                                    icon: Icon(Icons.attach_file, color: Colors.grey.shade600),
                                    onPressed: () => _showImageSourceBottomSheet(context),
                                  ),
                                  BlocBuilder<SupportTicketReplyBloc, SupportTicketReplyState>(
                                    builder: (context, replyState) {
                                      final isSending = replyState is SupportTicketReplyLoading;
                                      return Container(
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFFC8019),
                                          shape: BoxShape.circle,
                                        ),
                                        child: IconButton(
                                          icon: isSending
                                              ? SizedBox(
                                                  width: 16.w,
                                                  height: 16.h,
                                                  child: const CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : const Icon(Icons.send, color: Colors.white, size: 18),
                                          onPressed: isSending
                                              ? null
                                              : () {
                                                  final text = _replyController.text.trim();
                                                  if (text.isEmpty && _replyAttachments.isEmpty) return;
                                                  logger.i("🛠️ SupportTicketDetailsScreen: Posting reply");
                                                  final params = SupportTicketReplyParams(
                                                    ticketNumber: widget.ticketNumber,
                                                    message: text.isEmpty ? 'Attachment' : text,
                                                    attachmentUrls: _replyAttachments.map((e) => e.path).toList(),
                                                  );
                                                  context.read<SupportTicketReplyBloc>().add(PostSupportTicketReplyEvent(params));
                                                },
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              }

              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerDetails() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.w),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ShimmerPlaceholder.circular(width: 36.w, height: 36.w),
                    SizedBox(width: 10.w),
                    ShimmerPlaceholder.rounded(height: 15.h, width: 130.w, borderRadius: 4.w),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerPlaceholder.rounded(height: 14.h, width: 160.w, borderRadius: 4.w),
                    ShimmerPlaceholder.rounded(height: 20.h, width: 60.w, borderRadius: 8.w),
                  ],
                ),
                SizedBox(height: 8.h),
                ShimmerPlaceholder.rounded(height: 13.h, width: 100.w, borderRadius: 4.w),
                SizedBox(height: 8.h),
                ShimmerPlaceholder.rounded(height: 12.h, width: 120.w, borderRadius: 4.w),
              ],
            ),
          ),
          SizedBox(height: 16.h),
          ShimmerPlaceholder.rounded(height: 16.h, width: 90.w, borderRadius: 4.w),
          SizedBox(height: 8.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.w),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerPlaceholder.rounded(height: 15.h, width: 180.w, borderRadius: 4.w),
                SizedBox(height: 8.h),
                ShimmerPlaceholder.rounded(height: 14.h, width: double.infinity, borderRadius: 4.w),
                SizedBox(height: 6.h),
                ShimmerPlaceholder.rounded(height: 14.h, width: 220.w, borderRadius: 4.w),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
