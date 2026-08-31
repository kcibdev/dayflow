import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../theme/app_theme.dart';

class AppScaffold extends HookWidget {
  final Widget? title;
  final String? titleText;
  final List<Widget>? actions;
  final Widget body;
  final Widget? floatingActionButton;
  final FloatingActionButtonLocation? floatingActionButtonLocation;
  final Widget? bottomNavigationBar;
  final bool showBackButton;
  final VoidCallback? onBackPressed;
  final bool resizeToAvoidBottomInset;
  final PreferredSizeWidget? bottomAppBar;

  const AppScaffold({
    super.key,
    this.title,
    this.titleText,
    this.actions,
    required this.body,
    this.floatingActionButton,
    this.floatingActionButtonLocation,
    this.bottomNavigationBar,
    this.showBackButton = false,
    this.onBackPressed,
    this.resizeToAvoidBottomInset = true,
    this.bottomAppBar,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final showBack = showBackButton || canPop;

    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      appBar: (title != null || titleText != null || showBack || actions != null)
          ? AppBar(
              leading: showBack
                  ? IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      tooltip: 'Back',
                      onPressed: onBackPressed ?? () => Navigator.maybePop(context),
                    )
                  : null,
              title: title ?? (titleText != null ? Text(titleText!) : null),
              actions: actions != null ? [...actions!, const SizedBox(width: AppSpacing.s)] : null,
              bottom: bottomAppBar,
            )
          : null,
      body: SafeArea(
        child: body,
      ),
      floatingActionButton: floatingActionButton,
      floatingActionButtonLocation: floatingActionButtonLocation,
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
