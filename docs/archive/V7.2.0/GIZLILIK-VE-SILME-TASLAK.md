# Gizlilik, hesap silme ve veri güvenliği — doldurulacak yayın taslağı

Bu metin yayına hazır hukuki belge değildir. Gerçek işletmeci ve dağıtım yapılandırması ile doğrulanmadan yayınlanmamalıdır. Uygulama içindeki mevcut taslak yerinde kalmıştır; dış politika ve hesap silme linkleri GitHub Variables ile eklenebilir.

## Politika için doğrulanacak bilgiler

- Veri sorumlusu: [resmi işletmeci adı, adresi, iletişim]. Yürürlük tarihi: [tarih]. Politika URL'si: [kamuya açık HTTPS URL].
- Yerel belgeler: tarama, OCR, dönüştürme ve düzenleme cihazda yapılır. Dosya seçimi, önizleme, yerel kopya, arşiv ve çöp kutusu işleyişini açıklayın. Kullanıcı bulut yükleme veya paylaşma seçerse ilgili dosya sağlayıcıya/hedefe gider.
- Hesap: Firebase Authentication kullanıldığında e-posta, profil adı, hesap kimliği ve kimlik doğrulama verileri işlenir. Profil fotoğrafı yerel güvenli saklama kullanır. Sağlayıcıyla giriş yapılırsa Google/Facebook ve yapılandırılmış hesap hizmetinin gerçek veri akışı belirtilir.
- Bulut: doğrudan bağlantı etkinse Drive, Dropbox, OneDrive ve SharePoint sağlayıcı izinleri, dosya/hesap bilgileri ve kapasite bilgileri işlenebilir. Token saklama, bağlantı kaldırma ve sağlayıcı tarafında erişim iptalini açıkla.
- Satın alma: Google Play ödeme ve aboneliği yönetir; doğrulama hizmeti satın alma tokenı, ürün kimliği, hesap kimliği ve abonelik durumunu işler. Sunucudaki token hash/sahiplik kayıtlarının saklama süresi, iade ve fraud önleme gerekçesini kesinleştir. Kart bilgisi uygulamaya alınmaz.
- Reklam: AdMob/UMP etkinse reklam/cihaz tanımlayıcıları, IP, tanılama, etkileşim ve izin tercihleri Google SDK tarafından işlenebilir. Gerçek SDK toplama/paylaşma davranışını Google'ın güncel beyanı ve kendi yapılandırmanızla kontrol edin. Belge içeriği reklam SDK'sına aktarılmamalıdır.
- Kullanıcı hakları, hukuki dayanak, saklama süresi, uluslararası veri aktarımı, alıcılar, güvenlik, şikâyet ve iletişim kanalları: [işletmeci tarafından doğrulanacak].

## Hesap silme

Uygulamada Hesabım > Hesabı sil akışı mevcut Firebase hesabını ve yerel hesap/profil bilgilerini silmeyi amaçlar; ağ/yeniden doğrulama gerekebilir. Bu, Google Play aboneliğini veya cihaz belgelerini otomatik silmez. Backend etkinse eşlik eden Firestore sahiplik ve cihaz eşleştirme verileri de kullanıcı talebine göre silinmeli veya yasal olarak gerekçelendirilen asgari kayıtlar belirli süre tutulmalıdır. Bu operasyon henüz otomatikleştirilmiş/doğrulanmış değildir. Google Play için uygulama dışından erişilen bir hesap silme talep sayfası yayınlanmalı ve gerçek talep işleme mekanizması test edilmelidir.

Örnek kamuya açık sayfa başlığı: TospikPDF hesabınızı ve ilişkili verilerinizi silme.

Talep yolu: [işletmecinin doğrulamalı web formu veya işleyen iletişim kanalı]. Kullanıcıdan parola, kart bilgisi veya satın alma tokenı istenmemeli. Hesap sahipliği güvenli yöntemle doğrulanmalı. Talebi kimin, hangi sürede, hangi kayıtları silerek sonuçlandıracağı belgelenmelidir. Aboneliğini iptal etmek isteyen kullanıcıya https://play.google.com/store/account/subscriptions adresi gösterilmeli; hesap silme işlemi abonelik iptali değildir. İstisnai saklama ve silme süresi [gerçek politikaya göre].

## Play Console Data safety çalışma kontrolü

Bu bir doldurulmuş Data safety formu değildir. Firebase Authentication, varsa Firestore/hesap backend, Google Play Billing, AdMob/UMP, Facebook ve bulut SDK'ları için gerçek ağ akışını ve Google veri türlerini inceleyin. Kişisel bilgiler (e-posta, ad, kullanıcı kimliği), satın alma geçmişi, cihaz/reklam kimlikleri, etkileşim, tanılama, IP ve bulut dosya verileri için toplanma/paylaşma, amaç, isteğe bağlılık, şifreleme ve silme beyanını tek tek doğrulayın. Yerel OCR dosyalarının cihaz dışında gönderilmediği senaryoları bulut yükleme ve kullanıcı paylaşımından ayırın. Formu gerçek release yapılandırmasına göre tamamlayın.
