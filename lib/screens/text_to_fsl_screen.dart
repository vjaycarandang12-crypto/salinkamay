import 'package:flutter/material.dart';
import 'package:salinkamay/utils/app_theme.dart';
import 'package:salinkamay/widgets/gradient_button.dart';
import 'package:salinkamay/widgets/custom_bottom_nav.dart';

class TextToFslScreen extends StatefulWidget {
  const TextToFslScreen({super.key});

  @override
  State<TextToFslScreen> createState() => _TextToFslScreenState();
}

class _TextToFslScreenState extends State<TextToFslScreen> {
  final TextEditingController _textController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(80),
        child: Container(
          decoration: BoxDecoration(
            gradient: isDark ? AppTheme.darkGradient : AppTheme.blueGradient,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(25),
              bottomRight: Radius.circular(25),
            ),
          ),
          child: AppBar(
            title: const Column(
              children: [
                Text('Text to FSL', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Filipino Sign Language', style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
              ],
            ),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () {
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushReplacementNamed(context, '/home');
                }
              },
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Type your message',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _textController,
              style: TextStyle(color: isDark ? Colors.white : Colors.black),
              decoration: InputDecoration(
                hintText: 'Enter text here...',
                hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                fillColor: isDark ? Colors.white10 : Colors.grey[200],
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 20),
            
            GradientButton(
              text: 'Translate',
              icon: Icons.back_hand_rounded,
              onPressed: () {
                // TODO: Implement text-to-sign translation logic
              },
            ),
            
            const SizedBox(height: 30),
            const Text(
              'FSL Video',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            
            // Video Placeholder
            Container(
              height: 250,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDark ? Colors.white10 : Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isDark ? Colors.white24 : Colors.grey[300]!),
              ),
              child: Center(
                child: Icon(
                  Icons.play_circle_fill_rounded, 
                  size: 80, 
                  color: isDark ? AppTheme.accentBlue.withOpacity(0.5) : Colors.grey
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Play/Replay Buttons
            Row(
              children: [
                Expanded(
                  child: _buildActionButton(
                    label: 'Play',
                    icon: Icons.play_arrow_rounded,
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: _buildActionButton(
                    label: 'Replay',
                    icon: Icons.replay_rounded,
                    onPressed: () {},
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNav(currentIndex: 2),
    );
  }

  Widget _buildActionButton({required String label, required IconData icon, required VoidCallback onPressed}) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}
