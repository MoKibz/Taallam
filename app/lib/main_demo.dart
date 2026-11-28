import 'core/app.dart';
import 'core/invitation/demo_ticket_stub.dart'
    if (dart.library.js_interop) 'core/invitation/demo_ticket_web.dart';

Future<void> main() async {
  final ticket = takeDemoTicket();
  try {
    await launchMadrasa(
      family: Uri.base.queryParameters['view'] == 'family',
      demoTicket: ticket,
    );
  } catch (_) {
    if (ticket == null) rethrow;
    returnToDemoChooser();
  }
}
