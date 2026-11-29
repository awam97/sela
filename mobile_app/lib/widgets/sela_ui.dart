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

/// Rounded white square button with a thin border (back, edit, bell...).
class SelaSquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final bool filled;
  const SelaSquareButton({super.key, required this.icon, this.onTap, this.tooltip = '', this.filled = false});

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: filled ? SelaColors.primary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: filled ? BorderSide.none : const BorderSide(color: SelaColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: filled ? Colors.white : SelaColors.primary),
        ),
      ),
    );
    return tooltip.isEmpty ? child : Tooltip(message: tooltip, child: child);
  }
}

/// Big page title used at the top of a tab ("الطلاب", "المالية", "حسابي").
class SelaPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const SelaPageHeader(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: selaText(26, weight: FontWeight.w700, height: 1.3)),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(subtitle!, style: selaText(13, color: SelaColors.muted)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Circle with the first letter of a name (or the person's photo when it loads).
class SelaAvatar extends StatelessWidget {
  final String name;
  final double size;
  final String? photoUrl;
  final Map<String, String>? headers;
  final bool solid;
  final int tint;
  const SelaAvatar(this.name,
      {super.key, this.size = 40, this.photoUrl, this.headers, this.solid = false, this.tint = 0});

  @override
  Widget build(BuildContext context) {
    final gold = tint % 2 == 1;
    final bg = solid ? SelaColors.primary : (gold ? SelaColors.warnBg : SelaColors.tint);
    final fg = solid ? Colors.white : (gold ? SelaColors.warnFg : SelaColors.primary);
    final letter = Text(name.trim().isNotEmpty ? name.trim().substring(0, 1) : '؟',
        style: selaText(size * 0.4, weight: FontWeight.w700, color: fg));
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: bg,
        alignment: Alignment.center,
        child: photoUrl == null
            ? letter
            : Image.network(photoUrl!,
                headers: headers,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => letter),
      ),
    );
  }
}

/// One row of a grouped white list: icon tile, label, optional value and a chevron.
class SelaListRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool first;
  final Color? labelColor;
  const SelaListRow(
      {super.key, required this.icon, required this.label, this.value = '', this.onTap, this.first = false, this.labelColor});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 54),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          border: first ? null : const Border(top: BorderSide(color: SelaColors.divider)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: const Color(0xffE6EFED), borderRadius: BorderRadius.circular(11)),
              child: Icon(icon, size: 19, color: SelaColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Text(label,
                    style: selaText(15, weight: FontWeight.w600, color: labelColor ?? SelaColors.ink))),
            if (value.isNotEmpty) ...[
              Text(value, style: selaText(13, color: SelaColors.muted)),
              const SizedBox(width: 6),
            ],
            const Icon(Icons.chevron_right_rounded, size: 20, color: Color(0xff8B999B)),
          ],
        ),
      ),
    );
  }
}

/// A small heading above a group of rows.
class SelaGroupTitle extends StatelessWidget {
  final String text;
  const SelaGroupTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        child: Text(text, style: selaText(13, weight: FontWeight.w700, color: SelaColors.muted)),
      );
}

/// White card holding a group of [SelaListRow]s.
class SelaGroup extends StatelessWidget {
  final List<Widget> children;
  const SelaGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: SelaColors.border),
        ),
        child: Column(children: children),
      );
}

/// Pill-shaped filter chip (selected: teal, otherwise white with a border).
class SelaChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const SelaChip(this.label, {super.key, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? SelaColors.primary : Colors.white,
      shape: StadiumBorder(side: selected ? BorderSide.none : const BorderSide(color: SelaColors.border)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Container(
          height: 36,
          constraints: const BoxConstraints(minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(label,
              style: selaText(13, weight: FontWeight.w700, color: selected ? Colors.white : SelaColors.text2)),
        ),
      ),
    );
  }
}

/// Primary full-width button (54 px, teal).
class SelaPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  const SelaPrimaryButton(this.label, {super.key, this.onPressed, this.busy = false, this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: busy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: SelaColors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: SelaColors.disabled,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: busy
            ? const SizedBox(
                width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, size: 20, color: Colors.white), const SizedBox(width: 10)],
                  Text(label, style: selaText(16, weight: FontWeight.w700, color: Colors.white)),
                ],
              ),
      ),
    );
  }
}
