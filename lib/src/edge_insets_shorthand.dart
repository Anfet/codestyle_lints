import 'package:analyzer/dart/ast/ast.dart';

/// The `EdgeInsets` shorthand that replaces an `EdgeInsets.fromLTRB` creation, or `null` when its arguments are not four
/// positional sides.
///
/// Two sides are equal when their source text is the same or when both are number literals of the same value (`16` and
/// `16.0`); `16.w` and `16.h` differ. A side is zero when it is the literal `0` or `0.0`. The shorthand is `zero` for four
/// zeros, `all` for four equal sides, `symmetric` when left equals right and top equals bottom (a zero pair is left out),
/// and `only` with the non-zero sides otherwise. An import prefix stays as written, and so does the `const` keyword, except
/// before `zero`: it is a static field, not a constructor.
String? edgeInsetsShorthand(InstanceCreationExpression node) {
  final arguments = node.argumentList.arguments;
  final positional = arguments.whereType<Expression>().toList();
  if (positional.length != 4 || positional.length != arguments.length) {
    return null;
  }
  final left = positional[0];
  final top = positional[1];
  final right = positional[2];
  final bottom = positional[3];
  final sides = [left, top, right, bottom];
  final head = node.keyword?.lexeme == 'const' ? 'const ' : '';
  final type = node.constructorName.type.toSource();

  if (sides.every(_isZero)) {
    return '$type.zero';
  }
  if (sides.every((side) => _sameSide(side, left))) {
    return '$head$type.all(${left.toSource()})';
  }
  if (_sameSide(left, right) && _sameSide(top, bottom)) {
    final named = [
      if (!_isZero(left)) 'horizontal: ${left.toSource()}',
      if (!_isZero(top)) 'vertical: ${top.toSource()}',
    ];
    return '$head$type.symmetric(${named.join(', ')})';
  }
  final named = [
    for (final (name, side) in [('left', left), ('top', top), ('right', right), ('bottom', bottom)])
      if (!_isZero(side)) '$name: ${side.toSource()}',
  ];
  return '$head$type.only(${named.join(', ')})';
}

bool _sameSide(Expression a, Expression b) {
  if (a.toSource() == b.toSource()) {
    return true;
  }
  final value = _numberValue(a);
  return value != null && value == _numberValue(b);
}

bool _isZero(Expression side) => _numberValue(side) == 0;

num? _numberValue(Expression expression) => switch (expression) {
  IntegerLiteral(:final value) => value,
  DoubleLiteral(:final value) => value,
  _ => null,
};
