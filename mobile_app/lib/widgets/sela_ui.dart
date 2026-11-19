import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Brand tokens and small shared pieces for the sparse screens
/// (timetable, news, invoices, payments).
class SelaColors {
  static const primary = Color(0xff0F5161);
  static const gold = Color(0xffB49C27);
  static const bg = Color(0xffEEF3F2);
  static const ink = Color(0xff0B2F38);
  static const text2 = Color(0xff364548);
  static const muted = Color(0xff5A6B6E);
  static const border = Color(0xffDDE6E4);
  static const divider = Color(0xffE8EEED);
  static const segment = Color(0xffE2EBE9);
  static const tint = Color(0xffE1EEEE);
  static const disabled = Color(0xffCBD8D6);
  static const okFg = Color(0xff136C34);
  static const okBg = Color(0xffE7F4EC);
  static const badFg = Color(0xffB42318);
  static const badBg = Color(0xffFDECEA);
  static const warnFg = Color(0xff7A6614);
  static const warnBg = Color(0xffF6F1DC);
}

TextStyle selaText(double size, {FontWeight weight = FontWeight.w400, Color color = SelaColors.ink, double? height}) =>
    GoogleFonts.ibmPlexSansArabic(fontSize: size, fontWeight: weight, color: color, height: height);

/// Plain app bar used by these screens: title (and optional subtitle) on the background colour.
PreferredSizeWidget selaAppBar(String title, {String? subtitle, List<Widget>? actions}) {
  return AppBar(
    backgroundColor: SelaColors.bg,
    surfaceTintColor: SelaColors.bg,
    centerTitle: false,
    titleSpacing: 4,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: selaText(18, weight: FontWeight.w700)),
        if (subtitle != null) Text(subtitle, style: selaText(13, color: SelaColors.muted)),
      ],
    ),
    actions: actions,
  );
}

/// White rounded card with a thin border.
class SelaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const SelaCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 20});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: SelaColors.border),
      ),
      child: child,
    );
  }
}

/// Small coloured pill, e.g. "مدفوعة".
class SelaPill extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  const SelaPill(this.label, {super.key, required this.fg, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: selaText(11, weight: FontWeight.w700, color: fg)),
    );
  }
}

/// Loading, error (with retry) and empty states in one place.
class SelaStatus extends StatelessWidget {
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final String emptyText;
  final IconData emptyIcon;
  const SelaStatus({
    super.key,
    this.loading = false,
    this.error,
    this.onRetry,
    this.emptyText = '',
    this.emptyIcon = Icons.inbox_outlined,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: SelaColors.primary));
    }
    final isError = error != null;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(isError ? Icons.cloud_off_rounded : emptyIcon, size: 40, color: SelaColors.disabled),
            const SizedBox(height: 12),
            Text(isError ? error! : emptyText,
                textAlign: TextAlign.center, style: selaText(14, color: SelaColors.muted, height: 1.6)),
            if (isError && onRetry != null) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: onRetry,
                child: Text('إعادة المحاولة', style: selaText(14, weight: FontWeight.w700, color: SelaColors.primary)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Full-width primary button pinned to the bottom of a screen.
class SelaBottomBar extends StatelessWidget {
  final String label;
  final String? caption;
  final VoidCallback? onPressed;
  final bool busy;
  const SelaBottomBar({super.key, required this.label, this.caption, this.onPressed, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: SelaColors.divider)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (caption != null) ...[
              Text(caption!, textAlign: TextAlign.center, style: selaText(13, color: SelaColors.muted)),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: busy ? null : onPressed,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: SelaColors.primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: SelaColors.disabled,
                  disabledForegroundColor: SelaColors.text2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                    : Text(label, style: selaText(16, weight: FontWeight.w700, color: onPressed == null ? SelaColors.text2 : Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void selaToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message, style: selaText(14, color: Colors.white)),
    backgroundColor: error ? SelaColors.badFg : SelaColors.primary,
    behavior: SnackBarBehavior.floating,
  ));
}
