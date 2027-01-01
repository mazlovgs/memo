# V7.1.3 — Aynı cihaz, aynı dosya karşılaştırması

## Telefon testi (gerçek uygulama ölçümü)

Kişisel veri içermeyen `TospikPDF-V7.1.3-BENCHMARK-CORPUS.zip` içinde üç dilde altı PNG, altı referans TXT ve SHA-256 manifesti vardır. Büyük sayfalar 3000×4000; iki sütunlu sayfalar 1600×1200 pikseldir. Bunlar yeni sentetik örneklerdir, gerçek dünya çeşitliliğini tek başına temsil etmez.

1. ZIP'i telefonda aç. `eng`, `deu`, `tur` PNG dosyalarını yeniden fotoğraflamadan ve yeniden sıkıştırmadan galeriden seç.
2. TospikPDF'de Metin/OCR (düz metin) işlemini kullan. İki sütunlu sayfada önce sol, sonra sağ sütun okunmalıdır. Üç dilin aksanlı harflerini, sayıları ve noktalama işaretlerini karşılaştır. Büyük sayfada tanınan metnin konumları doğru olmalı. Birincil OCR başarılıysa yeni kurtarma dalı çalışmaz; bu test tek başına o dalı zorlamaz.
3. CamScanner, iLovePDF ve erişilebilir diğer uygulamalarda aynı PNG'yi aynı telefonda düz metin OCR ile dene. Bir uygulama bu işlemi desteklemiyorsa `desteklenmiyor` kaydet; PDF çıktı ve OCR metin çıktısını eşdeğer kabul etme.
4. Önce çevrimdışı, sonra gerekiyorsa çevrimiçi dene. Ayrı kaydet; çevrimiçi sonucu çevrimdışı sonuçla birleştirme. Aynı profil, cihaz ve ağ koşullarında 3 veya daha fazla tekrar önerilir. Başlama ve tamamlanma anını aynı biçimde ölç. Uygulama/model hazırlama ve ilk çalışma süresi ile ısınmış çalışma süresini ayır; süreleri elle ölçtüysen belirt.
5. Sonuç metnini değiştirmeden TXT olarak sakla (veya görüntüsünü gönder). Uygulama adı, sürümü, telefon modeli, Android sürümü, ağ modu, işlem süresi ve hata/donma durumunu kaydet. Manuel düzeltmeden önceki sonucu kullan.
6. Aynı belgeleri Word/Excel/PowerPoint'e dönüştürürsen gerçek Office çıktısını ve düzenle-kaydet-yeniden aç testini ayrıca raporla. Bu, düz metin CER/WER'den ayrı bir ölçümdür.

Alkmene, EARTH, Registration Form, zeytinyağı dergisi, User Guide, nesne sayımı ve kitap tarama önceki regresyon ailesinde kalır. Finansal/kimlik/oturum kodu içeren gerçek belgeleri rakiplerin sunucularına yükleme veya herkese açık GitHub'a ekleme. Sıkıştırma testinde kaynak ve çıktı bayt boyutu, sayfa sayısı, okunabilirlik ve varsa seçilebilir PDF metni birlikte değerlendirilir. Sayımda gerçek referans sayısı ve her işaretin tekil eşleşmesi gerekir; yalnızca toplam sayıyı başarı kabul etme.

## Masaüstünde tekrarlanabilir motor testi

Proje ana dizininden, Python + Pillow + JDK + yerel Tesseract (eng, deu, tur) ile:

```sh
python benchmarks/v713/quality_benchmark.py --corpus /tmp/tospik-corpus --results /tmp/tospik-desktop.json --repeats 2
```

`TOSPIK_BENCH_FONTDIR` ile Liberation Sans/Serif font dizini belirlenebilir. Rapor font ve model SHA-256 değerlerini kaydeder; yayımlanan corpus ZIP dosyası tam aynı girdileri kullanır. Bilinen-dil seçeneği yalnızca kontrollü karşılaştırma/oracle'dır, uygulamada otomatik dil seçimi etkinleştirilmedi. Masaüstü CLI süresi model yükleme dahil, görüntü oluşturma/ölçekleme ve Java planlama hariçtir. Java planner aynıdır, Bitmap/Pillow örnekleme ve Android model sürümü farklı olabilir. 6 ölçümlük gruplarda P95 en yakın sıra yöntemiyle en büyük ölçümdür; istatistiksel üstünlük iddiası değildir.

## Yerel cihaz sonuç puanlayıcısı

`measurements-template.json` boş bir şablondur; rakip sonuçları uydurulmaz. Her gerçek deneme için aşağıdaki alanları ekle. `fixture` ve `input_sha256` değerini corpus manifestinden al. `text_file` ölçüm JSON dosyasına göre göreli yoldur. Durumlar `ok`, `error`, `timeout`, `unsupported`; ağ `offline` veya `online`. `duration_seconds` ölçülmediyse null olabilir. Gerçek başarısız denemeleri silme.

```json
[
  {
    "app": "Uygulama adı",
    "app_version": "Telefondaki gerçek sürüm",
    "device": "Aynı test telefonunun modeli",
    "os": "Android sürümü",
    "network": "offline",
    "profile": "ocr_text",
    "fixture": "tur_large",
    "run_id": "1",
    "input_sha256": "manifestteki gerçek sha256",
    "status": "ok",
    "text_file": "tur_large-sonuc.txt",
    "duration_seconds": null
  }
]
```

Bu yalnızca şema örneğidir, ölçüm değildir. Karşılaştırma:

```sh
python benchmarks/v713/device_compare.py /path/to/corpus/manifest.json /path/to/measurements.json --output /path/to/report.json
```

Dosya ve referans hashleri doğrulanır; araç uygulamanın gerçekten çalıştırıldığını bağımsız olarak ispatlayamaz. CER ve WER NFC + boşluk birleştirme ile, büyük/küçük harf, noktalama ve okuma sırası korunarak hesaplanır. Hatalar ayrı sayılır. Başarıya özel CER/WER ile tamamlanma oranını birlikte değerlendir. Aynı cihaz, profil, ağ ve test kapsamı bulunmadan sıralama yapma. Araç çıktısına OCR metni, dosya yolu veya kişisel belge içeriği kopyalanmaz.
