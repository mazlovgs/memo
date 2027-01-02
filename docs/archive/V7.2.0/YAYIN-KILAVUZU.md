# TospikPDF V7.2.0 — Ticari yayın adayı

Taban: V7.1.9.8 + CI-HOTFIX + DOWNLOAD-HOTFIX. Paket: `com.tospik.app`. Sürüm: `1.4.109+112` (görünen sürüm V7.2.0). Dönüşüm motorları ve 42 araç değişmedi. Bu patch, Google Play'de yayınlandığı veya ücret tahsil ettiği anlamına gelmez.

## 1. İlk test APK'sı

Patch'i `memo` repo köküne aç, dosyaları üzerine yaz, commit/push yap. Mevcut Firebase ve imzalama ayarlarını koru. İlk build için `TOSPIK_RELEASE_BUILD`, `TOSPIK_ADMOB_LIVE` ve `TOSPIK_BILLING_ENABLED` boş veya `false` kalsın. Uygulama yalnızca örnek AdMob kimliğiyle test reklamı gösterir; gerçek satın alma kapalıdır. Geçici Premium görünüm testi gerçek hak vermez; üretim derlemesinde kaldırılır. UMP izin vermezse reklam yüklenmez.

Hızlı test: ana ekran, Premium sayfası ve 4,99/29,99 EUR önerileri; görünüm testini aç/kapat; hesap, doğrulama, çıkış; gizlilik ekranı; birkaç dönüşüm ve PDF önizleme. V7.1.9.8 performans ve TIFF düzeltmeleri korunmalı. Örnek reklamların görünmesi AdMob hesabının onaylandığı anlamına gelmez.

## 2. Önerilen başlangıç paketi — işletmeci onayı gerekli

- Ücretsiz: mevcut 42 yerel araç, OCR, PDF/Word/Excel/PPT, tarama, dosya yönetimi. Yalnız ana ekranda banner (gerçek reklam etkinleştirilmişse).
- Premium: reklam kaldırma, desteklenen bulut sağlayıcılarına doğrudan hesap erişimi ve doğrulanmış Premium rozeti. Mevcut yetkilendirme akışı korunur; sağlayıcı hesabı ve gerekli izinler ayrıca gerekir. Android sistem dosya seçici temel işlevlerden ayrılmaz.
- Aylık öneri: 4,99 EUR. Yıllık öneri: 29,99 EUR. Bunlar bağlayıcı fiyat değildir; fiyatları ülke/para birimine göre Play Console belirler. Eski 1,49/14,99 EUR test fiyatları değiştirildi. Ömür boyu üyelik, deneme süresi, günlük OCR/dönüşüm limiti veya yeni ücretli araç kilidi eklenmedi.

## 3. Play Console ürünleri ve doğrulama

1. https://play.google.com/console/ adresinde doğru geliştirici hesabında TospikPDF uygulamasını oluştur. Paket kimliğini değiştirme (`com.tospik.app`), mevcut kalıcı yükleme anahtarını sakla. Mağaza kaydı için gereken erişimleri, geliştirici kimliği ve ödeme profilini doğrula.
2. Para kazanma > abonelikler bölümünde iki ürün: `tospik_premium_monthly` (aylık) ve `tospik_premium_yearly` (yıllık). Her ürüne yalnız bir normal otomatik yenilenen temel plan aç. İlk testte deneme/indirim/çoklu temel plan oluşturma; istemci belirsiz çoklu teklifleri satıştan çıkarır. Fiyatı Play Console'da gir; uygulama yerelleştirilmiş gerçek fiyatı mağazadan okur.
3. Mevcut `backend_v58/` hesabı ve Play doğrulama hizmetini HTTPS üzerinden dağıt. `backend_v58/README.md` gereksinimlerine uy; Node.js 22+, Firebase Admin/Firestore, `PLAY_PACKAGE_NAME=com.tospik.app`, Android Publisher API ve gerekli Play Console yetkileri. Hizmet hesabı anahtarını APK'ya veya repoya koyma. `TOSPIK_ACCOUNT_API` olarak gerçek HTTPS kök URL'yi kullan. Sunucu erişimini ve sahiplik doğrulamasını test et.
4. Fiyatı, ödeme onayını, bekleyen ödemeyi, satın alma doğrulamasını, geri yüklemeyi, iptal/sona erme/iade, başka hesaba geçiş, ağ kesintisi ve yeniden yüklemeyi Play lisans test kullanıcılarıyla doğrula. Aboneliğin aktifken ikinci ayrı aboneliğe geçişini engelleyen kontrol var; plan değiştirme/upgrade akışı bu sürümde yok. Google Play lisans testleri geçmeden gerçek satın alma açma. Uygulama yalnız doğrulanan token/hesap için geçici hak tanır; hak cihaz tercihlerinde saklanmaz ve en çok 24 saatlik yeniden doğrulama penceresine tabidir. Satın alma onayı istemcide doğrulamadan sonra yapılır; başarısız olursa geri yükleme ile yeniden denenmelidir. Sunucu tarafı RTDN, sürekli revokasyon, üretim abuse kontrolleri ve saklama prosedürü ayrıca işletim gerektirir.

## 4. AdMob

- https://admob.google.com/ hesabından Android uygulaması oluştur, doğru paketle ilişkilendir. Banner reklam birimi oluştur. Uygulama kimliği `ca-app-pub-…~…`, reklam birimi `ca-app-pub-…/…`; birbirlerinin yerine kullanılmaz.
- Privacy & messaging bölümünde gerekli bölgeler için UMP mesajlarını oluştur ve yayınla; gizlilik tercihlerini değiştirme girişini test et. Kullanıcı rızası/yasal uygunluk için ayrıca inceleme yap. SDK `canRequestAds` onayı olmadan banner isteği atmaz. Premium görünümünde ve gerçek Premium'da banner kapalıdır. Araç ekranlarında, dönüşüm sırasında, açılışta veya tam ekran reklam yok.
- Gerçek reklama geçmeden test cihazlarını AdMob üzerinden işaretle; kendi canlı reklamlarına tıklama. AdMob hesabı, uygulama doğrulaması, mağaza bağlantısı ve app-ads.txt sürecini kontrol et. Geliştirici sitesinde `/app-ads.txt` yayımlanacaksa AdMob'un verdiği **gerçek** satırı aynen kullan; bu pakette sahte yayıncı kimliği yoktur.

## 5. GitHub ayarları (Settings > Secrets and variables > Actions > Variables)

| Variable | İlk test | Yayın adayı |
|---|---|---|
| `TOSPIK_RELEASE_BUILD` | false | true |
| `TOSPIK_ADMOB_LIVE` | false | true yalnız gerçek AdMob yapılandırması ve testler sonrası |
| `TOSPIK_ADMOB_APP_ID` | boş | gerçek app ID |
| `TOSPIK_ADMOB_BANNER_ID` | boş | gerçek banner ID |
| `TOSPIK_BILLING_ENABLED` | false | true yalnız doğrulama servisi + Play testleri için kontrollü biçimde |
| `TOSPIK_ACCOUNT_API` | mevcut/boş | gerçek HTTPS doğrulama hizmeti |
| `TOSPIK_PRIVACY_URL` | boş | doğrulanmış kamuya açık HTTPS gizlilik politikası |
| `TOSPIK_ACCOUNT_DELETE_URL` | boş | doğrulanmış kamuya açık HTTPS hesap silme talep sayfası |
| `TOSPIK_ALL_FILES_APPROVED` | mevcut | yalnız Play tarafından onay varsa true; yoksa false |

Mevcut `TOSPIK_FIREBASE_CONFIG`, `TOSPIK_KEYSTORE_BASE64` ve `TOSPIK_KEYSTORE_PASSWORD` Secrets ayarlarını koru. Özel anahtarlar, servis hesabı JSON'u ve parolalar GitHub Variables veya kaynak dosyalarında bulunmamalı. Canlı reklam ve ödeme ayrı bayraklarla yönetilir. Release flag false iken gerçek reklam/ödeme çalışmaz. Release true iken reklam flag false ise reklam isteği gönderilmez; örnek manifest kimliği SDK başlatma gereksinimini karşılamak için kalır. Gerçek reklam bayrağı true iken eşleşmeyen, boş veya örnek kimlik build'i durdurur. Gerçek ödeme flag true iken doğrulama URL'si zorunludur. Kamuya açık linkler eksikse iç test mümkündür ancak herkese açık yayın hazır sayılmaz.

## 6. AAB ve yayın kontrolü

- GitHub Actions > Build Android APK > Run workflow; `TOSPIK_RELEASE_BUILD=true` olduğunda manuel çalışma mevcut anahtarla imzalı `tospik-pdf-play-aab` çıktısını oluşturur. `app-release.aab` Play Console'a elle yüklenir. Push yalnız test APK'sı oluşturabilir; otomatik mağaza yayını yoktur.
- Bu sürüm Play Billing 8 kullanan `in_app_purchase_android 0.5.0` ve `in_app_purchase 3.3.0` bağımlılıklarına geçer. CI'da çözümleme ve gerçek derleme doğrulanmalı. Hedef/compile SDK 36 veya Flutter'ın daha yüksek varsayılanı kullanılır.
- AAB'deki tüm 64 bit `.so` dosyalarının ELF PT_LOAD hizalaması için yeni denetim var; bir kütüphane uyumsuzsa AAB yayın adayı kabul edilmez. Bu yalnız ELF kontrolüdür. Google Play Console, bundletool `dump config` ile PAGE_ALIGNMENT_16K, Play tarafından üretilen APK'lar ve gerçek 16 KB cihaz/emülatör testi ayrıca gerekir. Önceki TIFF NDK hizalama kontrolü korunur.
- Mağaza açıklaması, gerçek ekran görüntüleri, 512×512 simge, 1024×500 tanıtım görseli, içerik derecelendirmesi, reklam beyanı, hedef kitle, veri güvenliği, uygulama erişimi (giriş gerekiyorsa inceleme hesabı/yönergesi), hesap silme URL'si, destek, gizlilik politikası ve istenen izin beyanları tamamlanmalı. Uygulama erişim ve depolama izinlerini gerçek build üzerinden doğrula. Pazarlama görsellerinde yapay dönüşüm sonucu kullanma.
- Kişisel geliştirici hesabı 13 Kasım 2023 sonrası oluşturulduysa Google Play'in mevcut şartı en az 12 katılımcının 14 gün kesintisiz kapalı teste katılması ve ardından üretim erişimi başvurusudur. Hesabın türünü ve Play Console'daki kendi şartlarını kontrol et.
- Ödeme, reklam, gizlilik ve hesap silme gerçek ortamda doğrulanmadan üretim yayını yapma. Ücretli özelliklerin ülke bazlı fiyatını, KDV/vergiyi ve tüketici koşullarını işletmeci olarak kesinleştir. Bu doküman yasal onay değildir.

Resmi kaynaklar (02.01.2027 kontrolü):
- https://developer.android.com/google/play/billing/deprecation-faq
- https://developer.android.com/google/play/billing/security
- https://support.google.com/googleplay/android-developer/answer/11926878
- https://developer.android.com/guide/practices/page-sizes
- https://developers.google.com/admob/flutter/privacy
- https://developers.google.com/admob/flutter/test-ads
- https://support.google.com/googleplay/android-developer/answer/14151465
- https://support.google.com/googleplay/android-developer/answer/13327111
