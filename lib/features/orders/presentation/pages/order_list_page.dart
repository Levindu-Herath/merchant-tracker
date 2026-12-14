import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/colors.dart';
import '../../../../app/theme/text_styles.dart';
import '../../../../core/widgets/app_drawer.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../bloc/order_list_bloc.dart';
import '../cubit/export_cubit.dart';
import '../widgets/export_button.dart';
import '../widgets/order_list_view.dart';

/// Merchant Orders 3: the orders for one status (or all), with search,
/// pull to refresh and infinite scroll.
class OrderListPage extends StatelessWidget {
  /// Creates the page. Expects an [OrderListBloc], already started, and
  /// an [ExportCubit] above it.
  const OrderListPage({super.key});

  /// Key of the Excel download button, for tests.
  static const downloadKey = ExportButton.downloadKey;

  /// Key of the search box, for tests.
  static const searchKey = Key('order_list_search');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const MainAppBar(
        title: 'My Orders',
        titleStyle: AppTextStyles.pageTitleMedium,
      ),
      drawer: const AppDrawer(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
          child: const Column(
            children: [
              _Header(),
              _SearchField(),
              Expanded(child: _Body()),
            ],
          ),
        ),
      ),
    );
  }
}

/// Back chevron, "All Orders" or the status, and the download icon.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final title = context.select((OrderListBloc b) => b.state.title);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
        0,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.chevron_left, color: AppColors.ink),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(AppRoutes.orders),
          ),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.sectionTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const ExportButton(),
        ],
      ),
    );
  }
}

/// Searches the loaded rows by order ID or customer name.
class _SearchField extends StatefulWidget {
  const _SearchField();

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String text) =>
      context.read<OrderListBloc>().add(OrderSearchChanged(text));

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSizes.orderListInset,
        AppSpacing.xs,
        AppSizes.orderListInset,
        AppSpacing.md,
      ),
      // Rebuilds with the text, to show the clear button only when needed.
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, value, _) => TextField(
          key: OrderListPage.searchKey,
          controller: _controller,
          onChanged: _changed,
          textInputAction: TextInputAction.search,
          style: AppTextStyles.body,
          decoration: AppInputs.search(
            hint: 'Search order ID or customer',
            suffix: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _controller.clear();
                      _changed('');
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<OrderListBloc>();
    return BlocBuilder<OrderListBloc, OrderListState>(
      builder: (context, state) => switch (state) {
        OrderListInitial() || OrderListLoading() => const OrderListSkeleton(),
        OrderListLoaded() => _Refreshable(child: OrderListView(state: state)),
        OrderListEmpty() => const _Refreshable(
          child: _Scrollable(child: EmptyView(message: 'No orders here yet.')),
        ),
        OrderListFailure(:final failure) => AppErrorView.failure(
          failure,
          onRetry: () => bloc.add(const OrderListRefreshed()),
        ),
      },
    );
  }
}

/// Pull to refresh; the spinner stops when the reload finishes.
class _Refreshable extends StatelessWidget {
  const _Refreshable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () {
        final done = Completer<void>();
        context.read<OrderListBloc>().add(OrderListRefreshed(done: done));
        return done.future;
      },
      child: child,
    );
  }
}

/// Makes a short view scrollable so it can be pulled to refresh.
class _Scrollable extends StatelessWidget {
  const _Scrollable({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }
}
