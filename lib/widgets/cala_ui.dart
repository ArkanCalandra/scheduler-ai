import 'package:flutter/material.dart';
import '../theme/cala_tokens.dart';

/// Pemisah berupa hairline ultra-tipis, bukan kotak kartu.
class CalaHairline extends StatelessWidget {
  const CalaHairline({super.key, this.indent = 0, this.color});

  final double indent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Container(height: 1, color: color ?? CalaTokens.hairline),
    );
  }
}

/// Akronim kecil abu di atas tiap judul section.
class CalaEyebrow extends StatelessWidget {
  const CalaEyebrow(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: CalaType.eyebrow);
  }
}

class CalaSectionHeader extends StatelessWidget {
  const CalaSectionHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CalaEyebrow(eyebrow),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text(title, style: CalaType.title)),
            if (trailing != null) trailing!,
          ],
        ),
      ],
    );
  }
}

/// Tombol utama dibalik: blok putih solid, teks hitam.
class CalaPrimaryButton extends StatelessWidget {
  const CalaPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.busy = false,
    this.expand = true,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final button = TextButton(
      onPressed: busy ? null : onPressed,
      style: TextButton.styleFrom(
        backgroundColor: CalaTokens.textPrimary,
        foregroundColor: CalaTokens.ink,
        disabledBackgroundColor: CalaTokens.surfaceRaised,
        disabledForegroundColor: CalaTokens.textTertiary,
        shape: const StadiumBorder(),
        minimumSize: Size(expand ? double.infinity : 0, height),
        textStyle: CalaType.button,
      ),
      child: busy
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: CalaTokens.ink),
            )
          : Text(label),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// Aksi sekunder: teks putih dengan garis hairline, tanpa isi solid.
class CalaGhostButton extends StatelessWidget {
  const CalaGhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.danger = false,
    this.expand = true,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool danger;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = danger ? CalaTokens.danger : CalaTokens.textPrimary;
    final button = TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(
          color: danger ? CalaTokens.danger.withValues(alpha: 0.45) : CalaTokens.hairlineStrong,
        ),
        shape: const StadiumBorder(),
        minimumSize: Size(expand ? double.infinity : 0, height),
        textStyle: CalaType.bodyStrong.copyWith(fontSize: 14),
      ),
      child: icon == null
          ? Text(label)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 17, color: color),
                const SizedBox(width: 8),
                Text(label),
              ],
            ),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class CalaField extends StatelessWidget {
  const CalaField({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      onSubmitted: onSubmitted,
      style: CalaType.bodyStrong,
      cursorColor: CalaTokens.textPrimary,
      decoration: InputDecoration(hintText: hint),
    );
  }
}

class CalaSelect<T> extends StatelessWidget {
  const CalaSelect({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: CalaTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CalaTokens.hairline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          dropdownColor: CalaTokens.surface,
          style: CalaType.bodyStrong,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: CalaTokens.textTertiary),
          isExpanded: true,
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

/// Header halaman: tombol kembali, akronim abu, judul, hairline.
class CalaPageHeader extends StatelessWidget {
  const CalaPageHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.actions = const <Widget>[],
  });

  final String eyebrow;
  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Row(
            children: [
              Semantics(
                button: true,
                label: 'Kembali',
                child: InkWell(
                  onTap: () => Navigator.of(context).maybePop(),
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: CalaTokens.hairline),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      size: 17,
                      color: CalaTokens.textSecondary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CalaEyebrow(eyebrow),
                    const SizedBox(height: 5),
                    Text(title, style: CalaType.title),
                  ],
                ),
              ),
              ...actions,
            ],
          ),
        ),
        const SizedBox(height: 16),
        const CalaHairline(),
      ],
    );
  }
}

/// Penanda kecil untuk status berhasil — tetap monokrom.
class CalaStatusMark extends StatelessWidget {
  const CalaStatusMark({super.key, required this.label, this.active = true});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? CalaTokens.textPrimary : CalaTokens.textTertiary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 5, height: 5, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Text(label, style: CalaType.caption.copyWith(color: color)),
      ],
    );
  }
}
