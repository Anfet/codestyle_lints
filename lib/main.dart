import 'package:analysis_server_plugin/plugin.dart';
import 'package:analysis_server_plugin/registry.dart';

import 'src/fixes/add_const_from_environment.dart';
import 'src/fixes/use_edge_insets_shorthand.dart';
import 'src/fixes/use_package_import.dart';
import 'src/rules/avoid_asset_path_string.dart';
import 'src/rules/avoid_context_kit_alias.dart';
import 'src/rules/avoid_debug_print.dart';
import 'src/rules/avoid_dto_in_interactor_api.dart';
import 'src/rules/avoid_on_prefixed_event.dart';
import 'src/rules/avoid_parent_relative_import.dart';
import 'src/rules/avoid_raw_color.dart';
import 'src/rules/avoid_router_bypass.dart';
import 'src/rules/avoid_silent_catch.dart';
import 'src/rules/avoid_unchecked_route_extra.dart';
import 'src/rules/avoid_unhandled_unawaited.dart';
import 'src/rules/const_from_environment.dart';
import 'src/rules/icon_button_without_tooltip.dart';
import 'src/rules/import_boundaries.dart';
import 'src/rules/index_widget_key.dart';
import 'src/rules/member_order.dart';
import 'src/rules/missing_widget_key.dart';
import 'src/rules/prefer_edge_insets_symmetric_or_only.dart';
import 'src/rules/specify_row_column_axes.dart';
import 'src/rules/widget_key_format.dart';

/// Entry point loaded by the Dart analysis server.
final plugin = CodestyleLintsPlugin();

/// Project code style rules for projects built on `flutter_commons`.
///
/// A warning rule is enabled once the include file is listed in
/// `analysis_options.yaml`, and a project switches it off with the
/// `codestyle_lints: disable:` key of its own `analysis_options.yaml`. An
/// advice (info) rule reports only when the project lists it under
/// `codestyle_lints: enable:`.
class CodestyleLintsPlugin extends Plugin {
  @override
  String get name => 'codestyle_lints';

  @override
  void register(PluginRegistry registry) {
    registry.registerWarningRule(AvoidAssetPathString());
    registry.registerWarningRule(AvoidContextKitAlias());
    registry.registerWarningRule(AvoidDebugPrint());
    registry.registerWarningRule(AvoidDtoInInteractorApi());
    registry.registerWarningRule(AvoidOnPrefixedEvent());
    registry.registerWarningRule(AvoidParentRelativeImport());
    registry.registerWarningRule(AvoidRawColor());
    registry.registerWarningRule(AvoidRouterBypass());
    registry.registerWarningRule(AvoidSilentCatch());
    registry.registerWarningRule(AvoidUncheckedRouteExtra());
    registry.registerWarningRule(AvoidUnhandledUnawaited());
    registry.registerWarningRule(ConstFromEnvironment());
    registry.registerWarningRule(IconButtonWithoutTooltip());
    registry.registerWarningRule(ImportBoundaries());
    registry.registerWarningRule(IndexWidgetKey());
    registry.registerWarningRule(MemberOrder());
    registry.registerWarningRule(MissingWidgetKey());
    registry.registerWarningRule(PreferEdgeInsetsSymmetricOrOnly());
    registry.registerWarningRule(SpecifyRowColumnAxes());
    registry.registerWarningRule(WidgetKeyFormat());
    registry.registerFixForRule(ConstFromEnvironment.code, AddConstFromEnvironment.new);
    registry.registerFixForRule(AvoidParentRelativeImport.code, UsePackageImport.new);
    registry.registerFixForRule(PreferEdgeInsetsSymmetricOrOnly.code, UseEdgeInsetsShorthand.new);
  }
}
