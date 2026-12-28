import 'dart:async';
import 'showcase_v592.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

// These are Google's dedicated sample IDs, never revenue-generating units.
const testBannerIdV51 = 'ca-app-pub-3940256099942544/6300978111';
const premiumProductIdsV51 = {'tospik_premium_monthly', 'tospik_premium_yearly'};

// Implement using an authenticated backend that verifies Play purchase tokens,
// expiration, revocations and account ownership. No verifier is shipped in V5.1.
typedef VerifyPurchaseV51 = Future<DateTime?> Function(PurchaseDetails purchase);

class CommerceV51 extends ChangeNotifier {
  CommerceV51({this.enabled = false, this.verifyPurchase, this.canPresentConsent, this.canBuy,this.purchaseOwner});
  final bool Function()? canPresentConsent;
  final bool Function()? canBuy;
  final String? Function()? purchaseOwner;
  final bool enabled;
  final VerifyPurchaseV51? verifyPurchase;
  bool _closed = false;
  bool _started = false;
  bool _adsReady = false;
  bool _consentBusy = false;
  bool _sdkInitialized = false;
  bool _preview = false;
  bool _privacyRequired = false;
  bool _storeBusy = false;
  bool _storeAvailable = false;
  bool _purchaseBusy = false;
  String _storeStatus = 'not_checked';
  DateTime? _expires;
  Timer? _expiryTimer;
  List<ProductDetails> _products = [];
  StreamSubscription<List<PurchaseDetails>>? _purchases;

  bool get adsAllowed => enabled && _adsReady && !_consentBusy && !premium && !_preview;
  bool get premium => _expires?.isAfter(DateTime.now()) ?? false;
  bool get preview => _preview;
  // UI only: entitlement and billing still depend exclusively on premium.
  bool get premiumAppearance => premium || preview;
  static const cloudTestBuildV602 = bool.fromEnvironment('TOSPIK_CLOUD_TEST', defaultValue:false);
  bool get cloudAccessV602 => premium || (cloudTestBuildV602 && preview);
  bool get privacyRequired => _privacyRequired;
  bool get storeBusy => _storeBusy || _purchaseBusy;
  bool get canPurchase => enabled && verifyPurchase != null && (canBuy?.call() ?? true) && _storeAvailable && !storeBusy;
  String get storeStatus => _storeStatus;
  List<ProductDetails> get products => List.unmodifiable(_products);
  void _changed() { if (!_closed) notifyListeners(); }

  Future<void> start() async {
    if (!enabled || _started || _closed) return;
    _started = true;
    if (verifyPurchase != null) {
      _purchases = InAppPurchase.instance.purchaseStream.listen(
        (items) { unawaited(_handlePurchases(items)); },
        onError: (Object _) { _purchaseBusy = false; _storeStatus = 'error'; _changed(); },
      );
      // A verified backend must revalidate entitlements on launch.
      try { await restore(); } catch (_) {}
    }
    await requestConsent();
  }

  Future<void> requestConsent() async {
    if (!enabled || _closed || _consentBusy) return;
    _consentBusy = true; _adsReady = false; _changed();
    try {
      final result = Completer<bool>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () {
          if (_closed || result.isCompleted) return;
          if (canPresentConsent?.call() == false) { result.complete(false); return; }
          ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (!result.isCompleted) result.complete(error == null);
          });
        },
        (_) { if (!result.isCompleted) result.complete(false); },
      );
      // Fail closed on network/consent errors or timeout; do not request ads.
      if (await result.future.timeout(const Duration(seconds: 45), onTimeout: () => false)) {
        await _refreshConsent();
      }
    } catch (_) { _adsReady = false; }
    finally { _consentBusy = false; _changed(); }
  }

  Future<void> _refreshConsent() async {
    if (_closed) return;
    _privacyRequired = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus()
        == PrivacyOptionsRequirementStatus.required;
    if (!await ConsentInformation.instance.canRequestAds()) { _adsReady = false; return; }
    if (!_sdkInitialized) {
      final status = await MobileAds.instance.initialize();
      debugPrint('TospikAds: SDK initialized: ${status.adapterStatuses}');
      _sdkInitialized = true;
    }
    if (!_closed) _adsReady = true;
  }

  Future<void> privacyOptions() async {
    if (!enabled || _closed || _consentBusy) return;
    if (!_privacyRequired) { await requestConsent(); return; }
    _consentBusy = true; _adsReady = false; _changed();
    try {
      final result = Completer<bool>();
      ConsentForm.showPrivacyOptionsForm((error) {
        if (!result.isCompleted) result.complete(error == null);
      });
      if (await result.future.timeout(const Duration(seconds: 45), onTimeout: () => false)) {
        await _refreshConsent();
      }
    } catch (_) { _adsReady = false; }
    finally { _consentBusy = false; _changed(); }
  }

  // Session-only UI preview. It never grants an entitlement or stores a payment.
  void clearEntitlementV58(){_expires=null;_expiryTimer?.cancel();_changed();}
  void setPreview(bool value) { _preview = value; _changed(); }

  Future<void> checkStore() async {
    if (!enabled || _closed || storeBusy) return;
    _storeBusy = true; _storeStatus = 'checking'; _products = []; _changed();
    try {
      _storeAvailable = await InAppPurchase.instance.isAvailable().timeout(const Duration(seconds: 15));
      if (!_storeAvailable) { _storeStatus = 'unavailable'; return; }
      final response = await InAppPurchase.instance.queryProductDetails(premiumProductIdsV51)
          .timeout(const Duration(seconds: 20));
      _products = response.productDetails.where((p) => premiumProductIdsV51.contains(p.id)).toList();
      _storeStatus = response.error != null ? 'error' : _products.isEmpty ? 'not_configured' : 'ready';
    } catch (_) { _storeStatus = 'error'; _storeAvailable = false; }
    finally { _storeBusy = false; _changed(); }
  }

  Future<void> buy(ProductDetails product) async {
    if (!canPurchase || !_products.any((p) => p.id == product.id)) return;
    _purchaseBusy = true; _storeStatus = 'pending'; _changed();
    try {
      final opened = await InAppPurchase.instance.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product,applicationUserName:purchaseOwner?.call()));
      if (!opened) { _purchaseBusy = false; _storeStatus = 'error'; }
    } catch (_) { _purchaseBusy = false; _storeStatus = 'error'; }
    _changed();
  }

  Future<void> restore() async {
    if (!enabled || _closed || verifyPurchase == null || (canBuy?.call()==false) || storeBusy) return;
    _storeBusy = true; _storeStatus = 'checking'; _changed();
    try {
      if (await InAppPurchase.instance.isAvailable()) {
        await InAppPurchase.instance.restorePurchases();
        _storeStatus = 'restore_requested';
      } else { _storeStatus = 'unavailable'; }
    } catch (_) { _storeStatus = 'error'; }
    finally { _storeBusy = false; _changed(); }
  }

  Future<void> _handlePurchases(List<PurchaseDetails> items) async {
    final verify = verifyPurchase;
    if (verify == null || _closed) return;
    for (final item in items) {
      if (!premiumProductIdsV51.contains(item.productID)) continue;
      if (item.status == PurchaseStatus.pending) { _storeStatus = 'pending'; continue; }
      _purchaseBusy = false;
      if (item.status == PurchaseStatus.purchased || item.status == PurchaseStatus.restored) {
        try {
          final expires = await verify(item);
          if (_closed) return;
          if (expires != null && expires.isAfter(DateTime.now())) {
            _expires = expires; _expiryTimer?.cancel();
            _expiryTimer = Timer(expires.difference(DateTime.now()).isNegative ? Duration.zero : expires.difference(DateTime.now()), _changed);
            if (item.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(item);
            _storeStatus = 'verified';
          } else { clearEntitlementV58();_storeStatus = 'not_verified'; }
        } catch (_) { clearEntitlementV58();_storeStatus = 'not_verified'; }
      } else { _storeStatus = 'error'; }
    }
    _changed();
  }

  @override
  void dispose() {
    _closed = true; _expiryTimer?.cancel(); _purchases?.cancel(); super.dispose();
  }
}

String commerceTextV51(BuildContext context, String tr, String en, String de) {
  switch (Localizations.localeOf(context).languageCode) {
    case 'tr': return tr;
    case 'de': return de;
    default: return en;
  }
}

// This widget is mounted only on the ordinary home tab, never within PDF tools.
class HomeTestBannerV51 extends StatelessWidget {
  const HomeTestBannerV51({super.key, required this.commerce});
  final CommerceV51 commerce;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: commerce,
    builder: (context, _) => commerce.adsAllowed && (ModalRoute.of(context)?.isCurrent ?? true)
      ? LayoutBuilder(builder: (context, constraints) => constraints.maxWidth >= 320
          ? const _BannerSlotV51() : const SizedBox.shrink())
      : const SizedBox.shrink(),
  );
}
class _BannerSlotV51 extends StatefulWidget {
  const _BannerSlotV51();
  @override
  State<_BannerSlotV51> createState() => _BannerSlotV51State();
}
class _BannerSlotV51State extends State<_BannerSlotV51> {
  BannerAd? _ad;
  bool _loaded = false;
  Timer? _retry;
  int _failures = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }
  void _scheduleRetry() {
    if (!mounted) return;
    _retry?.cancel();
    final seconds = _failures == 0 ? 30 : _failures == 1 ? 60 : 120;
    _failures++;
    _retry = Timer(Duration(seconds: seconds), _load);
  }
  void _load() {
    if (!mounted || _ad != null) return;
    final ad = BannerAd(adUnitId: testBannerIdV51, size: AdSize.banner,
      request: const AdRequest(), listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted && identical(_ad, ad)) {
            _failures = 0;
            debugPrint('TospikAds: banner loaded');
            setState(() => _loaded = true);
          }
        },
        onAdFailedToLoad: (ad, error) {
          if (!identical(_ad, ad)) return;
          debugPrint('TospikAds: code=${error.code} domain=${error.domain} message=${error.message} response=${error.responseInfo}');
          _ad = null;
          unawaited(ad.dispose());
          if (mounted) { setState(() => _loaded = false); _scheduleRetry(); }
        },
      ));
    _ad = ad;
    debugPrint('TospikAds: requesting sample banner');
    unawaited(ad.load().catchError((Object error) {
      if (identical(_ad, ad)) {
        debugPrint('TospikAds: load exception: $error');
        _ad = null;
        unawaited(ad.dispose());
        if (mounted) { setState(() => _loaded = false); _scheduleRetry(); }
      }
    }));
  }
  @override
  void dispose() { _retry?.cancel(); _ad?.dispose(); _ad = null; super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!_loaded || ad == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(children: [
        Text(commerceTextV51(context,'Test reklamı','Test ad','Testanzeige'), style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 8),
        SizedBox(width: 320,height: 50,child: AdWidget(ad: ad)),
      ]));
  }
}

class PremiumPageV51 extends StatelessWidget {
  const PremiumPageV51({super.key, required this.commerce,this.onAccount});
  final VoidCallback? onAccount;
  final CommerceV51 commerce;
  @override
  Widget build(BuildContext context) {
    String t(String tr,String en,String de)=>commerceTextV51(context,tr,en,de);
    return ListenableBuilder(listenable: commerce, builder: (context,_) {
        return Theme(data:ThemeData.dark(useMaterial3:true).copyWith(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xffd5ab60),brightness:Brightness.dark)),child:Scaffold(backgroundColor:const Color(0xff191d1b),appBar:AppBar(backgroundColor:const Color(0xff191d1b),foregroundColor:const Color(0xffffe3a4),title:const Text('Tospik Premium')),
          bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(20,8,20,12),child:FilledButton(
            style:FilledButton.styleFrom(backgroundColor:const Color(0xffe6bc67),foregroundColor:const Color(0xff103f38)),
            onPressed:()=>showModalBottomSheet<void>(context:context,isScrollControlled:true,useSafeArea:true,
              backgroundColor:const Color(0xff242925),shape:const RoundedRectangleBorder(borderRadius:BorderRadius.vertical(top:Radius.circular(26))),
              builder:(_)=>PremiumPlansV593(commerce:commerce,onAccount:onAccount)),
            child:Text(t('Planları ve fiyatları gör','See plans and prices','Tarife und Preise ansehen'))))),
          body:ListView(padding:const EdgeInsets.all(20),children:[
          const PremiumHeroV593(),
          const SizedBox(height:12),
          Text(t('Belgelerine odaklan.','Focus on your documents.','Konzentriere dich auf deine Dokumente.'),
            style:const TextStyle(color:Color(0xffffe3a4),fontWeight:FontWeight.w800,fontSize:28)),
          const SizedBox(height:12),
          if (commerce.verifyPurchase == null) ...[
            Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(t('Test sürümü – ücret alınmaz','Test build – no charges','Testversion – keine Kosten'),style:const TextStyle(fontWeight:FontWeight.bold)),
              const SizedBox(height:8),
              Text(t('Satın alma güvenli ödeme doğrulaması bağlanana kadar kapalıdır. Kesin fiyatlar Google Play üzerinden gösterilir.',
                'Purchases are disabled until secure verification is connected. Actual prices come from Google Play.',
                'Käufe sind bis zur sicheren Prüfung deaktiviert. Aktuelle Preise kommen von Google Play.')),
              SwitchListTile(contentPadding:EdgeInsets.zero,value:commerce.preview,
                title:Text(t('Reklamsız görünümü dene','Preview ad-free mode','Werbefreie Ansicht testen')),
                subtitle:Text(t('Geçici test, üyelik değildir.','Temporary preview, not a subscription.','Temporärer Test, kein Abonnement.')),
                onChanged:commerce.setPreview),
            ]))),
          ],
          const SizedBox(height:12),
          if(commerce.preview) Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Text(t('Premium görünüm testi açık','Premium appearance preview is on','Premium-Ansichtstest aktiv'),style:const TextStyle(color:Color(0xffffe3a4)))),
          const SizedBox(height:12),
          Card(child:Column(children:[
            ListTile(leading:const Icon(Icons.check_circle_outline),title:Text(t('Bütün araçlara sınırsız erişim','Unlimited access to all tools','Unbegrenzter Zugriff auf alle Werkzeuge'))),
            ListTile(leading:const Icon(Icons.check_circle_outline),title:Text(t('Premium ile reklam yok','No ads with Premium','Keine Werbung mit Premium'))),
            ListTile(leading:const Icon(Icons.verified_user_outlined),title:Text(t('Doğrulanmış üyelik ve profil rozeti','Verified membership and profile badge','Bestätigte Mitgliedschaft und Profilabzeichen'))),
          ])),
          const SizedBox(height:12),
          Text(t('TospikPDF ile yapabileceklerin','What you can do with TospikPDF','Was TospikPDF kann'),style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w700)),
          for(final item in [
            (0,t('Kâğıttan PDF’ye','Paper to PDF','Vom Papier zum PDF'),t('Köşeleri kontrol et, filtreyi seç ve belgeyi sakla.','Review corners, select a filter and save.','Ecken prüfen, Filter wählen und speichern.')),
            (1,t('Belge üzerinde düzenle','Edit on the page','Auf der Seite bearbeiten'),t('Metin, imza ve çizim ekle.','Add text, signatures and drawings.','Text, Unterschriften und Zeichnungen ergänzen.')),
            (2,t('Metni keşfet','Find text','Text finden'),t('OCR ile tanınan metinleri incele.','Review text recognized by OCR.','Per OCR erkannten Text prüfen.')),
            (3,t('Sayfaları yönet','Manage pages','Seiten verwalten'),t('Birleştir, ayır ve yeniden sırala.','Merge, split and reorder.','Verbinden, trennen und neu ordnen.')),
            (4,t('Dosyaları dönüştür','Convert files','Dateien umwandeln'),t('PDF ve diğer biçimler arasında geçiş yap.','Convert between PDF and other formats.','PDF und andere Formate umwandeln.')),
            (5,t('Belge oluştur','Create a document','Dokument erstellen'),t('Hazır şablonlarını seç.','Choose a document template.','Dokumentvorlage wählen.')),
            (6,t('Dosyaların yanında','Files within reach','Dateien griffbereit'),t('Yerel dosyalarını veya Android dosya seçiciyle bulut dosyalarını aç. Doğrudan eşitleme değildir.','Open local files or cloud files via the Android file picker. This is not direct synchronization.','Lokale Dateien oder Cloud-Dateien über die Android-Dateiauswahl öffnen. Keine direkte Synchronisierung.')),
          ]) Padding(padding:const EdgeInsets.only(top:16,bottom:8),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            SceneV597(asset:const ['tool_30','flow_19','flow_11','flow_22','flow_03','flow_12','guide'][item.$1],height:240),const SizedBox(height:14),Text(item.$2,style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w700)),Text(item.$3),
          ])),
        ])));
      });
  }
}

/// Prices in the live shop always come from Google Play. In a development
/// build, the agreed EUR target is clearly marked as a non-purchasable example.
class PremiumPlansV593 extends StatefulWidget {
  const PremiumPlansV593({super.key,required this.commerce,this.onAccount});
  final CommerceV51 commerce;
  final VoidCallback? onAccount;
  @override State<PremiumPlansV593> createState()=>_PremiumPlansV593State();
}
class _PremiumPlansV593State extends State<PremiumPlansV593>{
  String selected='year';
  String? selectedProduct;
  @override void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&widget.commerce.verifyPurchase!=null)widget.commerce.checkStore();});}
  @override Widget build(BuildContext context){
    String t(String tr,String en,String de)=>commerceTextV51(context,tr,en,de);
    final c=widget.commerce;
    const gold=Color(0xffe6bc67);
    return ListenableBuilder(listenable:c,builder:(context,_){
      final live=c.verifyPurchase!=null;
      final products=c.products;
      final matches=products.where((p)=>p.id==selectedProduct);
      final chosen=matches.isNotEmpty?matches.first:products.isEmpty?null:products.first;
      final theme=ThemeData.dark(useMaterial3:true).copyWith(colorScheme:ColorScheme.fromSeed(seedColor:gold,brightness:Brightness.dark));
      return Theme(data:theme,child:SafeArea(top:false,child:ConstrainedBox(
        constraints:BoxConstraints(maxHeight:MediaQuery.sizeOf(context).height*.83),
        child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(20,12,20,20),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Center(child:Container(width:38,height:4,decoration:BoxDecoration(color:Colors.white38,borderRadius:BorderRadius.circular(4)))),
          Row(children:[const Icon(Icons.workspace_premium,color:gold),const SizedBox(width:8),
            Expanded(child:Text(t('Premium planları','Premium plans','Premium-Tarife'),style:const TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w800))),
            IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close,color:Colors.white70))]),
          const SizedBox(height:8),
          if(!live)...[
            Text(t('Planlanan fiyatlar • test önizlemesi','Planned prices • test preview','Geplante Preise • Testvorschau'),style:const TextStyle(color:gold)),
            const SizedBox(height:10),
            for(final item in [('year',t('Yıllık','Yearly','Jährlich'),'14,99 €',t('%16 tasarruf','Save 16%','16 % sparen')),('month',t('Aylık','Monthly','Monatlich'),'1,49 €',t('Aylık plan','Monthly plan','Monatstarif'))])
              Padding(padding:const EdgeInsets.only(bottom:10),child:Material(
                color:selected==item.$1?const Color(0xff3d3829):const Color(0xff303632),
                shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(15),side:BorderSide(color:selected==item.$1?gold:Colors.white24,width:selected==item.$1?2:1)),
                child:InkWell(borderRadius:BorderRadius.circular(15),onTap:()=>setState(()=>selected=item.$1),
                  child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
                    Icon(selected==item.$1?Icons.radio_button_checked:Icons.radio_button_off,color:gold),
                    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                      Text(item.$2,style:const TextStyle(color:Colors.white,fontSize:17,fontWeight:FontWeight.bold)),
                      Text(item.$4,style:const TextStyle(color:gold,fontSize:12)),
                    ])),Text(item.$3,style:const TextStyle(color:Colors.white,fontSize:20,fontWeight:FontWeight.bold)),
                  ]))))),
            Text(t('Planlanan 7 günlük deneme','Planned 7-day trial','Geplante 7 Tage Testzeit'),style:const TextStyle(color:gold,fontWeight:FontWeight.w600)),
            const SizedBox(height:6),
            Text(t('Henüz satın alma veya ücretsiz deneme başlatılmaz. Gerçek tutar ve uygunluk Google Play’de gösterilecektir.','Purchases and trials are not active yet. Actual price and eligibility will be shown by Google Play.','Käufe und Testzeiträume sind noch nicht aktiv. Preis und Berechtigung zeigt Google Play.'),style:const TextStyle(color:Colors.white70,fontSize:12)),
            const SizedBox(height:12),
            FilledButton(style:FilledButton.styleFrom(backgroundColor:gold,foregroundColor:const Color(0xff202522)),
              onPressed:(){c.setPreview(!c.preview);Navigator.pop(context);},child:Text(c.preview?t('Görünüm testini bitir','End appearance preview','Ansichtstest beenden'):t('Premium görünümünü test et','Preview Premium appearance','Premium-Ansicht testen'))),
          ]else...[
            if(c.storeBusy)const LinearProgressIndicator(),
            if(c.canBuy?.call()==false)TextButton(onPressed:widget.onAccount==null?null:(){Navigator.pop(context);widget.onAccount!();},child:Text(t('Hesabını doğrula','Verify your account','Konto bestätigen'))),
            if(products.isEmpty&&!c.storeBusy)Text(t('Mağazada kullanılabilir plan bulunamadı.','No plans available in the store.','Keine verfügbaren Tarife im Store.'),style:const TextStyle(color:Colors.white70)),
            for(final p in products)Card(child:ListTile(leading:Icon(chosen?.id==p.id?Icons.radio_button_checked:Icons.radio_button_off,color:gold),title:Text(p.title),subtitle:Text(p.price),onTap:()=>setState(()=>selectedProduct=p.id))),
            FilledButton(onPressed:c.canPurchase&&chosen!=null?()=>c.buy(chosen):null,child:Text(t('Satın al','Buy','Kaufen'))),
            TextButton(onPressed:c.storeBusy?null:c.checkStore,child:Text(t('Planları yenile','Refresh plans','Tarife aktualisieren'))),
            TextButton(onPressed:c.storeBusy?null:c.restore,child:Text(t('Satın alımları geri yükle','Restore purchases','Käufe wiederherstellen'))),
          ],
        ])))));
    });
  }
}
