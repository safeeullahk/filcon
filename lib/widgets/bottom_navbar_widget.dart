import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/navbar_viewmodel.dart';
import '../models/navbar_item_model.dart';

class BottomNavbarWidget extends StatefulWidget {
  const BottomNavbarWidget({super.key});

  @override
  State<BottomNavbarWidget> createState() => _BottomNavbarWidgetState();
}

class _BottomNavbarWidgetState extends State<BottomNavbarWidget> with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _floatAnims;
  late List<Animation<double>> _scaleAnims;

  @override
  void initState() {
    super.initState();

    _controllers = List.generate(
      4,
      (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 350),
      ),
    );

    _floatAnims = _controllers
        .map((c) => Tween<double>(begin: 0, end: -4).animate(
              CurvedAnimation(parent: c, curve: Curves.easeOut),
            ))
        .toList();

    _scaleAnims = _controllers
        .map((c) => Tween<double>(begin: 1.0, end: 1.1).animate(
              CurvedAnimation(parent: c, curve: Curves.easeOut),
            ))
        .toList();

    _controllers[0].forward();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _onTap(BuildContext context, NavbarViewModel vm, int index) {
    if (vm.selectedIndex == index) return;

    _controllers[vm.selectedIndex].reverse();
    _controllers[index].forward();

    vm.selectToolByIndex(index);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NavbarViewModel>();
    final theme = Theme.of(context);

    final navHeight = MediaQuery.of(context).size.height * 0.09;

    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface, // ✅ THEME BASED
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
          border: Border(
            top: BorderSide(
              color: theme.dividerColor.withOpacity(0.4),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(
                theme.brightness == Brightness.dark ? 0.5 : 0.08,
              ),
              blurRadius: 18,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: navHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(vm.tools.length, (i) {
                final isActive = vm.selectedIndex == i;

                return _NavItem(
                  tool: vm.tools[i],
                  isActive: isActive,
                  floatAnim: _floatAnims[i],
                  scaleAnim: _scaleAnims[i],
                  onTap: () => _onTap(context, vm, i),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final NavbarItemModel tool;
  final bool isActive;
  final Animation<double> floatAnim;
  final Animation<double> scaleAnim;
  final VoidCallback onTap;

  const _NavItem({
    required this.tool,
    required this.isActive,
    required this.floatAnim,
    required this.scaleAnim,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final activeColor = theme.colorScheme.primary;
    final inactiveColor = theme.colorScheme.onSurface.withOpacity(0.5);

    final iconSize = MediaQuery.of(context).size.width * 0.055;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        width: 70,
        height: double.infinity,
        // decoration: BoxDecoration(
        //   color: isActive ? activeColor.withOpacity(0.12) : Colors.transparent,
        //   borderRadius: BorderRadius.circular(18),
        // ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // ICON (center)
            AnimatedBuilder(
              animation: Listenable.merge([floatAnim, scaleAnim]),
              builder: (_, __) => Transform.translate(
                offset: Offset(0, floatAnim.value),
                child: Transform.scale(
                  scale: scaleAnim.value,
                  child: Icon(
                    tool.icon,
                    size: iconSize,
                    color: isActive ? activeColor : inactiveColor,
                  ),
                ),
              ),
            ),

            // LABEL (bottom safe)
            Positioned(
              bottom: 6,
              child: Text(
                tool.label.toUpperCase(),
                style: TextStyle(
                  fontSize: isActive ? 10 : 9,
                  fontWeight: isActive ? FontWeight.w900 : FontWeight.w600,
                  color: isActive ? activeColor : inactiveColor,
                ),
              ),
            ),

            // ACTIVE DOT
            Positioned(
              bottom: 0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: isActive ? 4 : 0,
                height: isActive ? 4 : 0,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
