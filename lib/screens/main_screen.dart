import 'package:filcon/viewmodels/navbar_viewmodel.dart';
import 'package:filcon/widgets/appbar.dart';
import 'package:filcon/widgets/banner_ad_widget.dart';
import 'package:filcon/widgets/bottom_navbar_widget.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NavbarViewModel>();

    return Scaffold(
      appBar: const CustomAppBar(),
      body: IndexedStack(
        index: vm.selectedIndex,
        children: vm.tools.map((e) => e.screen).toList(),
      ),
      bottomNavigationBar: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BottomNavbarWidget(),
          BannerAdWidget(screenKey: 'global'),
        ],
      ),
    );
  }
}
