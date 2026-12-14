import 'package:jaspr/dom.dart';
const primaryColor = Color('#01589B');
@css
List<StyleRule> get styles => [
  css.import('https://fonts.googleapis.com/css?family=Roboto'),
  css('html, body').styles(
    width: 100.percent,
    minHeight: 100.vh,
    padding: .zero,
    margin: .zero,
    fontFamily: const .list([FontFamily('Roboto'), FontFamilies.sansSerif]),
  ),
  css('h1').styles(
    margin: .unset,
    fontSize: 4.rem,
  ),
];
