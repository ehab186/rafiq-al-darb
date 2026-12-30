import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';

/// الشريط السفلي الثابت في الرئيسية وصفحة «المزيد»:
/// الرئيسية، القرآن، الأذكار، القبلة، المزيد.
/// العنصر المفعّل بعلامة ذهبية في الوضع الداكن وخضراء في الفاتح.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  static const List<IconData> _icons = <IconData>[
    Icons.home_rounded,
    Icons.menu_book_rounded,
    Icons.favorite_rounded,
    Icons.explore_rounded,
    Icons.more_horiz_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = AppStrings.of(context);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final List<String> labels = <String>[
      strings.home,
      strings.quranTabLabel,
      strings.adhkar,
      strings.qibla,
      strings.more,
    ];
    final Color barColor =
        isDark ? const Color(0xFF0A3A2F) : const Color(0xFFF7F0E2);
    final Color selectedColor =
        isDark ? const Color(0xFFD6AD65) : const Color(0xFF0D5C46);
    final Color unselectedColor =
        isDark ? const Color(0xFFF7F3E8) : const Color(0xFF132A24);
    final Color capsuleColor =
        isDark ? const Color(0xFF2E4A3A) : const Color(0xFFDDE7D8);
    return Container(
      color: barColor,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 74,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < labels.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: i == selectedIndex
                                ? capsuleColor
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Icon(
                            _icons[i],
                            size: 27,
                            color: i == selectedIndex
                                ? selectedColor
                                : unselectedColor,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          labels[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: i == selectedIndex
                                ? selectedColor
                                : unselectedColor,
                            fontSize: 13,
                            fontWeight: i == selectedIndex
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
