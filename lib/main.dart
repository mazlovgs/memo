    if (selectedTool == 'PDF -> JPG') {
      if (cachedPath == null) {
        setState(() => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
        return;
      }
      setState(() {
        isBusy = true;
        statusMessage = 'PDF sayfalara ayrılıyor...';
      });
      try {
        final paths = await _channel.invokeListMethod<String>(
          'pdfToJpg',
          {'cachedPath': cachedPath},
        );
        if (!mounted) return;
        setState(() {
          isBusy = false;
          statusMessage =
              '${paths?.length ?? 0} sayfa JPG üretildi:\n${paths?.join('\n') ?? ''}';
        });
      } on PlatformException catch (e) {
        if (!mounted) return;
        setState(() {
          isBusy = false;
          statusMessage = 'PDF -> JPG hatası: ${e.message ?? e.code}';
        });
      }
      return;
    }
