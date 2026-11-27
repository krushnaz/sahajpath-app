import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/widgets/state_views.dart';

export 'package:sahajpath_app/core/widgets/skeleton.dart' show SkeletonLayout;

enum LoadStatus { loading, success, failure }

/// State of a screen that loads one read model from a repository.
class LoadState<T> extends Equatable {
  const LoadState.loading()
    : status = LoadStatus.loading,
      data = null,
      failure = null;
  const LoadState.success(T this.data)
    : status = LoadStatus.success,
      failure = null;
  const LoadState.failure(Failure this.failure)
    : status = LoadStatus.failure,
      data = null;

  final LoadStatus status;
  final T? data;
  final Failure? failure;

  @override
  List<Object?> get props => [status, data, failure];
}

/// Base cubit for read-only screens: subclasses implement [fetch]; the page calls [load] and
/// renders with [LoadStateView]. Repositories throw [Failure]; anything else is a bug and is
/// reported as an unknown failure rather than crashing the screen.
abstract class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit() : super(LoadState<T>.loading());

  Future<T> fetch();

  Future<void> load() async {
    emit(LoadState<T>.loading());
    try {
      final data = await fetch();
      if (!isClosed) emit(LoadState<T>.success(data));
    } on Failure catch (failure) {
      if (!isClosed) emit(LoadState<T>.failure(failure));
    }
  }
}

/// Renders loading / error-with-retry / content for a [LoadCubit].
///
/// When the view is the whole route (no [Scaffold] above it, e.g. a full-screen page whose
/// [builder] returns its own scaffold), the loading and error states get a themed [Scaffold]
/// with a back button. Without it the route has no Material background while it loads, and
/// the device shows a black screen with a bare spinner during the page transition.
class LoadStateView<C extends LoadCubit<T>, T> extends StatelessWidget {
  const LoadStateView({
    super.key,
    required this.builder,
    this.skeleton = SkeletonLayout.list,
  });

  final Widget Function(BuildContext context, T data) builder;

  /// Shape of the shimmer placeholder shown while loading; match the page's real layout.
  final SkeletonLayout skeleton;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<C, LoadState<T>>(
      builder: (context, state) => switch (state.status) {
        LoadStatus.loading => _framed(context, LoadingView(layout: skeleton)),
        LoadStatus.failure => _framed(
          context,
          ErrorView(
            message: failureMessage(
              AppLocalizations.of(context),
              state.failure!,
            ),
            onRetry: () => context.read<C>().load(),
          ),
        ),
        LoadStatus.success => builder(context, state.data as T),
      },
    );
  }

  static Widget _framed(BuildContext context, Widget child) {
    if (Scaffold.maybeOf(context) != null) return child;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(top: false, child: child),
    );
  }
}
