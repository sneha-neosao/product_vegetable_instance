import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vegetable_product_app/core/utils/responsive_utils.dart';
import 'package:vegetable_product_app/features/home/bloc/sliders/sliders_bloc.dart';
import 'package:vegetable_product_app/features/home/bloc/sliders/sliders_state.dart';
import 'package:vegetable_product_app/remote/models/category_model/slider_model.dart';
import 'package:vegetable_product_app/widgets/shimmer_placeholder.dart';

class HomeSliderSection extends StatelessWidget {
  const HomeSliderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SlidersBloc, SlidersState>(
      builder: (context, state) {
        if (state is SlidersLoading || state is SlidersInitial) {
          return _buildLoading();
        }
        if (state is! SlidersLoaded || state.response.data.isEmpty) {
          return const SizedBox.shrink();
        }
        return _SliderCarousel(sliders: state.response.data);
      },
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: ShimmerPlaceholder.rounded(height: 170.h, borderRadius: 16.w),
    );
  }
}

class _SliderCarousel extends StatefulWidget {
  final List<SliderModel> sliders;

  const _SliderCarousel({required this.sliders});

  @override
  State<_SliderCarousel> createState() => _SliderCarouselState();
}

class _SliderCarouselState extends State<_SliderCarousel> {
  late final PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.sliders.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % widget.sliders.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void didUpdateWidget(covariant _SliderCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sliders.length != widget.sliders.length) {
      _currentPage = 0;
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 170.h,
          child: PageView.builder(
            controller: _pageController,
            itemCount: widget.sliders.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) {
              final slider = widget.sliders[index];
              final imageUrl = slider.mobileImage?.trim() ?? '';
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16.w),
                  child: imageUrl.isEmpty
                      ? _buildFallback()
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return ShimmerPlaceholder.rounded(
                              height: 170.h,
                              borderRadius: 16.w,
                            );
                          },
                          errorBuilder: (_, _, _) => _buildFallback(),
                        ),
                ),
              );
            },
          ),
        ),
        if (widget.sliders.length > 1) ...[
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.sliders.length, (index) {
              final isActive = index == _currentPage;
              return GestureDetector(
                onTap: () {
                  _pageController.animateToPage(
                    index,
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                  );
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: isActive ? 16.w : 6.w,
                  height: 6.w,
                  margin: EdgeInsets.symmetric(horizontal: 3.w),
                  decoration: BoxDecoration(
                    color: isActive
                        ? const Color(0xFFFC8019)
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(3.w),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildFallback() {
    return Container(
      color: const Color(0xFFF1F5F0),
      alignment: Alignment.center,
      child: Icon(
        Icons.image_outlined,
        size: 42.w,
        color: const Color(0xFF94A3B8),
      ),
    );
  }
}
