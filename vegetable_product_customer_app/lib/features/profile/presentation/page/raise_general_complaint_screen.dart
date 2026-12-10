import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/utils/responsive_utils.dart';
import '../../../../core/utils/logger.dart';
import '../../../../config/injector_conf.dart';
import '../../../../remote/models/support_model/support_category_model.dart';
import '../../../../remote/models/support_model/support_ticket_model.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../bloc/support/support_categories_bloc.dart';
import '../../bloc/support/support_categories_event.dart';
import '../../bloc/support/support_categories_state.dart';
import '../../bloc/support/create_support_ticket_bloc.dart';
import '../../bloc/support/create_support_ticket_event.dart';
import '../../bloc/support/create_support_ticket_state.dart';
import '../../../../widgets/shimmer_placeholder.dart';

class RaiseGeneralComplaintScreen extends StatefulWidget {
  const RaiseGeneralComplaintScreen({super.key});

  @override
  State<RaiseGeneralComplaintScreen> createState() => _RaiseGeneralComplaintScreenState();
}

class _RaiseGeneralComplaintScreenState extends State<RaiseGeneralComplaintScreen> {
  int _currentStep = 1; // 1: Category, 2: Details
  SupportCategoryModel? _selectedCategory;
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();
  final List<XFile> _attachedFiles = [];
  int _descriptionLength = 0;

  @override
  void initState() {
    super.initState();
    _detailsController.addListener(() {
      setState(() {
        _descriptionLength = _detailsController.text.length;
      });
    });
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  bool get _isButtonDisabled {
    if (_currentStep == 1) return _selectedCategory == null;
    if (_currentStep == 2) return _detailsController.text.trim().isEmpty;
    return false;
  }

  InputDecoration _buildInputDecoration({required String hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 14.sp, color: Colors.grey.shade400),
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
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
    );
  }

  Widget _buildCurrentStepView() {
    if (_currentStep == 1) {
      return _buildCategorySelectionView();
    } else {
      return _buildDetailsView();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => getIt<SupportCategoriesBloc>()..add(const FetchSupportCategoriesEvent(isOrderRelated: false)),
        ),
        BlocProvider(
          create: (context) => getIt<CreateSupportTicketBloc>(),
        ),
      ],
      child: BlocConsumer<CreateSupportTicketBloc, CreateSupportTicketState>(
        listener: (context, state) {
          if (state is CreateSupportTicketLoaded) {
            SnackbarUtils.showSuccessSnackbar(context, state.response.message);
            context.pop();
          } else if (state is CreateSupportTicketError) {
            SnackbarUtils.showErrorSnackbar(context, state.message);
          }
        },
        builder: (context, state) {
          final isSubmitting = state is CreateSupportTicketLoading;

          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
                onPressed: () {
                  if (_currentStep > 1) {
                    setState(() {
                      _currentStep--;
                    });
                  } else {
                    logger.i("🛠️ RaiseGeneralComplaintScreen: Back pressed");
                    context.pop();
                  }
                },
              ),
              title: Text(
                'Raise Complaint',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            body: Column(
              children: [
                // ── Stepper Header ──────────────────────────────────────────
                Container(
                  padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 48.w),
                  color: Colors.white,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildStepItem(
                        title: 'Category',
                        isActive: true,
                        isCompleted: _currentStep > 1,
                        stepNum: '1',
                      ),
                      _buildConnectingLine(isActive: _currentStep >= 2),
                      _buildStepItem(
                        title: 'Details',
                        isActive: _currentStep >= 2,
                        isCompleted: false,
                        stepNum: '2',
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: Colors.grey.shade200),

                // ── Body based on Current Step ──────────────────────────────
                Expanded(
                  child: _buildCurrentStepView(),
                ),

                // ── Sticky Bottom Button ────────────────────────────────────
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
                    child: SizedBox(
                      width: double.infinity,
                      height: 50.h,
                      child: ElevatedButton(
                        onPressed: (_isButtonDisabled || isSubmitting)
                            ? null
                            : () {
                                if (_currentStep == 1) {
                                  setState(() {
                                    _currentStep = 2;
                                  });
                                } else {
                                  logger.i("🛠️ RaiseGeneralComplaintScreen: Submitting general complaint");
                                  final params = CreateSupportTicketParams(
                                    orderId: null,
                                    categoryId: _selectedCategory?.id ?? 0,
                                    subject: _subjectController.text.trim().isEmpty ? 'General Complaint' : _subjectController.text.trim(),
                                    description: _detailsController.text.trim(),
                                    complaintType: 'general',
                                    attachmentUrls: _attachedFiles.map((e) => e.path).toList(),
                                  );
                                  context.read<CreateSupportTicketBloc>().add(SubmitSupportTicketEvent(params));
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFC8019),
                          disabledBackgroundColor: Colors.grey.shade300,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.w),
                          ),
                          elevation: 0,
                        ),
                        child: isSubmitting
                            ? SizedBox(
                                width: 24.w,
                                height: 24.h,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _currentStep == 2 ? 'Submit Complaint' : 'Next',
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepItem({
    required String title,
    required bool isActive,
    required bool isCompleted,
    required String stepNum,
  }) {
    return Column(
      children: [
        Container(
          width: 32.w,
          height: 32.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isCompleted || isActive ? const Color(0xFFFC8019) : Colors.grey.shade200,
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, size: 16, color: Colors.white)
                : Text(
                    stepNum,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.bold,
                      color: isActive ? Colors.white : Colors.grey.shade600,
                    ),
                  ),
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          title,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? Colors.black87 : Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _buildConnectingLine({required bool isActive}) {
    return Expanded(
      child: Container(
        height: 2.h,
        margin: EdgeInsets.only(top: 15.h, left: 4.w, right: 4.w),
        color: isActive ? const Color(0xFFFC8019) : Colors.grey.shade300,
      ),
    );
  }

  Widget _buildCategorySelectionView() {
    return BlocBuilder<SupportCategoriesBloc, SupportCategoriesState>(
      builder: (context, state) {
        if (state is SupportCategoriesLoading || state is SupportCategoriesInitial) {
          return Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              children: List.generate(
                4,
                (index) => Padding(
                  padding: EdgeInsets.only(bottom: 10.h),
                  child: ShimmerPlaceholder.rounded(height: 64.h, width: double.infinity, borderRadius: 16.w),
                ),
              ),
            ),
          );
        }

        if (state is SupportCategoriesError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(state.message, style: TextStyle(color: Colors.red, fontSize: 14.sp)),
                SizedBox(height: 12.h),
                ElevatedButton(
                  onPressed: () {
                    context.read<SupportCategoriesBloc>().add(const FetchSupportCategoriesEvent(isOrderRelated: false));
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFC8019)),
                  child: const Text('Retry', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          );
        }

        if (state is SupportCategoriesLoaded) {
          final categories = state.categories;
          if (categories.isEmpty) {
            return Center(
              child: Text(
                'No categories available',
                style: TextStyle(fontSize: 14.sp, color: Colors.grey.shade600),
              ),
            );
          }

          return ListView.separated(
            padding: EdgeInsets.all(16.w),
            itemCount: categories.length,
            separatorBuilder: (context, index) => SizedBox(height: 10.h),
            itemBuilder: (context, index) {
              final cat = categories[index];
              final isSelected = _selectedCategory?.id == cat.id;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedCategory = cat;
                  });
                  logger.i("🛠️ RaiseGeneralComplaintScreen: Selected category ${cat.name}");
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFFC8019).withValues(alpha: 0.05) : Colors.white,
                    borderRadius: BorderRadius.circular(16.w),
                    border: Border.all(
                      color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade200,
                      width: isSelected ? 1.5 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36.w,
                        height: 36.w,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFC8019).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.support_agent_outlined,
                          size: 18,
                          color: Color(0xFFFC8019),
                        ),
                      ),
                      SizedBox(width: 14.w),
                      Expanded(
                        child: Text(
                          cat.name,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                      Container(
                        width: 22.w,
                        height: 22.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? const Color(0xFFFC8019) : Colors.grey.shade400,
                            width: 2,
                          ),
                          color: isSelected ? const Color(0xFFFC8019) : Colors.transparent,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, size: 12, color: Colors.white)
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildDetailsView() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Subject (Optional)
          Text(
            'Subject (Optional)',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8.h),
          TextField(
            controller: _subjectController,
            decoration: _buildInputDecoration(hint: 'e.g. App issue or general inquiry'),
          ),
          SizedBox(height: 16.h),

          // 2. Description *
          Text(
            'Description *',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 8.h),
          TextField(
            controller: _detailsController,
            maxLines: 4,
            maxLength: 500,
            decoration: _buildInputDecoration(hint: 'Please describe your issue in detail...').copyWith(
              contentPadding: EdgeInsets.all(16.w),
              counterText: '',
            ),
          ),
          SizedBox(height: 4.h),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '$_descriptionLength/500',
              style: TextStyle(
                fontSize: 12.sp,
                color: Colors.grey.shade500,
              ),
            ),
          ),
          SizedBox(height: 16.h),

          // 3. Add Attachment (Optional)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Add Attachment (Optional)',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              if (_attachedFiles.isNotEmpty)
                Text(
                  '${_attachedFiles.length}/5',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          SizedBox(height: 8.h),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _attachedFiles.length + (_attachedFiles.length < 5 ? 1 : 0),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12.w,
              mainAxisSpacing: 12.h,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, index) {
              final showAddCard = _attachedFiles.length < 5;
              if (showAddCard && index == 0) {
                return GestureDetector(
                  onTap: () => _showImageSourceBottomSheet(context),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12.w),
                      border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.camera_alt_outlined, color: const Color(0xFFFC8019), size: 28),
                          SizedBox(height: 4.h),
                          Text(
                            _attachedFiles.isEmpty ? 'Add Image' : 'Add More',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFFFC8019),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              final fileIndex = showAddCard ? index - 1 : index;
              final file = _attachedFiles[fileIndex];
              return Stack(
                alignment: Alignment.topRight,
                children: [
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12.w),
                      border: Border.all(color: Colors.grey.shade300),
                      image: DecorationImage(
                        image: FileImage(File(file.path)),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _attachedFiles.removeAt(fileIndex);
                        });
                      },
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        padding: EdgeInsets.all(4.w),
                        child: const Icon(
                          Icons.close,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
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
                  if (pickedFile != null && _attachedFiles.length < 5) {
                    setState(() {
                      _attachedFiles.add(pickedFile);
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
                      final remaining = 5 - _attachedFiles.length;
                      if (remaining > 0) {
                        _attachedFiles.addAll(pickedFiles.take(remaining));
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
}
