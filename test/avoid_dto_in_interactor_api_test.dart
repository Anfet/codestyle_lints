import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:codestyle_lints/src/rules/avoid_dto_in_interactor_api.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidDtoInInteractorApiTest);
  });
}

const _header = '''
class PartnerDto {}
class LoginResponseDto {}
class RedeemCodeModel {}
class PartnerDTO {}
class PartnerDtos {}
class PartnerDtoFactory {}
''';

const _correction = 'accepting and returning a domain model';

@reflectiveTest
class AvoidDtoInInteractorApiTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidDtoInInteractorApi();
    super.setUp();
  }

  /// Expects one diagnostic on [annotation], which is found inside [before] in [code].
  ///
  /// [before] is the text of the member up to and including [annotation].
  _lintOn(String code, String before, String annotation, String dto, String interactor) {
    final offset = code.indexOf(before) + before.indexOf(annotation);
    return lint(
      offset,
      annotation.length,
      messageContainsAll: ["'$dto'", "'$interactor'"],
      correctionContains: _correction,
    );
  }

  // Rows of the Contract table: public members that report.

  Future<void> test_method_parameter_dto_reports() async {
    const body = '''
class PartnersInteractor {
  Future<void> savePartnerDetails({required String id, required PartnerDto details}) async {}
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'required PartnerDto', 'PartnerDto', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_method_return_dto_reports() async {
    const body = '''
class PartnersInteractor {
  Future<LoginResponseDto> authorize() async => LoginResponseDto();
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'Future<LoginResponseDto>', 'Future<LoginResponseDto>', 'LoginResponseDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_stream_of_list_of_dto_reports() async {
    const body = '''
class PartnersInteractor {
  Stream<List<PartnerDto>> watch() => Stream.value([]);
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'Stream<List<PartnerDto>>', 'Stream<List<PartnerDto>>', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_nullable_dto_return_reports() async {
    const body = '''
class PartnersInteractor {
  PartnerDto? find() => null;
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'PartnerDto? find', 'PartnerDto?', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_function_type_parameter_reports() async {
    const body = '''
class PartnersInteractor {
  void watch(void Function(PartnerDto) callback) {}
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'void Function(PartnerDto)', 'void Function(PartnerDto)', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_record_return_reports() async {
    const body = '''
class PartnersInteractor {
  (PartnerDto, int) pair() => (PartnerDto(), 1);
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, '(PartnerDto, int) pair', '(PartnerDto, int)', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_static_method_reports() async {
    const body = '''
class PartnersInteractor {
  static PartnerDto make() => PartnerDto();
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'static PartnerDto make', 'PartnerDto', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_operator_reports() async {
    const body = '''
class PartnersInteractor {
  PartnerDto operator [](int index) => PartnerDto();
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'PartnerDto operator', 'PartnerDto', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_getter_reports() async {
    const body = '''
class PartnersInteractor {
  PartnerDto get current => PartnerDto();
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'PartnerDto get current', 'PartnerDto', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_setter_parameter_reports() async {
    const body = '''
class PartnersInteractor {
  set current(PartnerDto value) {}
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'set current(PartnerDto', 'PartnerDto', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_public_field_with_type_reports() async {
    const body = '''
class PartnersInteractor {
  PartnerDto? last;
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'PartnerDto? last', 'PartnerDto?', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_constructor_parameter_with_type_reports() async {
    const body = '''
class PartnersInteractor {
  PartnersInteractor(PartnerDto seed) {}
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'PartnersInteractor(PartnerDto', 'PartnerDto', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_override_reports() async {
    const body = '''
abstract class BaseLoader {
  Future<PartnerDto> load();
}

class PartnersInteractor extends BaseLoader {
  @override
  Future<PartnerDto> load() async => PartnerDto();
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, '  Future<PartnerDto> load() async', 'Future<PartnerDto>', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  Future<void> test_mixin_interactor_reports() async {
    const body = '''
mixin PartnersInteractor {
  PartnerDto get current;
}
''';
    const code = '$_header$body';
    await assertDiagnostics(code, [
      _lintOn(code, 'PartnerDto get current', 'PartnerDto', 'PartnerDto', 'PartnersInteractor'),
    ]);
  }

  // Rows of the Contract table: what is not reported.

  Future<void> test_domain_model_signature_is_not_reported() async {
    await assertNoDiagnostics('''$_header
class PartnersInteractor {
  Future<RedeemCodeModel> save(RedeemCodeModel code) async => code;
  Future<RedeemCodeModel> fetch(String id) async => RedeemCodeModel();
}
''');
  }

  Future<void> test_private_member_is_not_reported() async {
    await assertNoDiagnostics('''$_header
class PartnersInteractor {
  void _applySnapshot(PartnerDto snapshot) {}
  PartnerDto get _current => PartnerDto();
  final PartnerDto _cache = PartnerDto();
  PartnersInteractor._(PartnerDto seed);
}
''');
  }

  Future<void> test_local_variable_and_body_expression_are_not_reported() async {
    await assertNoDiagnostics('''$_header
class PartnersInteractor {
  Future<void> run(RedeemCodeModel code) async {
    final PartnerDto dto = PartnerDto();
    _saveSettings(PartnerDto());
    print(dto);
  }

  void _saveSettings(PartnerDto settings) {}
}
''');
  }

  Future<void> test_private_class_is_not_reported() async {
    await assertNoDiagnostics('''$_header
class _PartnersInteractor {
  PartnerDto load() => PartnerDto();
}
''');
  }

  Future<void> test_class_without_interactor_suffix_is_not_reported() async {
    await assertNoDiagnostics('''$_header
class PartnersRepository {
  PartnerDto load() => PartnerDto();
}
''');
  }

  Future<void> test_extension_is_not_reported() async {
    await assertNoDiagnostics('''$_header
class PartnersInteractor {}

extension PartnersInteractorExt on PartnersInteractor {
  PartnerDto load() => PartnerDto();
}
''');
  }

  Future<void> test_names_that_are_not_dto_suffix_are_not_reported() async {
    await assertNoDiagnostics('''$_header
class PartnersInteractor {
  Future<PartnerDTO> a() async => PartnerDTO();
  Future<PartnerDtos> b() async => PartnerDtos();
  PartnerDtoFactory c() => PartnerDtoFactory();
}
''');
  }

  Future<void> test_inferred_public_field_is_not_reported() async {
    await assertNoDiagnostics('''$_header
class PartnersInteractor {
  final current = PartnerDto();
  var last = PartnerDto();
}
''');
  }
}
