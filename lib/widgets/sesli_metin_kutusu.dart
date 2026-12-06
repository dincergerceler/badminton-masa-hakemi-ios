import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// iOS klavye diktesi ("Bursa" -> "Bu") kesilme sorununu tamamen aşan,
/// kutunun sağında doğrudan mikrofon butonu bulunan hazır metin alanı.
///
/// Özellikler:
/// 1) Mikrofon butonuna basıldığında doğrudan iOS Speech Framework üzerinden
///    Türkçe ('tr_TR') dinler; cümle bitene kadar kesilmez ve kutuya yazar.
/// 2) Klavye diktesi kullanıldığında da composing (kelime tahmini) sırasında
///    imleç ve metin bozulmasını engeller.
class SesliMetinKutusu extends StatefulWidget {
  final TextEditingController controller;
  final String? labelText;
  final String? hintText;
  final bool buyukHarf;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  final InputDecoration? decoration;

  const SesliMetinKutusu({
    super.key,
    required this.controller,
    this.labelText,
    this.hintText,
    this.buyukHarf = true,
    this.maxLines = 1,
    this.onChanged,
    this.decoration,
  });

  @override
  State<SesliMetinKutusu> createState() => _SesliMetinKutusuState();
}

class _SesliMetinKutusuState extends State<SesliMetinKutusu> {
  final SpeechToText _speech = SpeechToText();
  late final FocusNode _focusNode;
  bool _speechHazir = false;
  bool _dinliyor = false;
  String _baslangicMetni = '';

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
    _sesMotorunuHazirla();
  }

  Future<void> _sesMotorunuHazirla() async {
    try {
      final hazir = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'done' || status == 'notListening') {
            setState(() => _dinliyor = false);
          }
        },
        onError: (_) {
          if (!mounted) return;
          setState(() => _dinliyor = false);
        },
      );
      if (mounted) {
        setState(() => _speechHazir = hazir);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _speechHazir = false);
      }
    }
  }

  Future<void> _mikrofonBaslatDurdur() async {
    if (_dinliyor) {
      await _speech.stop();
      if (mounted) setState(() => _dinliyor = false);
      return;
    }

    if (!_speechHazir) {
      await _sesMotorunuHazirla();
    }
    if (!_speechHazir) return;

    // Klavye diktesiyle çakışmaması için önce klavyeyi kapat
    _focusNode.unfocus();
    _baslangicMetni = widget.controller.text.trim();

    if (mounted) setState(() => _dinliyor = true);

    await _speech.listen(
      localeId: 'tr_TR',
      listenMode: ListenMode.dictation,
      pauseFor: const Duration(seconds: 4),
      listenFor: const Duration(seconds: 30),
      partialResults: true,
      onResult: (result) {
        final algilanan = widget.buyukHarf
            ? _turkceBuyukHarf(result.recognizedWords)
            : result.recognizedWords;

        final birlesik = _baslangicMetni.isEmpty
            ? algilanan
            : '$_baslangicMetni $algilanan';

        widget.controller.value = TextEditingValue(
          text: birlesik,
          selection: TextSelection.collapsed(offset: birlesik.length),
        );
        widget.onChanged?.call(birlesik);
      },
    );
  }

  String _turkceBuyukHarf(String metin) {
    return metin
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .toUpperCase();
  }

  @override
  void dispose() {
    _speech.stop();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseDecoration = widget.decoration ??
        InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          border: const OutlineInputBorder(),
        );

    return TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      maxLines: widget.maxLines,
      inputFormatters: [
        if (widget.buyukHarf) _TurkceBuyukHarfFormatter(),
      ],
      decoration: baseDecoration.copyWith(
        suffixIcon: IconButton(
          tooltip: _dinliyor ? 'Dinlemeyi Durdur' : 'Sesle Yaz',
          icon: Icon(
            _dinliyor ? Icons.mic : Icons.mic_none,
            color: _dinliyor ? Colors.red : null,
          ),
          onPressed: _mikrofonBaslatDurdur,
        ),
      ),
      onChanged: widget.onChanged,
    );
  }
}

class _TurkceBuyukHarfFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // iOS klavye diktesi kelimeyi henüz tamamlıyorken (composing aktifken) müdahale etme
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    final upper = newValue.text
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .toUpperCase();
    return TextEditingValue(
      text: upper,
      selection: newValue.selection,
      composing: TextRange.empty,
    );
  }
}
