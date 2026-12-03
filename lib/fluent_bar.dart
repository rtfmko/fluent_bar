/// A flexible, customizable, and feature-rich overlay notification library
/// for Flutter applications with support for animated banners, progress tracking,
/// haptic feedback, and custom popup strategies.
///
/// This library exports all core components required to integrate and
/// manage overlay bars, including controllers, facades, models, themes,
/// presentation strategies, and widgets.
library;

export 'src/controllers/fluent_bar_observer.dart';
export 'src/exceptions/exceptions.dart';
export 'src/extensions/extensions.dart';
export 'src/facade/fluent_bar.dart';
export 'src/facade/fluent_bar_scope.dart';
export 'src/interfaces/interfaces.dart';
export 'src/models/fluent_bar_models.dart';
export 'src/models/fluent_item_helpers/fluent_item_helpers.dart';
export 'src/strategies/strategies.dart';
export 'src/widgets/fluent_bar_app_theme_provider.dart' hide FluentBarInheritedAppTheme;
export 'src/widgets/fluent_bar_bottom_inset.dart';
export 'src/widgets/fluent_bar_close_button.dart';
export 'src/widgets/fluent_bar_owner.dart';
export 'src/widgets/fluent_bar_progress_label.dart';
export 'src/widgets/fluent_bar_task_progress_widget.dart';
