# TOSPIK PDF – V4.7.7 (uygulama 1.4.14+17)

Önceki çalışan Tospik projesi üzerine eklenen özellikler. Mevcut Tospik tasarımı ve önceki belge köşesi algılama motoru korunmuştur.

## V4.5 – OCR, TXT, PDF/A, PDF ve DOCX oluşturma

- OCR PDF: orijinal sayfa içeriğini korur; metni olmayan seçili sayfalara Latin OCR ile görünmez aranabilir metin katmanı ekler. Mevcut metinli sayfalar atlanır. Sonuçta OCR, mevcut metin ve boş/atlanan satır sayıları görünür.
- TXT: mevcut metin, otomatik OCR veya tüm sayfalara OCR; sayfa aralıkları, isteğe bağlı sayfa başlığı, UTF-8. Latin, Çince, Japonca, Korece ve Devanagari modelleri APK'ya gömülür; model seçimi gerçek OCR motorunu değiştirir. Arapça/Kiril gibi diğer OCR alfabeleri desteklenmez; mevcut metin yine aktarılabilir. OCR PDF Latin ile sınırlıdır. Yeni modeller APK boyutunu artırır.
- PDF/A: sRGB ve XMP ile görsel PDF/A-2b adayı, üç kalite, isteğe bağlı Latin OCR katmanı. Sayfa içeriği rasterleştirilir; sertifikalı uygunluk için harici doğrulayıcı gerekir.
- PDF ve DOCX oluştur: A4/A5/Letter, yatay/dikey, kenarlar, punto, satır aralığı, renk, kalın, hizalama, sayfa numarası; PDF'de metin otomatik sayfalara bölünür ve seçili fotoğraflar aynı dosyaya eklenir. DOCX düzenlenebilir OOXML formatında üretilir.
- Tarayıcının eski OCR düğmesi yeni motorla uyumlu tutuldu. Sabit 200 sayfa sınırı kaldırıldı; cihaz belleği ve depolama pratik sınırdır. OCR doğruluğu belgeye bağlıdır; Android derlemesi ve telefon testi GitHub Actions/cihaz gerektirir. tests/V4.5-CIHAZ-TESTI.md eklendi.

## V4.4 – PDF imzalama, düzenleme, koruma, onarma

- İmza: çizim, şeffaf ve kırpılmış görsel, birden fazla sayfaya farklı konum/boyut, silme ve gerçek PDF önizlemesi. Sertifikalı dijital imza değildir.
- Düzenleme: döndürülmüş sayfalara seçilebilir Türkçe metin ekleme; sınırlı doğrudan metin değiştirme (benzersiz tek parça, gömülmemiş Type 1 yazı tipi, sıfır karakter/kelime aralığı, yeni metin eski alandan geniş değil). Desteklenmeyen yapılarda hata; beyaz maske yok. Genel PDF metin editörü veya güvenli sansür değildir.
- Koruma: AES-256 açılış parolası (aynı kullanıcı/sahip parolası); tekrar parola, parola olmadan açılmadığının kontrolü. Kilit açma: doğru belge sahibi parolasıyla şifresiz yeni kopya. Uygulama içi okuyucu parolalı PDF açamaz; harici okuyucu seçeneği eklenmiştir.
- Onarma: okunabilen PDF verilerini lenient ayrıştırma ile yeniden kaydetme ve sayfa içeriklerini doğrulama. Ağır hasarlı belgeler kurtarılamayabilir.
- Kaynak PDF'ler değiştirilmez; dijital imzalı belgeler reddedilir. Sabit sayfa sınırı yok; cihaz kaynakları pratik sınırdır.
- Java kural testleri ve önceki regresyon testleri; Android derlemesi ve cihaz testi GitHub Actions/telefon gerektirir. tests/V4.4-CIHAZ-TESTI.md örnekleri eklendi.

## V4.3 – Sayfa numarası, filigran, döndürme, kırpma

- Numara: 9 konum, başlangıç, sayfa aralığı, toplam sayfa, yazı boyutu ve renk.
- Metin/resim filigranı: konum, açı, opaklık, boyut, metin rengi, ön/arka katman. Tek satır metin; Türkçe destekli sistem yazı tipi. Şeffaf resim kayıpsız gömülür (çok büyük filigran görseli örneklenebilir).
- Döndür: bütün veya seçili sayfalara 90/180/270 derece. Kırpma: dört görsel kenar yüzdesi, tüm veya belirli sayfalara.
- Önizleme gerçek PDF işlemini seçilen sayfaya uygular; geçici dosya silinir. Büyük belgelerde zaman ve disk alanı gerekir.
- Bu dört araç kaynak sayfaları rasterleştirmez. Kırpma güvenli sansür değildir; gizlenen içerik dosyada kalır. Şifreli ve dijital imzalı belgeler değiştirilmez.
- Java geometri ve önceki regresyon testleri başarılı. Flutter/Android derlemesi ve telefon testi GitHub Actions ile kontrol edilmelidir. tests/V4.3-CIHAZ-TESTI.md ve örnek dosyalar eklendi.

## V4.2 – PDF ayır, sıkıştır, organize et

- Ayırma: aralık, sabit sayfa adedi, her sayfa, seçili sayfaları çıkar/sil ve ölçülen dosya boyutuna göre ayırma.
- Sıkıştırma: üç kalite seviyesi, çoklu dosya, önce/sonra boyutları. PDF metni ve vektörleri rasterleştirilmez; uygun görsellere kayıplı JPEG sıkıştırması uygulanır. Sonuç büyürse orijinal dosyanın kopyası verilir.
- Organize: küçük sayfa önizlemeleri, sürükleyerek sırala, döndür, çoğalt, sil, boş A4 ve başka PDF ekle, geri al.
- Bu araçlar ücretsizdir; sabit 12 sayfa sınırı yoktur. Cihazın belleği ve depolama alanı pratik sınırdır.
- Yeni çıktılar Tospik arşivinde saklanır, kaynak dosyalar değiştirilmez. Şifreli ve dijital imzalı PDF'ler düzenlenmez. Sayfa ayırma/organize işlemi belge seviyesindeki yer imleri, etkileşimli formlar veya iç bağlantıları tam korumayı garanti etmez.
- JVM sayfa planı, tarayıcı, görüntü ve Office testleri çalıştırıldı. Android APK derlemesi ve cihaz testi GitHub Actions ve telefonda yapılmalıdır. Bkz. tests/V4.2-CIHAZ-TESTI.md.
- V4.2 kaynaklarının tamamını birlikte yükleyin; yeni native ve test dosyaları ile workflow birbirine bağlıdır.

## V4.1.1 – Depolama ve uzun PDF → Word güncellemesi

- Dosyalar bölümünde **Dahili depolama** ve **İndirmeler** doğrudan sistem dosya seçicisini açar. Android 8+ için başlangıç konumu istenir; cihaz üreticisinin dosya seçicisi bu konumu değiştirebilir. Seçilen dosyalar Tospik arşivine kopyalanır, orijinallere dokunulmaz. Sistem depolamasının toplam dosya sayısı geniş depolama izni olmadan okunmaz.
- Tospik arşivi: tüm belgeler, işlem gören dosyalar (içe aktarılanlar hariç), favoriler ve geri yüklenebilir çöp kutusu; sayaçlar gerçek kayıtlarla hesaplanır.
- Google Drive, Dropbox, OneDrive, SharePoint: Android dosya seçicisinin desteklediği ve cihazda bağlı olan sağlayıcılardan içe aktarma. Ayrı Tospik OAuth hesabı, doğrudan sunucu bağlantısı ya da arka plan eşitlemesi yoktur. Bulut sağlayıcısı cihazda görünmezse ilgili uygulamadan giriş yapın veya indirin.
- PDF → Word: sabit sayfa limiti kaldırıldı. 80 görüntülü sayfa, 30 metin sayfası ve hata durumunda geçici dosya temizliği 64 MiB JVM heap ile test edildi. Ayrıca 25 sayfalık Word test çıktısı LibreOffice ile PDF’ye dönüştürüldü: 25 sayfa ve her sayfada bir görsel doğrulandı. Bu testler DOCX paketleme ve görüntülü sayfa düzenini doğrular; Android PDF render/OCR ve cihaz davranışı henüz APK üzerinde doğrulanmadı.
- GitHub Actions Office testi artık 64 MiB heap ile çalışır. `tests/fixtures/Tospik-test-25-sayfa.pdf` dosyasını telefonda dönüştürüp ilk ve 25. sayfayı kontrol edin.
- Önceki V4.1'in dosya indeksi ve arşiv depolama biçimi değiştirilmedi. Mevcut Tospik belgeleri uygulama verileri korunarak güncelleme yapılırsa erişilebilir kalır.

## V4.1 – Ortak belge akışı ve PDF birleştirme

Bu sürüm V3.3 tabanından hazırlanmıştır. Kamera, belge algılama, perspektif ve görüntü filtreleme algoritmaları değiştirilmedi. Kayıt işlemi artık sonuçları uygulamanın özel kalıcı belge alanına kopyalar.

- Ana sayfa, aranabilir araçlar ve düzenlenebilir yıldızlı kısayollar.
- Araç tıklanınca sistemin dosya seçicisi doğrudan açılır. Metinden DOCX ve PDF Oluştur metin editörüne gider.
- Birleştirme ekranında çoklu PDF ekleme, sürükleyerek sıralama, çıkarma ve önizleme.
- PDFBox ile sayfa nesnelerini birleştirme: sayfa ölçüsü, gerçek metin ve vektör içeriği korunacak şekilde rasterleştirme kaldırıldı.
- PDF okuyucu: sayfa seçimi, küçük önizlemeler, yakınlaştırma, metin katmanında arama, kaydetme ve paylaşma.
- Dosyalar: içe aktarma, arama, filtre, favoriler, liste/ızgara, uzun basarak seçim, araç uygulama, yeniden adlandırma, geri yüklenebilir çöp kutusu ve onaylı kalıcı silme.
- Arşiv özel uygulama dizininde saklanır. FileProvider sadece ilgili belge alanını mevcut paylaşım kapsamına ekler; R8 kuralları değişmedi.
- PDF → Word dönüşümünde 12 sayfalık yazılımsal sınır kaldırıldı. JPEG kalite ayarı ve sayfa görüntüsünün azami boyutu korunarak her sayfa tek tek DOCX içine yazılır; A4 sayfa ölçüsü ve resim oranı, gereksiz boş sayfa ve şekil bozulması oluşmaması için düzenlendi; işlenen görüntü hemen bellekten bırakılır. Çok büyük belgelerde cihazın boş depolama alanı, işlem süresi ve Word uygulamasının kendi sınırları geçerlidir.
- Bu sürümde mevcut araçlar ücretsiz; önceki örnek premium/abonelik satın alma ekranı kaldırıldı.

**Güncelleme öncesi:** V3.3 uygulama içi geçici belge listesi otomatik taşınmaz, önemli belgeleri dışa kaydedin. V4.1 kaynaklarının tamamını birlikte yükleyin; özellikle yeni FileProvider yolu için workflow değişikliği gerekir.

**Doğrulama:** Mevcut üç JVM regresyon testi geçti. `python tests/check_v41_source.py` kaynak sözleşmesi kontrolüdür. Flutter/Android SDK bu ortamda olmadığı için APK derlemesi ve telefon testi GitHub Actions ve cihazda yapılmalıdır. `tests/V4.1-CIHAZ-TESTI.md` adım adım cihaz kontrolü ve test PDF'lerini açıklar.

## GitHub üzerinden APK oluşturma

1. Mevcut çalışan GitHub projenizin yedeğini alın.
2. ZIP'i açın. İçindeki **memo-main** klasörünün içeriğini GitHub deponuzun ana dizinine aktarın. ZIP'in kendisini yüklemeyin.
3. `.github/workflows/build-apk.yml`, `lib/main.dart`, `pubspec.yaml` ve `native/`, `tests/` klasörlerinin tamamını yeni sürümle değiştirin. **native/srgb.icc dosyasını da yükleyin.**
4. `main` dalına commit edin. **Actions → Build Android APK** bölümüne gidin; gerekirse **Run workflow**.
5. İşlem başarılı olursa **Artifacts → tospik-pdf-apk** bölümünden APK'yı indirin. ZIP'ten `app-release.apk` çıkarın ve Android cihazda deneyin.

Native kaynaklar ayrı şablonlardır. Workflow, Flutter Android projesini oluştururken Java/Kotlin kaynaklarının başına doğru package bildirimi ekler, sRGB profilini asset olarak kopyalar ve CameraX 1.3.4, ML Kit 16.0.1 ve PDFBox Android 2.0.27.0 bağımlılıklarını yerleştirir. Dosyaları tek tek mevcut Android kaynaklarına kopyalamak yerine yukarıdaki workflow kullanılmalıdır.

## Derleme workflow düzeltmesi

GitHub Actions'taki başarısız derlemenin (Update build-apk.yml #148, Build clean APK) herkese açık anotasyonu yalnızca exit code 1 gösterdi. Ayrıntılı log giriş gerektirdiği için orijinal hata satırı doğrulanamadı.

- Flutter'ın geçici örnek `test/widget_test.dart` dosyası ve varsayılan lint yapılandırması, Tospik'in değiştirilmiş pubspec ve uygulama sınıfıyla uyuşmadığından kaldırılır. Tospik Java testleri korunur.
- Dart analiz adımı yalnızca gerçek `lib/` kaynaklarına uygulanır; gerçek kod hataları hâlâ derlemeyi durdurur.
- Android proje hazırlama, bağımlılık yükleme, Dart analizi ve APK oluşturma ayrı GitHub Actions adımlarıdır.
- Eksik kaynak dosyaları açıkça belirtilir. sRGB ICC dosyası eksikse birebir aynı gömülü profil kullanılır.
- Sonraki bir derleme hatasında asıl derleyici satırları job annotations bölümüne yazılır ve `tospik-build-errors` artifact dosyası oluşturulur.
- Önceki tüm kaynakları doğru yüklediysen yalnızca yeni `.github/workflows/build-apk.yml` dosyasını değiştirmen yeterli. APK üretimi ve cihaz testi GitHub Actions'ta yapılmalıdır.

## R8 derleme düzeltmesi

Dart ve Android kaynaklarının derleme adımlarını tamamlayan sonraki GitHub Actions çalışması, `minifyReleaseWithR8` adımında PDFBox-Android 2.0.27.0 kütüphanesinin isteğe bağlı `com.gemalto.jp2.JP2Decoder` ve `com.gemalto.jp2.JP2Encoder` sınıfları eksik olduğu için durdu.

Workflow yalnızca bu iki sınıf için hedefli R8 `-dontwarn` kuralları ekler. R8 kapatılmaz ve diğer eksik sınıf hataları gizlenmez. PDFBox-Android'in isteğe bağlı JPEG2000/JPX kod çözücüsü yüklenmediğinden bazı özel JPEG2000 içeren PDF'lerde görüntü işleme sınırlı kalabilir. Normal JPG/PNG tarama işlevleri bu isteğe bağlı codec'i gerektirmez.

Önceki proje dosyaları doğru yüklüyse sadece `.github/workflows/build-apk.yml` dosyasını değiştir. R8 dahil tam APK derlemesini GitHub Actions'ta doğrula.

## Tarayıcı

- Kamera → sayfa kırpma ve düzenleme → çoklu sayfa listesi.
- **Sayfa ekle** ile tekrar kamera, **Galeri** ile birden çok fotoğraf seçme.
- Sayfaları sürükleyerek sırala, sil veya yeniden düzenle. Tek PDF'ye tüm onaylı sayfalar sırasıyla kaydedilir. Tek sayfada JPG seçeneği korunur.
- Kaydetme iptal edilirse sayfa listesi korunur. Oturumu tamamen terk etmeden önce onay istenir.
- Kamera hızlı çekim yerine kaliteli çekim modunu kullanır. JPEG 100, belgenin ortasına otomatik odaklama ve pozlama, ekrana dokunarak manuel odaklama. Odak sırasında belge oynarsa otomatik çekim bekler; desteklenen cihazda AF kilitlenemezse manuel çekim önerilir.
- Belge, gri, siyah-beyaz ve mono filtrelerinde sınırlı keskinleştirme; orijinal ve fotoğraf filtreleri değişmeden kalır.
- Dışa aktarımda 3600 px'e kadar görüntü ve %97 JPEG korunur. PDF sayfası, görüntüyü bozmadan 842 pt maksimum kenara sığdırır ve JPG'yi doğrudan gömer. PDFBox geçici dosya kullanarak çok sayfalı çıktının bellek yükünü sınırlar.
- Bir ekranın fotoğrafını çekerken ekran piksellerinden yansıyan moiré/desen ve ışık, fiziksel optik bulanıklık gibi faktörler yazıyı etkiler. Yazılım lensin yakalayamadığı ayrıntıyı geri getiremez. Cihazda kâğıt ve ekran ile ayrı ayrı deneyin.

## 1.1.1 – Canlı kenarların fotoğrafta kaybolması düzeltmesi

Paylaşılan son videoda kamera zarfın doğru kenarlarını buluyor; fotoğraf çekilince kayıtlı JPEG'deki bağımsız algılama başarısız olduğu için kırpma ekranı tam fotoğrafı seçiyordu.

- Çekim anında taze canlı dörtgen, ilgili fotoğrafa özel olarak dondurulur; EXIF düzeltilmiş JPEG'in görünüm oranı ile CameraX önizleme oranı kontrol edilir.
- JPEG üzerinde canlı dörtgen çevresindeki dört kenar yerel kontrastla yeniden incelenir. En az üç kenar desteklenmeli; zayıf/katlanmış kenar gereksiz yere genişletilmez.
- Tam görüntü algılama 480 ve gerekirse 320 piksel çözünürlükte renk/nötr parlaklıkla denenir. Uyuşmayan bir masa veya arka plan dikdörtgeni güvenilir canlı dörtgeni ezemez.
- Taze, kararlı canlı geometri, JPEG algılaması yetersiz kaldığında bir **düzenlenebilir öneri** olarak korunur. Kararsız veya odaklamadan önceki geometri ise yalnızca fotoğrafta bağımsız kenar kanıtı varsa kullanılabilir.
- Kırpma ekranı çekimden aktarılan köşelerle hemen açılır; son onay yine kullanıcıdadır. Yeni sayfa önceki sayfanın köşelerini devralmaz.
- Yeni bağımsız Java regresyon testleri: zarf, katlanmış kenar, taze/kararsız/eski çerçeve, farklı görüntü yönü, düz zemin, alakasız dikdörtgen ve algılama başarısızlığı. Son videodan alınan kayıtlı görüntü bölgesi üzerinde eski bağımsız algılama sonuç vermedi, canlı çerçeve destekli yöntem zarf kenarlarını üretti. Bu yerel test ekrana kaydedilmiş görüntüyle yapıldı; gerçek Android kamera testi değildir.

## Yeni araçlar

| Araç | İşlev / kapsam |
|---|---|
| Metinden DOCX | Başlık, paragraflar, boş satırlar, sekmeler ve Türkçe karakterlerle düzenlenebilir Word dosyası. |
| PDF → PowerPoint | Her sayfa bir görsel slayt. İçindeki yazı tek başına düzenlenemez. |
| PDF → Excel | Her PDF sayfasından yeni çalışma sayfası ve metin hücreleri; görsel taramalarda Latin OCR. Karmaşık tablo sütunları ve hizalar kontrol edilmelidir. |
| PowerPoint → PDF | PPTX paketindeki temel metinler ve görseller; bazı grup, grafik, arka plan, animasyon, şablon ve özel şekiller korunmayabilir. |
| Excel → PDF | XLSX hücreleri, önbellekteki formül değerleri ve okunabilir sayfalı tablolar; grafikler/makrolar, biçimlendirme ve formül yeniden hesaplama desteklenmez. |
| PDF'yi düzenle | Normal yöndeki sayfaya yeni metin yerleştirme; mevcut PDF metnini silme veya Word benzeri tam düzenleme değildir. |
| PDF'yi koru / kilidini aç | Parola ile şifrele / yetkili belge sahibi parolası ile korumayı kaldır. |
| PDF organize et | Numara sırasıyla sayfa taşıma ve çıkarma; orijinal belge değişmez. |
| PDF'yi onar | Okunabilen belgeyi yeniden yazar; eksik veya ağır hasarlı içerikleri geri getirmeyi garanti etmez. |
| PDF'yi kırp | Yüzde ile PDF CropBox kenarlarını ayarlar; gizlenen içeriği kalıcı silmez. |
| PDF → PDF/A | Görsel PDF/A-2b adayı; sRGB ICC ve XMP tanımlaması eklenir. Harici PDF/A doğrulaması yapılmadı; resmî arşiv uygunluğu garanti edilmez. |
| JPG'ye / JPG'den dönüştür | Görsel → JPG; JPG → PNG/WebP. En büyük kenar 4096 px'e sınırlanır. |
| Resmi boyutlandır | Hedef piksel ölçüleri, en-boy oranı seçeneği. |

Mevcut OCR PDF aracı artık görsel sayfaya görünmez OCR metin katmanı ekleyerek gerçek aranabilir PDF oluşturmayı hedefler; TXT Dışa Aktar ayrı araçtır. OCR Latin alfabeli metinde çalışır; sonuç tarama kalitesine bağlıdır. PDF oluşturma metni tek sayfada kesmek yerine sayfalar halinde yazar.

## Yerel doğrulama

- Önceki 9 Java belge algılama senaryosu ve yeni CaptureGeometry regresyon testleri geçti.
- Java Office paketleri ve keskinleştirme testleri geçti.
- Oluşturulan DOCX, XLSX ve PPTX örnekleri ayrıca Python python-docx, openpyxl, python-pptx ile açıldı; Türkçe, hücre ve slayt sayısı doğrulandı.
- Workflow YAML, shell, Python ve örnek Android proje dizininde kaynak/asset/dependency yerleşimi doğrulandı.
- **Flutter/Dart/Android SDK ve Android cihaz bu ortamda bulunmadığından tam APK derleme, Android PDFBox işlemleri, optik odak ve gerçek cihaz testi yapılamadı.** GitHub Actions ve telefondaki testler gereklidir.
- PDF/A uygunluğu veraPDF veya başka bağımsız doğrulayıcı ile kontrol edilmelidir.
- Araçlar yerel çalışır. Gelişmiş Office dönüşümleri profesyonel ofis düzen motoru ile aynı değildir. Çok büyük belgelerde bazı yeni dönüştürmeler 200 sayfa/slayt ile, Excel 50.000 hücre ile sınırlıdır.

## İlk cihaz testi

1. Üç ayrı sayfayı kamera ile tara; sırayı 3, 1, 2 yap; tek PDF kaydet; PDF'nin üç sayfasını kontrol et.
2. Aynı belgeyi önceki sürüm ile aynı ışık ve uzaklıktan tara. Belge ve siyah-beyaz filtrelerini, dokunarak odaklama ve otomatik çekimi karşılaştır.
3. Son videodaki zarfı yeniden çek; kırpma adımında dört köşenin zarf üzerinde kaldığını kontrol et. Ardından Türkçe, Almanca, boş satırlar ve uzun metin içeren bir DOCX oluştur; Word veya başka DOCX okuyucu ile aç.
4. JPG/PNG, PPTX/XLSX ve PDF araçlarını küçük örneklerle doğrula; parola kilidi için yalnızca kendi örnek belgeni kullan.
5. OCR PDF'de metin arama ve kopyalama, PDF/A'da harici uygunluk kontrolü yap.

## Tarayıcı Aşama 1 – seri çekim ve belge görüntüsü

- Kamera → kenarları onayla → kamera: her onaylanan sayfa aynı oturumda birikir. Kamera sayfa sayısını ve son sayfa küçük resmini gösterir. **Bitir** toplu belge önizlemesine geçer. Tek sayfa da aynı şekilde kaydedilebilir.
- Otomatik çekim, sonraki sayfayı beklerken aynı kareyi hemen tekrar çekmez. Algılanan sayfa kaybolur veya konumu değişirse yeniden hazırlanır. Gerekirse **Yeni sayfa hazır** ile elle yeniden etkinleştirilebilir; manuel çekim her zaman kullanılabilir.
- Toplu önizlemede yana kaydırarak veya oklarla sayfalar arasında gezinilebilir. Düzenleme ekranında filtre, kontrast, parlaklık, dönüş ve perspektif ayarları vardır. Üstteki liste düğmesi sürükleyerek sıralama ve silme ekranına geçer.
- Galeriden birden fazla fotoğraf seçilebilir. Onaylanan sayfalar tek PDF olarak dışa aktarılır.
- Yeni varsayılan **Temiz renk** filtresi, kâğıdın yerel beyaz noktasını tahmin ederek ışık/gölge farklılıklarını dengeler. **Temiz gri** aynı işlemi gri tonlama ile uygular. Asıl görüntü saklanır; mevcut filtreler kullanılabilir. Küçük filtre önizlemeleri yaklaşık renk matrisleri, büyük önizleme ve PDF ise aynı gerçek yerel düzeltme algoritmasını kullanır.
- Optik kamera netliği ve gerçek cihazdaki performans ayrı bir konudur. Filtre bulanık görüntüden kaybolmuş ayrıntıları geri getiremez. Mevcut CameraX otomatik netleme ve yüksek kalite çekim korunmuştur.
- Ek Android kütüphanesi yok. Önceden çalışan Gradle/R8 ve GitHub Actions YAML dosyası değiştirilmedi.
- Java testleri: belge algılama, capture geometry, Office ve yeni yapay gölgeli kâğıt testi geçmiştir. Flutter/Android SDK bu çalışma ortamında bulunmadığından APK derlemesi ve telefon testi GitHub Actions ve cihaz üzerinden yapılmalıdır.

## V4.6 — Office ve görsel dönüşümleri
- PDF → PPTX: sayfa aralığı, 4:3 / 16:9, görsel slayt çözünürlüğü veya düzenlenebilir metin + isteğe bağlı Latin OCR.
- PDF → XLSX: konum tabanlı yaklaşık tablo çıkarımı, tek/çok çalışma sayfası, sayfa aralığı ve OCR.
- PPTX → PDF: seçili slaytlar, temel renkler ve görseller. XLSX → PDF: A4 yönü, sütun grupları ve yazı boyutu; uzun satırlar sayfalanır.
- Toplu görsel sıkıştırma, JPEG/PNG/WebP dönüşümü, oranlı/düz boyutlandırma; gerçek dosya boyutu özeti.
- Sabit 200 sayfa/slayt engeli kaldırıldı. Office işleme temel metin ve görsellerle sınırlıdır; biçim, grafik ve tablo doğruluğu cihazda kontrol edilmelidir. Görsel kenarı en çok 4096 px; XLSX okuma güvenlik sınırları (50.000 hücre, 256 sütun) sürer. Tüm araçlar ücretsiz.
- Telefon kontrol listesi: tests/V4.6-CIHAZ-TESTI.md.

## V4.7 — Ortak arayüz ve gerçek ayarlar
- Açık, koyu ve sistem temalı özgün Tospik görünümü; nötr yüzeyler, tutarlı butonlar ve kartlar.
- Ayarlar: kalıcı tema, TR/EN/DE dil kataloğu, tarama kalitesi, varsayılan PDF/JPG/PNG çıktı formatı, depolama ölçümü ve önbellek temizliği, gerçek paket sürümü.
- Türkçe/İngilizce/Almanca ortak ekran ve araç adı çeviri altyapısı; tam yerelleştirme V4.8 aşamasındadır. Araç kimlikleri ve kayıt dosyaları değişmez.
- Ortak dosya seçici: uygun Tospik belgeleri, arama, çoklu seçim ve Android sistem dosya seçicisi. Belge seçilmeden araç ayarları açılmaz. Metin oluşturma araçları dosya gerektirmez.
- Sonuç ekranında görünür geri oku, sistem geri davranışı ve kaydedilmemiş çalışma uyarısı; kayıtlı sonuç korunur. Tek sonuç yeniden adlandırılabilir.
- Eski örnek giriş akışı yerine gerçek misafir kullanım bilgisi; hesap/bulut/reklam/abonelik entegrasyonu sonraki aşamalardadır.
- Sürüm: 1.4.8+11. Kontrol listesi: tests/V4.7-CIHAZ-TESTI.md.

## V4.7.2 — Cihaz geri bildirimleri ve düzeltmeler
- Mevcut 31 araç, arşiv, tema, ayarlar ve V4.7.1 geri navigasyonu korunur.
- TR/EN/DE: ortak ekranlara ek olarak tarayıcı, dosyalar, OCR, belge aracı seçenekleri ve çok sayıda durum mesajı yerelleştirilmiştir. Dosya adı, kullanıcı metni ve araç kimliği çevrilmez. Ayrıntılı yerel motor hataları ve bazı metinler henüz kaynak dilde kalabilir.
- Canlı tarama: güvenli erken kenar algılama, daha kısa analiz aralığı ve kararlılık zamanlaması. Taze ve kararlı kenar verisi gerekir; otomatik netleme denetimi devam eder. Gerektiğinde otomatik netleme bir kez yeniden denenir. Kamera ve koyu belge görüntüleme ekranlarında açık renk sistem simgeleri.
- Uzun otomatik çıktı adları yerine tarih/saatli kısa adlar (ör. Merge_20261226_130105.pdf); kullanıcı tarafından belirlenen veya mevcut adlara dokunulmaz.
- Java regresyon testleri yerel olarak geçti. Flutter ve Android SDK olmadığından APK ve gerçek cihaz performansı henüz doğrulanmamıştır. GitHub Actions Flutter testlerini ve APK derlemesini çalıştırır.
- Paket sürümü: 1.4.9+12. Kontrol listesi: tests/V4.7.2-CIHAZ-TESTI.md.

## V4.7.3 — Üst üste belgeler ve arşiv navigasyonu
- Zayıf kenar kontrastı ve yakın parlaklık seviyeleri için ek aday araması; iç kenar görüldüğünde canlı hızlı çıkış ertelenir.
- Tamamlandı ekranından geri dönüş işlem gören dosyalar bölümüne gider.
- Dil sözlükleri ve otomatik çekim zamanlaması değişmedi.
- Paket 1.4.10+13. Çok düşük kontrastlı veya tamamen örtülü kenarlar için manuel kırpma gerekebilir.

## V4.7.4 — Bağımsız kenar araması
- Bağlı kontur yetersizse veya iç sınır bulunursa yönlü Hough çizgileri ile dört bağımsız kenar aranır. Adaylar mevcut dört kenar kontrast kontrolünden geçer.
- Düşük kontrastlı üst üste belge sentetik testi eklendi. Tek belge hızlı yolu korunur.
- Android cihazda hız ve gerçek zarf başarısı henüz doğrulanmadı. Belirsiz sahnelerde manuel kırpma gerekebilir.
- Sürüm 1.4.11+14.

## V4.7.5 — Kararlı canlı tarama
- Üst üste belge algılama (V4.7.4) korunur; aynı aday için iç kenar kontrolünün tekrarı önlenir. Küçük köşe titreşimleri filtrelenir; farklı bir dörtgen iki ardışık kareyle doğrulanmadan çerçeve değişmez.
- Kısa algılama kaybında mevcut çerçeve en fazla 420 ms görsel ipucu olarak kalabilir; bu sırada otomatik çekim yapılamaz. Netleme sonrasında da yeni ve sabit belge kanıtı zorunludur.
- Güvenilir, taze canlı sınır ile fotoğraf sınırı arasında büyük fark varsa fotoğrafın diğer belgeye genişlemesi engellenir; manuel kırpma korunur.
- Çok sayfalı taramada aynı kare tekrar sayılmaz; sayfa değişikliği yeni analiz kareleri ile doğrulanır.
- Paket: 1.4.12+15. Cihaz testi: tests/V4.7.5-CIHAZ-TESTI.md.


## V4.7.6 — Gerçek fotoğraflarla yeniden geliştirilen tarayıcı
- Canlı kare ve kaydedilen fotoğraf artık renk farklarını da değerlendiren aynı temel algılayıcıyı kullanır. Dört kenar bağımsız aday olarak bulunur, her kenarın farklı bölümleri ve uçları doğrulanır. Düşük kontrast, katlanmış kenar ve üst üste belgeler için ek aday/fallback kontrolü bulunur.
- CameraX YUV renk kanalları ve gerçek yön bilgisi algılamaya katılır. Beyaz adres penceresi ve renkli belge dışı arasındaki farkı değerlendirebilir.
- Doğrulanmamış renkli sınır otomatik çekimi başlatamaz; elle çekim ve köşe düzeltme korunur. Canlı ve fotoğraf sınırı uyuşmazsa doğrulanmış canlı sınır korunur. Elle yeniden algılama eski köşe ipucuna bağlı değildir.
- Kullanıcının üç gerçek belge fotoğrafı ve 15 türetilmiş girdiyle yerel karşılaştırma yapılmıştır. Fotoğraflar kişisel veri içerdiğinden pakete dahil edilmemiştir. Ölçümler ve sınırlar: tests/V4.7.6-REAL-PHOTO-RESULTS.md.
- Mevcut 31 araç, dil sistemi, arşiv navigasyonu ve veritabanı biçimi değiştirilmedi. Yeni Android bağımlılığı yok.
- Sürüm 1.4.13+16. Java ve kaynak sözleşmesi testleri workflow'a eklenmiştir. Android/Flutter derlemesi ve fiziksel cihaz kabul testi ayrıca gereklidir.
- Kurulum: ZIP'teki memo-main içeriğini yükleyin; gizli .github/workflows/build-apk.yml dosyasını en son ayrı olarak güncelleyin. Telefon kontrol listesi: tests/V4.7.6-CIHAZ-TESTI.md.

## V4.7.7 — Gerçek sahnelerde tarayıcı düzeltmesi
- Yoğun desenli zeminde düz bir belgeyi tespit etmek için bağımsız kapalı-yüzey doğrulama yolu: bağlı renk bölgesi, dört köşe, alan uyumu, dört kenarda dış yüzey kanıtı ve çevre dokusu. Kadraj kenarına taşan bölge bu hızlı yolu kullanamaz. Düz renkli adres penceresi doğrudan otomatik kabul edilmez.
- Mevcut renkli dört-kenar yöntemi korunur. Her kenarda yerel optik geçişlerin sağlam regresyonuyla köşe hassasiyeti iyileştirilir. Dar kıvrım şeritleri için dört bölümde yeterli kenar kanıtı ve benzer malzeme şartı aranır. Belge içindeki uzak dikdörtgeni seçmek için bu düzeltme kullanılamaz.
- Canlı YUV ve fotoğraf RGB algılama aynı Java yönteminden geçer. Canlı analiz 320 piksel kalır, çekilmiş fotoğrafın analizi daha ayrıntılı 480 piksele yükseltildi; güvenilir canlı sınırla uyuşma kontrolü korunur. V4.7.6 canlı kararlılık, manuel kırpma ve netleme korumaları devam eder. Başka Android bağımlılığı eklenmedi.
- Mevcut 31 araç, dil sistemi, arşiv, navigasyon, veri biçimleri ve Flutter ekranları değiştirilmedi.
- Yeni test sınıfı GitHub workflow'a eklendi. Gerçek fotoğraf karşılaştırması ve sınırlar tests/V4.7.7-REAL-PHOTO-RESULTS.md dosyasında; kişisel fotoğraflar pakette yoktur.
- Sürüm 1.4.14+17. Flutter/Android SDK bu test ortamında bulunmadığından gerçek APK derlemesi ve fiziksel cihaz kontrolü gereklidir.

## Tospik PDF V4.8 (1.4.16+19)

- V4.7.7'nin canlı belge algılayıcısı, köşe seçimi ve takip sınıfları korunmuştur.
- PDF düzenleme ve imzalama: dosya seçildikten sonra sayfa merkezli çalışma alanı. Metin, resim ve el yazısı imza ekle; sürükle, boyutlandır, seç, renk değiştir, kaldır ve geri al. Birden çok sayfadaki değişiklikler tek PDF'ye yazılır. Çıktı önizlemesi gerçek PDF üzerinden oluşturulur. Kaynak dosya değişmez.
- Metin değiştirme mevcut PDF motorunun güvenli sınırlarına tabidir: desteklenen benzersiz metin parçası. Taranmış metni doğrudan değiştirme veya genel PDF metin akışı düzenleme değildir.
- Dosya tabanlı araçlarda belge ve işlem ayarları ayrıdır. Tek PDF/resim için büyük sayfa önizleme; çoklu dosyada mevcut sıralama/küçük önizlemeler korunur. PDF Oluştur'da yazma/biçim ayarları ayrıdır. PDF kırpmada sürüklenebilir köşe tutamaçları, döndürmede görsel önizleme; diğer V4.3 araçlarında kaynak/gerçek çıktı önizlemesi üsttedir.
- PDF → Word iki mevcut native modunu sunar: sayfa görseli veya OCR ile düzenlenebilir metin. OCR modu birebir özgün düzen garantilemez.
- Tarayıcı belge filtrelerinde yerel koyu çizgiler belirginleştirilir; fotoğraf/orijinal filtrelerine yeni mürekkep algoritması uygulanmaz. Yüksek çözünürlükte bellek sınırı korunarak aşırı küçültme azaltılmıştır.
- 31 araç kimliği ve arşiv/geri davranışı korunur. Her araç için tamamen bağımsız yeni motor yazılmamıştır.

### Kurulum
ZIP içindeki memo-main klasörünün **içeriğini** GitHub depo köküne yükleyin. Önce pubspec.yaml, lib/, native/, tests/ ve README.md; en son .github/workflows/build-apk.yml. Ayrı workflow dosyasıyla aynı içeriktir; GitHub'da adı build-apk.yml olmalıdır. Önceki sürüm yedeğini saklayın.

### Doğrulama
Yerelde Java regresyonları, kaynak kontratları ve workflow YAML yapısı kontrol edildi. Flutter SDK / Android SDK mevcut olmadığından Dart analiz, Flutter widget testleri, APK derlemesi ve fiziksel cihaz doğrulaması burada çalıştırılmamıştır. Bunlar GitHub Actions ve cihaz testiyle tamamlanmalıdır. Kullanıcının özel belgeleri pakete kopyalanmamıştır.

## Tospik PDF V4.9 (1.4.17+20) — V4.8 üzerine artımlı güncelleme

- Önceki V4.8 kaynak tabanı ve 31 araç kimliği korunur. Kamera kenar algılama, arşiv ve geri dönüş algoritmaları değiştirilmedi.
- Tarayıcı: gerçek önizleme/çıktı için ortak, yerel aydınlatma farkını dikkate alan beş belge filtresi (Temiz renk, Temiz gri, Belge, Siyah-beyaz, Mono). Orijinal ve Fotoğraf filtreleri korunur. Seçili filtre küçük önizlemesi gerçek işlenmiş görüntüyü kullanır; seçilmemiş filtrelerin küçük önizlemeleri yaklaşık renk matrisidir.
- PDF düzenle: metin, resim ve imza dokunma/sürükleme, boyutlandırma, 360° dönme, geri al/yinele, yakınlaştırma modu. OCR satırına dokunarak görsel metin değişimi (Latin OCR). Gerçek PDF içeriği için önceki sınırlı doğrudan değiştirme seçeneği daha fazla menüsünde kalır.
- ÖNEMLİ: OCR satırı değiştirme bir görsel örtmedir; eski içerik PDF’de kalabilir. Güvenli sansür değildir. Keyfi PDF fontları ve metin akışı birebir düzenleme garantisi yoktur.
- PDF Birleştir: en az iki belge seçildikten sonra sayfa sırası görsel olarak düzenlenebilir; sayfa döndürme ve sürükleyerek sıralama uygulanır. Orijinal belgeler değiştirilmez.
- PDF Ayır: dosya seçildiğinde daha büyük görsel sayfa seçim ekranı; gelişmiş bölme yöntemleri ayarlarda korunur.
- Kırpma: tam ekran sürüklenebilir köşeler; hassas kenar değerleri açılır panel. Filigran ve sayfa numarası: belgeye dokunarak/sürükleyerek konum belirleme ve gerçek çıktı önizlemesi.
- PDF Oluştur: daha geniş yazma alanı; eski seçenekler korunur. Yeni arayüz etiketleri Türkçe, İngilizce ve Almanca sözlüğüne eklendi.
- 31 aracın tamamı yeniden yazılmadı; bu güncelleme en önemli belge işlemlerine odaklanır.

### Yol haritası (değişmedi)
- V4.9: belge üzerinde kullanım, tasarım, dil, gece modu ve gezinme; cihaz kabul testi.
- V5.0: performans, güvenlik, belge bütünlüğü ve 31 aracın uçtan uca doğrulaması.
- V5.1: reklam, Premium ve Google Play mağaza hazırlıkları.
- V6.0: iOS uyumluluğu, App Store ve platform kabul testleri.

Onaylanmış son sürüm yeni geliştirmelerin kaynak tabanı olur. V4.9 cihazda kabul edilene kadar V4.8 yedeğini saklayın. Kurulum sırası: pubspec.yaml → lib/ → native/ → tests/ → README.md → .github/workflows/build-apk.yml (en son).

### V4.9 doğrulaması
Yerel Java hedefli regresyonları, kaynak kontratları ve paket/workflow bütünlüğü kontrol edilmiştir. Flutter/Android SDK bulunmadığından gerçek APK derlemesi ve widget testleri GitHub Actions üzerinde, kamera ve gerçek PDF çıktı doğrulaması telefonda yapılmalıdır. Cihazda hatasız çalışma garantisi verilmez. Özel kullanıcı belge fotoğrafları pakete dahil edilmemiştir.


## V5.0 — belge çalışma alanı ve bütünlük
- Onaylanan V4.9 düzeltme 2 temel alınmıştır. Tarayıcı tespit, filtre ve görüntü işleme sınıfları değiştirilmemiştir.
- Metin, resim ve imza nesnelerinin üzerinde sürüklenebilir döndürme ve boyutlandırma tutamaçları eklenmiştir. Geri al/yinele korunur.
- OCR seçiminde özgün PDF metnini değiştirme seçeneği gerçek PDF çıktısıyla önizlenir. Bu yöntem yalnızca desteklenen özgün metin parçalarında çalışır; taranmış metin için görsel alternatif özgün yazı tipini garanti etmez ve eski içerik kalabilir.
- Ayrıntılı OCR, isteğe bağlı olarak örtüşen dört bölgeyi tarar; işlem cihazda yapılır, yinelenen satırlar ayıklanır.
- Filigran ve sayfa numarası için yaklaşık canlı önizleme. Gerçek PDF önizlemesi kayıt öncesi doğrulama için kullanılmalıdır.
- Arşive kopyalama SHA-256 ve dosya boyutu doğrulaması yapar, başarısız kopyayı temizler ve mevcut dosyanın üzerine yazmaz.
- 31 araç kimliği korunmuştur. Cihaz test listesi: tests/V5.0-CIHAZ-TESTI.md.
- Yeni Java kuralları ve kaynak sözleşmesi testleri yerelde geçmiştir. Flutter/Android APK derlemesi ve fiziksel cihaz testleri GitHub Actions/telefon aşamasında yapılmalıdır.

## V5.1
Reklam ve Premium test altyapısı: V5.1-YAYIN-HAZIRLIGI.md dosyasına bakın. Gerçek ödeme kapalı, reklamlar Google test kimlikleriyle ve UMP kontrolünden sonra yalnızca ana sayfada.

## V5.2 — Profesyonel dosya yönetimi
- Ana sayfada son belgelerin küçük görselleri; PDF ve resim önizlemeleri, liste/ızgara görünümü.
- Tospik arşivinde klasör oluşturma, tekli/toplu taşıma, güvenli klasör kaldırma. Fiziksel belgeler taşınmaz veya silinmez.
- Tarihe, ada ve boyuta göre sıralama; seçimler ve klasörler mevcut yerel dosya indeksinde saklanır.
- Araçlara ait liste/ızgara görünümü, dosya seçicide klasör filtresi ve çoklu seçimin görünür özeti.
- PDF ayırmada önce yöntem seçimi ve gerektiğinde görsel sayfa seçimi.
- V5.1.1 çalışan native tarayıcı, belge editörü, reklam ve bağımlılık zinciri korunur.
- Ayrıntılar: V5.2-GUNCELLEME.md.

## V5.3 — Belge üzerinde çalışma
- Kalem, yarı saydam vurgulama ve dikdörtgen; kelime/satır OCR seçimi.
- Ana sayfada seçilen indirmeler, açılan ve işlenen dosyalar; sayfa sıralama ızgarası.
- Ayrıntılar: V5.3-GUNCELLEME.md.

## V5.4 — Belge keşfi ve kullanım
- İzinli cihaz dosyaları ve bağlı klasörler otomatik listelenir; sistem dosya seçicisi üzerinden bulut kaynakları.
- Üç dilde 15 sayfa kullanım kılavuzu, not ve kontrol listesi şablonları; kalem renk/kalınlık, ızgara sürükle-bırak.
- Ayrıntılar: V5.4-GUNCELLEME.md.

## V5.5 — Otomatik belge erişimi ve editör
- İsteğe bağlı Android geniş dosya erişimi ve gerçek PDF/resim önizlemeleri.
- Üç dilde özgün kılavuz ve deneme belgesi; 31 işlev dizini.
- Nesne silgisi, sayfa temizleme ve geri alınabilir tüm değişiklikleri sıfırlama.
- Ayrıntılar: V5.5-GUNCELLEME.md.

## V5.9.3
Yeni sürüm kurulumu ve cihaz test listesi: [V5.9.3-GUNCELLEME.md](V5.9.3-GUNCELLEME.md).

## V5.9.4
Tarayıcı, Premium plan paneli ve rehber güncellemesi: [V5.9.4-GUNCELLEME.md](V5.9.4-GUNCELLEME.md).

## V5.9.5
Tarayıcı hızlandırma, tek dosya şeridi, çift yönlü Premium animasyonları ve ayrı kılavuzlar: [V5.9.5-GUNCELLEME.md](V5.9.5-GUNCELLEME.md).

## V5.9.6
Tarayıcı köşe iyileştirmeleri, özgün görseller ve yeni rehberler: [V5.9.6-GUNCELLEME.md](V5.9.6-GUNCELLEME.md).

## V5.9.7
64 özgün görsel, hareketli tanıtım alanları, yeni marka görseli, üst üste belge algılama ve PDF okuyucu önbelleği: [V5.9.7-GUNCELLEME.md](V5.9.7-GUNCELLEME.md).

## V5.9.8
Manuel tarama kilidi, yüzey/kenar adayları, yerleşik PDF metni ve bağımsız görsel hareketi, daha büyük Android başlatıcı simgesi, yeşil tasarım, bulut marka simgeleri ve sade hesap/dosya düzeni: [V5.9.8-GUNCELLEME.md](V5.9.8-GUNCELLEME.md).

## V5.9.9
Hareketli açılış, ortak Premium kartı, Metin Düzenle ve Logo Stüdyosu, tarayıcı odak/kalite geliştirmesi: [V5.9.9-GUNCELLEME.md](V5.9.9-GUNCELLEME.md).
