import 'dart:async';

import 'package:flutter/material.dart';

class CartConflictDialog {
  static Future<bool?> showConflictDialog(
    BuildContext context, {
    String? message,
    required VoidCallback onClearAndAdd,
    VoidCallback? onKeepExisting,
    bool isFood = false,
  }) async {
    onClearAndAdd();
    return true;
  }

  static Future<bool?> show(
    BuildContext context, {
    required dynamic conflictType,
    String? customMessage,
    required VoidCallback onClearAndAdd,
    VoidCallback? onKeepExisting,
    bool isFood = false,
  }) async {
    onClearAndAdd();
    return true;
  }
}

class CartValidationHelper {
  static Future<bool> checkAndShowConflictDialog(
    BuildContext context, {
    required bool isAddingFood,
    int? newVendorId,
    required FutureOr<void> Function() onClearAndAdd,
    VoidCallback? onKeepExisting,
    VoidCallback? onStartLoading,
  }) async {
    onStartLoading?.call();
    await onClearAndAdd();
    return true;
  }
}
