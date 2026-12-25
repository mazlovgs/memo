# Tospik PDF – Tarayıcı güncellemesi

Bu proje, paylaşılan `memo-main` Flutter/Android projesinin tarayıcı bölümü güncellenmiş kopyasıdır. Mevcut PDF/dönüştürme araçlarının kodları korunmuştur.

## GitHub üzerinden APK oluşturma

1. Mevcut GitHub projenizin yedeğini alın.
2. ZIP'i açın. İçindeki `memo-main` klasörünün **içeriğini** GitHub deponuzun ana dizinine aktarın. ZIP dosyasının kendisini yüklemeyin.
3. `.github/workflows/build-apk.yml` ve `lib/main.dart` dosyalarını yenileriyle değiştirin. Yeni `native/` ve `tests/` klasörlerini de eksiksiz yükleyin. `pubspec.yaml` değişmedi.
4. Değişiklikleri `main` dalına commit edin. GitHub **Actions → Build Android APK** bölümüne gidin. Derleme otomatik başlar; gerekirse **Run workflow** ile başlatın.
5. İşlem başarılı olursa ilgili çalışmanın **Artifacts → tospik-pdf-apk** bölümünden APK paketini indirin. ZIP'ten `app-release.apk` dosyasını çıkarın ve Android cihazda deneyin.

Native kaynaklar artık YAML içindeki uzun metin yerine ayrı dosyalarda. Workflow geçici Flutter Android projesini oluştururken Java ve Kotlin kaynaklarına doğru Android package bildirimini ekler ve CameraX/ML Kit bağımlılıklarını yerleştirir. `native/MainActivity.kt` ve `native/DocumentDetector.java` tek başlarına mevcut kaynakların üzerine kopyalanacak Android proje dosyaları değil; workflow'un kullandığı şablonlardır.

## Tarayıcı değişiklikleri

- Kamera, analiz ve fotoğraf kaydı bir CameraX ViewPort üzerinden aynı görüş alanını kullanır. Döndürme ve cropRect koordinatları hesaba katılır.
- Belge algılama, sabit bir beyazlık eşiği ve OCR koşulu yerine çok eşikli kenar/kontrast ve bölge geometrisi kullanır. Renkli yüzeylerde nötr kâğıt ayrımı da denenir. OpenCV eklenmedi; motor bağımsız Java ile yazıldı.
- Otomatik çekim, arka arkaya tutarlı/geometrik olarak kararlı çerçeveler ve güncel kamera durumu gerektirir. Elle çekim seçeneği korunur.
- Kaydedilmiş fotoğrafın köşeleri yeniden algılanır. Fotoğraf yönü düzeltilir. Başarısız algılama sahte bir belge seçimi üretmez; tam çerçeve üzerinden elle ayar yapılabilir.
- El ile köşe/kenar taşımada dışbükey ve geçerli bir dörtgen korunur; Tam kenarlık seçimi düzenlenebilir.
- Perspektif düzeltme varsayılan olarak açık; kapatıldığında seçimin dikdörtgen sınırları kullanılır. Fotoğrafın boyut oranı korunur.
- Filtreleme/döndürme/kırpma ana önizleme ve dışa aktarma için aynı native işlemleri kullanır. Hızlı ardışık düzenlemelerde son istek uygulanır.
- Galeriden alınan fotoğraf yönü normalize edilir ve kırpma iptalinde kamera kendiliğinden açılmaz.
- Orijinal filtre başlangıç değerleri nötr kontrast/parlaklıktadır. Küçük filtre örnekleri orijinal kırpılmış görsel üzerinden hazırlanır.
- APK üretiminden önce bağımsız belge algılama testleri çalıştırılır.

## Yerel doğrulama durumu

- Java belge algılama testi: geçti (9 senaryo: beyaz belge, açık zemin, koyu kart, güçlü perspektif, büyük belge, dokulu zemin, kadraja sığmayan belge, düz sahne ve yuvarlak sahne reddi).
- Paylaşılan ekran kaydından alınan, eski uygulamanın algılama maskesi görünmeyen iki kamera karesinde renk destekli belge algılama denendi; dört köşe belge yüzeyini takip etti. Ekran kaydı gerçek kamera sensörü girdisinin aynısı değildir.
- GitHub Actions YAML, gömülü Python ve shell sözdizimi; örnek Android proje yapısına kaynak yerleştirme ve manifest/bağımlılık ekleme: doğrulandı.
- Bu ortamda Flutter, Dart, Android SDK ve cihaz bulunmadığından tam APK derlemesi ve Android cihaz testi yapılmadı. GitHub Actions derlemesi ve gerçek cihaz üzerindeki kamera davranışı doğrulanmalıdır. Geometrik algılama başka dikdörtgen nesneleri belge sanabilir; çok düşük kontrast veya kadraj dışı belgelerde manuel kırpma kullanılmalıdır.

## Cihazda kontrol listesi

- Açık ve koyu masa üzerinde beyaz kâğıt, boş kâğıt, makbuz ve renkli belge.
- Kamerayı oynatınca otomatik çekimin beklemesi; sabit tutunca çekmesi; manuel çekim ve flaş.
- Dört köşe/kenarın elle ayarlanması, Tam kenarlık, yeniden algılama.
- Perspektif açık/kapalı, filtre değişiklikleri, 90 derece döndürme.
- Galeriden döndürülmüş fotoğraf; iptal edildiğinde kamera yeniden açılmamalı.
- PDF ve JPG çıktılarının önizlemeyle uyumu, diğer PDF araçlarının kontrolü.
