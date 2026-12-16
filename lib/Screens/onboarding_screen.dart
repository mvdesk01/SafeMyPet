// OnboardingScreen.dart///
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:pet_alert/Screens/owner_login_page.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart'; // <-- ADD THIS
import 'Homescreen.dart';
import 'package:provider/provider.dart';
import '../theme_notifier.dart';

class OnboardingScreen extends StatefulWidget {
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int currentPage = 0;
  Timer? _autoTimer;

  // @override
  // void initState() {
  //   super.initState();
  //
  //   // auto-advance but stop at last slide (index 1)
  //   _autoTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
  //     if (!mounted) return;
  //     if (currentPage < 1) {
  //       currentPage++;
  //     } else {
  //       currentPage = 1; // stop at last slide
  //     }
  //
  //     _controller.animateToPage(
  //       currentPage,
  //       duration: const Duration(milliseconds: 500),
  //       curve: Curves.easeInOut,
  //     );
  //   });
  // }
  @override
  void initState() {
    super.initState();

    _autoTimer = Timer(
      const Duration(milliseconds: 1500),
          () {
        if (!mounted || !_controller.hasClients) return;

        if (currentPage == 0) {
          _controller.animateToPage(
            1,
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeInOut,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _autoTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    final isDark = themeNotifier.isDark;

    // theme-aware colors
    final backgroundGradient = isDark
        ? const LinearGradient(
      colors: [Color(0xFF071028), Color(0xFF0F1724)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    )
        : const LinearGradient(
      colors: [Color(0xFFB4F0E6), Color(0xFF83CCF1)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    );

    final titleColor = isDark ? Colors.white : Colors.blue.shade900;
    final dotActive = isDark ? const Color(0xFF60A5FA) : Colors.blue.shade700;
    final dotInactive = isDark ? Colors.white24 : Colors.white.withOpacity(0.7);
    final shadowColor = isDark ? Colors.black.withOpacity(.6) : Colors.black.withOpacity(.1);
    final continueBg = isDark ? const Color(0xFF3AA0FF) : Colors.blue.shade700;
    final continueText = Colors.white;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (index) => setState(() => currentPage = index),
                  children: [
                    buildSlide("assets/nobackgroundpet.png", "Keep Your Pet Safe", titleColor, shadowColor, isDark),
                    buildFinalSlide("assets/petimage4.png", "Get Instant Alerts", titleColor, shadowColor, continueBg, continueText, isDark),
                  ],
                ),
              ),

              // Dots
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: SmoothPageIndicator(
                  controller: _controller,
                  count: 2,
                  effect: ExpandingDotsEffect(
                    expansionFactor: 3,
                    spacing: 8,
                    dotHeight: 10,
                    dotWidth: 10,
                    activeDotColor: dotActive,
                    dotColor: dotInactive,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 🚀 Modern & clean slide UI
  Widget buildSlide(String img, String text, Color titleColor, Color shadowColor, bool isDark) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center, // CENTER EVERYTHING
      children: [
        // IMAGE IN MIDDLE NOW
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 12,
                offset: const Offset(0, 5),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              img,
              width: 280,
              height: 280,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => SizedBox(
                width: 280,
                height: 280,
                child: Center(child: Icon(Icons.pets, size: 80, color: isDark ? Colors.white54 : Colors.grey)),
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: titleColor,
            fontSize: 28,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  // 🚀 Final slide with bottom-right continue button
  Widget buildFinalSlide(String img, String text, Color titleColor, Color shadowColor, Color continueBg, Color continueTextColor, bool isDark) {
    return Stack(
      children: [
        // MAIN CONTENT CENTERED
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: shadowColor,
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    )
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    img,
                    width: 280,
                    height: 280,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => SizedBox(
                      width: 280,
                      height: 280,
                      child: Center(child: Icon(Icons.pets, size: 80, color: isDark ? Colors.white54 : Colors.grey)),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 28,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),

        // CONTINUE BUTTON - BOTTOM RIGHT
        Positioned(
          bottom: 25,
          right: 20,
          child: TextButton(
            style: TextButton.styleFrom(
              backgroundColor: continueBg,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              elevation: 4,
              shadowColor: Colors.black26,
            ),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => OwnerLoginPage()),
              );
            },
            child: Row(
              children: [
                Text(
                  "Continue",
                  style: TextStyle(
                    color: continueTextColor,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded,
                    color: continueTextColor, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
