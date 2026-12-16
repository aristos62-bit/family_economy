// ============================================================
// FILE: custom_currency_field.dart
// Path: lib/core/widgets/custom_currency_field.dart
// Ρόλος: ΕΝΑ κεντρικό πεδίο αριθμού/ποσού (AUD-034/AUD-035).
// - Ελληνική γραμματική μέσω `AmountFieldPolicy`
// - Τριπλή κατάσταση: κενό / έγκυρο / μη έγκυρο (`onResult`)
// - Μορφοποίηση μόνο σε έγκυρη τιμή (στο blur), όχι βίαιο 0.0
// ============================================================

import 'package:material_ui/material_ui.dart';

import '../accessibility/accessibility_service.dart';
import '../theme/ui_tokens.dart';
import '../utils/amount_parser.dart';
import '../utils/currency_formatter.dart';
import '../utils/message_policy.dart';

class CustomCurrencyField extends StatefulWidget {
  const CustomCurrencyField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hint,
    this.helperText,
    this.externalErrorText,
    this.initialValue,
    this.policy = AmountFieldPolicy.moneyRequired,
    this.trimTrailingZeros = false,
    this.onChanged,
    this.onResult,
    this.validator,
    this.compact = false,
    this.showCurrency = true,
    this.showErrorText = true,
    this.enabled = true,
    this.currency = CurrencyFormatter.defaultCurrency,
    this.prefixIcon,
    this.suffixIcon,
    this.onSuffixIconPressed,
    this.textInputAction,
    this.onEditingComplete,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hint;
  final String? helperText;

  /// Σφάλμα από τον γονέα (π.χ. αποτυχία αποθήκευσης).
  final String? externalErrorText;

  /// Χρησιμοποιείται μόνο όταν δεν δίνεται [controller].
  final double? initialValue;

  final AmountFieldPolicy policy;

  /// Π.χ. για τον μετατροπέα: `1.500` αντί για `1.500,0000000000`.
  final bool trimTrailingZeros;

  /// Καλείται μόνο με έγκυρη τιμή (ή null για κενό).
  final ValueChanged<double?>? onChanged;

  /// Καλείται σε κάθε αλλαγή με πλήρη τριπλή κατάσταση.
  final ValueChanged<AmountParseResult>? onResult;

  final FormFieldValidator<String>? validator;
  final bool compact;
  final bool showCurrency;
  final bool showErrorText;
  final bool enabled;
  final String currency;
  final IconData? prefixIcon;
  final IconData? suffixIcon;
  final VoidCallback? onSuffixIconPressed;
  final TextInputAction? textInputAction;
  final VoidCallback? onEditingComplete;

  @override
  State<CustomCurrencyField> createState() => _CustomCurrencyFieldState();
}

class _CustomCurrencyFieldState extends State<CustomCurrencyField> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _isInternalController = false;
  bool _isInternalFocusNode = false;
  String? _errorText;

  /// E129: τελευταία πραγματική κατάσταση focus.
  /// Ο `FocusNode` ειδοποιεί τους listeners και όταν αλλάζει μόνο το
  /// `canRequestFocus` (π.χ. όταν το πεδίο γίνεται `enabled: false`),
  /// οπότε χρειάζεται σύγκριση για να μη θεωρείται blur.
  bool _hadFocus = false;

  @override
  void initState() {
    super.initState();

    if (widget.controller == null) {
      _controller = TextEditingController();
      _isInternalController = true;
      final initial = widget.initialValue;
      if (initial != null && initial.isFinite) {
        _controller.text = _format(initial);
      }
    } else {
      _controller = widget.controller!;
    }

    if (widget.focusNode == null) {
      _focusNode = FocusNode();
      _isInternalFocusNode = true;
    } else {
      _focusNode = widget.focusNode!;
    }

    _focusNode.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(covariant CustomCurrencyField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.controller != oldWidget.controller) {
      if (_isInternalController) {
        _controller.dispose();
        _isInternalController = false;
      }
      _controller = widget.controller ?? TextEditingController();
      _isInternalController = widget.controller == null;
    }

    if (oldWidget.initialValue != widget.initialValue &&
        widget.controller == null) {
      final newVal = widget.initialValue;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        if (newVal == null || !newVal.isFinite) {
          _controller.clear();
        } else {
          _controller.text = _format(newVal);
          _controller.selection = TextSelection.collapsed(
            offset: _controller.text.length,
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);

    if (_isInternalController) {
      _controller.dispose();
    }

    if (_isInternalFocusNode) {
      _focusNode.dispose();
    }

    super.dispose();
  }

  String get _hint {
    if (widget.hint != null) return widget.hint!;
    if (widget.policy.maxDecimals <= 0) return '0';
    if (widget.policy.maxDecimals == 2) return '0,00';
    return '0,${'0' * widget.policy.maxDecimals}';
  }

  String _format(double value) => CurrencyFormatter.formatForInput(
    value,
    decimalDigits: widget.policy.maxDecimals,
    trimTrailingZeros: widget.trimTrailingZeros,
  );

  AmountParseResult _validateText(String text) =>
      validateAmountInput(text, widget.policy);

  void _onFocusChange() {
    final hasFocus = _focusNode.hasFocus;

    // E129: το FocusNode ειδοποιεί και για αλλαγή `canRequestFocus`
    // (π.χ. `enabled: true → false`). Χωρίς αυτόν τον έλεγχο έτρεχε
    // `_commit()` σαν ψευδο-blur και το πεδίο της κατηγορίας «έσβηνε»
    // τις υποκατηγορίες που μόλις είχε πληκτρολογήσει ο χρήστης.
    if (hasFocus == _hadFocus) return;
    _hadFocus = hasFocus;

    setState(() {});

    if (hasFocus) {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );

      AccessibilityService.announcePolite(
        '${widget.label ?? 'Ποσό'}. '
        'Εισάγετε αριθμό${widget.showCurrency ? ' σε ${widget.currency}' : ''}.',
      );
    } else {
      _commit();
    }
  }

  void _commit() {
    final text = _controller.text.trim();
    final result = _validateText(text);

    if (result is AmountValid) {
      final formatted = _format(result.value);
      if (formatted != _controller.text) {
        _controller.text = formatted;
        _controller.selection = TextSelection.collapsed(
          offset: formatted.length,
        );
      }
    }

    _setError(_errorFor(result));
    widget.onResult?.call(result);
    widget.onChanged?.call(result.valueOrNull);

    if (result is AmountInvalid) {
      final error = _errorFor(result);
      if (error != null) AccessibilityService.announceError(error);
    }
  }

  String? _errorFor(AmountParseResult result) {
    if (result is! AmountInvalid) return null;
    final custom = widget.validator?.call(_controller.text);
    if (custom != null && custom.isNotEmpty) return custom;
    return MessagePolicy.amountError(result, widget.policy);
  }

  void _setError(String? error) {
    if (_errorText == error) return;
    setState(() => _errorText = error);
  }

  void _onChanged(String text) {
    final result = _validateText(text);

    // Καθαρίζει το προηγούμενο σφάλμα όσο ο χρήστης διορθώνει.
    if (_errorText != null) {
      setState(() => _errorText = null);
    }

    widget.onResult?.call(result);
    widget.onChanged?.call(result.valueOrNull);
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final effectiveError = _errorText ?? widget.externalErrorText;
    final isError = effectiveError != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!widget.compact && widget.label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text(widget.label!, style: TypographyUI.labelLarge(brightness)),
                if (widget.policy.required)
                  Text(
                    ' *',
                    style: TypographyUI.labelLarge(
                      brightness,
                    ).copyWith(color: ColorsUI.getError(brightness)),
                  ),
              ],
            ),
          ),

        TextFormField(
          controller: _controller,
          focusNode: _focusNode,
          enabled: widget.enabled,
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.policy.maxDecimals > 0,
            signed: widget.policy.allowNegative,
          ),
          // AUD-052: χωρίς φίλτρο χαρακτήρων — τίποτα δεν σβήνεται σιωπηλά·
          // το κείμενο μένει ως έχει και το κρίνει ο parser.
          textInputAction: widget.textInputAction ?? TextInputAction.done,
          onChanged: _onChanged,
          onEditingComplete: () {
            _commit();
            widget.onEditingComplete?.call();
            FocusScope.of(context).unfocus();
          },
          style: TypographyUI.bodyLarge(brightness),
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            labelText: widget.compact ? widget.label : null,
            hintText: _hint,
            helperText: widget.showErrorText
                ? (effectiveError ?? (widget.helperText ?? ' '))
                : (widget.helperText ?? ' '),
            errorText: null,
            errorStyle: const TextStyle(height: 0, fontSize: 0),
            // AUD-053: το μήνυμα αναδιπλώνεται αντί να κόβεται.
            helperMaxLines: 10,
            helperStyle: TypographyUI.labelMedium(brightness).copyWith(
              color: isError && widget.showErrorText
                  ? ColorsUI.getError(brightness)
                  : ColorsUI.getTextSecondary(brightness),
            ),
            prefixIcon: widget.prefixIcon != null
                ? ExcludeSemantics(child: Icon(widget.prefixIcon))
                : null,
            prefix: widget.showCurrency
                ? Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Text(
                      widget.currency,
                      style: TypographyUI.bodyLarge(
                        brightness,
                      ).copyWith(color: ColorsUI.getTextSecondary(brightness)),
                    ),
                  )
                : null,
            suffixIcon: widget.suffixIcon != null
                ? IconButton(
                    tooltip: 'Ενέργεια',
                    icon: ExcludeSemantics(child: Icon(widget.suffixIcon)),
                    onPressed: widget.onSuffixIconPressed,
                  )
                : null,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                // AUD-053: κόκκινο πλαίσιο και χωρίς focus.
                color: isError
                    ? ColorsUI.getError(brightness)
                    : ColorsUI.getInputBorder(brightness),
                width: 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isError
                    ? ColorsUI.getError(brightness)
                    : ColorsUI.getInputFocusBorder(brightness),
                width: 2,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: ColorsUI.getError(brightness),
                width: 1,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: ColorsUI.getError(brightness),
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
