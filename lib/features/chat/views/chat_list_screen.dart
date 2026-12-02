import 'package:material_ui/material_ui.dart';

class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Halaman Chat', style: TextStyle(fontSize: 24)),
      ),
    );
  }
}
