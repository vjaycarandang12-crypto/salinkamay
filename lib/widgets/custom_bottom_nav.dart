import 'package:flutter/material.dart';
import 'package:salinkamay/screens/camera_translator_screen.dart';

class CustomBottomNav extends StatelessWidget {
  final int currentIndex;
  const CustomBottomNav({super.key, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF0D47A1), // Solid Deep Blue
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        backgroundColor: Colors.transparent,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white54,
        elevation: 0,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        onTap: (index) {
          if (index == currentIndex) return;

          String routeName = '/home';
          switch (index) {
            case 0: routeName = '/home'; break;
            case 1: routeName = '/camera_translator'; break;
            case 2: routeName = '/text_to_fsl'; break;
            case 3: routeName = '/settings'; break;
          }

          if (index == 0) {
            // Going back to Home: Clear stack and make home the root
            Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
          } else {
            if (currentIndex == 0) {
              // From Home to a sub-page: Push it so Home stays underneath
              Navigator.pushNamed(context, routeName);
            } else {
              // From sub-page to sub-page: Replace current to avoid deep stack
              Navigator.pushReplacementNamed(context, routeName);
            }
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_filled),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.camera_alt),
            label: 'Camera',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum_rounded),
            label: 'FSL',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
