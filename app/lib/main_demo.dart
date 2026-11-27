import 'core/app.dart';

void main() =>
    launchMadrasa(family: Uri.base.queryParameters['view'] == 'family');
