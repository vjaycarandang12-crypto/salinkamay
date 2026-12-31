import 'package:flutter/material.dart';
import 'package:salinkamay/utils/language_provider.dart';

/// Asks which sign was meant when a letter and a number share one hand shape
/// (V / 2, O / 0). Pops the chosen label, or null for "None of these".
class SameSignDialog extends StatelessWidget {
  final List<String> group;
  final bool dark;

  const SameSignDialog({super.key, required this.group, required this.dark});

  @override
  Widget build(BuildContext context) {
    final text = dark ? Colors.white : const Color(0xFF1E293B);
    final subText = dark ? Colors.white60 : const Color(0xFF64748B);
    return Dialog(
      backgroundColor: dark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.tr('Which one did you sign?', 'Alin ang sinenyas mo?'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: text,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'These have the same hand shape.',
                'Magkapareho ang hugis ng kamay ng mga ito.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: subText, fontSize: 14),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                for (final label in group) ...[
                  if (label != group.first) const SizedBox(width: 12),
                  Expanded(child: _choice(context, label)),
                ],
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                context.tr('None of these', 'Wala sa mga ito'),
                style: TextStyle(color: subText, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _choice(BuildContext context, String label) {
    final isNumber = int.tryParse(label) != null;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isNumber
                ? const [Color(0xFF0F766E), Color(0xFF0D9488)]
                : const [Color(0xFF1E3A8A), Color(0xFF2B6BFF)],
          ),
        ),
        child: InkWell(
          onTap: () => Navigator.of(context).pop(label),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 52,
                    height: 1.1,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isNumber
                      ? context.tr('Number', 'Numero')
                      : context.tr('Letter', 'Letra'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
