import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/translations.dart';
import '../config/lang_provider.dart';
import '../main.dart';

class LanguageSelector extends StatelessWidget {
  final bool showTitle;
  const LanguageSelector({super.key, this.showTitle = true});

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LangProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showTitle) ...[
          Text(
            lp.t('choose_language'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: C.dark,
            ),
          ),
          const SizedBox(height: 12),
        ],
        ...kLanguageNames.entries.map((entry) {
          final code     = entry.key;
          final info     = entry.value;
          final selected = lp.lang == code;
          return GestureDetector(
            onTap: () => lp.setLang(code),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color:  selected ? C.primary.withOpacity(.08) : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? C.primary : C.border,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Row(children: [
                Text(info['flag']!, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        info['native']!,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: selected ? C.primary : C.dark,
                        ),
                      ),
                      if (info['name'] != info['native'])
                        Text(
                          info['name']!,
                          style: TextStyle(fontSize: 12, color: C.grey),
                        ),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: C.primary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check, color: Colors.white, size: 16),
                  )
                else
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      border: Border.all(color: C.border, width: 2),
                      shape: BoxShape.circle,
                    ),
                  ),
              ]),
            ),
          );
        }),
      ],
    );
  }
}

/// Bottom sheet de sélection de langue
void showLanguageSheet(BuildContext context) {
  final lp = context.read<LangProvider>();
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ChangeNotifierProvider.value(
      value: lp,
      child: Container(
        decoration: const BoxDecoration(
          color: C.bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: C.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Consumer<LangProvider>(
              builder: (ctx, lp2, _) => Text(
                lp2.t('choose_language'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: C.dark,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const LanguageSelector(showTitle: false),
          ],
        ),
      ),
    ),
  );
}
