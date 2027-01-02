import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'app_strings.dart';
import 'ui_strings_v472.dart';
import 'commerce_v51.dart';
import 'file_library_v52.dart';
import 'showcase_v592.dart';

import 'ink_v56.dart';

part 'workspace_v48.dart';
part 'studio_v57.dart';
part 'account_v58.dart';
part 'logo_studio_v599.dart';
part 'logo_art_v602.dart';
part 'cloud_access_v64.dart';
part 'legal_v663.dart';
part 'professional_v65.dart';
part 'professional_v66.dart';
part 'workbench_v668.dart';
part 'smart_v669.dart';
part 'release_v670.dart';
part 'office_editor_v679.dart';
part 'signature_placement_v701.dart';
part 'scanner_v693.dart';
part 'count_studio_v705.dart';
part 'scan_recovery_v714.dart';

/// Initial favorites; stable tool IDs are not translated.
const defaultFavoriteToolsV667 = <String>[
  'PDF Birleştir', 'PDF Sıkıştır', 'PDF Ayır', 'PDF -> Word',
];

Set<String> migratedFavoriteToolsV667(Iterable<String> existing,{required bool initialized}) =>
  <String>{...existing,if(!initialized)...defaultFavoriteToolsV667};

/// No external action is launched merely by recognizing a QR code.
String qrActionV683(String value){
  final text=value.trim();
  if(text.toUpperCase().startsWith('WIFI:'))return 'wifi';
  final u=Uri.tryParse(text);
  if(u!=null){
    if(['http','https'].contains(u.scheme)&&u.host.isNotEmpty)return 'url';
    if(u.scheme=='tel'&&u.path.isNotEmpty)return 'tel';
    if(u.scheme=='mailto'&&u.path.isNotEmpty)return 'mail';
    if(['sms','smsto'].contains(u.scheme)&&u.path.isNotEmpty)return 'sms';
    if(u.scheme=='geo'&&u.path.isNotEmpty)return 'geo';
  }
  if(RegExp(r'^\d+$').hasMatch(text)&&[8,12,13,14].contains(text.length)){
    int sum=0;
    for(int i=text.length-2,weight=3;i>=0;i--,weight=4-weight){sum+=int.parse(text[i])*weight;}
    if((10-sum%10)%10==int.parse(text[text.length-1]))return 'product';
  }
  return 'text';
}
void main() {
  runApp(const TospikPdfApp(enableCommerce: true));
}

enum ScanColorFilter {
  original('Hiçbiri', 'original'),
  photo('Fotoğraf', 'photo'),
  whiteboard('Beyaz tahta', 'whiteboard'),
  screen('Ekran / slayt', 'screen'),
  paper('Temiz renk', 'paper'),
  paperGray('Temiz gri', 'paper_gray'),
  document('Belge', 'document'),
  bw('Siyah-Beyaz', 'bw'),
  mono('Monokrom', 'mono');

  final String label;
  final String nativeKey;
  const ScanColorFilter(this.label, this.nativeKey);
}

class TextOverlayItem {
  final String text;
  final Offset normalizedPos;
  final double fontSize;
  final Color color;

  const TextOverlayItem({
    required this.text,
    required this.normalizedPos,
    this.fontSize = 18,
    this.color = const Color(0xFF111111),
  });
}

List<Map<String,dynamic>> _scanOverlayPayloadV715(ScanPageDraft draft)=>[
  for(final o in draft.textOverlays){'text':o.text,'x':o.normalizedPos.dx,'y':o.normalizedPos.dy,'size':o.fontSize,'color':o.color.toARGB32()}
];

class ScannedPageEdit {
  final String sourcePath;
  final ScanColorFilter filter;
  final double contrast;
  final double brightness;
  final int rotateDeg;
  final bool distortionEnabled;
  final String? signaturePath;
  final String? watermarkText;
  final List<TextOverlayItem> textOverlays;

  const ScannedPageEdit({
    required this.sourcePath,
    this.filter = ScanColorFilter.document,
    this.contrast = 1.06,
    this.brightness = 0.0,
    this.rotateDeg = 0,
    this.distortionEnabled = false,
    this.signaturePath,
    this.watermarkText,
    this.textOverlays = const [],
  });

  ScannedPageEdit copyWith({
    String? sourcePath,
    ScanColorFilter? filter,
    double? contrast,
    double? brightness,
    int? rotateDeg,
    bool? distortionEnabled,
    String? signaturePath,
    bool clearSignature = false,
    String? watermarkText,
    bool clearWatermark = false,
    List<TextOverlayItem>? textOverlays,
  }) {
    return ScannedPageEdit(
      sourcePath: sourcePath ?? this.sourcePath,
      filter: filter ?? this.filter,
      contrast: contrast ?? this.contrast,
      brightness: brightness ?? this.brightness,
      rotateDeg: rotateDeg ?? this.rotateDeg,
      distortionEnabled: distortionEnabled ?? this.distortionEnabled,
      signaturePath: clearSignature ? null : (signaturePath ?? this.signaturePath),
      watermarkText: clearWatermark ? null : (watermarkText ?? this.watermarkText),
      textOverlays: textOverlays ?? this.textOverlays,
    );
  }
}

class TospikPdfApp extends StatefulWidget {
  final bool enableCommerce;
  const TospikPdfApp({super.key, this.enableCommerce = false});

  @override
  State<TospikPdfApp> createState() => _TospikPdfAppState();
}

class _TospikPdfAppState extends State<TospikPdfApp> {
  ThemeMode _themeMode = ThemeMode.system;
  String _language = AppStrings.supported(WidgetsBinding.instance.platformDispatcher.locale.languageCode);

  ThemeData _theme(Brightness brightness) {
    final dark=brightness==Brightness.dark;
    final scheme=ColorScheme.fromSeed(seedColor:const Color(0xFF12695E),brightness:brightness).copyWith(
      surface:dark?const Color(0xFF142522):Colors.white,
      surfaceContainerLow:dark?const Color(0xFF1D302D):Colors.white,
      surfaceContainer:dark?const Color(0xFF263B37):const Color(0xFFEDF2EF),
      primaryContainer:dark?const Color(0xFF244C43):const Color(0xFFDCEFE7),
      onPrimaryContainer:dark?const Color(0xFFBDEBDD):const Color(0xFF104B42));
    final base=ThemeData(colorScheme:scheme,useMaterial3:true,brightness:brightness,
      scaffoldBackgroundColor:dark?const Color(0xFF101E1B):const Color(0xFFF6F8F5));
    return base.copyWith(
      cardTheme:CardThemeData(color:scheme.surface,elevation:0,margin:const EdgeInsets.symmetric(vertical:5),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(16),side:BorderSide(color:scheme.outlineVariant.withValues(alpha:.65)))),
      appBarTheme:AppBarTheme(backgroundColor:scheme.surface,foregroundColor:scheme.onSurface,
        systemOverlayStyle:SystemUiOverlayStyle(
          statusBarColor:Colors.transparent,
          statusBarIconBrightness:dark?Brightness.light:Brightness.dark,
          systemNavigationBarColor:scheme.surface,
          systemNavigationBarIconBrightness:dark?Brightness.light:Brightness.dark),
        surfaceTintColor:Colors.transparent,elevation:0,scrolledUnderElevation:0,
        titleTextStyle:base.textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700,color:scheme.onSurface)),
      navigationBarTheme:NavigationBarThemeData(backgroundColor:scheme.surface,indicatorColor:scheme.primaryContainer,
        elevation:0,labelBehavior:NavigationDestinationLabelBehavior.alwaysShow,height:72,
        labelTextStyle:const WidgetStatePropertyAll(TextStyle(fontSize:11,fontWeight:FontWeight.w600))),
      dividerTheme:DividerThemeData(color:scheme.outlineVariant.withValues(alpha:.65),space:1),
      filledButtonTheme:FilledButtonThemeData(style:FilledButton.styleFrom(minimumSize:const Size(0,48),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)))),
      outlinedButtonTheme:OutlinedButtonThemeData(style:OutlinedButton.styleFrom(minimumSize:const Size(0,46),
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)))),
      inputDecorationTheme:InputDecorationTheme(filled:true,fillColor:scheme.surface,
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide(color:scheme.outlineVariant)),
        enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(12),borderSide:BorderSide(color:scheme.outlineVariant)),
        contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:14)),
    );
  }

  @override
  Widget build(BuildContext context) {
    UiStringsV472.language = _language;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TospikPDF',
      themeMode: _themeMode,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      locale:Locale(_language),
      supportedLocales:const [Locale('tr'),Locale('en'),Locale('de')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,
      home: LaunchRevealV592(enabled:widget.enableCommerce,child:ConverterHomePage(
        initialLanguage:_language,
        enableCommerce:widget.enableCommerce,
        onLanguageChanged:(value)=>setState(()=>_language=value),
        onThemeChanged:(value)=>setState(()=>_themeMode=value),
      )),
    );
  }
}

class ToolSpec {
  final String id;
  final String label;
  final String shortLabel;
  final IconData icon;
  final Color color;
  final String category;

  const ToolSpec({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.color,
    required this.category,
  });
}

class _ToolInput {
  final String path;
  final String name;
  final int? size;
  const _ToolInput(this.path, this.name, this.size);
}

class ProcessedItem {
  final String path;
  final String name;
  final String tool;
  final String mimeType;
  final DateTime createdAt;
  final List<String> pagePreviewPaths;
  final bool isImageScan;
  final Map<String,dynamic>? templateV671;

  ProcessedItem({
    required this.path,
    required this.name,
    required this.tool,
    required this.mimeType,
    required this.createdAt,
    this.pagePreviewPaths = const [],
    this.isImageScan = false,
    this.templateV671,
  });

  String get ext {
    // The stored filename is authoritative; display aliases may omit extensions.
    String kind(String value){
      final lower=value.toLowerCase();
      final suffix=lower.split('/').last.split('.').last;
      if(!lower.split('/').last.contains('.'))return 'DOSYA';
      if(suffix=='jpeg')return 'JPG';
      if(suffix=='markdown')return 'MD';
      if(suffix=='htm')return 'HTML';
      return const ['docx','pdf','jpg','txt','csv','pptx','xlsx','png','svg','webp','md','html','rtf','epub','bmp','gif','heic','heif','tiff','tif'].contains(suffix)?suffix.toUpperCase():'DOSYA';
    }
    final stored=kind(path);
    if(stored!='DOSYA')return stored;
    final named=kind(name);
    if(named!='DOSYA')return named;
    return const {
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document':'DOCX',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':'XLSX',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation':'PPTX',
      'application/pdf':'PDF','text/plain':'TXT','text/csv':'CSV','text/markdown':'MD',
    }[mimeType.toLowerCase()]??'DOSYA';
  }
}

/// All normal open actions use this dispatch; external Office open is opt-in.
String fileOpenRouteV719(ProcessedItem item){
  final ext=item.ext;
  if(ext=='PDF')return 'pdf';
  if(const ['DOCX','XLSX','PPTX'].contains(ext))return 'office';
  if(const ['TXT','CSV','MD'].contains(ext))return 'text';
  if(item.isImageScan||item.mimeType.startsWith('image/')||const ['JPG','PNG','WEBP','GIF','BMP','SVG','HEIC','HEIF','TIFF','TIF'].contains(ext))return 'image';
  return 'external';
}

/// Preserve the source Office extension even when a user-facing title omits it.
String officeArchiveNameV719(String source,String title){
  final suffix=source.split('/').last.split('.').last.toLowerCase();
  if(!const ['docx','xlsx','pptx'].contains(suffix))return title;
  if(title.toLowerCase().endsWith('.$suffix'))return title;
  final stem=title.replaceFirst(RegExp(r'\.(docx|xlsx|pptx|pdf)$',caseSensitive:false),'');
  return '$stem.$suffix';
}

List<Offset> _readScanQuad(dynamic raw) {
  if (raw is! List || raw.length != 4) return const [];
  final pts = <Offset>[];
  for (final item in raw) {
    if (item is! List || item.length != 2 || item[0] is! num || item[1] is! num) return const [];
    pts.add(Offset((item[0] as num).toDouble(), (item[1] as num).toDouble()));
  }
  return _validScanQuad(pts) ? pts : const [];
}

class _CapturedScan {
  final String path;
  final List<Offset> corners;
  final bool liveFallback;
  final List<Offset> liveCorners;
  final bool softFocus;
  final bool screenModeV601;
  final bool objectModeV602;
  const _CapturedScan(this.path, this.corners, this.liveFallback, this.liveCorners,{this.softFocus=false,this.screenModeV601=false,this.objectModeV602=false});
}

class _ScanSessionSettings {
  bool autoScan = false;
  bool flashOff = false;
  bool screenModeV601 = false;
}

class ScanBrushV683 {
  const ScanBrushV683(this.points,this.radius);
  final List<Offset> points;
  final double radius;
  Map<String,dynamic> toMap()=>{'points':points.map((p)=>[p.dx,p.dy]).toList(),'radius':radius};
}
class _BrushPainterV683 extends CustomPainter {
  const _BrushPainterV683(this.points,this.radius);
  final List<Offset> points;
  final double radius;
  @override void paint(Canvas canvas,Size size){
    if(points.isEmpty)return;
    final r=radius*math.min(size.width,size.height);
    Offset p(Offset v)=>Offset(v.dx*size.width,v.dy*size.height);
    final ink=Paint()..color=Colors.tealAccent.withValues(alpha:.55)..strokeWidth=2*r..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    if(points.length==1){canvas.drawCircle(p(points.first),r,ink);return;}
    final path=Path()..moveTo(p(points.first).dx,p(points.first).dy);
    for(final point in points.skip(1)){path.lineTo(p(point).dx,p(point).dy);}
    ink.style=PaintingStyle.stroke;canvas.drawPath(path,ink);
  }
  @override bool shouldRepaint(covariant _BrushPainterV683 old)=>true;
}
class ScanPageDraft {
  final String id;
  final String sourcePath;
  String? processedPreviewPath;
  String filter;
  int rotateDeg;
  double contrast;
  double brightness;
  bool distortionEnabled;
  String? watermarkText;
  String? signaturePath;
  List<TextOverlayItem> textOverlays;
  List<Offset> corners;
  double signatureXV675,signatureYV675,signatureWidthV675,signatureAngleV701;
  bool inkOnlyV675,sharpenV675;
  List<Rect> eraseRegionsV674;
  final List<ScanBrushV683> eraseBrushV683;
  bool get hasRetouchV683=>eraseRegionsV674.isNotEmpty||eraseBrushV683.isNotEmpty;
  String? stampV674;
  final List<Offset> captureSeed;
  final bool captureFallback;
  final bool captureAnalyzed;
  final bool softFocus;

  ScanPageDraft({
    required this.id,
    required this.sourcePath,
    this.processedPreviewPath,
    this.filter = 'document',
    this.rotateDeg = 0,
    this.contrast = 1.08,
    this.brightness = -0.02,
    this.distortionEnabled = false,
    this.watermarkText,
    this.signaturePath,
    List<TextOverlayItem>? textOverlays,
    List<Offset>? corners,
    List<Rect>? eraseRegionsV674,
    List<ScanBrushV683>? eraseBrushV683,
    this.stampV674,
    this.signatureXV675=.85,this.signatureYV675=.85,this.signatureWidthV675=.30,this.signatureAngleV701=0,
    this.inkOnlyV675=false,this.sharpenV675=false,
    this.captureSeed = const [],
    this.captureFallback = false,
    this.captureAnalyzed = false,
    this.softFocus = false,
  })  : eraseBrushV683 = List<ScanBrushV683>.of(eraseBrushV683??const []),
        eraseRegionsV674 = List<Rect>.of(eraseRegionsV674 ?? const []),
        textOverlays = textOverlays ?? const [],
        corners = corners ??
            const [
              Offset(0.06, 0.06),
              Offset(0.94, 0.06),
              Offset(0.94, 0.94),
              Offset(0.06, 0.94),
            ];

  ScanColorFilter get colorFilterEnum {
    switch (filter) {
      case 'original':
        return ScanColorFilter.original;
      case 'bw':
        return ScanColorFilter.bw;
      case 'mono':
        return ScanColorFilter.mono;
      case 'photo':
        return ScanColorFilter.photo;
      case 'whiteboard':
        return ScanColorFilter.whiteboard;
      case 'screen':
        return ScanColorFilter.screen;
      case 'paper':
        return ScanColorFilter.paper;
      case 'paper_gray':
        return ScanColorFilter.paperGray;
      default:
        return ScanColorFilter.document;
    }
  }

  ScannedPageEdit toEditModel() {
    return ScannedPageEdit(
      sourcePath: sourcePath,
      filter: colorFilterEnum,
      contrast: contrast,
      brightness: brightness,
      rotateDeg: rotateDeg,
      distortionEnabled: distortionEnabled,
      signaturePath: signaturePath,
      watermarkText: watermarkText,
      textOverlays: List<TextOverlayItem>.from(textOverlays),
    );
  }

  void applyEditModel(ScannedPageEdit edit) {
    filter = edit.filter.nativeKey;
    contrast = edit.contrast;
    brightness = edit.brightness;
    rotateDeg = ((edit.rotateDeg % 360) + 360) % 360;
    distortionEnabled = edit.distortionEnabled;
    signaturePath = edit.signaturePath;
    watermarkText = edit.watermarkText;
    textOverlays = List<TextOverlayItem>.from(edit.textOverlays);
  }
}

class _ConfettiParticle {
  final double angle;
  final double speed;
  final double size;
  final Color color;
  final double spin;

  const _ConfettiParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
    required this.spin,
  });
}


Map<String, dynamic> _normalizeExportResult(dynamic exportResult) {
  if (exportResult is String && exportResult.trim().isNotEmpty) {
    return {'pdfPath': exportResult.trim(), 'previewPaths': const <String>[]};
  }
  if (exportResult is Map) {
    String pdfPath = '';
    for (final k in const ['pdfPath', 'path', 'outputPath', 'filePath']) {
      final v = exportResult[k];
      if (v is String && v.trim().isNotEmpty) {
        pdfPath = v.trim();
        break;
      }
    }
    final rawPreviews = exportResult['previewPaths'];
    final previews = rawPreviews is List
        ? rawPreviews.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    return {'pdfPath': pdfPath, 'previewPaths': previews};
  }
  return {'pdfPath': '', 'previewPaths': const <String>[]};
}

const List<Offset> _fullScanFrame = [
  Offset(0, 0), Offset(1, 0), Offset(1, 1), Offset(0, 1),
];

bool _validScanQuad(List<Offset> pts) {
  if (pts.length != 4 || pts.any((p) =>
      !p.dx.isFinite || !p.dy.isFinite ||
      p.dx < 0 || p.dx > 1 || p.dy < 0 || p.dy > 1)) return false;
  double twiceArea = 0;
  for (var i = 0; i < 4; i++) {
    final a = pts[i], b = pts[(i + 1) % 4], c = pts[(i + 2) % 4];
    final ab = b - a, bc = c - b;
    if (ab.dx * bc.dy - ab.dy * bc.dx <= 0.00005 ||
        ab.distance < 0.008) return false;
    twiceArea += a.dx * b.dy - b.dx * a.dy;
  }
  return twiceArea > 0.001;
}

/// Card geometry is a capture aid, not identity verification.
bool idCardGeometryV667(List<Offset> pts, double imageAspect) {
  if (!_validScanQuad(pts) || !imageAspect.isFinite || imageAspect <= 0) return false;
  final a = pts.map((p) => Offset(p.dx * imageAspect, p.dy)).toList();
  final width = ((a[1]-a[0]).distance + (a[2]-a[3]).distance) / 2;
  final height = ((a[3]-a[0]).distance + (a[2]-a[1]).distance) / 2;
  final longest = math.max(width, height), shortest = math.min(width, height);
  if (shortest <= 0) return false;
  final ratio = longest / shortest;
  // Accept slight perspective distortion but reject page-shaped or tiny targets.
  return width >= imageAspect * .46 && height >= .20 &&
      ratio >= 1.43 && ratio <= 1.85 && width > height;
}

Rect _containRect(Size container, Size imageSize) {
  if (container.width <= 0 ||
      container.height <= 0 ||
      imageSize.width <= 0 ||
      imageSize.height <= 0) {
    return Offset.zero & container;
  }
  final scale = math.min(
    container.width / imageSize.width,
    container.height / imageSize.height,
  );
  final w = imageSize.width * scale;
  final h = imageSize.height * scale;
  final dx = (container.width - w) / 2.0;
  final dy = (container.height - h) / 2.0;
  return Rect.fromLTWH(dx, dy, w, h);
}

// Matches the Android color matrix used on the final image. Thumbnails start
// from an unfiltered crop instead of repeatedly filtering a processed image.
List<double> _matrixForFilter(String filter, double contrast, double brightness) {
  double saturation = 1, gain = 1, offset = 0;
  switch (filter) {
    case 'photo': gain = 1.06; offset = -8; break;
    case 'whiteboard': gain = 1.35; offset = -22; break;
    case 'screen': gain = 1.10; offset = -10; break;
    // Approximate thumbnails only; native rendering uses local paper correction.
    case 'paper': gain = 1.18; offset = -10; break;
    case 'paper_gray': saturation = 0; gain = 1.18; offset = -10; break;
    case 'document': saturation = 0.15; gain = 1.25; offset = -22; break;
    case 'bw': saturation = 0; gain = 2.10; offset = -168; break;
    case 'mono': saturation = 0; gain = 2.85; offset = -245; break;
  }
  final c = contrast.clamp(0.6, 2.0);
  final adj = (brightness * 255).clamp(-64.0, 64.0);
  final weights = <double>[0.213, 0.715, 0.072];
  return <double>[
    for (var row = 0; row < 3; row++) ...[
      for (var col = 0; col < 3; col++)
        ((1 - saturation) * weights[col] + (row == col ? saturation : 0)) * gain * c,
      0.0, offset * c + adj,
    ],
    0.0, 0.0, 0.0, 1.0, 0.0,
  ];
}

class ConverterHomePage extends StatefulWidget {
  final String initialLanguage;
  final ValueChanged<String> onLanguageChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  final bool enableCommerce;
  const ConverterHomePage({super.key,required this.initialLanguage,required this.onLanguageChanged,required this.onThemeChanged,this.enableCommerce=false});

  @override
  State<ConverterHomePage> createState() => _ConverterHomePageState();
}

class _ConverterHomePageState extends State<ConverterHomePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const MethodChannel _channel = MethodChannel('tospik/saf_picker');
  late final CommerceV51 _commerce;
  final _accountV58=_AccountV58();

  int currentTab = 0;
  String selectedTool = 'PDF -> Word';
  String toolCategory = 'Tümü';
  String searchQuery = '';
  final _toolSearchFocusV664=FocusNode();
  int imageQuality = 75;
  String compressLevel = 'medium';
  double _compressQualityV672=80;
  int _compressSideV672=1800;
  String splitRange = '1-2';
  String _splitMode = 'ranges';
  String _splitChunk = '2';
  String _splitLimitMb = '5';
  bool _combineSplit = false;
  List<int> _splitSelectedPages = [];
  List<_PdfEditEntry>? _organizeEntries;
  String? _pageToolPath;
  String? _pageToolType;
  Future<int?>? _pageToolCount;
  String? _operationSummary;
  final Map<String, dynamic> _v43Settings = {};
  bool _classicCreateV57=false;
  String createPdfTitle = 'Tospik Belge';
  String createPdfBody = '';
  final Map<String, dynamic> _v44Settings = {};
  String? lastOcrText;
  String filesFilter = 'Tümü';
  bool gridViewFiles = false;

  bool isSignedIn = false;
  String authProvider = 'none';
  String profileName = 'Yerel Kullanıcı';
  String profileEmail = 'cihaz-ici@tospik.app';
  bool askBeforeMobileData = true;
  late String selectedAppLang;
  String _themeChoice='system';
  String _scanQuality='high';
  String _scanFormat='PDF';
  String _installedVersion='';
  String _installedBuild='';
  int _toolOriginTab=2;
  bool _leaveDialogOpen=false;
  Set<String> selectedOcrLangs = {'latin'};
  final Map<String,dynamic> _v45Settings = {};

  final TextEditingController _splitController = TextEditingController(text: '1-2');
  final TextEditingController _createTitleController =
      TextEditingController(text: 'Tospik Belge');
  final TextEditingController _createBodyController = TextEditingController();

  List<String> selectedUris = [];
  List<ScanPageDraft> scanPages = [];
  int activeScanIndex = 0;
  int scannerSubTab = 0;
  bool fabMenuOpen = false;

  final Map<String, List<ScannedPageEdit>> _undoStacks = {};
  final Map<String, List<List<Offset>>> _cornerUndoStacks = {};

  String? selectedName;
  int? selectedSize;
  String? cachedPath;
  List<String> outputPaths = [];
  List<ProcessedItem> processedItems = [];
  List<ProcessedItem> _trashItems = [];
  final Set<String> _favorites = {};
  final Set<String> _fileSelection = {};
  bool _showTrash = false;
  bool _onlyFavorites = false;
  bool _onlyProcessed = false;
  bool _filesOverview = true;
  final _cloudCardsV662=<String,List<Map<String,dynamic>>>{};
  final _cloudAvatarsV662=<String,Future<Uint8List?>>{};
  bool _cloudCardsLoadingV662=false;
  String _fileQuery = '';
  final _folders = FileFoldersV52();
  String? _activeFolder;
  String _fileSort = 'recent';
  String _homeHistory='downloads';
  List<Map<String,dynamic>> _deviceV54=[];
  bool _discoveringV54=false;
  bool _folderAccessV6762=false;
  bool _accessV55=false, _accessSupportedV55=false, _promptV55=false, _startupReadyV55=false, _refreshAgainV55=false;
  final _thumbsV55=<String,Future<Uint8List?>>{};
  Timer? _deviceTimerV55;
  DateTime? _lastFullDiscoveryV56;
  Future<void> _accessStatusV55({bool offer=false}) async {
    try {
      final status=await _channel.invokeMapMethod<String,dynamic>('deviceAccessV55');
      if(!mounted||status==null)return;
      final granted=status['granted']==true;
      final folderGranted=status['folderGranted']==true;
      if((_accessV55&&!granted)||(_folderAccessV6762&&!folderGranted)){
        _thumbsV55.clear();_lastFullDiscoveryV56=null;
        setState(()=>_deviceV54=[]);
      }
      setState((){_accessV55=granted;_folderAccessV6762=folderGranted;_accessSupportedV55=status['supported']==true;});
      if(!offer||!_accessSupportedV55||_accessV55||status['prompted']==true||_promptV55)return;
      _promptV55=true;
      try {
        await _channel.invokeMethod<bool>('rememberDevicePromptV55');
        if(!mounted)return;
        await _channel.invokeMethod<bool>('requestDeviceAccessV55');
        if(mounted)await _accessStatusV55();
      } finally {_promptV55=false;}
    }catch(_){/* Optional permission; manual picker remains available. */}
  }
  Future<Uint8List?> _thumbnailV55(Map<String,dynamic> item) {
    final key='${item['uri']}|${item['modified']}|${item['size']}';
    final cached=_thumbsV55[key];if(cached!=null)return cached;
    if(_thumbsV55.length>=160)_thumbsV55.remove(_thumbsV55.keys.first);
    return _thumbsV55[key]=_channel.invokeMethod<Uint8List>('deviceThumbnailV55',{'uri':item['uri'],'name':item['name']}).catchError((Object _)=>null);
  }
  Future<Uint8List?> _coverV55(){
    final key='guide-cover-$selectedAppLang';
    return _thumbsV55.putIfAbsent(key,()=>_channel.invokeMethod<Uint8List>('guideCoverV55',{'lang':selectedAppLang}).catchError((Object _)=>null));
  }
  Widget _previewV55(Future<Uint8List?> future,String name){
    final ext=name.split('.').last.toUpperCase();
    return FutureBuilder<Uint8List?>(future:future,builder:(ctx,snap){
      final bytes=snap.data;
      if(bytes!=null&&bytes.isNotEmpty)return Image.memory(bytes,fit:BoxFit.contain,errorBuilder:(_,__,___)=>Center(child:Text(ext)));
      return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Icon(ext=='PDF'?Icons.picture_as_pdf_outlined:Icons.description_outlined,size:31,color:Theme.of(ctx).colorScheme.primary),
        Text(ext,style:Theme.of(ctx).textTheme.labelSmall),
      ]));
    });
  }
  Widget _deviceCardV55(Map<String,dynamic>? item,{VoidCallback? onTap,bool borderless=false}){
    final guide=item==null;
    final name=guide?'Tospik PDF – Kullanım kılavuzu':item!['name'] as String;
    return SizedBox(width:126,child:Card(elevation:borderless?0:null,color:borderless?Colors.transparent:null,shape:borderless?const RoundedRectangleBorder():null,clipBehavior:Clip.antiAlias,margin:EdgeInsets.zero,child:InkWell(
      onTap:isBusy?null:onTap??(guide?()=>_openBuiltinV54('guide'):()=>_openDeviceV54(item!)),
      onLongPress:isBusy?null:guide?()=>_openBuiltinV54('guide',toolsMenu:true):()=>_openDeviceV54(item!,toolsMenu:true),
      child:Padding(padding:EdgeInsets.all(borderless?0:7),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:DecoratedBox(decoration:BoxDecoration(color:borderless?Colors.transparent:Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(8)),
          child:_previewV55(guide?_coverV55():_thumbnailV55(item!),guide?'guide.pdf':name))),
        const SizedBox(height:6),
        if(guide)Tooltip(message:_ui(name),child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(compactFileNameV57(_ui(name)+'.pdf'),maxLines:1,style:Theme.of(context).textTheme.bodySmall)))
        else Tooltip(message:name,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(compactFileNameV57(name),maxLines:1,style:Theme.of(context).textTheme.bodySmall))),
      ])))));
  }
  final Map<String,String> _deviceCopiesV54={};
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed){
      if(_startupReadyV55&&!_promptV55)unawaited(_syncDeviceV676());
      if(_startupReadyV55&&widget.enableCommerce){unawaited(_commerce.start());if(_accountV58.verified)unawaited(_commerce.restore());}
    }
  }
  Future<void> _syncDeviceV676({bool offer=false,bool force=false}) async {
    final hadFull=_accessV55,hadFolder=_folderAccessV6762;
    await _accessStatusV55(offer:offer);
    if(mounted&&(_accessV55||_folderAccessV6762))await _refreshDeviceV54(force:force||offer||(!hadFull&&_accessV55)||(!hadFolder&&_folderAccessV6762));
  }
  Future<void> _refreshDeviceV54({bool force=false}) async {
    if(!mounted||_promptV55||(!_accessV55&&!_folderAccessV6762))return;
    if(_discoveringV54){_refreshAgainV55=_refreshAgainV55||force;return;}
    _discoveringV54=true;
    List<Map<String,dynamic>> decode(List<dynamic>? rows)=>(rows??[]).whereType<Map>().map((r)=>Map<String,dynamic>.from(r))
      .where((r)=>r['uri'] is String&&r['name'] is String).toList();
    void publish(List<Map<String,dynamic>> rows,{bool merge=false}){
      if(!mounted||(!_accessV55&&!_folderAccessV6762))return;
      bool permitted(Map<String,dynamic> row)=>_accessV55||(_folderAccessV6762&&row['source']=='folder');
      final map=<String,Map<String,dynamic>>{
        if(merge)for(final row in _deviceV54)if(permitted(row))row['uri'] as String:row,
        for(final row in rows)if(permitted(row))row['uri'] as String:row,
      };
      final updated=map.values.toList()..sort((a,b)=>((b['modified'] as num?)??0).compareTo((a['modified'] as num?)??0));
      final priority=updated.where((r)=>r['source']=='folder'||(r['uri'] as String).contains('/Download/')||(r['uri'] as String).contains('/Documents/')).take(180).toList();
      final ids=priority.map((r)=>r['uri']).toSet();
      final retained=[...priority,...updated.where((r)=>!ids.contains(r['uri'])).take(2000-priority.length)]..sort((a,b)=>((b['modified'] as num?)??0).compareTo((a['modified'] as num?)??0));
      setState(()=>_deviceV54=retained);
    }
    List<Map<String,dynamic>> firstPaintV677=[];
    try{
      if(_accessV55){
        // Fast public-directory metadata first; never wait for the full storage crawl.
        final recent=await _channel.invokeListMethod<dynamic>('recentDeviceV56');
        firstPaintV677=decode(recent);
        publish(firstPaintV677,merge:true);
        if(_deviceV54.isEmpty)publish(decode(await _channel.invokeListMethod<dynamic>('cachedDeviceV56')));
      }
      if(force||_lastFullDiscoveryV56==null||DateTime.now().difference(_lastFullDiscoveryV56!)>const Duration(minutes:3)){
        final rows=await _channel.invokeListMethod<dynamic>('listDeviceV54',{'grantedScopeOnly':true});
        if(!mounted)return;
        if(rows!=null){publish([...firstPaintV677,...decode(rows)]);_lastFullDiscoveryV56=DateTime.now();}
      }
    }catch(_){/* Existing archive and current valid previews remain available. */}
    finally{_discoveringV54=false;if(mounted&&_refreshAgainV55){_refreshAgainV55=false;unawaited(_refreshDeviceV54(force:true));}}
  }
  Future<void> _grantV54(String method) async{
    if(isBusy)return;
    try{await _channel.invokeMethod<bool>(method);await _syncDeviceV676(force:true);}
    catch(e){if(mounted)_notify('Dosya erişimi sağlanamadı.');}
  }
  Future<void> _openDeviceV54(Map<String,dynamic> row,{bool toolsMenu=false}) async {
    if(isBusy||!_indexReady)return;
    final uri=row['uri'] as String;
    final copyKey='$uri|${row['modified']}|${row['size']}';
    final existing=_deviceCopiesV54[copyKey];
    final matches=processedItems.where((i)=>i.path==existing&&File(i.path).existsSync());
    if(matches.isNotEmpty){if(toolsMenu)await _chooseToolForFile(matches.first);else _viewItem(matches.first);return;}
    setState(()=>isBusy=true);
    ProcessedItem? added;
    try{
      final meta=await _channel.invokeMapMethod<String,dynamic>('getFileMeta',{'uri':uri});
      final path=meta?['cachedPath'] as String?;
      if(path==null)throw StateError('File unavailable');
      final name=row['name'] as String;
      final paths=await _channel.invokeListMethod<String>('archiveDocuments',{'paths':[path],'names':[name]});
      if(!mounted||paths==null||paths.isEmpty)return;
      final item=ProcessedItem(path:paths.first,name:name,tool:'İçe aktarıldı',mimeType:_mimeForPath(name),createdAt:DateTime.now());
      setState((){processedItems.insert(0,item);_downloadsV53.add(item.path);_deviceCopiesV54[copyKey]=item.path;});
      added=item;await _persistFileIndex();
    }catch(e){if(mounted)_notify('Dosya erişimi sağlanamadı.');}
    finally{if(mounted)setState(()=>isBusy=false);}
    if(added!=null&&mounted){if(toolsMenu)await _chooseToolForFile(added);else _viewItem(added);}
  }
  Future<void> _openBuiltinV54(String kind,{bool toolsMenu=false}) async {
    if(isBusy||!_indexReady)return;
    final lang=selectedAppLang;
    final title=kind=='guide'?'TospikPDF V5.9.7 – ${_ui('Kullanım kılavuzu')}':kind=='quick'?'TospikPDF V5.9.7 – '+commerceTextV51(context,'Hızlı başlangıç','Quick start','Schnellstart'):kind=='notes'?_ui('Not sayfası'):_ui('Kontrol listesi');
    if(toolsMenu&&(kind=='guide'||kind=='quick')){
      final saved=processedItems.where((i)=>i.name=='$title.pdf'&&File(i.path).existsSync());
      if(saved.isNotEmpty){if(toolsMenu)await _chooseToolForFile(saved.first);else _viewItem(saved.first);return;}
    }
    setState(()=>isBusy=true);
    ProcessedItem? item;
    try{
      final path=await _channel.invokeMethod<String>('builtinPdfV54',{'kind':kind,'lang':lang});
      if(path==null||!mounted)return;
      if(!toolsMenu&&(kind=='guide'||kind=='quick')){
        setState(()=>isBusy=false);
        await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_PdfReaderPage(key:ValueKey('$kind-$lang-v597'),path:path,name:'$title.pdf',channel:_channel,onShare:()=>sharePaths([path]),onSave:()=>savePaths([path]))));
        return;
      }
      final paths=await _channel.invokeListMethod<String>('archiveDocuments',{'paths':[path],'names':['$title.pdf']});
      if(paths==null||paths.isEmpty||!mounted)return;
      final created=ProcessedItem(path:paths.first,name:'$title.pdf',tool:'İçe aktarıldı',mimeType:'application/pdf',createdAt:DateTime.now());
      setState((){processedItems.insert(0,created);});item=created;await _persistFileIndex();
    }catch(e){if(mounted)_notify('Dosya erişimi sağlanamadı.');}
    finally{if(mounted)setState(()=>isBusy=false);}
    if(item!=null&&mounted){if(toolsMenu)await _chooseToolForFile(item);else _viewItem(item);}
  }
  Future<void> _searchDocumentsV664() async {
    final scanner=currentTab==3;
    String query='';
    final chosen=await showModalBottomSheet<ProcessedItem>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final docs=processedItems.where((e)=>File(e.path).existsSync()&&(!scanner||(scannerSubTab==0?e.isImageScan:!e.isImageScan&&e.ext=='PDF'))&&e.name.toLowerCase().contains(query.toLowerCase())).toList();
      return SafeArea(child:SizedBox(height:MediaQuery.sizeOf(ctx).height*.65,child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(16,0,16,8),child:TextField(autofocus:true,onChanged:(v)=>update(()=>query=v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:_tr('search'),border:const OutlineInputBorder()))),
        if(!scanner)TextButton.icon(onPressed:(){Navigator.pop(ctx);Future<void>.delayed(const Duration(milliseconds:300),(){if(mounted)_allDeviceV54();});},icon:const Icon(Icons.phone_android),label:_UiText(_tr('browse'))),
        Expanded(child:docs.isEmpty?Center(child:_UiText(_tr('empty'))):ListView.builder(itemCount:docs.length,itemBuilder:(_,i)=>ListTile(leading:SizedBox(width:44,height:54,child:_archiveThumb(docs[i])),title:Text(docs[i].name,maxLines:2,overflow:TextOverflow.ellipsis),onTap:()=>Navigator.pop(ctx,docs[i]))))
      ])));
    }));
    if(chosen!=null&&mounted)_viewItem(chosen);
  }
  Future<void> _allDeviceV54() async {
    await _importFiles(startLocation:'default',stayHome:currentTab==0);
  }
  Future<void> _templatesV54() async{
    final type=await showModalBottomSheet<String>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.notes),title:const _UiText('Not sayfası'),onTap:()=>Navigator.pop(ctx,'notes')),
      ListTile(leading:const Icon(Icons.checklist),title:const _UiText('Kontrol listesi'),onTap:()=>Navigator.pop(ctx,'checklist')),
    ])));
    if(type!=null&&mounted)await _openBuiltinV54(type);
  }

  final List<String> _openedV53=[];
  final Set<String> _downloadsV53={};
  void _rememberOpened(String path){
    if(!mounted||!processedItems.any((i)=>i.path==path))return;
    setState((){
      _openedV53.remove(path);_openedV53.insert(0,path);
      if(_openedV53.length>30)_openedV53.removeLast();
    });
    _persistFileIndex();
  }

  bool _toolsList = false;
  (int,int)? _sizeAnalysisV668;
  bool _toolSession = false;
  int _workspaceTab = 0;
  bool _indexReady = false;
  List<_ToolInput> _toolInputs = [];
  List<_ToolInput> _comparisonInputsV685 = [];
  final Set<String> _favoriteTools = {};
  bool _favoriteDefaultsAppliedV667 = false;
  bool _indexLoadSucceededV667 = false;


  bool isBusy = false;
  bool showProcessing = false;
  bool showCompleted = false;
  bool _proCancelEnabledV66=false,_proCancelRequestedV66=false;
  double progress = 0.0;
  String processingStage = 'Hazırlanıyor...';
  String statusMessage = 'Bir araç seç, dosya al veya canlı kamerayla tara.';
  Timer? _progressTimer;
  int _progressEpochV64=0;
  String? _completedToolV665;
  double _progressBaseV64=0, _progressSpanV64=1;

  late final AnimationController _confettiController;
  late final List<_ConfettiParticle> _particles;

  static const Set<String> _extraToolIds = {"Resim Sıkıştır","PDF -> PowerPoint","PDF -> Excel","PowerPoint -> PDF","Excel -> PDF","JPG'e Dönüştür","JPG'den Dönüştür","Resmi Boyutlandır"};
  static const Set<String> _extraImages = {"JPG'e Dönüştür", "JPG'den Dönüştür", "Resmi Boyutlandır"};
  final Map<String, String> _extraValues = {};
  final Map<String,dynamic> _v46Options = {};
  bool _keepImageAspect = true;
  int _passwordRevision = 0;
  String _extraFormat = 'PNG';
  bool get _multiPick => _supportsMultiV671(selectedTool);
  bool _supportsMultiV671(String tool) => {'PDF Birleştir', 'PDF Sıkıştır', 'Resim Sıkıştır', 'PDF Oluştur', 'JPG -> PDF','PDF -> JPG','PDF -> Word','Word -> PDF','PDF -> PowerPoint','PDF -> Excel','PowerPoint -> PDF','Excel -> PDF','OCR PDF','TXT Dışa Aktar','PDF -> PDF/A'}.contains(tool) || _extraImages.contains(tool);

  final List<ToolSpec> tools = const [
    ToolSpec(id: 'PDF Birleştir', label: 'PDF Birleştir', shortLabel: 'PDF\nBirleştir', icon: Icons.merge_rounded, color: Color(0xFF238568), category: 'PDF'),
    ToolSpec(id: 'PDF Ayır', label: 'PDF Ayır', shortLabel: 'PDF\nAyır', icon: Icons.call_split_rounded, color: Color(0xFF238568), category: 'PDF'),
    ToolSpec(id: 'PDF Sıkıştır', label: 'PDF Sıkıştır', shortLabel: 'PDF\nSıkıştır', icon: Icons.compress_rounded, color: Color(0xFF7CB342), category: 'PDF'),
    ToolSpec(id: 'PDF -> Word', label: 'PDF -> Word', shortLabel: 'PDF\'den\nWord\'e', icon: Icons.description_rounded, color: Color(0xFF1E88E5), category: 'Dönüştür'),
    ToolSpec(id: 'Word -> PDF', label: 'Word -> PDF', shortLabel: 'Word\'den\nPDF\'ye', icon: Icons.picture_as_pdf_rounded, color: Color(0xFF1565C0), category: 'Dönüştür'),
    ToolSpec(id: 'PDF -> JPG', label: 'PDF -> JPG', shortLabel: 'PDF\'den\nJPG\'ye', icon: Icons.photo_library_rounded, color: Color(0xFFF9A825), category: 'Görsel'),
    ToolSpec(id: 'JPG -> PDF', label: 'Resimlerden PDF (JPG, PNG, WEBP)', shortLabel: 'JPG\'den\nPDF\'ye', icon: Icons.image_rounded, color: Color(0xFFFB8C00), category: 'Görsel'),
    ToolSpec(id: 'PDF Döndür', label: 'PDF Döndür', shortLabel: 'PDF\'yi\nDöndür', icon: Icons.rotate_right_rounded, color: Color(0xFF8E24AA), category: 'PDF'),
    ToolSpec(id: 'Sayfa Numaraları', label: 'Sayfa Numaraları', shortLabel: 'Sayfa\nNumaraları', icon: Icons.format_list_numbered_rounded, color: Color(0xFF5E35B1), category: 'PDF'),
    ToolSpec(id: 'Filigran', label: 'Filigran', shortLabel: 'Filigran\nEkle', icon: Icons.branding_watermark_rounded, color: Color(0xFFC2185B), category: 'PDF'),
    ToolSpec(id: 'PDF İmzala', label: 'Belge İmzala', shortLabel: 'Belge\nİmzala', icon: Icons.draw_rounded, color: Color(0xFF283593), category: 'PDF'),
    ToolSpec(id: 'OCR PDF', label: 'OCR PDF', shortLabel: 'OCR\nPDF', icon: Icons.document_scanner_rounded, color: Color(0xFF2E7D32), category: 'Dönüştür'),
    ToolSpec(id: 'PDF Oluştur', label: 'PDF Oluştur', shortLabel: 'PDF\nOluştur', icon: Icons.note_add_rounded, color: Color(0xFFEF6C00), category: 'PDF'),
    ToolSpec(id: 'TXT Dışa Aktar', label: 'TXT Dışa Aktar', shortLabel: 'TXT\nAktar', icon: Icons.text_snippet_rounded, color: Color(0xFF00897B), category: 'Dönüştür'),
    ToolSpec(id: 'Resim Sıkıştır', label: 'Resim Sıkıştır', shortLabel: 'Resim\nSıkıştır', icon: Icons.photo_size_select_small_rounded, color: Color(0xFF43A047), category: 'Görsel'),
    ToolSpec(id: "PDF -> PowerPoint", label: "PDF’den PowerPoint’e", shortLabel: "PDF’den PowerPoint’e", icon: Icons.slideshow, color: Color(0xFFE76F51), category: "Dönüştür"),
    ToolSpec(id: "PDF -> Excel", label: "PDF’den Excel’e", shortLabel: "PDF’den Excel’e", icon: Icons.table_chart, color: Color(0xFF388E3C), category: "Dönüştür"),
    ToolSpec(id: "PowerPoint -> PDF", label: "PowerPoint’ten PDF’ye", shortLabel: "PowerPoint’ten PDF’ye", icon: Icons.picture_as_pdf, color: Color(0xFFE76F51), category: "Dönüştür"),
    ToolSpec(id: "Excel -> PDF", label: "Excel’den PDF’ye", shortLabel: "Excel’den PDF’ye", icon: Icons.table_chart, color: Color(0xFF388E3C), category: "Dönüştür"),
    ToolSpec(id: "PDF'yi Düzenle", label: "PDF’yi Düzenle", shortLabel: "PDF’yi Düzenle", icon: Icons.edit, color: Color(0xFF8E24AA), category: "PDF"),
    ToolSpec(id: 'Metin Düzenle', label: 'Metin Düzenle', shortLabel: 'Metin Düzenle', icon: Icons.text_fields, color: Color(0xff12695e), category: 'PDF'),
    ToolSpec(id: 'Logo Stüdyosu', label: 'Logo Stüdyosu', shortLabel: 'Logo Stüdyosu', icon: Icons.auto_awesome, color: Color(0xff12695e), category: 'Görsel'),
    ToolSpec(id: "PDF Kilidini Aç", label: "PDF Kilidini Aç", shortLabel: "PDF Kilidini Aç", icon: Icons.lock_open, color: Color(0xFF1565C0), category: "PDF"),
    ToolSpec(id: "PDF'yi Koru", label: "PDF’yi Koru", shortLabel: "PDF’yi Koru", icon: Icons.lock, color: Color(0xFF1565C0), category: "PDF"),
    ToolSpec(id: "PDF Organize Et", label: "PDF Organize Et", shortLabel: "PDF Organize Et", icon: Icons.reorder, color: Color(0xFF238568), category: "PDF"),
    ToolSpec(id: "PDF'yi Onar", label: "PDF’yi Onar", shortLabel: "PDF’yi Onar", icon: Icons.build, color: Color(0xFF43A047), category: "PDF"),
    ToolSpec(id: "PDF -> PDF/A", label: "PDF → PDF/A", shortLabel: "PDF → PDF/A", icon: Icons.archive, color: Color(0xFF00897B), category: "Dönüştür"),
    ToolSpec(id: "PDF'yi Kırp", label: "PDF’yi Kırp", shortLabel: "PDF’yi Kırp", icon: Icons.crop, color: Color(0xFF8E24AA), category: "PDF"),
    ToolSpec(id: "JPG'e Dönüştür", label: "JPG’ye Dönüştür", shortLabel: "JPG’ye Dönüştür", icon: Icons.image, color: Color(0xFF1E88E5), category: "Görsel"),
    ToolSpec(id: "JPG'den Dönüştür", label: "JPG’den Dönüştür", shortLabel: "JPG’den Dönüştür", icon: Icons.photo_library, color: Color(0xFF1E88E5), category: "Görsel"),
    ToolSpec(id: "Resmi Boyutlandır", label: "Resmi Boyutlandır", shortLabel: "Resmi Boyutlandır", icon: Icons.aspect_ratio, color: Color(0xFF00897B), category: "Görsel"),
    ToolSpec(id: "Metinden DOCX", label: "Metinden DOCX", shortLabel: "Metinden DOCX", icon: Icons.description, color: Color(0xFF1565C0), category: "Dönüştür"),
    ToolSpec(id: 'Akıllı Form Doldur', label: 'Akıllı Form Doldur', shortLabel: 'Akıllı Form Doldur', icon: Icons.fact_check, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'Hedef Boyuta Sıkıştır', label: 'Hedef Boyuta Sıkıştır', shortLabel: 'Hedef Boyuta Sıkıştır', icon: Icons.compress, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'Kalıcı Bilgi Gizle', label: 'Kalıcı Bilgi Gizle', shortLabel: 'Kalıcı Bilgi Gizle', icon: Icons.visibility_off, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'Profesyonel Okuyucu', label: 'Metni Sesli Oku', shortLabel: 'Metni Sesli Oku', icon: Icons.menu_book, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'PDF Resimlerini Çıkar', label: 'Belgeden Görsel Çıkar', shortLabel: 'Belgeden Görsel Çıkar', icon: Icons.collections, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'PDF Karşılaştır', label: 'Belge Karşılaştır', shortLabel: 'Belge Karşılaştır', icon: Icons.compare_arrows, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'Kimlik Tara', label: 'Kimlik Tara', shortLabel: 'Kimlik Tara', icon: Icons.badge, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'Kitap Tara', label: 'Kitap Tara', shortLabel: 'Kitap Tara', icon: Icons.auto_stories, color: Color(0xFF12695E), category: 'Profesyonel'),
    ToolSpec(id: 'Diğer Çeviriler', label: 'Dosya Dönüştürücü', shortLabel: 'Dosya Dönüştürücü', icon: Icons.swap_horiz, color: Color(0xFF12695E), category: 'Dönüştür'),
    ToolSpec(id: 'Fiş ve Fatura Bilgileri', label: 'Fiş ve Fatura', shortLabel: 'Fiş ve Fatura', icon: Icons.receipt_long, color: Color(0xFF12695E), category: 'Profesyonel'),

  ];

  Future<List<Offset>> _detectCornersForPath(String path, {List<Offset> seed = const [], bool partialGallery = false}) async {
    try {
      final res = await _channel.invokeListMethod<dynamic>(
        'detectDocumentCorners',
        {'path': path, 'partialGallery': partialGallery, if (_validScanQuad(seed)) 'seed': seed.map((c) => [c.dx,c.dy]).toList()},
      );
      return _readScanQuad(res);
    } catch (_) {}
    return <Offset>[];
  }

  Future<String?> _renderCroppedPreview(ScanPageDraft draft, {int? maxSide}) async {
    try {
      final outPath = await _channel.invokeMethod<String>(
        'cropPreviewPage',
        {
          'maxSide': maxSide ?? 2000,
          'path': draft.sourcePath,
          'filter': draft.filter,
          'eraseRegionsV674': draft.eraseRegionsV674.map((r)=>[r.left,r.top,r.right,r.bottom]).toList(),
          'eraseBrushV683':draft.eraseBrushV683.map((p)=>p.toMap()).toList(),
          'stampV674': draft.stampV674,
          'watermarkText': draft.watermarkText,
          'textOverlaysV715': _scanOverlayPayloadV715(draft),
          'inkOnlyV675':draft.inkOnlyV675,'sharpenV675':draft.sharpenV675,
          'signaturePath':draft.signaturePath,
          'signatureXV675':draft.signatureXV675,'signatureYV675':draft.signatureYV675,'signatureWidthV675':draft.signatureWidthV675,'signatureAngleV701':draft.signatureAngleV701,
          'rotateDeg': ((draft.rotateDeg % 360) + 360) % 360,
          'contrast': draft.contrast,
          'brightness': draft.brightness,
          'distortionEnabled': draft.distortionEnabled,
          'corners': draft.corners
              .map((c) => [c.dx.clamp(0.0, 1.0), c.dy.clamp(0.0, 1.0)])
              .toList(),
        },
      );
      if (outPath != null && outPath.isNotEmpty && File(outPath).existsSync()) {
        return outPath;
      }
    } catch (_) {}
    return null;
  }

  AppStrings get _strings=>AppStrings(selectedAppLang);
  String _tr(String key)=>_strings.get(key);
  String _toolLabel(ToolSpec t)=>_strings.tool(t.id,t.label);
  String _toolTitle(String id)=>_strings.tool(id,tools.firstWhere((t)=>t.id==id,orElse:()=>ToolSpec(id:id,label:id,shortLabel:id,icon:Icons.description,color:Colors.grey,category:'PDF')).label);
  String _categoryLabel(String category)=>category=='Profesyonel'?(selectedAppLang=='de'?'Profi':selectedAppLang=='en'?'Professional':category):category=='Tümü'?_tr('all'):category=='Dönüştür'?_tr('convert'):category=='Görsel'?_tr('image'):category;

  @override
  void initState() {
    super.initState();
    selectedAppLang=widget.initialLanguage;
    _commerce=CommerceV51(enabled: widget.enableCommerce,
      verifyPurchase:_accountV58.serverConfigured&&_accountV58.configured?(purchase)=>_accountV58.verifyPurchase(purchase.productID,purchase.verificationData.serverVerificationData):null,
      canBuy:()=>_accountV58.signedIn&&_accountV58.verified,
      purchaseOwner:()=>_accountV58.uid,
      canPresentConsent: ()=>mounted && !isBusy && !_toolSession && !showProcessing && !showCompleted && (currentTab==0 || currentTab==4));

    _accountV58.addListener(_accountChangedV58);
    unawaited(_accountV58.hydrate());
    _commerce.addListener(_commerceChangedV58);
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    const palette = [
      Color(0xFF34C759),
      Color(0xFFE53935),
      Color(0xFF1E88E5),
      Color(0xFFFFB300),
      Color(0xFF8E24AA),
    ];
    final rng = math.Random(42);
    _particles = List.generate(28, (i) {
      return _ConfettiParticle(
        angle: (i / 28) * math.pi * 2 + (rng.nextDouble() - 0.5) * 0.25,
        speed: 85 + rng.nextDouble() * 115,
        size: 6 + rng.nextDouble() * 6,
        color: palette[i % palette.length],
        spin: (rng.nextDouble() - 0.5) * 8,
      );
    });
    final settingsReady=_loadSettingsPrefs();
    WidgetsBinding.instance.addObserver(this);
    _loadFileIndex();
    _loadAppInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await settingsReady;
      if(!mounted)return;
      _startupReadyV55=true;
      unawaited(_syncDeviceV676(offer:true));
      if(widget.enableCommerce&&WidgetsBinding.instance.lifecycleState==AppLifecycleState.resumed)unawaited(_commerce.start());
    });

  }

  String? _lastUidV58;
  bool _lastVerifiedV58=false;
  void _commerceChangedV58(){if(mounted){setState((){});if(currentTab==1&&_filesOverview)unawaited(_refreshCloudCardsV662());}}
  void _accountChangedV58(){
    if(!mounted)return;
    final changed=_lastUidV58!=_accountV58.uid;
    final becameVerified=!_lastVerifiedV58&&_accountV58.verified;
    _lastUidV58=_accountV58.uid;_lastVerifiedV58=_accountV58.verified;
    if(changed||!_accountV58.verified)_commerce.clearEntitlementV58();
    setState((){isSignedIn=_accountV58.signedIn;profileName=_accountV58.name;profileEmail=_accountV58.email;});
    if((changed||becameVerified)&&_accountV58.verified)unawaited(_commerce.restore());
  }
  Future<void> _openAccountV58() async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_AccountPageV58(account:_accountV58,channel:_channel,commerce:_commerce,pickPhoto:()async{
      if(!mounted)return null;
      final source=await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:Text(commerceTextV51(ctx,'Profil fotoğrafı','Profile photo','Profilfoto')),children:[
        SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,'gallery'),child:const _UiText('Galeri')),
        SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,'camera'),child:const _UiText('Kamera')),
      ]));
      if(source=='camera'){
        final granted=await _channel.invokeMethod<bool>('requestCameraPermission');
        return granted==true?await _channel.invokeMethod<Uint8List>('profileCameraV58'):null;
      }
      if(source!='gallery')return null;
      final files=await _pickToolSourcesV665('image/*',false);
      if(files.isEmpty)return null;
      final bytes=await File(files.first.path).readAsBytes();
      if(bytes.length>15*1024*1024)throw StateError('Image too large');
      final codec=await ui.instantiateImageCodec(bytes,targetWidth:256,targetHeight:256);
      try{final frame=await codec.getNextFrame();try{return (await frame.image.toByteData(format:ui.ImageByteFormat.png))?.buffer.asUint8List();}finally{frame.image.dispose();}}finally{codec.dispose();}
    })));
  }
  ThemeMode _themeModeFor(String key)=>key=='dark'?ThemeMode.dark:key=='light'?ThemeMode.light:ThemeMode.system;
  Future<void> _loadAppInfo() async {
    try {
      final info=await _channel.invokeMapMethod<String,dynamic>('appInfoV47');
      if(!mounted||info==null)return;
      setState((){_installedVersion=info['version']?.toString()??'';_installedBuild=info['build']?.toString()??'';});
    }catch(_){}
  }
  Future<void> _loadSettingsPrefs() async {
    try {
      final prefs=await _channel.invokeMapMethod<String,dynamic>('loadSettingsPrefs');
      if(prefs==null||!mounted)return;
      setState((){
        // Older versions saved simulated sign-ins. Do not treat them as real accounts.
        isSignedIn=_accountV58.signedIn;authProvider='none';profileName=_accountV58.name;profileEmail=_accountV58.email;
        askBeforeMobileData=prefs['askBeforeMobileData'] as bool? ?? true;
        final lang=prefs['appLang'] as String?;
        if(lang!=null&&AppStrings.languageNames.containsKey(lang))selectedAppLang=lang;
        final langs=(prefs['ocrLangs'] as List?)?.whereType<String>().toSet();
        if(langs!=null&&langs.isNotEmpty)selectedOcrLangs={_v45Script(langs)};
        final theme=prefs['theme'];
        if(['system','light','dark'].contains(theme))_themeChoice=theme as String;
        final quality=prefs['scanQuality'];
        if(['high','balanced','small'].contains(quality))_scanQuality=quality as String;
        final format=prefs['scanFormat'];
        if(['PDF','JPG','PNG'].contains(format))_scanFormat=format as String;
      });
      widget.onLanguageChanged(selectedAppLang);
      widget.onThemeChanged(_themeModeFor(_themeChoice));
    }catch(_){}
  }

  Future<void> _saveSettingsPrefs() async {
    try {
      await _channel.invokeMethod<void>('saveSettingsPrefs',{
        'isSignedIn':false,'provider':'none','profileName':'','profileEmail':'',
        'askBeforeMobileData':askBeforeMobileData,'appLang':selectedAppLang,
        'ocrLangs':selectedOcrLangs.toList(),'theme':_themeChoice,
        'darkMode':_themeChoice=='dark','scanQuality':_scanQuality,'scanFormat':_scanFormat,
      });
    }catch(e){if(mounted)_notify(_errorV664(e));}
  }

  Future<void> _shareApp() async {
    const shareText =
        'Tospik Tarayıcı & PDF ile belgelerini tara, düzenle, dönüştür ve PDF olarak paylaş!';
    try {
      await _channel.invokeMethod<void>('shareText', {'text': shareText});
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: shareText));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: _UiText('Paylaşım metni panoya kopyalandı.')),
      );
    }
  }

  Future<void> _openSupportPage() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _SupportFormPage(
          channel: _channel,
          defaultName: isSignedIn ? profileName : '',
          defaultEmail: isSignedIn ? profileEmail : '',
        ),
      ),
    );
  }

  @override
  void dispose() {
    _toolSearchFocusV664.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _progressTimer?.cancel();
    _deviceTimerV55?.cancel();
    _accountV58.removeListener(_accountChangedV58);
    _commerce.removeListener(_commerceChangedV58);
    _accountV58.dispose();
    _commerce.dispose();
    _confettiController.dispose();
    _splitController.dispose();
    _createTitleController.dispose();
    _createBodyController.dispose();
    super.dispose();
  }

  int? _activeTaskV695;
  void _startProgressSimulation(String tool) {
    _activeTaskV695=null;
    _progressTimer?.cancel();
    _completedToolV665=tool;
    _comparisonInputsV685=_toolSession?List<_ToolInput>.of(_toolInputs):[];
    setState(() {
      showProcessing = true;
      showCompleted = false;
      fabMenuOpen = false;
      progress = 0;
      _progressBaseV64=0; _progressSpanV64=1;
      processingStage = _tr('working');
    });

    final epoch=++_progressEpochV64;
    unawaited(_channel.invokeMethod<void>('resetProgressV64').catchError((_){}));
    _progressTimer=Timer.periodic(const Duration(milliseconds:260), (_) async {
      try {
        final detail=await _channel.invokeMapMethod<String,dynamic>('progressDetailV689').catchError((_)=>null);
        final raw=(detail?['value'] as num?)??await _channel.invokeMethod<num>('progressV64');
        if(!mounted||!showProcessing||epoch!=_progressEpochV64||raw==null)return;
        final taskId=(detail?['taskId'] as num?)?.toInt();
        if(taskId!=null&&taskId>0&&taskId!=_activeTaskV695)setState(()=>_activeTaskV695=taskId);
        final phase=switch(detail?['phase']){'source'=>_v670('Görsel kaynak hazırlanıyor','Preparing visual source','Bildquelle wird vorbereitet'),'ocr'=>_v670('Metin tanınıyor','Recognizing text','Texterkennung'),'ocr_alternate'=>_v670('Alternatif OCR','Alternative OCR','Alternative Texterkennung'),'regions'=>_v670('Görseller ve metinler ayrılıyor','Separating images and text','Bilder und Text werden getrennt'),'layout'=>_v670('Belge düzeni oluşturuluyor','Building layout','Layout wird erstellt'),'export'=>_v670('Dosya oluşturuluyor','Writing document','Datei wird erstellt'),_=>''};
        if(phase.isNotEmpty&&phase!=processingStage)setState(()=>processingStage=phase);
        final next=(_progressBaseV64+_progressSpanV64*raw.toDouble()).clamp(0.0,0.99).toDouble();
        if(raw.toDouble()>0&&next>progress)setState(()=>progress=next);
      }catch(_){}
    });
  }

  void _finishProgress({required bool success}) {
    _progressTimer?.cancel();
    if (!mounted) return;
    setState(() {
      progress = success ? 1.0 : 0.0;
      showProcessing = false;
      showCompleted = success;
      isBusy = false;
      if (success) _toolSession = false;
    });
    if (success) {
      _confettiController.forward(from: 0);
    }
  }

  String _mimeForTool(String tool) {
    if (tool == 'PowerPoint -> PDF') return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    if (tool == 'Excel -> PDF') return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    if (_extraImages.contains(tool)) return 'image/*';
    if (tool == 'Word -> PDF') {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (tool == 'JPG -> PDF' || tool == 'Resim Sıkıştır') {
      return 'image/*';
    }
    return 'application/pdf';
  }

  String _formatSize(int? bytes) {
    if (bytes == null || bytes < 0) return _tr('unknown');
    if (bytes == 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if(bytes<1024*1024*1024)return '${(bytes/(1024*1024)).toStringAsFixed(2)} MB';
    return '${(bytes/(1024*1024*1024)).toStringAsFixed(2)} GB';
  }

  ProcessedItem? _itemForPath(String path) {
    for (final item in processedItems) {
      if (item.path == path) return item;
    }
    return null;
  }

  String _fileNameFromPath(String path) {
    final parts = path.split('/');
    return parts.isEmpty ? 'cikti' : parts.last;
  }

  String _mimeForPath(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.svg')) return 'image/svg+xml';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.bmp')) return 'image/bmp';
    if (lower.endsWith('.heic')) return 'image/heic';
    if (lower.endsWith('.heif')) return 'image/heif';
    if (lower.endsWith('.tif') || lower.endsWith('.tiff')) return 'image/tiff';
    if (lower.endsWith('.pptx')) return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    if (lower.endsWith('.xlsx')) return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    if (lower.endsWith('.txt')) return 'text/plain';
    if (lower.endsWith('.csv')) return 'text/csv';
    if (lower.endsWith('.md') || lower.endsWith('.markdown')) return 'text/markdown';
    if (lower.endsWith('.html') || lower.endsWith('.htm')) return 'text/html';
    if (lower.endsWith('.rtf')) return 'application/rtf';
    if (lower.endsWith('.epub')) return 'application/epub+zip';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    return 'application/octet-stream';
  }

  String _mimeForPaths(List<String> paths) {
    if (paths.isEmpty) return 'application/octet-stream';
    final types = paths.map(_mimeForPath).toSet();
    if (types.length == 1) return types.first;
    return 'application/octet-stream';
  }

  String _formatDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}.${two(dt.month)}.${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  Map<String, dynamic> _itemJson(ProcessedItem item) => {
    'path': item.path, 'name': item.name, 'tool': item.tool,
    'mime': item.mimeType, 'created': item.createdAt.toIso8601String(),
    'previews': item.pagePreviewPaths, 'imageScan': item.isImageScan,
    if(item.templateV671!=null)'templateV671':item.templateV671,
  };

  List<ProcessedItem> _readItems(dynamic raw) {
    final result = <ProcessedItem>[];
    if (raw is! List) return result;
    for (final entry in raw) {
      try {
        final m = Map<String, dynamic>.from(entry as Map);
        final path = m['path'] as String;
        if (!File(path).existsSync()) continue;
        result.add(ProcessedItem(path: path, name: m['name'] as String,
          tool: m['tool'] as String, mimeType: m['mime'] as String,
          createdAt: DateTime.parse(m['created'] as String),
          pagePreviewPaths: ((m['previews'] as List?) ?? []).whereType<String>()
              .where((p) => File(p).existsSync()).toList(),
          isImageScan: m['imageScan'] == true,templateV671:m['templateV671'] is Map?Map<String,dynamic>.from(m['templateV671'] as Map):null));
      } catch (_) { /* Ignore malformed individual records. */ }
    }
    return result;
  }

  Future<void> _loadFileIndex() async {
    try {
      final raw = await _channel.invokeMethod<String>('loadFileIndex');
      if (!mounted) return;
      if (raw != null && raw.isNotEmpty) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        setState(() {
          processedItems = [...processedItems, ..._readItems(data['files'])];
          _trashItems = _readItems(data['trash']);
          _openedV53.addAll(((data['openedV53'] as List?)??[]).whereType<String>().take(30));
          _downloadsV53.addAll(((data['downloadsV53'] as List?)??[]).whereType<String>());
          final copies=data['deviceCopiesV54'];
          if(copies is Map)for(final e in copies.entries){if(e.key is String&&e.value is String)_deviceCopiesV54[e.key as String]=e.value as String;}

          _folders.load(data['foldersV52'], {...processedItems.map((i)=>i.path), ..._trashItems.map((i)=>i.path)});
          if (['recent','oldest','name','size'].contains(data['sortV52'])) _fileSort = data['sortV52'] as String;
          gridViewFiles = data['gridV52'] == true;
          _toolsList = data['toolsListV52'] == true;
          _favorites.addAll(((data['favorites'] as List?) ?? []).whereType<String>());
          if (data['favoriteTools'] is List) {
            _favoriteTools
              ..clear()
              ..addAll((data['favoriteTools'] as List).whereType<String>().map((id)=>id=='Fiş ve Fatura Tara'?'Fiş ve Fatura Bilgileri':id));
          }
          _favoriteDefaultsAppliedV667 = data['favoriteDefaultsAppliedV667'] == true;
        });
      }
      _indexLoadSucceededV667 = true;
      if (!_favoriteDefaultsAppliedV667) {
        setState(() {
          final merged=migratedFavoriteToolsV667(_favoriteTools,initialized:false);
          _favoriteTools..clear()..addAll(merged);
          _favoriteDefaultsAppliedV667 = true;
        });
        // The migration is persisted before returning; removed favorites stay removed.
        _indexReady = true;
        await _persistFileIndex();
      }
    } catch (e) {
      if (mounted) _notify(_errorV664(e));
    } finally {
      if (mounted) setState(() => _indexReady = true);
    }
  }

  Future<void> _persistFileIndex({bool strict=false}) async {
    if (!_indexReady) return;
    try {
      await _channel.invokeMethod<void>('saveFileIndex', {'index': jsonEncode({
        'files': processedItems.map(_itemJson).toList(),
        'trash': _trashItems.map(_itemJson).toList(),
        'favorites': _favorites.toList(),
        'openedV53': _openedV53.where((p)=>processedItems.any((i)=>i.path==p)).toList(),
        'downloadsV53': _downloadsV53.where((p)=>processedItems.any((i)=>i.path==p)).toList(),
        'deviceCopiesV54':{for(final e in _deviceCopiesV54.entries)if(processedItems.any((i)=>i.path==e.value))e.key:e.value},

        'favoriteTools': _favoriteTools.toList(),
        'favoriteDefaultsAppliedV667': _favoriteDefaultsAppliedV667,
        'foldersV52': _folders.toJson(), 'sortV52': _fileSort, 'gridV52': gridViewFiles, 'toolsListV52': _toolsList,
      })});
    } catch (e) {
      if(strict)rethrow;
      if (mounted) _notify(_errorV664(e));
    }
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _UiText(message)));
  }

  Future<void> _registerOutputs(
    List<String> paths,
    String tool, {
    List<String> pagePreviewPaths = const [],
    bool isImageScan = false,
    String? customName,
    bool strictIndex=false,
    Map<String,dynamic>? templateV671,
  }) async {
    if (paths.isEmpty) throw PlatformException(code: 'EMPTY_OUTPUT', message: 'Çıktı dosyası oluşmadı.');
    if(mounted&&showProcessing)setState((){processingStage=_ui('Dosyalar arşivleniyor…');progress=math.max(progress,.90);});
    final all = [...paths, ...pagePreviewPaths];
    final archived = await _channel.invokeListMethod<String>('archiveDocuments', {
      'paths': all, 'names': [
        for (var i = 0; i < paths.length; i++) officeArchiveNameV719(paths[i],customName ?? _shortOutputName(_fileNameFromPath(paths[i]), tool, i, paths.length)),
        for (final path in pagePreviewPaths) _fileNameFromPath(path),
      ],
    });
    if (archived == null || archived.length != all.length) {
      throw PlatformException(code: 'ARCHIVE_ERR', message: 'Belgeler kaydedilemedi.');
    }
    if (!mounted) return;
    final stored = archived.take(paths.length).toList();
    final previews = archived.skip(paths.length).toList();
    final now = DateTime.now();
    final added = stored.map((p) => ProcessedItem(
      path: p, name: customName==null?_fileNameFromPath(p):officeArchiveNameV719(p,customName), tool: tool,
      mimeType: _mimeForPath(p), createdAt: now,
      pagePreviewPaths: previews, isImageScan: isImageScan,templateV671:templateV671,
    )).toList();
    setState(() {
      outputPaths = stored;
      processedItems = [...added, ...processedItems];
    });
    await _persistFileIndex(strict:strictIndex||showProcessing);
    if(showProcessing)_completedToolV665=tool;
  }

  String _shortOutputName(String source, String tool, int index, int total) {
    // Generated UUIDs are implementation identifiers, not display names.
    source=source.replaceAll(RegExp(r'[_-][0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',caseSensitive:false),'');
    if (!RegExp(r'[_-]\d{10,}(?=[_.-]|$)').hasMatch(source)) return source;
    final dot = source.lastIndexOf('.');
    if (dot <= 0) return source;
    final ext = source.substring(dot);
    final now = DateTime.now();
    String pad(int n) => n.toString().padLeft(2, '0');
    final stamp = '${now.year}${pad(now.month)}${pad(now.day)}_${pad(now.hour)}${pad(now.minute)}${pad(now.second)}';
    final prefix = switch (tool) {
      'PDF Birleştir' => 'Merge',
      'PDF Ayır' => 'Split',
      'PDF Sıkıştır' => 'Compress',
      'PDF Oluştur' => 'Document',
      'Metinden DOCX' => 'Document',
      'Belge Tara' || 'Taranan Görsel' => 'Scan',
      _ => 'Tospik',
    };
    return '${prefix}_$stamp${total > 1 ? '_${index + 1}' : ''}$ext';
  }

  Future<bool> _ensureCameraPermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestCameraPermission');
      if (granted == true) return true;
      if (mounted) {
        setState(() => statusMessage = 'Kamera izni verilmedi.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: _UiText('Canlı tarama için kamera izni gerekli.')),
        );
      }
      return false;
    } on PlatformException catch(e) {
      _notify(_errorV664(e));
      return false;
    }
  }

  Future<void> _scanJournalQueueV714=Future<void>.value();
  bool _scanJournalWarnedV714=false;
  Future<bool> _checkpointScanV714(List<ScanPageDraft> pages,String? profile) async {
    if(pages.isEmpty||pages.length>200)return false;
    String payload; List<String> paths;
    try{payload=scanDraftPayloadV714(pages,profile);paths=scanDraftMediaV714(pages);}
    catch(_){return false;}
    final task=_scanJournalQueueV714.then((_)=>_channel.invokeMethod<bool>('scanRecoveryV714',{'op':'write','payload':payload,'paths':paths}));
    _scanJournalQueueV714=task.then<void>((_){},onError:(Object _,StackTrace __){});
    try{return await task==true;}
    on MissingPluginException{return false;}
    catch(_){
      if(mounted&&!_scanJournalWarnedV714){_scanJournalWarnedV714=true;_notify(_v670('Tarama taslağı saklanamadı. Belgenizi kaydedin.','Scan draft could not be stored. Save your document.','Scanentwurf konnte nicht gespeichert werden. Dokument speichern.'));}
      return false;
    }
  }
  Future<bool> _clearScanRecoveryV714()async{
    await _scanJournalQueueV714;
    try{return await _channel.invokeMethod<bool>('scanRecoveryV714',{'op':'clear'})==true;}
    on MissingPluginException{return true;}
    catch(_){if(mounted)_notify(_v670('Tarama taslağı temizlenemedi.','Scan draft could not be cleared.','Scanentwurf konnte nicht gelöscht werden.'));return false;}
  }
  // Called before starting a new scanner session. A pending session is never
  // overwritten merely because the user opens a different scanner mode.
  Future<bool> _offerScanRecoveryV714()async{
    ({String? profile,List<ScanPageDraft> pages})? recovered;
    bool corrupt=false;
    try{
      final record=await _channel.invokeMapMethod<String,dynamic>('scanRecoveryV714',{'op':'read'});
      if(record==null||record.isEmpty)return false;
      recovered=scanDraftRestoreV714(record['payload'] as String,Map<String,String>.from(record['paths'] as Map));
    }on MissingPluginException{return false;}
    catch(_){corrupt=true;}
    if(!mounted)return true;
    final choice=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(_v670('Kaydedilmemiş tarama','Unsaved scan','Nicht gespeicherter Scan')),
      content:Text(corrupt?_v670('Taslak okunamadı. Silmeden yeni tarama başlatılmaz.','Draft could not be read. Discard it before starting a new scan.','Entwurf nicht lesbar. Vor einem neuen Scan verwerfen.'):
        _v670('${recovered!.pages.length} sayfalık yerel taslak bulundu.','Local draft found (${recovered!.pages.length} pages).','Lokaler Entwurf gefunden (${recovered!.pages.length} Seiten).')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,'cancel'),child:const _UiText('İptal')),
        TextButton(onPressed:()=>Navigator.pop(ctx,'discard'),child:Text(_v670('Taslağı sil','Discard draft','Entwurf löschen'))),
        if(!corrupt)FilledButton(onPressed:()=>Navigator.pop(ctx,'restore'),child:Text(_v670('Kurtar','Recover','Wiederherstellen')))],
    ));
    if(!mounted)return true;
    if(choice=='discard')return !await _clearScanRecoveryV714();
    if(choice=='restore'&&recovered!=null)await _reviewScanBatch(recovered.pages,profile:recovered.profile,restoredV714:true);
    return true;
  }

  bool _scannerRouteActive = false;
  bool _bookTransitionV672=false;
  final _scanSettingsV598 = _ScanSessionSettings();

  // Keep the scanner route alive during crop; Android analysis is suspended.
  Future<List<ScanPageDraft>> _captureScanSession(List<ScanPageDraft> existing,{String? profile,int? retakeIdSide,ValueChanged<String?>? onProfileV677}) async {
    String? activeProfile=profile;
    final added = <ScanPageDraft>[];
    if(_cardProfileV677(profile)&&existing.length>=2)return added;
    if (!await _ensureCameraPermission() || !mounted) return added;
    await Navigator.push<_CapturedScan>(context, PageRouteBuilder<_CapturedScan>(
      transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => _LiveCameraScannerPage(
        channel: _channel, pages: existing, settings: _scanSettingsV598, profile:profile, retakeIdSide:retakeIdSide,
        onProfileV677:onProfileV677==null?null:(v){activeProfile=v;onProfileV677(v);},
        previousLiveCorners: const [], waitForNext: false,
        onGalleryV693:(limit)async{final pages=await _pickScanGalleryPages(profile:activeProfile,limit:limit);added.addAll(pages);return pages;},
        onCrop: (captured) async {
          final page = activeProfile=='Akıllı Sayım'?ScanPageDraft(id:captured.path,sourcePath:captured.path,filter:'original',contrast:1,brightness:0,corners:_fullScanFrame):await _editScanPath(captured.path, captured: captured, cropOnly: true, profile:activeProfile);
          if (page != null) { added.add(page); }
          else { try { await File(captured.path).delete(); } catch (_) {} }
          return page;
        },
      )));
    return added;
  }

  Future<void> openLiveCameraScanner() async {
    if (isBusy || _scannerRouteActive) return;
    _scannerRouteActive = true;
    try {
      setState(() => fabMenuOpen = false);
      if(await _offerScanRecoveryV714()||!mounted)return;
      String? profile;
      var pages=await _captureScanSession(const [],onProfileV677:(v){profile=v;if(mounted)setState(()=>_bookTransitionV672=v=='Kitap Tara');});
      if(!mounted||pages.isEmpty)return;
      if(profile=='Kitap Tara'){setState(()=>_bookTransitionV672=true);pages=await _splitBookPagesV670(pages);}
      if(pages.isNotEmpty&&mounted)await _reviewScanBatch(pages,profile:profile);

    } finally { _scannerRouteActive = false; if(mounted&&_bookTransitionV672)setState(()=>_bookTransitionV672=false); }
  }

  Future<void> _professionalScanV65(String profile) async{
    if(isBusy||_scannerRouteActive)return;
    // Direct capture; Android camera permission remains mandatory.
    if(!mounted)return;
    _scannerRouteActive=true;
    if(profile=='Kitap Tara')setState(()=>_bookTransitionV672=true);
    try{
      if(await _offerScanRecoveryV714()||!mounted)return;
      var pages=await _captureScanSession(const [],profile:profile);
      if(!mounted||pages.isEmpty)return;
      if(_cardProfileV677(profile)&&pages.length!=2){
        _notify('Kimlik için ön ve arka iki yüzü kontrol et; inceleme ekranında eksik yüzü ekleyebilirsin.');
      }
      if(profile=='Kitap Tara'){pages=await _splitBookPagesV670(pages);if(pages.isEmpty)return;}
      if(mounted)await _reviewScanBatch(pages,profile:profile);
    }catch(e){_notify(_errorV664(e));}finally{_scannerRouteActive=false;if(mounted&&_bookTransitionV672)setState(()=>_bookTransitionV672=false);}
  }

  Future<List<ScanPageDraft>> _splitBookPagesV670(List<ScanPageDraft> pages)async{
    final result=<ScanPageDraft>[];
    for(final d in pages){
      final path=await _renderCroppedPreview(d,maxSide:2600);
      if(path==null||!mounted)continue;
      final paths=await Navigator.push<List<String>>(context,MaterialPageRoute(builder:(_)=>_BookSplitV670(path:path,channel:_channel)));
      if(paths==null)return [];
      if(paths.length==1){result.add(d);continue;}
      for(final half in paths){result.add(ScanPageDraft(id:half,sourcePath:half,filter:'original',contrast:1,brightness:0,corners:const [Offset.zero,Offset(1,0),Offset(1,1),Offset(0,1)]));}
    }
    return result;
  }

  Future<ScanPageDraft?> _editScanPath(String path, {
    ScanPageDraft? existing, _CapturedScan? captured, bool cropOnly = false,
    bool skipCrop = false, String? profile,
  }) async {
    if (!mounted) return null;
    final draft = ScanPageDraft(
      id: existing?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
      sourcePath: path,
      processedPreviewPath: existing?.processedPreviewPath,
      filter: existing?.filter ?? (['Beyaz Tahta','Fotoğraf İyileştirme','Sertifika','Banka Kartı','Genel Kart'].contains(profile)?scannerFilterV693(profile):_cardProfileV677(profile)||['Pasaport','Vesikalık','İmza','Kitap Tara','Akıllı Sil','Metin OCR'].contains(profile)||captured?.screenModeV601==true||captured?.objectModeV602==true?'original':'paper'),
      contrast: existing?.contrast ?? 1.0,
      brightness: existing?.brightness ?? 0.0,
      corners: List<Offset>.of(existing?.corners ?? captured?.corners ?? const <Offset>[]),
      captureSeed: List<Offset>.of(existing?.captureSeed ?? captured?.corners ?? const <Offset>[]),
      captureFallback: existing?.captureFallback ?? (captured?.liveFallback ?? false),
      captureAnalyzed: existing?.captureAnalyzed ?? (captured != null),
      softFocus: existing?.softFocus ?? captured?.softFocus ?? false,
      distortionEnabled: existing?.distortionEnabled ?? (captured != null && !captured.objectModeV602&&profile!='Metin OCR'),
      rotateDeg: existing?.rotateDeg ?? 0,
      eraseRegionsV674: existing?.eraseRegionsV674,
      eraseBrushV683:existing?.eraseBrushV683,
      stampV674: existing?.stampV674,
      signaturePath: existing?.signaturePath,
      inkOnlyV675:existing?.inkOnlyV675??false,sharpenV675:existing?.sharpenV675??false,
      signatureXV675:existing?.signatureXV675??.85,signatureYV675:existing?.signatureYV675??.85,signatureWidthV675:existing?.signatureWidthV675??.30,signatureAngleV701:existing?.signatureAngleV701??0,
      watermarkText: existing?.watermarkText,
      textOverlays: existing == null ? [] : List<TextOverlayItem>.of(existing.textOverlays),
    );

    if (!skipCrop) {
      final confirmedCorners = await Navigator.push<List<Offset>>(
        context,
        PageRouteBuilder<List<Offset>>(
          transitionDuration: Duration.zero, reverseTransitionDuration: Duration.zero,
          pageBuilder: (_, __, ___) => _CornerCropStepPage(
            page: draft,
            onAutoDetect: () => _detectCornersForPath(draft.sourcePath, seed: draft.captureSeed, partialGallery: !draft.captureAnalyzed),
            onPrepare: cropOnly ? (corners) async {
              draft.corners = corners;
              draft.processedPreviewPath = await _renderCroppedPreview(draft,maxSide:1400);
              return draft.processedPreviewPath != null;
            } : null,
          ),
        ),
      );
      if (!mounted || confirmedCorners == null || !_validScanQuad(confirmedCorners)) return null;
      draft.corners = confirmedCorners;
    }
    if (cropOnly) return draft;

    final editedDraft = await Navigator.push<ScanPageDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => _ScanPageEditorScreen(
          page: draft,
          initialEraseV680:profile=='Akıllı Sil',
          onDetectCorners: () => _detectCornersForPath(draft.sourcePath, seed: draft.captureSeed, partialGallery: !draft.captureAnalyzed),
          onRenderCroppedPreview: _renderCroppedPreview,
        ),
      ),
    );
    if (!mounted || editedDraft == null) return null;

    return editedDraft;
  }

  Future<List<ScanPageDraft>> _pickScanGalleryPages({String? profile,int? limit}) async {
    final pages = <ScanPageDraft>[];
    try {
      final uris = await _channel.invokeListMethod<String>('pickFiles',
        {'mimeType': 'image/*', 'allowMultiple': limit!=1});
      for (final uri in (uris ?? <String>[]).take(limit??(uris?.length??0))) {
        if (!mounted) break;
        final meta = await _channel.invokeMapMethod<String, dynamic>('getFileMeta', {'uri': uri});
        final path = meta?['cachedPath'] as String?;
        if (path == null || path.isEmpty) continue;
        final normalized = await _channel.invokeMethod<String>('normalizeScanImage', {'path': path});
        if (!mounted || normalized == null) break;
        final draft = profile=='Akıllı Sayım'?ScanPageDraft(id:normalized,sourcePath:normalized,filter:'original',contrast:1,brightness:0,corners:_fullScanFrame):await _editScanPath(normalized, cropOnly: true,profile:profile);
        if (draft != null) pages.add(draft);
      }
    } on PlatformException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _UiText(e.message ?? e.code)));
    }
    return pages;
  }

  Future<void> pickGalleryForScanner() async {
    if (isBusy || _scannerRouteActive) return;
    _scannerRouteActive = true;
    try {
      setState(() => fabMenuOpen = false);
      if(await _offerScanRecoveryV714()||!mounted)return;
      final pages = await _pickScanGalleryPages();
      if (pages.isNotEmpty && mounted) await _reviewScanBatch(pages);
    } finally { _scannerRouteActive = false; }
  }

  Future<void> _reviewScanBatch(List<ScanPageDraft> pages, {String? profile,bool restoredV714=false}) async {
    if(profile=='Akıllı Sayım'){
      if(pages.isNotEmpty&&mounted)await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_CountStudioV705(
        path:pages.first.sourcePath,channel:_channel,onSave:(path)=>_registerOutputs([path],'Akıllı Sayım',strictIndex:true))));
      return;
    }
    _scanJournalWarnedV714=false;
    var savedCheckpoint=restoredV714||await _checkpointScanV714(pages,profile);
    while (mounted) {
      var discardedV714=false;
      final accepted = await Navigator.push<List<ScanPageDraft>>(context, MaterialPageRoute(
        builder: (_) => _ScanBatchPage(initialPages: pages,initialCheckpointV714:savedCheckpoint,onCheckpointV714:(p)=>_checkpointScanV714(p,profile),onDiscardV714:()=>discardedV714=true,restoredV714:restoredV714, idMode:_cardProfileV677(profile),initialActionV677:profile,renderOcrV684:(draft)=>_renderCroppedPreview(draft,maxSide:3000),renderPreviewV693:(draft)=>_renderCroppedPreview(draft,maxSide:1400),
          retake:_cardProfileV677(profile)?(int side)=>_captureScanSession(const [],profile:profile,retakeIdSide:side):null, capture: (existing)async{final added=await _captureScanSession(existing,profile:profile);return profile=='Kitap Tara'?_splitBookPagesV670(added):added;},
          gallery: ()async{final added=await _pickScanGalleryPages(profile:profile);return profile=='Kitap Tara'?_splitBookPagesV670(added):added;}, edit: (draft) => _editScanPath(draft.sourcePath, existing: draft, skipCrop: true,profile:profile))));
      if (!mounted) return;
      if(accepted==null||accepted.isEmpty){if(discardedV714)await _clearScanRecoveryV714();return;}
      pages = accepted;
      savedCheckpoint=await _checkpointScanV714(pages,profile);
      if(!mounted)return;
      if (await _saveScanDraftWithDialog(pages,profile:profile)){await _clearScanRecoveryV714();return;}
    }
  }

  Future<bool> _saveScanDraftWithDialog(List<ScanPageDraft> drafts, {String? profile}) async {
    if (_cardProfileV677(profile) && drafts.length != 2) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _UiText('Kimliğin ön ve arka yüzünü ayrı ayrı ekleyin.')));
      return false;
    }
    final defaultName = profile!=null?(profile=='Akıllı Sil'?_scanModeLabelV677(profile):_ui(profile))+" "+DateTime.now().toIso8601String().substring(0,10): '${_ui('Belge')} ${processedItems.length + 1}';
    final officeFormat=profile=='Word'?'DOCX':profile=='Excel'?'XLSX':profile=='PowerPoint'?'PPTX':null;
    if(officeFormat=='PPTX'&&drafts.length>50){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('En fazla 50 slayt.','Up to 50 slides.','Bis zu 50 Folien.'))));
      return false;
    }
    final officeTool=officeFormat=='DOCX'?'PDF -> Word':officeFormat=='PPTX'?'PDF -> PowerPoint':'PDF -> Excel';
    final saveCfg = officeFormat!=null?_ScanSaveConfig(defaultName,officeFormat,_scanQuality,'separate'):await showDialog<_ScanSaveConfig>(
      context: context,
      builder: (_) => _ScanSaveDialog(defaultName: defaultName, pageCount: drafts.length, initialFormat:(_cardProfileV677(profile)||['Pasaport','Vesikalık','Excel','Word','Fiş ve Fatura Tara'].contains(profile))?'PDF':_scanFormat, strings:_strings, profile:profile, initialQuality:_scanQuality=='small'?'small':'balanced',portraitPath:drafts.length==1?drafts.first.processedPreviewPath:null),
    );
    if (saveCfg == null || !mounted) return false;

    setState((){isBusy=true;if(officeFormat!=null){_proCancelEnabledV66=true;_proCancelRequestedV66=false;}});
    _operationSummary = null; _sizeAnalysisV668=null;
    _startProgressSimulation(
      officeFormat!=null?officeTool:saveCfg.saveAsPdf ? 'PDF Olarak Kaydet' : 'Görsel Olarak Kaydet',
    );

    try {
      final payload = [
        for (final draft in drafts) {
          'path': draft.sourcePath,
          'filter': draft.filter,
          'eraseRegionsV674': draft.eraseRegionsV674.map((r)=>[r.left,r.top,r.right,r.bottom]).toList(),
          'eraseBrushV683':draft.eraseBrushV683.map((p)=>p.toMap()).toList(),
          'stampV674': draft.stampV674,
          'watermarkText': draft.watermarkText,
          'textOverlaysV715': _scanOverlayPayloadV715(draft),
          'inkOnlyV675':draft.inkOnlyV675,'sharpenV675':draft.sharpenV675,
          'rotateDeg': ((draft.rotateDeg % 360) + 360) % 360,
          'contrast': draft.contrast,
          'brightness': draft.brightness,
          'distortionEnabled': draft.distortionEnabled,
          'signaturePath': draft.signaturePath,
          'signatureXV675':draft.signatureXV675,'signatureYV675':draft.signatureYV675,'signatureWidthV675':draft.signatureWidthV675,'signatureAngleV701':draft.signatureAngleV701,
          'corners': draft.corners
              .map((c) => [c.dx.clamp(0.0, 1.0), c.dy.clamp(0.0, 1.0)])
              .toList(),
        }
      ];

      if(officeFormat!=null){
        final output=await _channel.invokeMethod<String>('exportScannedOfficeV688',{'pages':payload,'docName':saveCfg.docName,'format':officeFormat,'scanQuality':saveCfg.quality});
        if(output==null||output.isEmpty)throw StateError('Office çıktısı oluşturulamadı.');
        if(_proCancelRequestedV66){try{await File(output).delete();}catch(_){}throw StateError('İşlem iptal edildi.');}
        if(!mounted)return false;
        // A temporary editable Office document is not registered before the user saves it.
        _progressTimer?.cancel();setState((){showProcessing=false;isBusy=false;_proCancelEnabledV66=false;_proCancelRequestedV66=false;});
        final tool=officeTool;
        final name='${saveCfg.docName}.${officeFormat.toLowerCase()}';
        final draft=ProcessedItem(path:output,name:name,tool:tool,mimeType:_mimeForPath(output),createdAt:DateTime.now());
        final saved=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>_OfficeEditorV679(item:draft,onExternal:()=>_openExternalItemV719(draft),draftModeV688:true)));
        if(!mounted)return false;
        if(saved==null){try{await File(output).delete();}catch(_){}return false;}
        var archivedV688=false;
        try{
          await _registerOutputs([saved],tool,customName:name,strictIndex:true);
          archivedV688=true;
          if(!mounted)return false;
          setState((){currentTab=3;filesFilter=officeFormat;statusMessage=_v670('Belge kaydedildi.','Document saved.','Dokument gespeichert.');});
          _finishProgress(success:true);return true;
        }finally{if(archivedV688){try{await File(output).delete();}catch(_){}if(saved!=output){try{await File(saved).delete();}catch(_){}}}}
      }

      final rawOut = await _channel.invokeMethod<dynamic>(
        'exportScannedPdf',
        {
          'pages': payload,
          'docName': saveCfg.docName,
          'saveAsPdf': saveCfg.saveAsPdf,
          'scanQuality':saveCfg.quality,
          'imageFormat':saveCfg.format,
          'idLayout':saveCfg.idLayout,
        },
      );
      final normalized = _normalizeExportResult(rawOut);
      final pdfPath = normalized['pdfPath'] as String;
      final previews = normalized['previewPaths'] as List<String>;
      if ((saveCfg.saveAsPdf && pdfPath.isEmpty) || previews.length != drafts.length) {
        throw PlatformException(code: 'SCAN_PDF_ERR', message: 'Tarama çıktısı oluşturulamadı.');
      }
      final bestPreview = previews.first;

      if (!mounted) return false;
      if (saveCfg.saveAsPdf) {
        final list = pdfPath.isEmpty ? <String>[] : [pdfPath];
        await _registerOutputs(
          list,
          'Belge Tara',
          pagePreviewPaths: previews.isEmpty ? [bestPreview] : previews,
          isImageScan: false,
          customName: saveCfg.docName.toLowerCase().endsWith('.pdf') ? saveCfg.docName : '${saveCfg.docName}.pdf',
        );
        _operationSummary=_formatSize(await File(outputPaths.first).length());
        if(!mounted)return false;
        setState(() {
          scannerSubTab = 1;
          currentTab = 3;
          filesFilter = 'PDF';
          statusMessage = '${saveCfg.idLayout!='separate'&&drafts.length==2?1:drafts.length} sayfa tek PDF olarak kaydedildi.';
        });
      } else {
        await _registerOutputs(
          previews,
          'Taranan Görsel',
          isImageScan: true,
        );
        setState(() {
          scannerSubTab = 0;
          currentTab = 3;
          filesFilter = saveCfg.format;
        });
      }
      if(profile!=null)_completedToolV665=profile;
      _finishProgress(success: true);
      return true;
    } on PlatformException catch (e) {
      if (!mounted) return false;
      _finishProgress(success: false);
      setState(() => statusMessage = _errorV664(e));
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _UiText(statusMessage)));
      return false;
    } catch (e) {
      if (!mounted) return false;
      _finishProgress(success: false);
      setState(() => statusMessage = _errorV664(e));
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _UiText(statusMessage)));
      return false;
    } finally {if(officeFormat!=null&&mounted)setState((){_proCancelEnabledV66=false;_proCancelRequestedV66=false;});}
  }

  Future<void> _openScanDocumentDetail(ProcessedItem item) async {
    var activeItem = item;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ScanDocumentDetailPage(
          item: item,
          channel: _channel,
          onOpenFile: () => openItem(activeItem),
          onShareFile: () => sharePaths([activeItem.path]),
          onSaveFile: () => savePaths([activeItem.path]),
          onAddPageFromCamera: openLiveCameraScanner,
          onRenamed: (newPath, newName) {
            if (!mounted) return;
            final idx = processedItems.indexOf(activeItem);
            if (idx == -1) return;
            setState(() {
              if (_favorites.remove(activeItem.path)) _favorites.add(newPath);
              activeItem = ProcessedItem(
                path: newPath, name: newName, tool: item.tool, mimeType: item.mimeType,
                createdAt: item.createdAt, pagePreviewPaths: item.pagePreviewPaths,
                isImageScan: item.isImageScan,templateV671:item.templateV671,
              );
              processedItems[idx] = activeItem;
              outputPaths=outputPaths.map((p)=>p==item.path?newPath:p).toList();
            });
            _persistFileIndex();
          },
        ),
      ),
    );
  }



  Future<void> openItem(ProcessedItem item) => _viewItem(item);

  Future<void> _openExternalItemV719(ProcessedItem item) async {
    if (isBusy) return;
    try {
      await _channel.invokeMethod<void>(
        'openFile',
        {'sourcePath': item.path, 'mimeType': item.mimeType},
      );
      _rememberOpened(item.path);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        statusMessage =
            'Dosya açılamadı (${e.message ?? e.code}). İndir veya Paylaş kullanabilirsin.';
      });
    }
  }

  void _syncToolInputs() {
    if(selectedTool=='PDF Birleştir') _organizeEntries=null;
    selectedUris = _toolInputs.map((f) => Uri.file(f.path).toString()).toList();
    selectedName = _toolInputs.isEmpty ? null : _toolInputs.first.name;
    selectedSize = _toolInputs.isEmpty ? null : _toolInputs.first.size;
    cachedPath = _toolInputs.isEmpty ? null : _toolInputs.first.path;
    if (_pageToolPath != cachedPath || _pageToolType != selectedTool) {
      _v44Settings.clear();
      _pageToolPath = cachedPath;
      _pageToolType = selectedTool;
      _splitSelectedPages = [];
      _organizeEntries = null;
      _pageToolCount = cachedPath != null && {'PDF Ayır', 'PDF Organize Et'}.contains(selectedTool)
        ? _readPageCount(cachedPath!) : null;
    }
  }

  Future<int?> _readPageCount(String path) async {
    try { return await _channel.invokeMethod<int>('pdfReaderInfo', {'path': path}); }
    catch (_) { return null; }
  }

  Future<void> _selectSplitPages() async {
    final path = cachedPath;
    final count = await _pageToolCount;
    if (!mounted || path == null || path != cachedPath || count == null || count < 1) {
      if (mounted) _notify('PDF sayfaları okunamadı.');
      return;
    }
    final result = await Navigator.push<List<int>>(context, MaterialPageRoute(
      builder: (_) => _SplitPagePicker(channel: _channel, path: path, count: count,
        initial: _splitSelectedPages, removing: _splitMode == 'remove')));
    if (result != null && mounted && cachedPath == path) {
      setState(() { _splitSelectedPages = result; _workspaceTab=1; statusMessage = ''; });
    }
  }

  Future<List<_PdfEditEntry>> _pickOrganizePages() async {
    final files = await _pickToolSourcesV665('application/pdf', true);
    final entries = <_PdfEditEntry>[];
    for (final file in files) {
      final count = await _readPageCount(file.path);
      if (count == null || count < 1) throw StateError('${file.name} okunamadı.');
      for (var i = 0; i < count; i++) {
        entries.add(_PdfEditEntry(id: 0, path: file.path, name: file.name, index: i));
      }
    }
    return entries;
  }

  Future<void> _openMergeEditor() async {
    if(isBusy||!_toolSession||selectedTool!='PDF Birleştir'||_toolInputs.length<2)return;
    final initial= <_PdfEditEntry>[];
    if(_organizeEntries!=null){initial.addAll(_organizeEntries!);}
    else {
      final inputs=List<_ToolInput>.of(_toolInputs);
      setState(()=>isBusy=true);
      try {
        for(final input in inputs){
          final count=await _readPageCount(input.path);
          if(count==null||count<1)throw StateError('PDF sayfaları okunamadı.');
          for(var i=0;i<count;i++)initial.add(_PdfEditEntry(id:initial.length+1,path:input.path,name:input.name,index:i));
        }
      } catch(e) {if(mounted)_notify(e.toString());return;}
      finally {if(mounted)setState(()=>isBusy=false);}
    }
    if(!mounted||!_toolSession||selectedTool!='PDF Birleştir')return;
    final result=await Navigator.push<List<_PdfEditEntry>>(context, MaterialPageRoute(
      builder:(_)=>_OrganizePdfEditor(channel:_channel,initial:initial,onAddPdf:_pickOrganizePages,mergeOnly:true)));
    if(mounted&&result!=null&&selectedTool=='PDF Birleştir'){
      setState((){_organizeEntries=result;statusMessage='';});
    }
  }

  Future<void> _openDocumentWorkspace() async {
    if(_toolInputs.isEmpty)return;
    if(selectedTool=='PDF Organize Et'){await _openOrganizeEditor();}
    else if(selectedTool=='PDF Birleştir'&&_toolInputs.length>=2){await _openMergeEditor();}
    else if(selectedTool=='PDF Ayır'&&mounted){setState(()=>_workspaceTab=1);}
    else if(_v43Operation(selectedTool)!=null&&mounted){setState(()=>_workspaceTab=1);}
  }

  Future<void> _openOrganizeEditor() async {
    if (isBusy || !_toolSession || selectedTool != 'PDF Organize Et') return;
    final path = cachedPath;
    final count = await _pageToolCount;
    if (!mounted || path == null || path != cachedPath || count == null || count < 1) {
      if (mounted) _notify('PDF sayfaları okunamadı.');
      return;
    }
    final initial = _organizeEntries ?? [
      for (var i = 0; i < count; i++) _PdfEditEntry(id: i + 1, path: path,
        name: selectedName ?? 'Belge.pdf', index: i),
    ];
    final result = await Navigator.push<List<_PdfEditEntry>>(context, MaterialPageRoute(
      builder: (_) => _OrganizePdfEditor(channel: _channel, initial: initial, onAddPdf: _pickOrganizePages)));
    if (result != null && mounted && cachedPath == path) {
      setState(() { _organizeEntries = result; statusMessage = ''; });
    }
  }

  Future<void> _runProJobV66(String tool,_ProJobV66 job) async{
    if(!mounted||isBusy)return;
    setState((){isBusy=true;selectedTool=tool;_toolOriginTab=currentTab;outputPaths=[];_operationSummary=null;_sizeAnalysisV668=null;_proCancelEnabledV66=true;_proCancelRequestedV66=false;});
    _startProgressSimulation(tool);
    try{
      dynamic result;
      List<String> paths;
      if(job.action=='convert'){
        paths=(await _channel.invokeListMethod<String>('convertV66',job.args))??[];
      }else if(job.action=='ready'){
        paths=(job.args['paths'] as List).cast<String>();
      }else{
        result=await _channel.invokeMethod<dynamic>('professionalV65',{'action':job.action,...job.args});
        if(_proCancelRequestedV66)throw StateError('İşlem iptal edildi.');
        if(job.action=='target'){
          final r=Map<String,dynamic>.from(result as Map);
          final actual=(r['bytes'] as num).toInt(),original=(r['original'] as num).toInt(),met=r['met']==true;
          final candidate=r['path'] as String;
          if(!met){
            if(!mounted)return;
            setState(()=>_proCancelEnabledV66=false);
            final keep=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const _UiText('Hedef boyuta ulaşılamadı'),content:_UiText('En küçük sonuç: '+_formatSize(actual)+'. Bu sonucu kaydetmek ister misin?'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Kaydet'))]));
            if(keep!=true){_finishProgress(success:false);return;}
          }
          _sizeAnalysisV668=(original,actual);
          _operationSummary=_ui(met?'Hedefe ulaşıldı.':'Hedefe ulaşılamadı; onaylanan sonuç.')+' '+_formatSize(original)+' → '+_formatSize(actual)+(original>0?' • '+((original-actual)*100/original).toStringAsFixed(1)+'%':'');
          paths=[candidate];
        }else if(job.action=='images'){
          paths=(result as List? ?? []).cast<String>();
          if(paths.isEmpty)throw StateError('PDF içinde bağımsız gömülü resim bulunamadı.');
          if(!mounted)return;
          setState(()=>_proCancelEnabledV66=false);
          final selected=await Navigator.push<List<String>>(context,MaterialPageRoute(builder:(_)=>_ProImageSelectV66(paths:paths)));
          if(selected==null||selected.isEmpty){_finishProgress(success:false);return;}
          paths=selected;
        }else{
          paths=[result as String];
        }
      }
      if(_proCancelRequestedV66)throw StateError('İşlem iptal edildi.');
      if(paths.isEmpty)throw StateError('Çıktı dosyası oluşmadı.');
      setState(()=>_proCancelEnabledV66=false);
      await _registerOutputs(paths,tool,strictIndex:true);
      if(!mounted)return;
      _operationSummary??=paths.length.toString()+' dosya güvenli arşive kaydedildi.';
      filesFilter='Tümü';
      _finishProgress(success:true);
    }catch(e){if(mounted){_finishProgress(success:false);_notify(_proCancelRequestedV66?'İşlem iptal edildi.':_errorV664(e));}}
    finally{if(mounted)setState(()=>_proCancelEnabledV66=false);}
  }

  Future<void> _activateTool(String id, {List<ProcessedItem> fromFiles = const []}) async {
    if(isBusy||!_indexReady)return;
    if(id=='Fiş ve Fatura Tara')id='Fiş ve Fatura Bilgileri';
    if(id=='Fiş ve Fatura Bilgileri'&&fromFiles.length>1){_notify('Bu araç tek belgeyle çalışır. Bir belge seç.');return;}
    if(id=='Fiş ve Fatura Bilgileri'&&fromFiles.isNotEmpty&&fromFiles.first.ext!='PDF'){
      try{
        final paths=await _channel.invokeListMethod<String>('convertV66',{'kind':'image','paper':'auto','paths':[fromFiles.first.path]})??[];
        if(!mounted)return;
        if(paths.isEmpty){_notify('Belge dönüştürülemedi.');return;}
        fromFiles=[ProcessedItem(path:paths.first,name:_fileNameFromPath(paths.first),tool:id,mimeType:'application/pdf',createdAt:DateTime.now())];
      }catch(e){if(mounted)_notify(_errorV664(e));return;}
    }
    if (isBusy || !_indexReady) return;
    if(fromFiles.length==1&&fromFiles.first.templateV671!=null&&(id=='Metin Düzenle'||id=="PDF'yi Düzenle")){await _reopenTemplateV671(fromFiles.first);return;}
    if(id=='Diğer Çeviriler'){
      final job=await Navigator.push<_ProJobV66>(context,MaterialPageRoute(builder:(_)=>_ConversionsPageV66(pick:(mime,multiple)=>_pickToolSourcesV665(mime,multiple),initial:fromFiles.map((f)=>_ToolInput(f.path,f.name,File(f.path).existsSync()?File(f.path).lengthSync():null)).toList())));
      if(mounted&&job!=null)await _runProJobV66(id,job);
      return;
    }
    const professional={'Akıllı Form Doldur','Hedef Boyuta Sıkıştır','Kalıcı Bilgi Gizle','Profesyonel Okuyucu','PDF Resimlerini Çıkar','PDF Karşılaştır','Fiş ve Fatura Bilgileri'};
    if(professional.contains(id)){
      final allowed=id=='PDF Karşılaştır'?2:1;
      if(fromFiles.length>allowed){_notify(id=='PDF Karşılaştır'?'Karşılaştırma için iki belge seç.':'Bu araç tek belgeyle çalışır. Bir belge seç.');return;}
      final initial=fromFiles.where((f)=>f.ext=='PDF').map((f)=>_ToolInput(f.path,f.name,File(f.path).existsSync()?File(f.path).lengthSync():null)).toList();
      String? nextTool,nextPath;
      final job=await Navigator.push<_ProJobV66>(context,MaterialPageRoute(builder:(_)=>_ProV65Page(
        mode:id,channel:_channel,initial:initial,lang:selectedAppLang,
        pick:()=>_pickToolSourcesV665('application/pdf',id=='PDF Karşılaştır',scanProfile:id=='Fiş ve Fatura Bilgileri'?'Fiş ve Fatura Tara':null),
        pickImage:()async{final f=await _pickToolSourcesV665('image/*',false);return f.isEmpty?null:f.first.path;},
        submit:(job)=>Navigator.of(context).pop(job),
        edit:(tool,path){nextTool=tool;nextPath=path;Navigator.of(context).pop();},
      )));
      if(mounted&&job!=null){await _runProJobV66(id,job);return;}
      if(mounted&&nextTool!=null&&nextPath!=null){
        final path=nextPath!;
        await _activateTool(nextTool!,fromFiles:[ProcessedItem(path:path,name:_fileNameFromPath(path),tool:id,mimeType:'application/pdf',createdAt:DateTime.now())]);
      }
      return;
    }
    if({'Kimlik Tara','Kitap Tara','Fiş ve Fatura Tara'}.contains(id)){
      await _professionalScanV65(id);return;
    }
    if(id=='Logo Stüdyosu'){
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>LogoStudioV599(pickImage:()async{final files=await _pickToolSourcesV665('image/*',false);return files.isEmpty?null:files.first.path;},onExport:(bytes,format)async{
        final path=await _channel.invokeMethod<String>('saveLogoV599',{'bytes':bytes,'format':format});
        if(path==null||path.isEmpty)throw StateError('Logo kaydedilemedi.');
        await _registerOutputs([path],id);
      })));
      return;
    }
    final originTab=currentTab;
    List<_ToolInput>? initialPick;
    if(fromFiles.isEmpty && id!='PDF Oluştur' && id!='Metinden DOCX'){
      setState(()=>isBusy=true);
      try{
        initialPick=await _pickToolSourcesV665(_mimeForTool(id),_supportsMultiV671(id));
      }catch(e){if(mounted)_notify(_errorV664(e));}
      finally{if(mounted)setState(()=>isBusy=false);}
      if(!mounted||initialPick==null||initialPick.isEmpty)return;
    }
    if(initialPick?.length==1&&(id=='Metin Düzenle'||id=="PDF'yi Düzenle")){
      final item=_itemForPath(initialPick!.first.path);
      if(item?.templateV671!=null){await _reopenTemplateV671(item!);return;}
    }
    setState(() {
      _toolOriginTab=originTab;
      currentTab = 2;
      _toolSession = true;
      _workspaceTab = 0;
      _extraValues.clear();
      _v46Options.clear();
      _v43Settings.clear();
      if (id == 'Filigran') _v43Settings.addAll({'kind': 'text', 'text': 'TOSPİK', 'position': 'middle_center', 'size': 40, 'opacity': 30, 'angle': 35});
      _passwordRevision++;
      selectedTool = id;
      _classicCreateV57=false;
      _operationSummary = null; _sizeAnalysisV668=null;
      _pageToolPath = null;
      _pageToolType = null;
      _splitMode = id=='PDF Ayır'?'extract':'ranges';
      _combineSplit = id=='PDF Ayır';
      splitRange = '1-2';
      _splitController.text = splitRange;
      _splitChunk = '2';
      _splitLimitMb = '5';
      if (id == 'PDF Oluştur' || id == 'Metinden DOCX') {
        createPdfTitle = _ui('Tospik Belge'); createPdfBody = '';
        _createTitleController.text = createPdfTitle; _createBodyController.clear();
      }
      _v44Settings.clear();
      _v45Settings.clear();
      _toolInputs = initialPick ?? fromFiles.map((f) => _ToolInput(f.path, f.name, File(f.path).existsSync() ? File(f.path).lengthSync() : null)).toList();
      if(!_multiPick&&_toolInputs.length>1){_toolInputs=[];}
      _syncToolInputs();
      outputPaths = [];
      lastOcrText = null;
      statusMessage = '';
    });
    // These are creation tools, so their text editor opens without a file picker.
    if(_toolInputs.isNotEmpty && id!='PDF Birleştir') await _openDocumentWorkspace();
    // Merge stays on the populated file list until the user asks to organize pages.

  }

  void _clearToolSession() {
    _toolSession=false;
    _toolInputs=[];
    _syncToolInputs();
    _extraValues.clear();_v46Options.clear();_v43Settings.clear();_v44Settings.clear();_v45Settings.clear();
    statusMessage='';
    currentTab=_toolOriginTab;
  }

  final _templateStudioKeyV679 = GlobalKey<_TemplateStudioV57State>();
  Future<void> _closeTool() async {
    if(isBusy||_leaveDialogOpen)return;
    final studio=_templateStudioKeyV679.currentState;
    if(studio!=null){
      if(studio.consumeBackV679())return;
      _leaveDialogOpen=true;
      final allow=await studio.confirmLeaveV679();
      _leaveDialogOpen=false;
      if(!mounted||!allow)return;
      setState(_clearToolSession);return;
    }
    final hadWork=_toolInputs.isNotEmpty||((selectedTool=='PDF Oluştur'||selectedTool=='Metinden DOCX')&&createPdfBody.trim().isNotEmpty)||
      ((selectedTool=='PDF Oluştur'||selectedTool=='Metinden DOCX')&&(createPdfTitle!=_ui('Tospik Belge')||_v45Settings.isNotEmpty));
    if(hadWork){
      _leaveDialogOpen=true;
      final confirm=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:_UiText(_tr('discard_title')),content:_UiText(_tr('discard_body')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:_UiText(_tr('cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:_UiText(_tr('discard')))]));
      _leaveDialogOpen=false;
      if(!mounted||confirm!=true)return;
    }
    setState(_clearToolSession);
  }

  void _leaveCompleted(){
    if(isBusy)return;
    setState((){
      showCompleted=false;_operationSummary=null;_sizeAnalysisV668=null;
      // The completed output was archived before this screen; do not delete it.
      _clearToolSession();
      _configureFileSection('processed', keepFilter: true);
    });
  }

  Future<List<_ToolInput>> _pickInputs(String mime, bool multiple, {String startLocation = 'default'}) async {
    final uris = await _channel.invokeListMethod<String>('pickFiles', {
      'mimeType': mime, 'allowMultiple': multiple, 'startLocation': startLocation,
    });
    final items = <_ToolInput>[];
    for (final uri in (uris ?? const <String>[]).where((u) => u.isNotEmpty)) {
      final meta = await _channel.invokeMapMethod<String, dynamic>('getFileMeta', {'uri': uri});
      final path = meta?['cachedPath'] as String?;
      if (path == null || !await File(path).exists()) {
        throw PlatformException(code: 'NO_FILE', message: 'Seçilen dosya okunamadı.');
      }
      items.add(_ToolInput(path, meta?['name'] as String? ?? _fileNameFromPath(path),
        (meta?['size'] as num?)?.toInt()));
    }
    return items;
  }

  List<_ToolInput> _matchingSavedInputs(String mime) {
    return processedItems.where((i)=>File(i.path).existsSync() &&
      (mime=='*/*'||(mime=='image/*'?i.mimeType.startsWith('image/'):i.mimeType==mime)))
      .map((i)=>_ToolInput(i.path,i.name,File(i.path).lengthSync())).toList();
  }
  // Every document tool shares the same real sources. File identities and
  // document content are never translated; cloud access still requires Premium.
  Future<List<_ToolInput>> _pickToolSourcesV665(String mime,bool multiple,{String? scanProfile}) async {
    if(!mounted)return [];
    final pdf=mime=='application/pdf', image=mime=='image/*';
    final source=await showModalBottomSheet<String>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SafeArea(child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
      Padding(padding:const EdgeInsets.fromLTRB(20,0,20,12),child:Row(children:[Icon(Icons.folder_open_rounded,color:Theme.of(ctx).colorScheme.primary),const SizedBox(width:12),Expanded(child:_UiText('Dosya kaynağı',style:Theme.of(ctx).textTheme.titleLarge))])),
      for(final entry in <(String,IconData,String)>[('device',Icons.phone_android,'Cihazdaki dosyalar'),('downloads',Icons.download_rounded,'İndirmeler'),('archive',Icons.folder_copy_outlined,_v670('İşlem yaptığınız dosyalar','Processed documents','Bearbeitete Dateien')),if(pdf||image)...[('gallery',Icons.photo_library_outlined,'Galeri'),('camera',Icons.document_scanner_outlined,'Kamera ile Tara')]])
        ListTile(leading:Icon(entry.$2,color:Theme.of(ctx).colorScheme.primary),title:_UiText(entry.$3),trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.pop(ctx,entry.$1)),
      const Divider(),
      Padding(padding:const EdgeInsets.fromLTRB(20,8,20,4),child:Align(alignment:Alignment.centerLeft,child:_UiText('Bulut depolama',style:Theme.of(ctx).textTheme.titleMedium))),
      for(final provider in ['Google Drive','Dropbox','OneDrive','SharePoint'])
        ListTile(leading:_cloudLogoV663(provider),title:Text(provider),trailing:_commerce.cloudAccessV602?const Icon(Icons.chevron_right):const _PremiumCrownV66(),onTap:()=>Navigator.pop(ctx,provider)),
      const SizedBox(height:12),
    ]))));
    if(!mounted||source==null)return [];
    if(source=='archive'){
      return await Navigator.push<List<_ToolInput>>(context,MaterialPageRoute(builder:(_)=>_ToolFilePickerV47(
        title:_v670('İşlem yaptığınız dosyalar','Processed documents','Bearbeitete Dateien'),strings:_strings,files:_matchingSavedInputs(mime).where((f)=>_itemForPath(f.path)?.tool!='İçe aktarıldı').toList(),multiple:multiple,folders:_folders,channel:_channel,
        onBrowse:()=>_pickInputs(mime,multiple))))??[];
    }
    if(source=='device'||source=='downloads')return _devicePickV670(mime,multiple,source);
    if(source=='gallery'||source=='camera'){
      final List<_ToolInput> pictures;
      if(source=='gallery'){
        pictures=await _devicePickV670('image/*',pdf||multiple,'gallery');
      }else{
        final drafts=await _captureScanSession(const [],profile:scanProfile);
        pictures=[];
        for(final d in drafts){
          final path=await _renderCroppedPreview(d,maxSide:2600);
          if(path!=null)pictures.add(_ToolInput(path,_fileNameFromPath(path),await File(path).length()));
        }
      }
      if(pictures.isEmpty||!mounted)return [];
      if(!pdf)return multiple?pictures:[pictures.first];
      final paths=await _channel.invokeListMethod<String>('convertV66',{'kind':'image','paper':'auto','paths':pictures.map((p)=>p.path).toList()})??[];
      return [for(final path in paths)if(await File(path).exists())_ToolInput(path,_fileNameFromPath(path),await File(path).length())];
    }
    if(!_commerce.cloudAccessV602){
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>PremiumPageV51(commerce:_commerce,onAccount:_openAccountV58)));
      return [];
    }
    final chosen=await Navigator.push<List<_ToolInput>>(context,MaterialPageRoute(builder:(_)=>_CloudAccessV64(
      provider:source,channel:_channel,archive:List.of(processedItems),selectMime:mime,selectMultipleV668:multiple,
      canAccess:()=>_commerce.cloudAccessV602,testAccess:!_commerce.premium,
      onImport:(_,__)async{},onView:(_,__)async{},onTool:(_,__)async{},onPicker:()async=>[],onTab:(_){})));
    if(mounted)unawaited(_refreshCloudCardsV662());
    return chosen??[];
  }

  Future<List<_ToolInput>> _devicePickV670(String mime,bool multiple,String source)async{
    return _pickInputs(mime,multiple,startLocation:source=='device'?'default':source);
  }

  Future<void> pickFileNative({bool append=false,bool initial=false}) async {
    if(isBusy)return;
    final mime=selectedTool=='PDF Oluştur'?'image/*':_mimeForTool(selectedTool);
    final multiple=_multiPick;
    setState(()=>isBusy=true);
    try{
      final inputs=await _pickToolSourcesV665(mime,multiple);
      if(!mounted)return;
      setState((){
        isBusy=false;
        if(inputs.isEmpty){if(initial)_clearToolSession();return;}
        _toolInputs={for(final f in (append?[..._toolInputs,...inputs]:inputs))f.path:f}.values.toList();
        if(selectedTool=="PDF'yi Düzenle"||selectedTool=='Metin Düzenle'||selectedTool=='PDF İmzala'){_v44Settings.clear();_passwordRevision++;}
        _workspaceTab=0;
        _syncToolInputs();outputPaths=[];statusMessage='';
      });
      if(inputs.isNotEmpty&&selectedTool!='PDF Birleştir')await _openDocumentWorkspace();
    }catch(e){
      if(!mounted)return;
      setState((){isBusy=false;statusMessage='${_tr('file_error')} $e';});
      _notify(statusMessage);
    }
  }

  Future<void> _pickSavedFiles() async {
    // All sources now use the same file picker; device browsing remains available.
    await pickFileNative(append:_multiPick&&_toolInputs.isNotEmpty);
  }

  Future<void> _importFiles({String startLocation = 'default',bool stayHome=false}) async {
    if (isBusy || !_indexReady) return;
    setState(() => isBusy = true);
    try {
      final inputs = await _pickInputs('*/*', true, startLocation: startLocation);
      if (!mounted || inputs.isEmpty) return;
      final paths = await _channel.invokeListMethod<String>('archiveDocuments',
        {'paths': inputs.map((f) => f.path).toList(), 'names': inputs.map((f) => f.name).toList()});
      if (paths == null || paths.length != inputs.length) throw StateError('Dosyalar kaydedilemedi.');
      if (!mounted) return;
      setState(() {
        processedItems = [
          for (var i = 0; i < inputs.length; i++) ProcessedItem(
            path: paths[i], name: inputs[i].name, tool: 'İçe aktarıldı',
            mimeType: _mimeForPath(inputs[i].name), createdAt: DateTime.now()),
          ...processedItems,
        ];
        final folder = currentTab==1 && !_filesOverview ? _activeFolder : null;
        _folders.move(paths, folder);
        if(startLocation=='downloads'||stayHome)_downloadsV53.addAll(paths);
        if(!stayHome){_configureFileSection('all');_activeFolder = folder;}
        else {_homeHistory='downloads';currentTab=0;}
      });
      await _persistFileIndex();
      _notify('${inputs.length} dosya eklendi.');
    } catch(e) { _notify(_errorV664(e)); }
    finally { if (mounted) setState(() => isBusy = false); }
  }

  Future<void> _openPdfReader(String path, String name) async {
    if (!mounted) return;
    _rememberOpened(path);
    await Navigator.push<void>(context, MaterialPageRoute(
      builder: (_) => _PdfReaderPage(path: path, name: name, channel: _channel,
        onShare: () => sharePaths([path]), onSave: () => savePaths([path]), onEdit: () => _activateTool('Metin Düzenle',fromFiles:[_itemForPath(path)??ProcessedItem(path:path,name:name,tool:'PDF',mimeType:'application/pdf',createdAt:DateTime.now())]))));
  }

  Future<void> _viewItem(ProcessedItem item) async {
    if(!mounted||isBusy)return;
    switch(fileOpenRouteV719(item)){
      case 'pdf': await _openPdfReader(item.path,item.name); break;
      case 'office': await _editOfficeV679(item); break;
      case 'text': await _viewTextV666(item); break;
      case 'image':
        _rememberOpened(item.path);
        await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>
          _FullScreenPageViewer(path:item.path,pdfPath:item.path)));
        break;
      default: await _openExternalItemV719(item);
    }
  }

  Future<void> _editOfficeV679(ProcessedItem item)async{
    if(isBusy)return;
    _rememberOpened(item.path);
    Map<String,String>? checkpointV700;
    final path=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>officeEditorV692(item,()=>_openExternalItemV719(item),onCheckpointSavedV700:(receipt)=>checkpointV700=receipt)));
    if(!mounted||path==null)return;
    try{
      final stem=item.name.contains('.')?item.name.substring(0,item.name.lastIndexOf('.')):item.name;
      await _registerOutputs([path],item.tool,customName:'$stem - ${_v670('Düzenlendi','Edited','Bearbeitet')}.${item.ext.toLowerCase()}',strictIndex:true);
      // The private edit journal is retired only after the new copy is archived and indexed.
      if(mounted&&_indexReady&&checkpointV700!=null){try{await _channel.invokeMethod<bool>('officeDraftV700',{'op':'clear','sourcePath':item.path,...checkpointV700!});}catch(_){/* keep recoverable journal on cleanup failure */}}
      if(mounted)_notify(_v670('Düzenlenmiş kopya kaydedildi','Edited copy saved','Bearbeitete Kopie gespeichert'));
    }catch(e){if(mounted)_notify(_errorV664(e));}
  }

  Future<void> _viewTextV666(ProcessedItem item) async {
    try {
      final file=File(item.path);
      if(await file.length()>2097152){if(mounted)_notify(_v670('Metin düzenleme sınırı 2 MB','Text editing limit is 2 MB','Textbearbeitung: maximal 2 MB'));return;}
      final content=utf8.decode(await file.readAsBytes());
      if(!mounted)return;
      _rememberOpened(item.path);
      final edited=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>_PlainTextEditorV689(name:item.name,original:content)));
      if(!mounted||edited==null||edited==content)return;
      final output=File('${Directory.systemTemp.path}/tospik_${DateTime.now().microsecondsSinceEpoch}.${item.ext.toLowerCase()}');
      final temp=File('${output.path}.tmp');
      try{await temp.writeAsString(edited,flush:true);await temp.rename(output.path);await _registerOutputs([output.path],item.tool,customName:'${item.name.split('.').first} - ${_v670('Düzenlendi','Edited','Bearbeitet')}.${item.ext.toLowerCase()}');}finally{if(await temp.exists())await temp.delete();}
    }catch(e){if(mounted)_notify(_errorV664(e));}
  }

  Future<void> _openCompletedV666() async {
    final items=outputPaths.where((path)=>File(path).existsSync()).map((path)=>_itemForPath(path)??ProcessedItem(path:path,name:_fileNameFromPath(path),tool:_completedToolV665??selectedTool,mimeType:_mimeForPath(path),createdAt:DateTime.now())).toList();
    if(items.isEmpty){_notify(_v670('Dosya bulunamadı.','File not found.','Datei nicht gefunden.'));return;}
    if(items.length==1){await _viewItem(items.first);return;}
    final selected=await showModalBottomSheet<ProcessedItem>(context:context,showDragHandle:true,isScrollControlled:true,builder:(ctx)=>SafeArea(child:FractionallySizedBox(heightFactor:.7,child:ListView(children:[for(final item in items)ListTile(leading:SizedBox(width:44,height:54,child:_archiveThumb(item)),title:Text(item.name),onTap:()=>Navigator.pop(ctx,item))]))));
    if(mounted&&selected!=null)await _viewItem(selected);
  }

  Widget _extraField(String key, String label, {String initial = '', bool number = false, bool secret = false, int lines = 1}) {
    return Padding(padding: const EdgeInsets.only(bottom: 8), child: TextFormField(
      key: ValueKey('$selectedTool/$key/${secret ? _passwordRevision : 0}'),
      initialValue: _extraValues[key] ?? initial,
      onChanged: (v) => _extraValues[key] = v,
      enabled: !isBusy,
      obscureText: secret,
      maxLines: lines,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: _ui(label), border: const OutlineInputBorder()),
    ));
  }

  Widget _buildExtraToolOptions() {
    final children = <Widget>[];
    List<String> groups=[];
    Widget flag(String key,String label,bool initial) => SwitchListTile(
      contentPadding:EdgeInsets.zero,title:_UiText(label),value:(_v46Options[key] as bool?)??initial,
      onChanged:isBusy?null:(v)=>setState(()=>_v46Options[key]=v));
    Widget choices(String key,String label,List<String> items,List<dynamic> values,dynamic initial) =>
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        _UiText(label),const SizedBox(height:6),
        _horizontalV668([
          for(int i=0;i<items.length;i++) ChoiceChip(label:_UiText(items[i]),
            selected:(_v46Options[key]??initial)==values[i],
            onSelected:isBusy?null:(_)=>setState(()=>_v46Options[key]=values[i])),
        ]),const SizedBox(height:8),
      ]);
    Widget quality() {
      final q=(_v46Options['quality'] as int?)??85;
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        _UiText('Görsel kalitesi: %$q'),
        Slider(min:10,max:100,divisions:18,value:q.toDouble(),onChanged:isBusy?null:(v)=>setState(()=>_v46Options['quality']=v.round())),
        const _UiText('PNG kayıpsızdır; kalite ayarı JPEG ve WebP için geçerlidir.'),
      ]);
    }
    Widget range()=>_extraField('range','Sayfa / slayt aralığı (boş = tümü)',initial:'');
    switch(selectedTool){
      case 'Resim Sıkıştır':
        groups=['Çıktı biçimi','Kalite','Çözünürlük','Bilgi'];
        children.addAll([choices('format','Çıktı biçimi',['Aynı biçim','JPEG','PNG','WebP'],['ORIGINAL','JPG','PNG','WEBP'],'ORIGINAL'),
          quality(),choices('maxSide','En büyük kenar',['4096 px','2400 px','1600 px','1000 px'],[4096,2400,1600,1000],4096),
          const _UiText('Her görsel ayrı kaydedilir. Aynı formatta küçük dosya zaten daha verimliyse orijinali korunur; farklı format veya boyut seçilirse çıktı büyüyebilir.')]);
        break;
      case 'Resmi Boyutlandır':
        groups=[_v670('Ölçü','Dimensions','Abmessungen'),if(_v46Options['resizeMode']=='percent')_v670('Yüzde','Percent','Prozent')else ...['Genişlik','Yükseklik'],'En-boy oranı','Büyütme','Çıktı biçimi','Kalite','DPI','Bilgi'];
        children.addAll([choices('resizeMode',_v670('Ölçü birimi','Size unit','Maßeinheit'),['px','%'],['pixels','percent'],'pixels'),
          if(_v46Options['resizeMode']=='percent')Column(children:[Text('${_v46Options['resizePercent']??100}%'),Slider(value:(_v46Options['resizePercent'] as int? ??100).toDouble(),min:10,max:200,divisions:38,onChanged:isBusy?null:(v)=>setState(()=>_v46Options['resizePercent']=v.round()))])
          else ...[_extraField('width','Genişlik (px)',initial:'1200',number:true),_extraField('height','Yükseklik (px)',initial:'1600',number:true)],
          flag('keepAspect','En-boy oranını koru',true),flag('allowUpscale','Küçük görselleri büyüt',false),
          choices('format','Çıktı biçimi',['Aynı biçim','JPEG','PNG','WebP'],['ORIGINAL','JPG','PNG','WEBP'],'ORIGINAL'),quality(),
          choices('resizeDpi',_v670('Baskı çözünürlüğü (yalnızca JPEG)','Print resolution (JPEG only)','Druckauflösung (nur JPEG)'),[_v670('Varsayılan','Default','Standard'),'72 DPI','96 DPI','150 DPI','300 DPI'],[0,72,96,150,300],0),
          const _UiText('Çıktı en fazla 4096 px; oran korunursa seçilen alana sığdırılır.')]);
        break;
      case "JPG'e Dönüştür":
        groups=['Kalite','Bilgi'];
        children.addAll([quality(),const _UiText('Şeffaf alanlar beyaz olur. En büyük kenar 4096 px.')]);break;
      case "JPG'den Dönüştür":
        groups=['Çıktı biçimi','Kalite','Bilgi'];
        children.addAll([choices('format','Çıktı biçimi',['PNG','WebP'],['PNG','WEBP'],'PNG'),quality(),const _UiText('En büyük kenar 4096 px.')]);break;
      case 'PDF -> PowerPoint':
        groups=['Sayfalar','Dönüştürme türü',if(_v46Options['editable']==false||_v46Options['editableTables']==true)'Slayt oranı',_v46Options['editable']!=false?'OCR':'Çözünürlük',if(_v46Options['editable']!=false)_v670('Tablolar','Tables','Tabellen'),'Bilgi'];
        children.addAll([range(),choices('editable','Dönüştürme türü',['Görünümü koru','Düzenlenebilir metin'],[false,true],true),
          if(_v46Options['editable']==false||_v46Options['editableTables']==true)choices('wide','Slayt oranı',['Standart 4:3','Geniş 16:9'],[false,true],false),
          if(_v46Options['editable']!=false) ...[flag('ocr','Taranmış sayfalarda OCR (Latin)',true),
            flag('editableTables',_v670('Gerçek düzenlenebilir tablolar','Native editable tables','Bearbeitbare Tabellen'),false),
            _UiText(_v46Options['editableTables']==true?'Tablo öncelikli mod: özgün görseller aktarılmayabilir.':'Metin kutuları ve görseller ayrı nesneler; görünüm yaklaşık korunur.')]
          else ...[choices('maxSide','Görsel çözünürlüğü',['Standart','Yüksek','Çok yüksek'],[1400,2200,3000],2200),
            const _UiText('Her PDF sayfası bir görsel slayt olur; metin düzenlenemez.')]]);
        break;
      case 'PDF -> Excel':
        groups=['Sayfalar','Hücre düzeni','Tablo sınırları',if(_v46Options['gridLayout']!=false&&_v46Options['table']!=false)_v670('Tablo motoru','Table engine','Tabellenmotor'),'Çalışma sayfası','Sayı biçimi','OCR','Bilgi'];
        children.addAll([range(),choices('table','Hücre düzeni',['Konuma göre tablo','Her satır tek hücre'],[true,false],true),
          flag('gridLayout','Tablo çizgilerini ve birleşik hücreleri algıla',true),
          if(_v46Options['gridLayout']!=false&&_v46Options['table']!=false)choices('tableEngine',_v670('Tablo motoru','Table engine','Tabellenmotor'),[_v670('Otomatik','Automatic','Automatisch'),_v670('Yapay zekâ öncelikli','AI first','KI zuerst'),_v670('Klasik','Classic','Klassisch')],['auto','learned','classic'],'auto'),
          flag('singleSheet','Tüm sayfaları tek çalışma sayfasına al',false),
          flag('numericCells','Uygun sayıları sayısal hücreye dönüştür',false),
          flag('ocr','Taranmış sayfalarda OCR (Latin)',true),
          Text(_v670('Çizgili tabloların mevcut motoru korunur. Otomatik mod açık formları kompakt hücrelere dönüştürür. Klasik mod ayrıntılı fiziksel düzeni korur. Sonucu kontrol edin.','The existing ruled-table engine is retained. Automatic mode uses compact cells for open forms. Classic mode retains detailed physical layout. Review the result.','Die bestehende Erkennung für Tabellen mit Linien bleibt erhalten. Automatisch erstellt kompakte Zellen für offene Formulare. Klassisch erhält das detaillierte Seitenlayout. Ergebnis prüfen.'))]);break;
      case 'PowerPoint -> PDF':
        groups=['Slaytlar','Bilgi'];
        children.addAll([range(),const _UiText('PPTX slaytlarının temel metin, renk ve görselleri PDF’ye aktarılır. Karmaşık grafikler, animasyonlar ve tema düzeni birebir korunmayabilir.')]);break;
      case 'Excel -> PDF':
        groups=['Sayfa yönü','Sütunlar','Yazı boyutu','Bilgi'];
        children.addAll([choices('landscape','A4 sayfa yönü',['Yatay','Dikey'],[true,false],true),
          choices('columns','Sayfa başına sütun',['4','6','8','10'],[4,6,8,10],6),
          choices('fontSize','Yazı boyutu',['8','10','12','14'],[8,10,12,14],10),
          const _UiText('XLSX verisi okunabilir tablolara çevrilir; özgün hücre biçimleri, grafikler ve formüllerin yeniden hesaplanması desteklenmez.')]);break;
    }
    return _ControlGroupsV668(busy:isBusy,groups:[for(var i=0;i<children.length;i++)_WorkbenchPanelV668(i<groups.length?groups[i]:'Bilgi',Icons.tune,children[i])]);
  }

  Future<void> _runExtraTool() async {
    final tool = selectedTool;
    if (tool == 'Metinden DOCX' ? createPdfBody.trim().isEmpty : cachedPath == null) {
      setState(() => statusMessage = tool == 'Metinden DOCX' ? 'Önce metin yazın.' : 'Önce dosya seçin.');
      return;
    }
    final args = <String, dynamic>{
      'tool':tool,'path':cachedPath ?? '', 'name':selectedName ?? 'Tospik',
      'uris':List<String>.of(selectedUris), 'title':createPdfTitle, 'body':createPdfBody,
      'format':tool=="JPG'den Dönüştür"?'PNG':'ORIGINAL','keepAspect':true,
      ..._v46Options,
      if(tool=='PDF -> PowerPoint') 'editable':_v46Options['editable']??true,
      'inputs':_toolInputs.map((f)=>{'path':f.path,'name':f.name}).toList(),
    };
    for(final e in _extraValues.entries){
      if(_v46Options['resizeMode']=='percent'&&['width','height'].contains(e.key))continue;
      if (['left','top','right','bottom','page','x','y','fontSize','width','height'].contains(e.key)){
        final n=int.tryParse(e.value);
        if(n==null){setState(()=>statusMessage='Sayısal alanları kontrol edin.');return;}
        args[e.key]=n;
      } else {args[e.key]=e.value;}
    }
    setState(() {isBusy=true;outputPaths=[];_operationSummary=null;_sizeAnalysisV668=null;});
    _startProgressSimulation(tool);
    try {
      final paths = _extraImages.contains(tool)||tool=='Resim Sıkıştır'
        ?await _channel.invokeListMethod<String>('runExtraTool',args)
        :await _batchConvertV668((f)async=>(await _channel.invokeListMethod<String>('runExtraTool',{...args,'path':f.path,'name':f.name,'inputs':[{'path':f.path,'name':f.name}]}))??[]);
      if(!mounted)return;
      if(paths==null||paths.isEmpty)throw PlatformException(code:'EMPTY_OUTPUT',message:'Çıktı dosyası oluşmadı.');
      await _registerOutputs(paths,tool);
      filesFilter=processedItems.first.ext;
      statusMessage='${paths.length} dosya hazır.';
      if(tool=='Resim Sıkıştır'){
        final before=_toolInputs.fold<int>(0,(n,f)=>n+(f.size??(File(f.path).existsSync()?File(f.path).lengthSync():0)));
        final after=outputPaths.fold<int>(0,(n,p)=>n+File(p).lengthSync());
        _sizeAnalysisV668=(before,after);
        if(before>0)_operationSummary='Toplam: ${(before/1024).toStringAsFixed(0)} KB → ${(after/1024).toStringAsFixed(0)} KB • ${((before-after).abs()*100/before).toStringAsFixed(1)}% ${after>before?'artış':'tasarruf'}';
      }
      _finishProgress(success:true);
    } catch(e) {
      if(!mounted)return;
      _finishProgress(success:false);
      setState(()=>statusMessage=e is PlatformException ? 'İşlem hatası: ${e.message ?? e.code}' : 'İşlem hatası: $e');
    } finally {
      args.remove('password');
      if(mounted && _extraValues.containsKey('password')) setState((){_extraValues.remove('password');_passwordRevision++;});
    }
  }

  Future<void> _runV44() async {
    final operation = _v44Operation(selectedTool);
    if (operation == null || cachedPath == null) return;
    if (operation == 'sign' && (_v44Settings['canvas'] as List?)?.isNotEmpty != true && (_v44Settings['placements'] as List?)?.isNotEmpty != true) {
      setState(() => statusMessage = 'En az bir sayfaya imza yerleştir.'); return;
    }
    if (operation == 'protect' && (_v44Settings['password'] != _v44Settings['confirmation'] ||
        (_v44Settings['password'] as String? ?? '').length < 8)) {
      setState(() => statusMessage = 'En az 8 karakterli parolayı iki kez aynı gir.'); return;
    }
    final args = <String, dynamic>{..._v44Settings,'operation': operation,
      'path': cachedPath!, 'name': selectedName ?? 'Tospik.pdf'};
    args.remove('confirmation');
    setState(() { isBusy = true; outputPaths = []; _operationSummary = null; _sizeAnalysisV668=null; });
    _startProgressSimulation(selectedTool);
    try {
      final path = await _channel.invokeMethod<String>('editPdfV44', args);
      if (path == null || path.isEmpty) throw StateError('PDF oluşturulamadı.');
      await _registerOutputs([path], selectedTool);
      if (!mounted) return;
      filesFilter = 'PDF';
      statusMessage = operation == 'repair' ? 'Okunabilen PDF verileri yeniden kaydedildi. Sonucu incele.' : 'PDF hazır. Kaynak dosya değişmedi.';
      _finishProgress(success: true);
    } catch(e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = _errorV664(e));
    } finally {
      args.remove('password');
      if (mounted && (operation == 'protect' || operation == 'unlock')) {
        setState(() { _v44Settings.remove('password'); _v44Settings.remove('confirmation'); _passwordRevision++; });
      }
    }
  }

  Future<void> _runV45() async {
    final operation = _v45Operation(selectedTool);
    if (operation == null) return;
    if (operation == 'create' || operation == 'docx') {
      if (createPdfBody.trim().isEmpty && createPdfTitle.trim().isEmpty &&
          (operation == 'docx' || _toolInputs.isEmpty)) {
        setState(() => statusMessage = 'Metin, başlık veya fotoğraf ekle.'); return;
      }
    } else if (cachedPath == null) {
      setState(() => statusMessage = 'Önce PDF seç.');return;
    }
    final args = <String,dynamic>{
      ..._v45Settings,'operation':operation,'path':cachedPath ?? '',
      'name':selectedName ?? 'Tospik', 'title':createPdfTitle.trim(), 'body':createPdfBody,
      'images':_toolInputs.map((f)=>f.path).toList(),
      'script':operation=='ocr'?'latin':(_v45Settings['script'] ?? _v45Script(selectedOcrLangs)),
    };
    setState(() {isBusy=true;outputPaths=[];_operationSummary=null;_sizeAnalysisV668=null;});
    _startProgressSimulation(selectedTool);
    try {
      final totals=<String,int>{};
      int unchanged=0;
      final paths=<String>[];
      Future<List<String>> invoke(Map<String,dynamic> input)async{
        final result=await _channel.invokeMapMethod<String,dynamic>('documentV45',input);
        final path=result?['path'] as String?;
        for(final key in ['nativePages','ocrPages','emptyPages','skippedLines']){
          totals[key]=(totals[key]??0)+((result?[key] as num?)?.toInt()??0);
        }
        if(result?['unchanged']==true){unchanged++;return [];}
        if(path==null||path.isEmpty)throw StateError('Dosya oluşturulamadı.');
        return [path];
      }
      if(operation=='create'||operation=='docx'){paths.addAll(await invoke(args));}
      else{paths.addAll(await _batchConvertV668((f)=>invoke({...args,'path':f.path,'name':f.name}),allowEmpty:operation=='ocr'));}
      if(operation=='ocr'&&paths.isEmpty&&unchanged>0){
        _finishProgress(success:false);
        if(mounted)await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text(_v670('Belge zaten aranabilir','Document already searchable','Dokument bereits durchsuchbar')),content:Text(_v670('Yeni metin katmanı gerekmedi. Yeni dosya oluşturulmadı.','No additional text layer was needed. No new file was created.','Keine zusätzliche Textebene nötig. Keine neue Datei erstellt.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('Tamam'))]));
        return;
      }
      await _registerOutputs(paths,selectedTool);
      if(!mounted)return;
      filesFilter=operation=='txt'?'TXT':operation=='docx'?'DOCX':'PDF';
      if(operation=='ocr'||operation=='txt'||operation=='pdfa'&&_v45Settings['searchable']==true){
        _operationSummary='Mevcut metin: ${totals['nativePages']??0} sayfa • OCR: ${totals['ocrPages']??0} sayfa'
          '\nMetin bulunamayan: ${totals['emptyPages']??0} • Atlanan OCR satırı: ${totals['skippedLines']??0} • Değişmeyen belge: $unchanged';
      }
      if(operation=='pdfa')_operationSummary=('${_operationSummary??''}\nPDF/A-${_v45Settings['profile']??'2b'} adayı: yapısal ön kontrol tamamlandı; standart uygunluğu harici doğrulayıcı gerektirir.').trim();
      statusMessage=_operationSummary??'${paths.length} dosya hazır.';
      _finishProgress(success:true);
    }catch(e){
      if(!mounted)return;
      _finishProgress(success:false);
      setState(()=>statusMessage=e is PlatformException?'İşlem hatası: ${e.message??e.code}':'İşlem hatası: $e');
    }
  }

  Future<List<String>> _batchConvertV668(Future<List<String>> Function(_ToolInput) convert,{bool allowEmpty=false}) async{
    final inputs=List<_ToolInput>.of(_toolInputs);
    final paths=<String>[];
    for(var i=0;i<inputs.length;i++){
      _progressBaseV64=.90*i/inputs.length;_progressSpanV64=1.0/inputs.length;
      await _channel.invokeMethod<void>('resetProgressV64');
      if(mounted)setState(()=>processingStage='${i+1}/${inputs.length} • ${inputs[i].name}');
      final files=await convert(inputs[i]);
      if((!allowEmpty&&files.isEmpty)||files.any((p)=>p.isEmpty))throw StateError('Çıktı dosyası oluşmadı.');
      paths.addAll(files);
      if(mounted)setState(()=>progress=math.max(progress,.90*(i+1)/inputs.length));
    }
    return paths;
  }

  Future<void> startFlow() async {
    if (isBusy) return;
    if (selectedTool == 'PDF Organize Et' && _organizeEntries == null) {
      await _openOrganizeEditor();
      return;
    }
    if (_v45Operation(selectedTool) != null) {
      await _runV45();
      return;
    }
    if (_v44Operation(selectedTool) != null) {
      await _runV44();
      return;
    }
    if (_extraToolIds.contains(selectedTool)) {
      await _runExtraTool();
      return;
    }
    if (selectedTool == 'PDF Ayır') {
      if ((_splitMode == 'extract' || _splitMode == 'remove') && _splitSelectedPages.isEmpty) {
        setState(() => statusMessage = 'Önce sayfaları seç.'); return;
      }
      if (_splitMode == 'ranges' && splitRange.trim().isEmpty) {
        setState(() => statusMessage = 'Sayfa aralığı gir.'); return;
      }
      if (_splitMode == 'fixed' && (int.tryParse(_splitChunk.trim()) ?? 0) <= 0) {
        setState(() => statusMessage = 'Parça başına geçerli bir sayfa sayısı gir.'); return;
      }
      if (_splitMode == 'size') {
        final mb = double.tryParse(_splitLimitMb.trim().replaceAll(',', '.'));
        if (mb == null || !mb.isFinite || mb <= 0 || mb > 1000000) {
          setState(() => statusMessage = 'Geçerli bir MB değeri gir.'); return;
        }
      }
    }
    if (selectedTool == 'PDF Oluştur') {
      final hasText = createPdfBody.trim().isNotEmpty;
      final hasImages = selectedUris.isNotEmpty;
      if (!hasText && !hasImages) {
        setState(() => statusMessage = 'Metin yaz veya en az 1 görsel seç.');
        return;
      }
    } else {
      if (selectedUris.isEmpty) {
        setState(() => statusMessage = 'Önce "Dosya Seç" ile bir dosya seç.');
        return;
      }
      if (selectedTool == 'PDF Birleştir' && selectedUris.length < 2) {
        setState(() => statusMessage = 'Birleştirmek için en az 2 PDF seç.');
        return;
      }
      final needsCache = selectedTool == 'PDF -> JPG' ||
          selectedTool == 'PDF -> Word' ||
          selectedTool == 'Word -> PDF' ||
          selectedTool == 'PDF Döndür' || selectedTool == "PDF'yi Kırp" ||
          selectedTool == 'PDF Ayır' ||
          selectedTool == 'PDF Sıkıştır' ||
          selectedTool == 'PDF Organize Et' ||
          selectedTool == 'Sayfa Numaraları' ||
          selectedTool == 'Filigran' ||
          selectedTool == 'PDF İmzala' ||
          selectedTool == 'OCR PDF' ||
          selectedTool == 'TXT Dışa Aktar';

      if (needsCache && cachedPath == null) {
        setState(() => statusMessage = 'Önbellek dosyası bulunamadı, tekrar seç.');
        return;
      }
    }

    setState(() { isBusy = true; outputPaths = []; _operationSummary = null; _sizeAnalysisV668=null; });
    _startProgressSimulation(selectedTool);

    try {
      if (selectedTool == 'JPG -> PDF') {
        final outPath =
            (await _channel.invokeListMethod<String>('convertV66', {'paths':_toolInputs.map((x)=>x.path).toList(),'kind':'image','paper':_v46Options['paper']??'auto'}))?.first;
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'PDF oluşturuldu:\n$outPath';
      } else if (selectedTool == 'PDF -> JPG') {
        final paths=await _batchConvertV668((f)async=>(await _channel.invokeListMethod<String>('convertV66',{'paths':[f.path],
          'kind':'out_jpg','maxSide':_v46Options['maxSide']??2200,'quality':_v46Options['quality']??90}))??[]);
        await _registerOutputs(paths,selectedTool);
        filesFilter='JPG';statusMessage='${outputPaths.length} sayfa JPG üretildi.';
      } else if (selectedTool == 'PDF Birleştir') {
        final outPath =
            _organizeEntries==null?await _channel.invokeMethod<String>('mergePdfs', {'uris': selectedUris}):
            await _channel.invokeMethod<String>('organizePdf',{'sourceName':selectedName,'entries':_organizeEntries!.map((e)=>e.toMap()).toList()});
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'Birleşik PDF hazır:\n$outPath';
      } else if (selectedTool == 'PDF Ayır') {
        final mb = double.tryParse(_splitLimitMb.trim().replaceAll(',', '.'));
        final cap = _splitMode == 'size' && mb != null ? (mb * 1024 * 1024).round() : 0;
        final paths = await _channel.invokeListMethod<String>('splitPdf', {
          'cachedPath': cachedPath, 'sourceName': selectedName,
          'mode': _splitMode, 'range': splitRange.trim(),
          'chunk': int.tryParse(_splitChunk.trim()) ?? 1,
          'combine': _combineSplit, 'selected': _splitSelectedPages, 'capBytes': cap,
        });
        await _registerOutputs(paths ?? const <String>[], selectedTool);
        filesFilter = 'PDF';
        _operationSummary = '${outputPaths.length} PDF hazır. Kaynak belge değiştirilmedi.';
        statusMessage = _operationSummary!;
      } else if (selectedTool == 'PDF Sıkıştır') {
        final paths = <String>[];
        var oldTotal = 0;
        var newTotal = 0;
        var inspectedV702=0, changedV702=0, losslessV702=0, duplicatesV702=0;
        var scanCandidatesV703=0, scanReencodedV703=0;
        final rejectedV703=<String,int>{};
        final inputs = List<_ToolInput>.of(_toolInputs);
        for (var i = 0; i < inputs.length; i++) {
          final input = inputs[i];
          _progressBaseV64=.90*i/inputs.length;_progressSpanV64=1.0/inputs.length;
          await _channel.invokeMethod<void>('resetProgressV64');
          if (mounted) setState(() => processingStage = '${i + 1}/${inputs.length} • ${input.name}');
          final res = await _channel.invokeMapMethod<String, dynamic>('compressPdf', {
            'cachedPath': input.path, 'sourceName': input.name, 'level': compressLevel,'quality':_compressQualityV672.round(),'maxSide':_compressSideV672,
          });
          final outPath = res?['path'] as String?;
          if (outPath == null || outPath.isEmpty) throw StateError('Sıkıştırma çıktısı oluşmadı.');
          paths.add(outPath);
          if(mounted)setState(()=>progress=math.max(progress,.90*(i+1)/inputs.length));
          oldTotal += (res?['origBytes'] as num?)?.toInt() ?? 0;
          newTotal += (res?['newBytes'] as num?)?.toInt() ?? 0;
          inspectedV702 += (res?['inspectedImages'] as num?)?.toInt() ?? 0;
          changedV702 += (res?['changedImages'] as num?)?.toInt() ?? 0;
          losslessV702 += (res?['losslessImages'] as num?)?.toInt() ?? 0;
          duplicatesV702 += (res?['duplicateImages'] as num?)?.toInt() ?? 0;
          scanCandidatesV703 += (res?['scanCandidates'] as num?)?.toInt() ?? 0;
          scanReencodedV703 += (res?['scanReencoded'] as num?)?.toInt() ?? 0;
          final reasons=res?['rejectionReasons'];
          if(reasons is Map){
            for(final e in reasons.entries){
              final k=e.key,v=e.value;
              if(k is String&&v is num){rejectedV703[k]=(rejectedV703[k]??0)+v.toInt();}
            }
          }
        }
        await _registerOutputs(paths, selectedTool);
        filesFilter = 'PDF';
        _sizeAnalysisV668=(oldTotal,newTotal);
        final summaryLinesV703=<String>[
          _v670('İncelenen görsel: $inspectedV702 • Yeniden kodlanan: $changedV702 • Kayıpsız: $losslessV702 • Tekrar: $duplicatesV702','Images inspected: $inspectedV702 • Re-encoded: $changedV702 • Lossless: $losslessV702 • Duplicates: $duplicatesV702','Geprüfte Bilder: $inspectedV702 • Neu kodiert: $changedV702 • Verlustfrei: $losslessV702 • Duplikate: $duplicatesV702'),
          if(scanCandidatesV703>0)_v670('Tam sayfa adayları: $scanCandidatesV703 • Ayrıntı korumalı tarama: $scanReencodedV703','Full-page candidates: $scanCandidatesV703 • Detail-checked scans: $scanReencodedV703','Ganzseitenkandidaten: $scanCandidatesV703 • Detailgeprüfte Scans: $scanReencodedV703'),
        ];
        String reasonLabelV703(String key)=>switch(key){
          'protected_dictionary'||'protected_graphic'||'scan_or_graphic_not_confident'=>_v670('Grafik / korumalı nesne','Protected graphic / object','Geschützte Grafik / Objekt'),
          'unknown_color'||'unsupported_filter'=>_v670('Renk / biçim','Color / format','Farbe / Format'),
          'scan_quality_or_size'||'scan_geometry'=>_v670('Tarama kalite sınırı','Scan quality limit','Scan-Qualitätsgrenze'),
          'memory_budget'||'scan_memory_budget'||'memory_error'=>_v670('Bellek sınırı','Memory limit','Speichergrenze'),
          'small_or_depth'=>_v670('Küçük / düşük bit derinliği','Small / low bit depth','Klein / geringe Bittiefe'),
          'no_size_gain'||'output_not_smaller'=>_v670('Boyut kazancı yok','No size gain','Keine Größenersparnis'),
          _=>_v670('Kodlama sınırı','Encoding limit','Kodierungsgrenze'),
        };
        final mergedReasonsV703=<String,int>{};
        for(final e in rejectedV703.entries){final label=reasonLabelV703(e.key);mergedReasonsV703[label]=(mergedReasonsV703[label]??0)+e.value;}
        final sortedReasonsV703=mergedReasonsV703.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
        if(sortedReasonsV703.isNotEmpty){
          final detail=sortedReasonsV703.take(3).map((e)=>'${e.key}: ${e.value}').join(' • ');
          summaryLinesV703.add(_v670('Korumaya alınan adaylar: $detail','Skipped lossy candidates: $detail','Übersprungene Verlustkandidaten: $detail'));
        }
        if(oldTotal==newTotal)summaryLinesV703.add(_v670('Daha küçük güvenli bir çıktı üretilemedi; kaynak korundu.','No smaller safe output; source preserved.','Keine kleinere sichere Ausgabe; Quelle erhalten.'));
        _operationSummary=summaryLinesV703.join('\n');
        statusMessage = _operationSummary!;
      } else if (selectedTool == 'PDF Organize Et') {
        final entries = _organizeEntries!;
        final outPath = await _channel.invokeMethod<String>('organizePdf', {
          'sourceName': selectedName, 'entries': entries.map((e) => e.toMap()).toList(),
        });
        await _registerOutputs(outPath == null || outPath.isEmpty ? [] : [outPath], selectedTool);
        filesFilter = 'PDF';
        _operationSummary = '${entries.length} sayfa tek PDF olarak düzenlendi.';
        statusMessage = _operationSummary!;
      } else if (_v43Operation(selectedTool) != null) {
        final outPath = await _channel.invokeMethod<String>('decoratePdf', {
          ..._v43Settings, 'operation': _v43Operation(selectedTool), 'path': cachedPath,
          'name': selectedName ?? 'Tospik.pdf',
        });
        if (outPath == null || outPath.isEmpty) throw StateError('PDF oluşturulamadı.');
        await _registerOutputs([outPath], selectedTool);
        filesFilter = 'PDF';
        statusMessage = 'PDF hazır. Orijinal dosya korunmuştur.';
      } else if (selectedTool == 'PDF -> Word'||selectedTool=='Word -> PDF') {
        final toWord=selectedTool=='PDF -> Word';
        final paths=await _batchConvertV668((f)async{
          final out=await _channel.invokeMethod<String>(toWord?'pdfToDocx':'docxToPdf',{
            'cachedPath':f.path,'sourceName':f.name,if(toWord)'mode':_v46Options['wordMode']??'smart688',
          });
          return out==null?[]:[out];
        });
        await _registerOutputs(paths,selectedTool);
        filesFilter=toWord?'DOCX':'PDF';statusMessage='${paths.length} dosya hazır.';
      } else if (selectedTool == 'Resim Sıkıştır') {
        final paths = await _channel.invokeListMethod<String>('compressImages', {
          'uris': selectedUris,
          'quality': imageQuality,
        });
        await _registerOutputs(paths ?? const <String>[], selectedTool);
        filesFilter = 'JPG';
        statusMessage = '${outputPaths.length} görsel sıkıştırıldı (%$imageQuality).';
      }
      _finishProgress(success: outputPaths.isNotEmpty);
    } on PlatformException catch (e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = _errorV664(e));
    } catch (e) {
      if (!mounted) return;
      _finishProgress(success: false);
      setState(() => statusMessage = _errorV664(e));
    }
  }

  Future<void> savePaths(List<String> paths) async {
    if (isBusy || paths.isEmpty) return;
    setState(() => isBusy = true);
    try {
      var savedCount = 0;
      for (final path in paths) {
        final saved = await _channel.invokeMethod<bool>('saveFile', {
          'sourcePath': path,
          'fileName': _itemForPath(path)?.name ?? _fileNameFromPath(path),
          'mimeType': _mimeForPath(path),
        });
        if (saved == true) savedCount += 1;
      }
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage =
            savedCount == 0 ? 'İndirme iptal edildi.' : '$savedCount dosya indirildi.';
      });
      _notify(statusMessage);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = _errorV664(e);
      });
      _notify(statusMessage);
    }
  }

  Future<void> sharePaths(List<String> paths) async {
    if (isBusy || paths.isEmpty) return;
    setState(() => isBusy = true);
    try {
      if (paths.length == 1) {
        final path = paths.first;
        await _channel.invokeMethod<void>('shareFile', {
          'sourcePath': path,
          'mimeType': _mimeForPath(path),
        });
      } else {
        await _channel.invokeMethod<void>('shareFiles', {
          'sourcePaths': paths,
          'mimeType': _mimeForPaths(paths),
        });
      }
      if (!mounted) return;
      setState(() => isBusy = false);
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = _errorV664(e);
      });
    }
  }

  Future<void> clearCache() async {
    if (isBusy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: _UiText(_tr('clear_cache')),
      content: _UiText('${_tr('clear_confirm')} ${_tr('clear_cache_sub')}'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: _UiText(_tr('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: _UiText(_tr('clear')))],
    ));
    if (confirmed != true || !mounted) return;
    setState(() => isBusy = true);
    try {
      final deleted = await _channel
          .invokeMethod<int>('clearCache');
      if (!mounted) return;
      setState(() {
        selectedUris = [];
        scanPages = [];
        _undoStacks.clear();
        _cornerUndoStacks.clear();
        activeScanIndex = 0;
        selectedName = null;
        selectedSize = null;
        cachedPath = null;
        _v44Settings.clear();
        lastOcrText = null;
        outputPaths = [];
        _toolInputs = [];
        _toolSession = false;
        showCompleted = false;
        isBusy = false;
        statusMessage = '${_tr('cache_done')} (${deleted ?? 0}).';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: _UiText(statusMessage)),
        );
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = _errorV664(e);
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        isBusy = false;
        statusMessage = 'Önbellek yanıt vermedi.';
      });
    }
  }

  Future<String?> _chooseSetting(String title,Map<String,String> values,String current,{String? subtitle}) {
    return showModalBottomSheet<String>(context:context,showDragHandle:true,isScrollControlled:true,builder:(ctx)=>SafeArea(
      child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        ListTile(title:_UiText(title,style:const TextStyle(fontWeight:FontWeight.w700)),subtitle:subtitle==null?null:_UiText(subtitle)),
        for(final e in values.entries)
          ListTile(title:_UiText(e.value),leading:Icon(e.key==current?Icons.radio_button_checked:Icons.radio_button_off,
            color:e.key==current?Theme.of(ctx).colorScheme.primary:null),onTap:()=>Navigator.pop(ctx,e.key)),
        const SizedBox(height:12),
      ]))));
  }
  Future<void> _openAppLanguageSheet() async {
    final value=await _chooseSetting(_tr('app_lang'),AppStrings.languageNames,selectedAppLang,subtitle:_tr('language_notice'));
    if(!mounted||value==null)return;
    setState(()=>selectedAppLang=value);
    widget.onLanguageChanged(value);
    await _saveSettingsPrefs();
  }
  Future<void> _openThemeSheet() async {
    final value=await _chooseSetting(_tr('appearance'),{'system':_tr('system'),'light':_tr('light'),'dark':_tr('dark')},_themeChoice);
    if(!mounted||value==null)return;
    setState(()=>_themeChoice=value);
    widget.onThemeChanged(_themeModeFor(value));
    await _saveSettingsPrefs();
  }
  String _qualityLabel(String value)=>_tr('quality_$value');
  Future<void> _openQualitySheet() async {
    final value=await _chooseSetting(_tr('quality'),{for(final q in ['high','balanced','small']) q:_qualityLabel(q)},_scanQuality);
    if(!mounted||value==null)return;
    setState(()=>_scanQuality=value);
    await _saveSettingsPrefs();
  }
  Future<void> _openFormatSheet() async {
    final value=await _chooseSetting(_tr('format'),const {'PDF':'PDF','JPG':'JPG','PNG':'PNG'},_scanFormat);
    if(!mounted||value==null)return;
    setState(()=>_scanFormat=value);
    await _saveSettingsPrefs();
  }

  Future<void> _openOcrLanguageSheet() async {
    await showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        const ListTile(title:_UiText('TXT OCR varsayılan modeli',style:TextStyle(fontWeight:FontWeight.bold)),
          subtitle:_UiText('Modeller APK ile gelir. Aranabilir OCR PDF şu anda Latin alfabesini destekler.')),
        for(final entry in _v45Scripts.entries)
          ListTile(title:_UiText(entry.value),trailing:_v45Script(selectedOcrLangs)==entry.key?const Icon(Icons.check_circle):null,
            onTap:()async{
              setState(()=>selectedOcrLangs={entry.key});
              await _saveSettingsPrefs();
              if(ctx.mounted)Navigator.pop(ctx);
            }),
      ]),
    ));
  }

  void _openLegalModal({required String title, required String content, bool adPrivacy=false}) {
    final kind=adPrivacy?'privacy':content==_tospikTermsText?'terms':'about';
    Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_LegalPageV663(kind:kind,title:title,
      version:_installedVersion,buildNumber:_installedBuild,
      onAdPrivacy:adPrivacy&&widget.enableCommerce?()=>_commerce.privacyOptions():null)));
  }

  Widget _buildProcessingView() {
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 148,
              height: 148,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 148,
                    height: 148,
                    child: CircularProgressIndicator(
                      value: progress>0?progress:null,
                      strokeWidth: 10,
                      backgroundColor: Colors.grey.shade200,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF34C759)),
                    ),
                  ),
                  Text('${(progress*100).floor()}%',key:const ValueKey('processing-percent-v64'),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:32)),
                ],
              ),
            ),
            if(['PDF -> Word','PDF -> Excel','PDF -> PowerPoint'].contains(_completedToolV665))
              Padding(padding:const EdgeInsets.only(top:12),child:SizedBox(width:120,height:82,child:_OfficeProgressArtV688(progress:progress))),
            const SizedBox(height: 12),
            if(progress==0)const _UiText('İşlem hazırlanıyor…'),
            const SizedBox(height: 12),
            _UiText(_tr('processing'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _UiText(processingStage, style: TextStyle(fontSize: 14, color: Colors.grey.shade600), textAlign: TextAlign.center),
            if(_proCancelEnabledV66)TextButton.icon(onPressed:_proCancelRequestedV66||progress>=.90||_activeTaskV695==null?null:()async{
              setState(()=>_proCancelRequestedV66=true);
              try{final ok=await _channel.invokeMethod<bool>('cancelProgressV66',{'taskId':_activeTaskV695});if(ok!=true&&mounted)setState(()=>_proCancelRequestedV66=false);}catch(_){if(mounted)setState(()=>_proCancelRequestedV66=false);}
            },icon:const Icon(Icons.close),label:_UiText(_proCancelRequestedV66?'İptal ediliyor…':'İşlemi iptal et')),

          ],
        ),
      ),
    );
  }

  Widget _buildCompletedView() {
    final count = outputPaths.length;
    final singleItem=count==1?_itemForPath(outputPaths.first):null;
    final firstName = count > 0 ? (singleItem?.name??_fileNameFromPath(outputPaths.first)) : '';
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _confettiController,
              builder: (context, _) => CustomPaint(
                painter: _ConfettiPainter(progress: _confettiController.value, particles: _particles),
              ),
            ),
          ),
        ),
        SafeArea(child:Center(child:SingleChildScrollView(padding:const EdgeInsets.all(14),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),child:Column(mainAxisSize:MainAxisSize.min,children:[
            Container(width:76,height:76,decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:const Color(0xFF34C759),width:5)),child:const Icon(Icons.check_rounded,size:46,color:Color(0xFF34C759))),
            const SizedBox(height:6),
            const Text('100%',style:TextStyle(color:Color(0xFF218B4B),fontSize:24,fontWeight:FontWeight.w800)),
            _UiText(_tr('completed'),style:const TextStyle(fontSize:21,fontWeight:FontWeight.bold)),
            const SizedBox(height:14),
            Card(margin:EdgeInsets.zero,child:Padding(padding:const EdgeInsets.all(12),child:Row(children:[
              if(singleItem!=null)SizedBox(width:52,height:66,child:_archiveThumb(singleItem))
              else RaisedIconV598(icon:Icons.folder_copy_outlined,size:48),
              const SizedBox(width:12),
              Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Text(count>1?'$count ${_tr('file_ready')}':firstName,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w700)),
                if(singleItem!=null)Text(_formatSize(File(singleItem.path).existsSync()?File(singleItem.path).lengthSync():null),style:Theme.of(context).textTheme.bodySmall),
              ])),
              if(singleItem!=null)IconButton(tooltip:_tr('rename'),onPressed:isBusy?null:()=>_renameItem(singleItem),icon:const Icon(Icons.edit_outlined)),
            ]))),
            if(_sizeAnalysisV668!=null)_SizeAnalysisV668(before:_sizeAnalysisV668!.$1,after:_sizeAnalysisV668!.$2,format:_formatSize),
            if(_operationSummary!=null&&(_sizeAnalysisV668==null||selectedTool=='PDF Sıkıştır'))_UiText(_operationSummary!,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w600)),
          const SizedBox(height:12),
          Card(margin:EdgeInsets.zero,child:Padding(padding:const EdgeInsets.all(10),child:Column(mainAxisSize:MainAxisSize.min,children:[
                SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:isBusy||count==0?null:_openCompletedV666,
                  icon:const Icon(Icons.description_outlined),label:const _UiText('Dosyayı aç'))),
                if(_comparisonInputsV685.isNotEmpty&&count>0&&_comparisonInputsV685.any((f)=>File(f.path).existsSync()))SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:isBusy?null:()=>_chooseComparisonV685(),icon:const Icon(Icons.compare),label:Text(_v670('Önce / sonra','Before / after','Vorher / nachher')))),
                if(singleItem?.templateV671!=null)SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:isBusy?null:()=>_reopenTemplateV671(singleItem!),icon:const Icon(Icons.edit_outlined),label:Text(_v670('Tasarımı düzenle','Edit design','Entwurf bearbeiten')))),
                const SizedBox(height:8),
                SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:isBusy?null:()=>setState((){
                  showCompleted=false;_configureFileSection('processed',keepFilter:true);
                }),icon:const Icon(Icons.folder_open),label:_UiText(_tr('go_files')))),
                if(['Excel','Word'].contains(_completedToolV665)&&singleItem?.ext=='PDF')SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:isBusy?null:()async{final target=_completedToolV665=='Excel'?'PDF -> Excel':'PDF -> Word';setState(()=>showCompleted=false);await _activateTool(target,fromFiles:[singleItem!]);},icon:const Icon(Icons.transform),label:Text(_completedToolV665=='Excel'?'Excel': 'Word'))),
                if(_completedToolV665=='Fiş ve Fatura Tara'&&singleItem?.ext=='PDF')SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:isBusy?null:()async{setState(()=>showCompleted=false);await _activateTool('Fiş ve Fatura Bilgileri',fromFiles:[singleItem!]);},icon:const Icon(Icons.receipt_long),label:const _UiText('Fiş bilgilerini çıkar'))),
                SizedBox(width:double.infinity,child:OutlinedButton.icon(onPressed:isBusy?null:()async{
                  final tool=_completedToolV665??selectedTool;
                  setState((){showCompleted=false;_operationSummary=null;_sizeAnalysisV668=null;_clearToolSession();currentTab=2;});
                  if(tool=='Fiş ve Fatura Tara'){await _activateTool('Fiş ve Fatura Bilgileri');}else if(tool=='Belge Tara'||tool=='Taranan Görsel'){await openLiveCameraScanner();}else if(tools.any((t)=>t.id==tool)){await _activateTool(tool);}
                },icon:const Icon(Icons.replay_rounded),label:const _UiText('Aynı aracı tekrar kullan'))),

            Row(children:[
              Expanded(child:OutlinedButton.icon(onPressed:isBusy?null:()=>savePaths(outputPaths),icon:const Icon(Icons.download),label:_UiText(_tr('download')))),
              const SizedBox(width:8),
              Expanded(child:OutlinedButton.icon(onPressed:isBusy?null:()=>sharePaths(outputPaths),icon:const Icon(Icons.share),label:_UiText(_tr('share')))),
            ]),
            TextButton.icon(onPressed:isBusy?null:()=>setState((){showCompleted=false;_operationSummary=null;_sizeAnalysisV668=null;_clearToolSession();currentTab=2;}),icon:const Icon(Icons.arrow_back),label:const _UiText('Araçlara dön')),
          ]))),
        ]))))),
      ],
    );
  }

  void _toggleFavoriteToolV667(String id) {
    if (isBusy || !_indexReady || !_indexLoadSucceededV667) return;
    setState(() {
      if (!_favoriteTools.remove(id)) _favoriteTools.add(id);
    });
    _persistFileIndex();
  }

  Widget _toolTile(ToolSpec t) => Card(
    key: ValueKey('tool-tile:${t.id}'),
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: isBusy ? null : () => _activateTool(t.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 62, height: 51,
              decoration: BoxDecoration(color: t.color.withValues(alpha: .13), borderRadius: BorderRadius.circular(12)),
              child: SceneV597(asset:toolVisualV597(t.id),height:51,width:62)),
            const Spacer(),
            IconButton(
              visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
              tooltip: _ui(_favoriteTools.contains(t.id) ? 'Favoriden çıkar' : 'Favoriye ekle'),
              onPressed: isBusy || !_indexReady || !_indexLoadSucceededV667 ? null : () => _toggleFavoriteToolV667(t.id),
              icon: Icon(_favoriteTools.contains(t.id) ? Icons.star_rounded : Icons.star_border_rounded,
                size: 20, color: _favoriteTools.contains(t.id) ? Colors.amber.shade700 : null),
            ),
          ]),
          const Spacer(),
          _UiText(_toolLabel(t), maxLines: 3, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
      ),
    ),
  );

  Future<void> _openSmartV669(String tab)async{
    if(isBusy||!_indexReady)return;
    final result=await Navigator.push<_SmartDestinationV669>(context,MaterialPageRoute(builder:(_)=>_SmartHubV669(channel:_channel,pick:_pickToolSourcesV665,initialTab:tab)));
    if(!mounted||result?.path==null)return;
    final path=result!.path!;
    if(result.tool!=null){
      await _activateTool(result.tool!,fromFiles:[ProcessedItem(path:path,name:_fileNameFromPath(path),tool:'İçe aktarıldı',mimeType:'application/pdf',createdAt:DateTime.now())]);
    }else{
      await _runProJobV66(tab=='receipts'?'Fiş ve Fatura Bilgileri':'Belge',_ProJobV66('ready',{'paths':[path]}));
    }
  }

  Widget _buildHomeTab() {
    final byPath={for(final item in processedItems)item.path:item};
    final recent=(_homeHistory=='opened'
      ?_openedV53.map((p)=>byPath[p]).whereType<ProcessedItem>()
      :_homeHistory=='downloads'
        ?processedItems.where((i)=>_downloadsV53.contains(i.path))
        :processedItems.where((i)=>i.tool!='İçe aktarıldı')).take(10).toList();
    final deviceRecentV676=_deviceV54.where((r)=>r['source']=='downloads'||r['source']=='folder'||r['source']=='document'||((r['uri'] as String).contains('/Download/')||(r['uri'] as String).contains('/Documents/'))).take(10).toList();
    final toolsById = {for(final t in tools) t.id:t};
    final favorites = _favoriteTools.map((id)=>toolsById[id=='Fiş ve Fatura Tara'?'Fiş ve Fatura Bilgileri':id]).whereType<ToolSpec>().toSet().toList();
    return Stack(fit:StackFit.expand,children:[
      const IgnorePointer(child:CustomPaint(painter:MintBackdropV598())),
      ListView(
      physics:const AlwaysScrollableScrollPhysics(),padding:const EdgeInsets.fromLTRB(16,12,16,24),children:[
      Row(children:[
        Expanded(child:_UiText(_tr('recent'),style:const TextStyle(fontSize:21,fontWeight:FontWeight.w700))),
        TextButton(onPressed:()=>_homeHistory=='downloads'?_allDeviceV54():_openFileSection('processed'),child:_UiText(_tr('all_files'))),
      ]),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        for(final tab in const {'downloads':'İndirmeler','opened':'Açıldı','processed':'İşlendi'}.entries)
          Padding(padding:const EdgeInsets.only(right:8),child:ChoiceChip(label:_UiText(tab.value),selected:_homeHistory==tab.key,
            showCheckmark:false,onSelected:(_)=>setState(()=>_homeHistory=tab.key))),
      ])),
      const SizedBox(height:10),
      if(_homeHistory=='downloads')...[
        if(_accessSupportedV55&&!_accessV55)TextButton.icon(onPressed:isBusy?null:()=>_grantV54('requestDeviceAccessV55'),icon:const Icon(Icons.folder_open),label:const _UiText('Dosya erişimine izin ver')),
        if(!_accessV55)TextButton.icon(onPressed:isBusy?null:()=>_grantV54('connectFolderV54'),icon:const Icon(Icons.folder_copy_outlined),label:const _UiText('Klasör seç')),
        SizedBox(height:184,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:1+deviceRecentV676.length+recent.length,
          separatorBuilder:(_,__)=>const SizedBox(width:10),itemBuilder:(_,i)=>i==0?_deviceCardV55(null,borderless:true):i<=deviceRecentV676.length?_deviceCardV55(deviceRecentV676[i-1],borderless:true):SizedBox(width:126,child:InkWell(
            onTap:()=>_viewItem(recent[i-1-deviceRecentV676.length]),child:Column(children:[Expanded(child:_archiveThumb(recent[i-1-deviceRecentV676.length])),Text(compactFileNameV57(recent[i-1-deviceRecentV676.length].name),maxLines:1,overflow:TextOverflow.ellipsis)]))))),
      ],
      if (recent.isEmpty && _homeHistory!='downloads')
        Card(child: Padding(padding: const EdgeInsets.all(14), child: _UiText(
          _homeHistory=='downloads'?'Seçtiğin indirilen dosyalar burada görünür.':
          _homeHistory=='opened'?'Açtığın kayıtlı belgeler burada görünür.':'Henüz işlenen belge yok.')))
      else if(_homeHistory!='downloads'&&recent.isNotEmpty) SizedBox(height:172,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:recent.length,
        separatorBuilder:(_,__)=>const SizedBox(width:10),itemBuilder:(_,i){
          final item=recent[i];
          return SizedBox(width:122,child:Card(elevation:0,color:Colors.transparent,shape:const RoundedRectangleBorder(),margin:EdgeInsets.zero,clipBehavior:Clip.antiAlias,child:InkWell(
            onTap:isBusy?null:()=>_viewItem(item),onLongPress:isBusy?null:()=>_chooseToolForFile(item),
            child:Padding(padding:const EdgeInsets.all(8),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
              Expanded(child:_archiveThumb(item)),const SizedBox(height:6),
              Tooltip(message:item.name,child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(compactFileNameV57(item.name),maxLines:1,style:Theme.of(context).textTheme.bodySmall))),
            ])))));
        })),
      const SizedBox(height:18),
      if(widget.enableCommerce&&!_commerce.premiumAppearance) CompactShowcaseV593(
        expanded:true,title:'Tospik Premium',subtitle:commerceTextV51(context,'Reklam olmadan\nbelgelerine odaklan.','Focus on your\ndocuments without ads.','Ohne Werbung\nauf Dokumente konzentrieren.'),
        premium:true,
        onTap:()=>Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>PremiumPageV51(commerce:_commerce,onAccount:_openAccountV58)))),
      if(!_commerce.premiumAppearance) CompactShowcaseV593(
        expanded:true,title:commerceTextV51(context,'Belgelerinle tanış','Meet your workspace','Dein Arbeitsbereich'),
        subtitle:commerceTextV51(context,'Tarama, düzenleme ve dosya yönetimi için kısa bir tur.','A quick tour of scanning, editing and file management.','Kurztour zu Scannen, Bearbeiten und Dateiverwaltung.'),
        onTap:isBusy?null:()=>Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_TourV58(openQuick:()=>_openBuiltinV54('quick'))))),
      if(widget.enableCommerce) HomeTestBannerV51(commerce:_commerce),
      const SizedBox(height:14),
      Row(children:[
        ShaderMask(
          shaderCallback:(bounds)=>const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFFFFB9A7),Color(0xFFF34D59),Color(0xFF8F1336)]).createShader(bounds),
          child:const Icon(Icons.favorite_rounded,key:ValueKey('favorite-tools-heart-v667'),color:Colors.white,size:28,shadows:[Shadow(color:Color(0x664A0012),offset:Offset(1,3),blurRadius:4)])),
        const SizedBox(width:8),
        Expanded(child:const _UiText('Favori araçlar',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),
        TextButton(onPressed:()=>setState(()=>currentTab=2),child:_UiText(_tr('all_tools'))),
      ]),
      GridView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
        itemCount:favorites.length,
        gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,mainAxisSpacing:8,crossAxisSpacing:8,mainAxisExtent:116),
        itemBuilder:(_,i)=>_toolTile(favorites[i])),
      if(favorites.isEmpty) Padding(padding:const EdgeInsets.symmetric(vertical:16),child:_UiText('Araçları favorilere eklemek için yıldızı kullan.')),
    ]),]);
  }

  Widget _buildScannerTab() {
    final imageScans = processedItems.where((e) => e.isImageScan).toList(growable: false);
    final pdfItems = processedItems.where((e) => !e.isImageScan && e.ext == 'PDF').toList(growable: false);
    final list = scannerSubTab == 0 ? imageScans : pdfItems;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: _ScannerTopCard(
                  title: 'Taranan Görseller',
                  count: imageScans.length,
                  icon: Icons.photo_library_rounded,
                  iconColor: const Color(0xFF43A047),
                  selected: scannerSubTab == 0,
                  onTap: () => setState(() => scannerSubTab = 0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ScannerTopCard(
                  title: 'Dönüştürülen PDF\'ler',
                  count: pdfItems.length,
                  icon: Icons.description_rounded,
                  iconColor: const Color(0xFF1E88E5),
                  selected: scannerSubTab == 1,
                  onTap: () => setState(() => scannerSubTab = 1),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.document_scanner_outlined, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      const _UiText('Dosya bulunamadı', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF12695E)),
                        onPressed: openLiveCameraScanner,
                        icon: const Icon(Icons.photo_camera),
                        label: const _UiText('Kamera ile Tara'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final item = list[i];
                    final thumb = item.pagePreviewPaths.isNotEmpty
                        ? item.pagePreviewPaths.first
                        : (item.isImageScan ? item.path : null);
                    return ListTile(
                      onTap: () => item.isImageScan
                          ? Navigator.push(context, MaterialPageRoute(builder: (_) => _FullScreenPageViewer(path: thumb, pdfPath: item.path)))
                          : item.tool == 'Belge Tara' && item.ext=='PDF' ? _openScanDocumentDetail(item) : _viewItem(item),
                      leading: Container(
                        width: 48,
                        height: 60,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.grey.shade300)),
                        clipBehavior: Clip.antiAlias,
                        child: thumb != null
                            ? Image.file(File(thumb), fit: BoxFit.cover, cacheWidth: 400)
                            : const Icon(Icons.picture_as_pdf, color: Color(0xFFE53935)),
                      ),
                      title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: const _UiText('1 Bileşen'),
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'open') openItem(item);
                          if (v == 'save') savePaths([item.path]);
                          if (v == 'share') sharePaths([item.path]);
                          if (v == 'delete') _moveToTrash([item]);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'open', child: _UiText('Aç')),
                          PopupMenuItem(value: 'save', child: _UiText('Kaydet')),
                          const PopupMenuItem(value: 'share', child: _UiText('Paylaş')),
                          PopupMenuItem(value: 'delete', child: _UiText('Sil')),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _settingsGroup(String title,List<Widget> items) => Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Padding(padding:const EdgeInsets.fromLTRB(2,18,2,7),child:_UiText(title,style:Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight:FontWeight.w800))),
    for(int i=0;i<items.length;i++) ...[if(i>0)const Divider(height:1,indent:56,endIndent:12),items[i]],
  ]);
  Widget _settingTile(IconData icon,String title,{String? subtitle,VoidCallback? onTap}) => ListTile(
    minVerticalPadding:6,leading:Icon(icon,color:Theme.of(context).colorScheme.primary),title:_UiText(title,style:const TextStyle(fontWeight:FontWeight.w600)),
    subtitle:subtitle==null?null:_UiText(subtitle),trailing:onTap==null?null:const Icon(Icons.chevron_right),
    onTap:isBusy?null:onTap,
  );
  Future<void> _openStorageManager() async {
    if(isBusy)return;
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_StorageV47Page(
      channel:_channel,strings:_strings,formatSize:_formatSize,clear:clearCache)));
  }
  Future<void> _signOutV593() async{
    if(!_accountV58.signedIn||_accountV58.busy)return;
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(commerceTextV51(ctx,'Çıkış yap','Sign out','Abmelden')),
      content:Text(commerceTextV51(ctx,'Belgelerin cihazda kalır. Hesabından çıkmak istiyor musun?','Your documents stay on this device. Sign out?','Deine Dokumente bleiben auf diesem Gerät. Abmelden?')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(_ui('İptal'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(commerceTextV51(ctx,'Çıkış yap','Sign out','Abmelden')))],
    ));
    if(yes==true&&mounted){_commerce.setPreview(false);_accountV58.logout();}
  }
  Future<void> _advancedSettingsV593() async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh){
      Future<void> run(Future<void> Function() task)async{await task();if(ctx.mounted)refresh((){});}
      return Scaffold(appBar:AppBar(title:Text(commerceTextV51(ctx,'Belge ayarları','Document settings','Dokumenteinstellungen'))),
        body:ListView(children:[
          _settingTile(Icons.document_scanner_outlined,_tr('ocr_lang'),subtitle:_v45Scripts[_v45Script(selectedOcrLangs)]??'Latin',onTap:()=>run(_openOcrLanguageSheet)),
          _settingTile(Icons.high_quality_outlined,_tr('quality'),subtitle:_qualityLabel(_scanQuality),onTap:()=>run(_openQualitySheet)),
          _settingTile(Icons.file_present_outlined,_tr('format'),subtitle:_scanFormat,onTap:()=>run(_openFormatSheet)),
          _settingTile(Icons.cleaning_services_outlined,_tr('clear_cache'),subtitle:_tr('clear_cache_sub'),onTap:clearCache),
          _settingTile(Icons.code,_tr('licenses'),onTap:()=>showLicensePage(context:ctx,applicationName:'Tospik PDF',applicationVersion:_installedVersion)),
        ]));
    })));
  }
  Widget _buildSettingsTab() {
    final scheme=Theme.of(context).colorScheme;
    final langName=AppStrings.languageNames[selectedAppLang]??'English';
    return ListView(padding:const EdgeInsets.fromLTRB(16,12,16,24),children:[
      ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:8,vertical:8),onTap:isBusy?null:_openAccountV58,
        leading:_AccountAvatarV58(account:_accountV58,premium:_commerce.premiumAppearance,size:52),
        title:_UiText(_accountV58.signedIn?(_accountV58.name.isEmpty?_accountV58.email:_accountV58.name):commerceTextV51(context,'Oturum aç veya kaydol','Sign in or register','Anmelden oder registrieren'),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:17)),
        subtitle:_UiText(_accountV58.signedIn?_accountV58.email:_tr('guest_sub')),trailing:const Icon(Icons.chevron_right)),
      if(widget.enableCommerce&&!_commerce.premiumAppearance)Padding(padding:const EdgeInsets.symmetric(vertical:10),child:CompactShowcaseV593(
        title:'Tospik Premium',subtitle:commerceTextV51(context,'Reklam olmadan\nbelgelerine odaklan.','Focus on your\ndocuments without ads.','Ohne Werbung\nauf Dokumente konzentrieren.'),premium:true,
        onTap:isBusy?null:()=>Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>PremiumPageV51(commerce:_commerce,onAccount:_openAccountV58))))),
      if(widget.enableCommerce&&_commerce.preview)ListTile(leading:const Icon(Icons.workspace_premium,color:Color(0xffbd923b)),
        title:Text(commerceTextV51(context,'Premium görünüm testi','Premium appearance preview','Premium-Ansichtstest')),
        trailing:TextButton(onPressed:()=>_commerce.setPreview(false),child:Text(commerceTextV51(context,'Bitir','End','Beenden')))),
      if(widget.enableCommerce&&_commerce.premium) _settingTile(Icons.workspace_premium,commerceTextV51(context,'Aboneliği yönet','Manage subscription','Abo verwalten'),onTap:()=>_channel.invokeMethod<void>('openHttpsV58',{'url':'https://play.google.com/store/account/subscriptions'})),
      _settingsGroup(_tr('preferences'),[
        _settingTile(Icons.translate,_tr('app_lang'),subtitle:langName,onTap:_openAppLanguageSheet),
        _settingTile(Icons.contrast,_tr('appearance'),subtitle:_tr(_themeChoice),onTap:_openThemeSheet),
        _settingTile(Icons.tune,commerceTextV51(context,'Belge ayarları','Document settings','Dokumenteinstellungen'),onTap:_advancedSettingsV593),
        _settingTile(Icons.storage_outlined,_tr('storage'),onTap:_openStorageManager),
      ]),
      _settingsGroup(_tr('more'),[
        _settingTile(Icons.support_agent,_tr('support'),onTap:_openSupportPage),
        _settingTile(Icons.share_outlined,_tr('share_app'),onTap:_shareApp),
        _settingTile(Icons.lock_outline,_tr('privacy'),onTap:()=>_openLegalModal(title:_tr('privacy'),content:_tospikPrivacyText,adPrivacy:true)),
        _settingTile(Icons.description_outlined,_tr('terms'),onTap:()=>_openLegalModal(title:_tr('terms'),content:_tospikTermsText)),
        _settingTile(Icons.info_outline,_tr('about'),onTap:()=>_openLegalModal(title:_tr('about'),content:_tr('about_text'))),
      ]),
      if(_accountV58.signedIn)...[
        const Divider(),ListTile(leading:Icon(Icons.logout,color:scheme.error),
          title:Text(commerceTextV51(context,'Çıkış yap','Sign out','Abmelden'),style:TextStyle(color:scheme.error)),onTap:isBusy?null:_signOutV593),
      ],
      const SizedBox(height:20),
      Center(child:Column(children:[
        const _TospikBrandV56(size:54),const SizedBox(height:6),
        _UiText('TospikPDF',style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w800)),
        const Text('TospikPDF V7.1.9.2',style:TextStyle(fontWeight:FontWeight.w700)),
        _UiText('${_tr('version')} ${_installedVersion.isEmpty?_tr('unknown'):_installedVersion}${_installedBuild.isEmpty?'':' (+$_installedBuild)'}',style:Theme.of(context).textTheme.bodySmall),
      ])),
    ]);
  }

  Widget _buildToolsTab() {
    final categories = ['Tümü', 'PDF', 'Dönüştür', 'Görsel', 'Profesyonel'];
    final visible = tools.where((t) =>
      (toolCategory == 'Tümü' || t.category == toolCategory) &&
      (_toolLabel(t).toLowerCase().contains(searchQuery.trim().toLowerCase())||t.label.toLowerCase().contains(searchQuery.trim().toLowerCase()))).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextFormField(focusNode:_toolSearchFocusV664,initialValue: searchQuery, decoration: InputDecoration(
        hintText: _tr('tool_search'), prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
        onChanged: (v) => setState(() => searchQuery = v)),
      const SizedBox(height: 10),
      Wrap(spacing: 7, children: categories.map((c) => ChoiceChip(label: _UiText(_categoryLabel(c)),
        selected: toolCategory == c, onSelected: (_) => setState(() => toolCategory = c))).toList()),
      Row(children:[Expanded(child:Text(_ui('${visible.length} araç'),style:Theme.of(context).textTheme.labelLarge)),
        IconButton(tooltip:_tr(_toolsList?'grid_layout':'list_layout'),icon:Icon(_toolsList?Icons.grid_view:Icons.view_list),onPressed:(){setState(()=>_toolsList=!_toolsList);_persistFileIndex();})]),
      if (visible.isEmpty) Center(child: _UiText(_tr('no_tools'))),
      if(_toolsList) ...[for(final t in visible) Card(margin:const EdgeInsets.only(bottom:6),child:ListTile(
        key:ValueKey('tool-tile:${t.id}'),leading:SceneV597(asset:toolVisualV597(t.id),height:48,width:48),title:Text(_toolLabel(t)),
        trailing:IconButton(tooltip:_ui(_favoriteTools.contains(t.id)?'Favoriden çıkar':'Favoriye ekle'),
          icon:Icon(_favoriteTools.contains(t.id)?Icons.star_rounded:Icons.star_border_rounded),
          onPressed:isBusy||!_indexReady||!_indexLoadSucceededV667?null:()=>_toggleFavoriteToolV667(t.id)),
        onTap:isBusy?null:()=>_activateTool(t.id))) ]
      else GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        itemCount: visible.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, mainAxisSpacing: 9, crossAxisSpacing: 9, mainAxisExtent: 114),
        itemBuilder: (_, i) => _toolTile(visible[i])),
    ]);
  }

  Widget _pageCountLabel() => FutureBuilder<int?>(
    future: _pageToolCount,
    builder: (_, snap) {
      if (cachedPath == null) return const _UiText('Bir PDF seç.');
      if (snap.connectionState != ConnectionState.done) return const _UiText('Sayfa sayısı okunuyor…');
      return _UiText(snap.data == null ? 'Sayfa sayısı okunamadı.' : '${snap.data} sayfa',
        style: const TextStyle(fontWeight: FontWeight.w600));
    },
  );

  Widget _buildSplitOptions() {
    const modes = <(String, String)>[
      ('ranges', 'Aralıklar'), ('fixed', 'Sabit sayfa'), ('all', 'Tüm sayfalar'),
      ('extract', 'Sayfa çıkar'), ('remove', 'Sayfa sil'), ('size', 'Boyuta göre'),
    ];
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: _UiText('Ayırma yöntemi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          _pageCountLabel(),
        ]),
        const SizedBox(height: 8),
        _horizontalV668([for(final mode in modes)ChoiceChip(label:_UiText(mode.$2),
          selected:_splitMode==mode.$1,onSelected:isBusy?null:(_){
            if(mode.$1==_splitMode)return;
            setState((){_splitMode=mode.$1;_splitSelectedPages=[];_combineSplit=mode.$1=='extract';statusMessage='';});
          })]),
        _UiText(_tr('split_desc_$_splitMode')),
        const SizedBox(height: 14),
        if (_splitMode == 'ranges') ...[
          TextField(controller: _splitController, enabled: !isBusy,
            keyboardType: TextInputType.text,
            decoration: InputDecoration(labelText: _ui('Sayfa aralıkları'), hintText: '1-3,5,7-9',
              helperText: _ui('Virgülle ayır; ör. 1-3,5-7.'), border: OutlineInputBorder()),
            onChanged: (v) => splitRange = v),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const _UiText('Aralıkları tek PDF yap'),
            value: _combineSplit, onChanged: isBusy ? null : (v) => setState(() => _combineSplit = v)),
        ],
        if (_splitMode == 'fixed') TextFormField(key: const ValueKey('split-chunk'), initialValue: _splitChunk,
          enabled: !isBusy, keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: _ui('Her dosyada kaç sayfa?'), border: OutlineInputBorder()),
          onChanged: (v) => _splitChunk = v),
        if (_splitMode == 'all') const _UiText('Her sayfa ayrı bir PDF dosyası olur.'),
        if (_splitMode == 'extract' || _splitMode == 'remove') ...[
          OutlinedButton.icon(onPressed: isBusy || cachedPath == null ? null : _selectSplitPages,
            icon: const Icon(Icons.grid_view), label: _UiText('${_splitSelectedPages.length} sayfa seçili — sayfaları seç')),
          _UiText(_splitMode == 'remove' ? 'Seçilen sayfalar yeni PDF’ye alınmaz. Orijinal dosya korunur.' : 'Yalnızca seçtiğin sayfalar dışa aktarılır.'),
          if (_splitMode == 'extract') SwitchListTile(contentPadding: EdgeInsets.zero,
            title: const _UiText('Seçili sayfaları tek PDF yap'), value: _combineSplit,
            onChanged: isBusy ? null : (v) => setState(() => _combineSplit = v)),
        ],
        if (_splitMode == 'size') ...[
          TextFormField(key: const ValueKey('split-size'), initialValue: _splitLimitMb, enabled: !isBusy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: _ui('En fazla boyut (MB)'), border: OutlineInputBorder()),
            onChanged: (v) => _splitLimitMb = v),
          const SizedBox(height: 7),
          const _UiText('Her parçanın gerçek dosya boyutu ölçülür. Tek bir sayfa hedefi aşarsa hedefi büyütmen veya PDF’yi önce sıkıştırman gerekir.'),
        ],
      ],
    )));
  }

  Future<void> _chooseComparisonV685()async{
    final sources=_comparisonInputsV685.where((f)=>File(f.path).existsSync()).toList();
    final outputs=outputPaths.where((p)=>File(p).existsSync()).toList();
    if(sources.isEmpty||outputs.isEmpty)return;
    String? original=sources.first.path,output=outputs.first;
    if(sources.length>1||outputs.length>1){
      final choice=await showDialog<(String,String)>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
        title:Text(_v670('Karşılaştırılacak dosyalar','Files to compare','Dateien vergleichen')),
        content:Column(mainAxisSize:MainAxisSize.min,children:[
          DropdownButton<String>(isExpanded:true,value:original,items:[for(final f in sources)DropdownMenuItem(value:f.path,child:Text(f.name,overflow:TextOverflow.ellipsis))],onChanged:(v)=>update(()=>original=v)),
          DropdownButton<String>(isExpanded:true,value:output,items:[for(final p in outputs)DropdownMenuItem(value:p,child:Text(_fileNameFromPath(p),overflow:TextOverflow.ellipsis))],onChanged:(v)=>update(()=>output=v)),
        ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,(original!,output!)),child:const _UiText('Tamam'))]))); 
      if(choice==null||!mounted)return;original=choice.$1;output=choice.$2;
    }
    await _compareFilesV685(original!,output!);
  }
  Future<void> _compareFilesV685(String original,String output)async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_FileComparisonV685(channel:_channel,original:original,output:output,formatSize:_formatSize,onOpenInternal:(path){
      final name=_fileNameFromPath(path);
      final existing=processedItems.where((item)=>item.path==path).firstOrNull;
      final mime=_mimeForPath(path);
      _viewItem(existing??ProcessedItem(path:path,name:name,tool:'comparison',mimeType:mime,createdAt:DateTime.now()));
    })));
  }

  Widget _buildCompressionOptions() {
    const levels = <(String, String, String)>[
      ('lossless', 'Kayıpsız', 'Görseller yeniden kodlanmaz'),
      ('low', 'Hafif', 'Kalite öncelikli'),
      ('medium', 'Dengeli', 'Kalite ve boyut dengesi'),
      ('high', 'Güçlü', 'Daha küçük dosya'),
      ('custom', 'Özel', 'Görüntü kalitesi ve çözünürlük'),
    ];
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        const _UiText('Sıkıştırma seviyesi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        _horizontalV668([for(final item in levels)ChoiceChip(label:_UiText(item.$2),selected:compressLevel==item.$1,
          onSelected:isBusy?null:(_)=>setState(()=>compressLevel=item.$1))]),
        if(compressLevel=='lossless')Text(_v670('Görsel piksel değerleri korunur','Image pixels are preserved','Bildpixel bleiben erhalten')) else _UiText(levels.firstWhere((e)=>e.$1==compressLevel,orElse:()=>levels[1]).$3),
        Text(_v670('Kaynak boyutu','Source size','Quellgröße')+': '+_formatSize(_toolInputs.fold<int>(0,(n,f)=>n+(f.size??0))),style:const TextStyle(fontWeight:FontWeight.bold)),
        if(compressLevel=='custom')...[
          Text('${_compressQualityV672.round()}% • ${_compressSideV672}px'),
          Slider(min:40,max:98,value:_compressQualityV672,onChanged:isBusy?null:(v)=>setState(()=>_compressQualityV672=v)),
          _horizontalV668([for(final n in [1000,1300,1800,2400,3000])ChoiceChip(label:Text('$n px'),selected:_compressSideV672==n,onSelected:isBusy?null:(_)=>setState(()=>_compressSideV672=n))]),
        ],
        const SizedBox(height: 10),
        const _UiText('Metin ve vektörler görüntüye çevrilmez. Uygun fotoğraflar sıkıştırılır; zaten küçük olan PDF büyütülmez.'),
      ],
    )));
  }

  Widget _buildOrganizeOptions() => Card(child: Padding(padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _UiText('Sayfa düzeni', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (_organizeEntries != null) _UiText('${_organizeEntries!.length} sayfa yeni belgeye alınacak.') else _pageCountLabel(),
      const SizedBox(height: 8),
      OutlinedButton.icon(onPressed: isBusy || cachedPath == null ? null : _openOrganizeEditor,
        icon: const Icon(Icons.view_agenda_outlined), label: const _UiText('Sayfaları düzenle')),
      const _UiText('Sırala, döndür, çoğalt, sil veya başka bir PDF’den sayfa ekle.'),
    ]),
  ));

  Future<void> _createTemplateV57(Map<String,dynamic> args) async {
    if(isBusy)return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(()=>isBusy=true);
    _startProgressSimulation('PDF Oluştur');
    try{
      final path=await _channel.invokeMethod<String>('templateV57',args);
      if(path==null||path.isEmpty)throw StateError('PDF');
      final raw=(args['name'] as String).replaceAll(RegExp(r'[^a-zA-Z0-9ÇĞİÖŞÜçğıöşüäöüÄÖÜß _.-]'),'_').trim();
      final name=raw.isEmpty?'Tospik':raw;
      await _registerOutputs([path],'PDF Oluştur',customName:name.toLowerCase().endsWith('.pdf')?name:'$name.pdf',templateV671:args);
      if(!mounted)return;
      // The template editor has already applied real vector commands; do not
      // run OCR or generic PDF edit on a document we just generated.
      _finishProgress(success:true);
    }catch(e){if(mounted){_finishProgress(success:false);_notify(_errorV664(e));}}
    finally{if(mounted)setState(()=>isBusy=false);}
  }

  Future<void> _signCertificateV682() async {
    if(isBusy||cachedPath==null)return;
    final path=cachedPath!;
    final result=await showDialog<(String,String)>(context:context,builder:(_)=>CertificateDialogV682(channel:_channel));
    if(!mounted||result==null||cachedPath!=path)return;
    setState((){isBusy=true;outputPaths=[];_operationSummary=null;});
    _startProgressSimulation(selectedTool);
    final args=<String,dynamic>{'path':path,'uri':result.$1,'password':result.$2};
    try {
      final signed=await _channel.invokeMethod<String>('signCertificateV682',args);
      if(signed==null||signed.isEmpty)throw StateError('PDF');
      await _registerOutputs([signed],selectedTool);
      if(!mounted)return;
      filesFilter='PDF';
      _operationSummary=_v670('Kriptografik bütünlük doğrulandı. Sertifika güveni ve iptal durumu kontrol edilmedi.','Cryptographic integrity verified. Certificate trust and revocation were not checked.','Kryptografische Integrität bestätigt. Zertifikatsvertrauen und Widerruf wurden nicht geprüft.');
      statusMessage=_operationSummary!;
      _finishProgress(success:true);
    }catch(_){
      if(mounted){_finishProgress(success:false);setState(()=>statusMessage=_v670('İmza oluşturulamadı. Sertifikayı, parolayı ve PDF dosyasını kontrol edin.','Signing failed. Check the certificate, password and PDF.','Signieren fehlgeschlagen. Zertifikat, Passwort und PDF prüfen.'));}
    }finally{args.clear();if(mounted)setState(()=>isBusy=false);}
  }

  Widget _buildToolSession() {
    if(selectedTool=='PDF Oluştur'&&!_classicCreateV57){
      return TemplateStudioV57(key:_templateStudioKeyV679,busy:isBusy,onCreate:_createTemplateV57,onClassic:()=>setState(()=>_classicCreateV57=true));
    }
    final canvasOperation=_v44Operation(selectedTool);
    if(cachedPath!=null&&(canvasOperation=='edit'||canvasOperation=='sign')){
      return PdfCanvasV48(key:ValueKey('canvas/$selectedTool/$cachedPath/$_passwordRevision'),channel:_channel,
        path:cachedPath!,name:selectedName??'PDF',operation:canvasOperation!,values:_v44Settings,objectModeV599:selectedTool=='Metin Düzenle',textOnlyV668:selectedTool=='Metin Düzenle',selectTextV671:canvasOperation!='sign',
        busy:isBusy,error:statusMessage,onBusy:(v){if(mounted)setState(()=>isBusy=v);},
        save:startFlow,changeFile:()=>pickFileNative(),certificateSignV682:canvasOperation=='sign'?_signCertificateV682:null,
        pickImage:()async{final files=await _pickToolSourcesV665('image/*',false);return files.isEmpty?null:files.first.path;});
    }
    if(selectedTool=='Metinden DOCX'){
      return LayoutBuilder(builder:(context,limits){
        final keyboard=MediaQuery.viewInsetsOf(context).bottom>0;
        return Column(children:[
          Expanded(child:_WorkbenchDeckV668(key:const ValueKey('docx-editor-v680'),busy:isBusy,hideTabs:keyboard,panels:[
            _WorkbenchPanelV668('Metin',Icons.description_outlined,_controlGroupV668([
              TextField(controller:_createTitleController,enabled:!isBusy,decoration:InputDecoration(labelText:_ui('Belge başlığı (isteğe bağlı)'),border:const OutlineInputBorder()),onChanged:(v)=>createPdfTitle=v),
              const SizedBox(height:8),
              TextField(controller:_createBodyController,enabled:!isBusy,minLines:4,maxLines:12,keyboardType:TextInputType.multiline,
                decoration:InputDecoration(labelText:_ui('Belge metni'),border:const OutlineInputBorder()),onChanged:(v)=>createPdfBody=v),
              if(keyboard)TextButton.icon(onPressed:()=>FocusManager.instance.primaryFocus?.unfocus(),icon:const Icon(Icons.keyboard_hide),label:Text(_v670('Klavyeyi kapat','Hide keyboard','Tastatur schließen'))),
            ])),
            _WorkbenchPanelV668('İşlem ayarları',Icons.tune,_DocumentV45Options(operation:'docx',values:_v45Settings,busy:isBusy,defaultScript:_v45Script(selectedOcrLangs))),
          ])),
          if(statusMessage.isNotEmpty&&!keyboard)_UiText(statusMessage,maxLines:2),
          if(!keyboard)Padding(padding:const EdgeInsets.fromLTRB(14,6,14,10),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:isBusy?null:(){if(createPdfBody.trim().isEmpty&&createPdfTitle.trim().isEmpty){setState(()=>statusMessage='Önce metin yazın.');return;}startFlow();},icon:const Icon(Icons.play_arrow),label:_UiText(_tr('start'))))),
        ]);
      });
    }
    final create = selectedTool == 'PDF Oluştur' || selectedTool == 'Metinden DOCX';
    final canRun = !isBusy && (selectedTool == 'PDF Birleştir' ? _toolInputs.length >= 2 :
      create ? (createPdfTitle.trim().isNotEmpty || createPdfBody.trim().isNotEmpty || (selectedTool == 'PDF Oluştur' && _toolInputs.isNotEmpty)) :
      _toolInputs.isNotEmpty);
    final pinnedPreviewV667 = !create && _toolInputs.isNotEmpty && cachedPath != null &&
      _v43Operation(selectedTool)==null && canvasOperation==null &&
      (_mimeForPath(selectedName??cachedPath!)=='application/pdf' || _mimeForPath(selectedName??cachedPath!).startsWith('image/'));

    final sourceWidgets=<Widget>[
      const SizedBox(height:8),
          if(!create||_toolInputs.isNotEmpty) ...[
            Card(child:Padding(padding:const EdgeInsets.fromLTRB(12,10,12,10),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Row(children:[
                Expanded(child:_UiText('${_toolInputs.length} ${_tr('selected')}',style:const TextStyle(fontWeight:FontWeight.w700,fontSize:16))),
                TextButton.icon(onPressed:isBusy?null:()=>pickFileNative(append:_multiPick&&_toolInputs.isNotEmpty),
                  icon:Icon(_multiPick||_toolInputs.isEmpty?Icons.add:Icons.swap_horiz),
                  label:_UiText(_toolInputs.isEmpty?_tr('file_pick'):_multiPick?_tr('add'):_tr('change'))),
              ]),
              if(_toolInputs.isEmpty) Padding(padding:const EdgeInsets.all(8),child:_UiText(_tr('empty'))),
              if(_toolInputs.isNotEmpty) ReorderableListView.builder(
                shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),buildDefaultDragHandles:false,
                itemCount:_toolInputs.length,onReorder:(oldIndex,newIndex){
                  if(isBusy||!_multiPick)return;
                  setState((){
                    if(newIndex>oldIndex)newIndex--;
                    final item=_toolInputs.removeAt(oldIndex);_toolInputs.insert(newIndex,item);_syncToolInputs();
                  });
                },
                itemBuilder:(ctx,index){
                  final input=_toolInputs[index];final isPdf=input.name.toLowerCase().endsWith('.pdf')||input.path.toLowerCase().endsWith('.pdf');
                  final isImage=_mimeForPath(input.path).startsWith('image/');
                  return ListTile(key:ValueKey('${input.path}/$index'),contentPadding:EdgeInsets.zero,
                    leading:ClipRRect(borderRadius:BorderRadius.circular(7),child:SizedBox(width:44,height:54,
                      child:isImage?Image.file(File(input.path),fit:BoxFit.cover,cacheWidth:140,errorBuilder:(_,__,___)=>const Icon(Icons.image_outlined)):
                        isPdf&&index<12?_InputPdfThumb(key:ValueKey(input.path),path:input.path,channel:_channel):
                        Icon(isPdf?Icons.picture_as_pdf_outlined:Icons.description_outlined,color:Theme.of(context).colorScheme.primary,size:32))),
                    title:Text(input.name,maxLines:2,overflow:TextOverflow.ellipsis),
                    subtitle:_UiText(_formatSize(input.size)),
                    onTap:isPdf&&!isBusy?()=>_openPdfReader(input.path,input.name):null,
                    trailing:Row(mainAxisSize:MainAxisSize.min,children:[
                      if(isPdf)IconButton(tooltip:_tr('preview'),onPressed:isBusy?null:()=>_openPdfReader(input.path,input.name),icon:const Icon(Icons.visibility_outlined)),
                      IconButton(tooltip:_tr('remove'),onPressed:isBusy?null:()=>setState((){_toolInputs.removeAt(index);_workspaceTab=0;_syncToolInputs();}),icon:const Icon(Icons.close)),
                      if(_multiPick&&!isBusy)ReorderableDragStartListener(index:index,child:const Padding(padding:EdgeInsets.all(5),child:Icon(Icons.drag_handle))),
                    ]),
                  );
                }),
              if(isBusy)const LinearProgressIndicator(),
            ]))),
          ],

      if(selectedTool=='PDF Birleştir'&&_toolInputs.length>=2)
        FilledButton.tonalIcon(onPressed:isBusy?null:_openMergeEditor,
          icon:const Icon(Icons.view_agenda_outlined),
          label:_UiText(_organizeEntries==null?'Sayfaları sırala':'Sayfa sırasını düzenle (${_organizeEntries!.length})')),
      if(selectedTool=='PDF Ayır'&&cachedPath!=null)
        FilledButton.tonalIcon(onPressed:isBusy?null:(){setState((){if(_splitMode!='extract')_splitSelectedPages=[];_splitMode='extract';_combineSplit=true;});_selectSplitPages();},
          icon:const Icon(Icons.grid_view),label:const _UiText('Belge üzerinde sayfaları seç')),

        if (create) ...[
          if(selectedTool=='PDF Oluştur')OutlinedButton.icon(onPressed:isBusy?null:()=>setState(()=>_classicCreateV57=false),icon:const Icon(Icons.dashboard_customize_outlined),label:const _UiText('Hazır şablonlar')),
          Card(color:selectedTool=='PDF Oluştur'?Theme.of(context).colorScheme.surface:null,child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
            TextField(controller:_createTitleController,enabled:!isBusy,decoration:InputDecoration(labelText:_ui('Belge başlığı (isteğe bağlı)'),border:OutlineInputBorder()),onChanged:(v)=>setState(()=>createPdfTitle=v)),
            const SizedBox(height:10),
            TextField(controller:_createBodyController,enabled:!isBusy,minLines:2,maxLines:4,
              decoration:InputDecoration(labelText:_ui('Belge metni'),border:OutlineInputBorder()),
              onChanged:(v)=>setState(()=>createPdfBody=v)),
          ]))),
        ],
        if(selectedTool=='PDF Oluştur'&&_toolInputs.isEmpty)
          Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:isBusy?null:()=>pickFileNative(),icon:const Icon(Icons.add_photo_alternate_outlined),label:_UiText(_tr('add_photo')))),
    ];
    final optionWidgets=<Widget>[
        if(create||_toolInputs.isNotEmpty) ...[
        if (selectedTool == 'PDF -> Word')
          Card(child: Padding(padding:const EdgeInsets.all(12),child:Column(children:[
            RadioListTile<String>(value:'page_layout',groupValue:_v46Options['wordMode'] as String? ?? 'smart688',
              title:const _UiText('Görünümü koru'),subtitle:const _UiText('Sayfaları görüntü olarak aktarır.'),
              onChanged:isBusy?null:(v)=>setState(()=>_v46Options['wordMode']=v)),
            RadioListTile<String>(value:'editable',groupValue:_v46Options['wordMode'] as String? ?? 'smart688',
              title:const _UiText('Düzenlenebilir metin'),subtitle:Text(_v670('Metin, tablolar ve algılanan form çizgileri düzenlenebilir; özgün görünüm değişebilir.','Editable text, tables and detected form lines; appearance may differ.','Bearbeitbarer Text, Tabellen und erkannte Formularlinien; Darstellung kann abweichen.')),
              onChanged:isBusy?null:(v)=>setState(()=>_v46Options['wordMode']=v)),
            RadioListTile<String>(value:'smart688',groupValue:_v46Options['wordMode'] as String? ?? 'smart688',
              title:Text(_v670('Akıllı düzenlenebilir belge','Smart editable document','Intelligentes bearbeitbares Dokument')),subtitle:Text(_v670('Metin kutuları ve algılanan görseller ayrı nesneler; görünüm yaklaşık korunur.','Text boxes and detected images are separate; layout is approximate.','Textfelder und erkannte Bilder als Objekte; Layout annähernd.')),
              onChanged:isBusy?null:(v)=>setState(()=>_v46Options['wordMode']=v)),
          ]))),
        if(selectedTool=='PDF -> JPG')_ControlGroupsV668(busy:isBusy,groups:[
          _WorkbenchPanelV668('Çözünürlük',Icons.photo_size_select_large,_horizontalV668([
            for(final n in [1000,1600,2200,2400])ChoiceChip(label:Text('$n px'),selected:(_v46Options['maxSide']??2200)==n,onSelected:isBusy?null:(_)=>setState(()=>_v46Options['maxSide']=n)),
          ])),
          _WorkbenchPanelV668('Kalite',Icons.tune,_controlGroupV668([
            _UiText("Görsel kalitesi: %${_v46Options['quality']??90}"),
            Slider(min:50,max:100,divisions:10,value:(_v46Options['quality'] as int? ??90).toDouble(),onChanged:isBusy?null:(n)=>setState(()=>_v46Options['quality']=n.round())),
          ])),
        ]),
        if(selectedTool=='JPG -> PDF')_ControlGroupsV668(busy:isBusy,groups:[
          _WorkbenchPanelV668('Kağıt boyutu',Icons.description_outlined,_horizontalV668([
            for(final p in [('auto','Görsel oranı'),('a4','A4')])ChoiceChip(label:_UiText(p.$2),selected:(_v46Options['paper']??'auto')==p.$1,onSelected:isBusy?null:(_)=>setState(()=>_v46Options['paper']=p.$1)),
          ])),
        ]),
        if(selectedTool=='Word -> PDF')const _UiText('DOCX belgesinin desteklenen metin, tablo ve görselleri PDF’ye aktarılır. Karmaşık düzenler farklı görünebilir.'),
        if (selectedTool == 'PDF Sıkıştır') _buildCompressionOptions(),
        if (selectedTool == 'PDF Organize Et') _buildOrganizeOptions(),
        if (_v44Operation(selectedTool) != null && cachedPath != null)
          _PdfV44Options(key: ValueKey('$selectedTool/$cachedPath/$_passwordRevision'),
            channel: _channel, path: cachedPath!, name: selectedName ?? 'Tospik.pdf',
            operation: _v44Operation(selectedTool)!, values: _v44Settings, busy: isBusy,
            onBusy: (v) { if (mounted) setState(() => isBusy = v); }),
        if (_v45Operation(selectedTool) != null)
          _DocumentV45Options(key:ValueKey('$selectedTool/$cachedPath'),operation:_v45Operation(selectedTool)!,
            values:_v45Settings,busy:isBusy,defaultScript:_v45Script(selectedOcrLangs)),
        if (selectedTool == 'PDF Ayır') _buildSplitOptions(),
        if (_v43Operation(selectedTool) != null && cachedPath != null)
          _PdfV43Options(key: ValueKey('$selectedTool/$cachedPath'), channel: _channel,
            path: cachedPath!, name: selectedName ?? 'Tospik.pdf',
            operation: _v43Operation(selectedTool)!, values: _v43Settings, busy: isBusy,
            onBusy: (v) { if (mounted) setState(() => isBusy = v); },
            pickImage: () async {
              final files = await _pickToolSourcesV665('image/*', false);
              return files.isEmpty ? null : files.first;
            }),
        if (_extraToolIds.contains(selectedTool)) _buildExtraToolOptions(),

        ],
    ];
    final decorator=_v43Operation(selectedTool)!=null&&cachedPath!=null;
    return LayoutBuilder(builder:(context,limits){
      final keyboard=MediaQuery.viewInsetsOf(context).bottom>0;
      final showPreview=pinnedPreviewV667&&!keyboard&&limits.maxHeight>360;
      final sourcePanel=_WorkbenchPanelV668(create?'Metin / fotoğraf':'Dosyalar',Icons.folder_open,_controlGroupV668(sourceWidgets));
      final settings=_WorkbenchPanelV668('İşlem ayarları',Icons.tune,_controlGroupV668(optionWidgets));
      return Column(children:[

        if(decorator)ListTile(dense:true,visualDensity:VisualDensity.compact,title:Text(selectedName??'',maxLines:1,overflow:TextOverflow.ellipsis),
          trailing:IconButton(tooltip:_tr('change'),onPressed:isBusy?null:()=>pickFileNative(),icon:const Icon(Icons.swap_horiz))),
        if(!create&&_toolInputs.isEmpty&&!keyboard&&limits.maxHeight>360)Expanded(flex:3,child:ToolEmptySceneV677(tool:selectedTool)),
        if(showPreview)Expanded(flex:6,child:Padding(padding:const EdgeInsets.fromLTRB(10,4,10,0),
          child:_WorkspacePreviewV48(key:ValueKey('pinned-preview/$cachedPath'),channel:_channel,path:cachedPath!,
            pdf:_mimeForPath(selectedName??cachedPath!)=='application/pdf',image:_mimeForPath(selectedName??cachedPath!).startsWith('image/'),
            previewHeight:math.max(60.0,limits.maxHeight*.40-46),expand:true))),
        if(create&&!keyboard&&limits.maxHeight>560)Expanded(flex:2,child:Container(
          margin:const EdgeInsets.symmetric(horizontal:20,vertical:5),padding:const EdgeInsets.all(12),
          color:Colors.white,child:InteractiveViewer(minScale:1,maxScale:4,child:Align(alignment:Alignment.topLeft,
            child:Text('$createPdfTitle\n\n$createPdfBody',style:TextStyle(color:Color(0xff000000|(_v45Settings['color'] as int? ?? 0x222222)),fontSize:(_v45Settings['size'] as int? ??14).toDouble(),fontWeight:_v45Settings['bold']==true?FontWeight.bold:FontWeight.normal)))))),
        Expanded(flex:decorator?10:3,child:decorator?Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:optionWidgets.single):
          _WorkbenchDeckV668(key:ValueKey('tool-deck/$selectedTool/$cachedPath'),busy:isBusy,
            initialIndex:optionWidgets.isNotEmpty&&!create?1:0,
            panels:[sourcePanel,if(optionWidgets.isNotEmpty)settings])),
        if(statusMessage.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:_UiText(statusMessage,maxLines:2,overflow:TextOverflow.ellipsis)),
        SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(14,6,14,10),child:SizedBox(width:double.infinity,
          child:FilledButton.icon(onPressed:canRun?startFlow:null,icon:const Icon(Icons.play_arrow),
            label:_UiText(selectedTool=='PDF Birleştir'?'${_toolTitle(selectedTool)} (${_toolInputs.length})':selectedTool=='PDF Organize Et'&&_organizeEntries==null?_tr('edit_pages'):_tr('start')))))),
      ]);
    });
  }

  void _toggleFavorite(ProcessedItem item) {
    setState(() { if (!_favorites.remove(item.path)) _favorites.add(item.path); });
    _persistFileIndex();
  }

  void _toggleSelection(ProcessedItem item) {
    setState(() { if (!_fileSelection.remove(item.path)) _fileSelection.add(item.path); });
  }

  Future<void> _moveToTrash(List<ProcessedItem> items) async {
    if (items.isEmpty || isBusy) return;
    final targets = items.map((i) => i.path).toSet();
    setState(() {
      _trashItems = [...items, ..._trashItems.where((i) => !targets.contains(i.path))];
      processedItems.removeWhere((i) => targets.contains(i.path));
      _fileSelection.clear();
    });
    await _persistFileIndex();
    _notify('${items.length} belge çöp kutusuna taşındı.');
  }

  Future<void> _restoreFiles(List<ProcessedItem> items) async {
    final targets = items.map((i) => i.path).toSet();
    setState(() {
      processedItems = [...items, ...processedItems];
      _trashItems.removeWhere((i) => targets.contains(i.path));
      _fileSelection.clear();
    });
    await _persistFileIndex();
  }

  Future<void> _deleteForever(List<ProcessedItem> items) async {
    if (items.isEmpty || isBusy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const _UiText('Kalıcı olarak sil?'),
      content: _UiText('${items.length} Tospik belge kopyası kalıcı olarak silinecek. Cihaza ayrıca indirdiğin dosyalar etkilenmez.'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const _UiText('Vazgeç')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const _UiText('Sil'))],
    ));
    if (confirmed != true || !mounted) return;
    setState(() => isBusy = true);
    try {
      final paths = items.map((i) => i.path).toSet();
      final failed = await _channel.invokeListMethod<String>('deleteArchivedDocuments', {'paths': paths.toList()});
      if (failed == null) throw StateError('Silme sonucu alınamadı.');
      final deleted = paths.difference(failed.toSet());
      if (!mounted) return;
      setState(() {
        _trashItems.removeWhere((i) => deleted.contains(i.path));
        _favorites.removeAll(deleted);
        _folders.move(deleted, null);
        _fileSelection.clear();
      });
      await _persistFileIndex();
      final previews = items.where((i) => deleted.contains(i.path)).expand((i) => i.pagePreviewPaths).toSet();
      if (previews.isNotEmpty) {
        try {
          await _channel.invokeListMethod<String>('deleteArchivedDocuments', {'paths': previews.toList()});
        } catch (_) { /* Document deletion has already succeeded. */ }
      }
      _notify(failed.isEmpty ? '${deleted.length} belge silindi.' : 'Bazı belgeler silinemedi.');
    } catch (e) { _notify(_errorV664(e)); }
    finally { if (mounted) setState(() => isBusy = false); }
  }

  Future<void> _renameItem(ProcessedItem item) async {
    if (isBusy) return;
    final ctrl = TextEditingController(text: item.name);
    final next = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: _UiText(_tr('rename')),
      content: TextField(controller: ctrl, autofocus: true, decoration: InputDecoration(labelText:_tr('doc_name'))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: _UiText(_tr('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: _UiText(_tr('save')))],
    ));
    ctrl.dispose();
    if (next == null || next.isEmpty || !mounted || next == item.name) return;
    if (next.contains('/') || next.contains('\\') || next == '.' || next == '..') {
      _notify('Dosya adı geçersiz.'); return;
    }
    final dot = item.name.lastIndexOf('.');
    final ext = dot > 0 ? item.name.substring(dot) : '';
    final name = ext.isNotEmpty && !next.toLowerCase().endsWith(ext.toLowerCase()) ? '$next$ext' : next;
    final file = File(item.path);
    final target = '${file.parent.path}/$name';
    try {
      if (target != item.path && await File(target).exists()) {
        _notify('Bu ad zaten kullanılıyor.'); return;
      }
      final moved = target == item.path ? file : await file.rename(target);
      if (!mounted) return;
      setState(() {
        final index = processedItems.indexOf(item);
        if (index >= 0) processedItems[index] = ProcessedItem(path: moved.path, name: name,
          tool: item.tool, mimeType: item.mimeType, createdAt: item.createdAt,
          pagePreviewPaths: item.pagePreviewPaths, isImageScan: item.isImageScan,templateV671:item.templateV671);
        if (_favorites.remove(item.path)) _favorites.add(moved.path);
        _folders.renamePath(item.path, moved.path);
        final openedIndex=_openedV53.indexOf(item.path);
        if(openedIndex>=0)_openedV53[openedIndex]=moved.path;
        if(_downloadsV53.remove(item.path))_downloadsV53.add(moved.path);
        _deviceCopiesV54.updateAll((k,v)=>v==item.path?moved.path:v);
        _fileSelection.remove(item.path);
        outputPaths=outputPaths.map((p)=>p==item.path?moved.path:p).toList();
      });
      await _persistFileIndex();
    } catch (e) { _notify(_errorV664(e)); }
  }

  Future<void> _chooseToolForFile(ProcessedItem item,{bool includeConversions=false}) async {
    final available = tools.where((t) => !{'Kimlik Tara','Kitap Tara','Fiş ve Fatura Tara','Diğer Çeviriler'}.contains(t.id) && t.id != 'Metinden DOCX' && t.id != 'PDF Oluştur' &&
      (_mimeForTool(t.id) == item.mimeType ||
      (_mimeForTool(t.id) == 'image/*' && item.mimeType.startsWith('image/')))).toList();
    if(item.mimeType=='application/pdf'||item.mimeType.startsWith('image/')||RegExp(r'\.(txt|csv|md|markdown|html|htm|rtf|epub|svg)$',caseSensitive:false).hasMatch(item.name)){
      available.addAll(tools.where((t)=>t.id=='Diğer Çeviriler'));
    }
    final selected = await showModalBottomSheet<String>(context: context,
      isScrollControlled: true, builder: (ctx) => SafeArea(child: SizedBox(
        height: MediaQuery.sizeOf(ctx).height * .82,
        child: Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: _UiText('Belgeye uygulanacak araç', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          Card(margin:const EdgeInsets.symmetric(horizontal:14,vertical:4),child:ListTile(leading:SizedBox(width:44,height:54,child:_archiveThumb(item)),title:Text(item.name,maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text('${item.ext} • ${_formatSize(File(item.path).existsSync()?File(item.path).lengthSync():null)}'))),
          Expanded(child: available.isEmpty ? const Center(child: _UiText('Bu dosya türü için uygun araç bulunamadı.')) :
            ListView.builder(padding:const EdgeInsets.all(10),itemCount: available.length, itemBuilder: (_, i) => Card(elevation:0,child:ListTile(
              dense:true,leading: SceneV597(asset:toolVisualV597(available[i].id),width:48,height:48), title: _UiText(_toolLabel(available[i])),trailing:const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(ctx, available[i].id))))),
        ]),
      )));
    if (selected != null && mounted) await _activateTool(selected, fromFiles: [item]);
  }

  Future<void> _reopenTemplateV671(ProcessedItem item)async{
    if(isBusy||item.templateV671==null)return;
    final key=GlobalKey<_TemplateStudioV57State>();
    final args=await Navigator.push<Map<String,dynamic>>(context,MaterialPageRoute(builder:(ctx)=>Scaffold(
      appBar:AppBar(title:Text(item.name),leading:IconButton(icon:const Icon(Icons.arrow_back),onPressed:()=>key.currentState?.backStandaloneV679())),body:TemplateStudioV57(key:key,busy:false,initial:{...item.templateV671!,'name':item.name},onClassic:()=>Navigator.pop(ctx),onCreate:(args)async{Navigator.pop(ctx,args);})
    )));
    if(mounted&&args!=null){_toolOriginTab=currentTab;await _createTemplateV57(args);}
  }

  void _fileAction(String action, ProcessedItem item) {
    switch (action) {
      case 'templateV671': _reopenTemplateV671(item); break;
      case 'open': _viewItem(item); break;
      case 'external': _openExternalItemV719(item); break;
      case 'detail': _openScanDocumentDetail(item); break;
      case 'save': savePaths([item.path]); break;
      case 'share': sharePaths([item.path]); break;
      case 'favorite': _toggleFavorite(item); break;
      case 'rename': _renameItem(item); break;
      case 'folder': _moveIntoFolder([item]); break;
      case 'trash': _moveToTrash([item]); break;
      case 'restore': _restoreFiles([item]); break;
      case 'delete': _deleteForever([item]); break;
      case 'merge': _activateTool('PDF Birleştir', fromFiles: [item]); break;
      case 'tools': _chooseToolForFile(item); break;
    }
  }

  Widget _fileRow(ProcessedItem item, {bool selectable = true}) {
    final selectionMode = selectable && _fileSelection.isNotEmpty;
    final checked = _fileSelection.contains(item.path);
    final trash = selectable && _showTrash;
    final bytes = File(item.path).existsSync() ? File(item.path).lengthSync() : null;
    return Card(margin: const EdgeInsets.only(bottom: 7), child: ListTile(
      selected: checked,
      onTap: selectionMode ? () => _toggleSelection(item) : trash ? () => _toggleSelection(item) : () => _viewItem(item),
      onLongPress: selectable && !isBusy ? () => _toggleSelection(item) : null,
      leading: selectionMode ? Checkbox(value: checked, onChanged: (_) => _toggleSelection(item)) :
        SizedBox(width:44,height:54,child:_archiveThumb(item)),
      title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: _UiText('${_formatSize(bytes)} • ${_formatDate(item.createdAt)}', maxLines: 2),
      trailing: selectionMode ? null : PopupMenuButton<String>(
        enabled: !isBusy, onSelected: (a) => _fileAction(a, item),
        itemBuilder: (_) => trash ? const [PopupMenuItem(value: 'restore', child: _UiText('Geri yükle')), PopupMenuItem(value: 'delete', child: _UiText('Kalıcı sil'))] : [
          const PopupMenuItem(value: 'open', child: _UiText('Önizle / aç')),
          if(item.templateV671!=null)PopupMenuItem(value:'templateV671',child:Text(_v670('Tasarımı düzenle','Edit design','Entwurf bearbeiten'))),
          const PopupMenuItem(value: 'external', child: _UiText('Başka uygulamada aç')),
          const PopupMenuItem(value: 'tools', child: _UiText('Araç uygula')),
          if (item.tool == 'Belge Tara') const PopupMenuItem(value: 'detail', child: _UiText('Tarama ayrıntıları')),
          if (item.ext == 'PDF') const PopupMenuItem(value: 'merge', child: _UiText('Birleştirmeye ekle')),
          PopupMenuItem(value: 'favorite', child: _UiText(_favorites.contains(item.path) ? 'Favoriden çıkar' : 'Favoriye ekle')),
          const PopupMenuItem(value: 'rename', child: _UiText('Yeniden adlandır')),
          const PopupMenuItem(value: 'folder', child: _UiText('Klasöre taşı')),
          const PopupMenuItem(value: 'save', child: _UiText('Cihaza kaydet')),
          const PopupMenuItem(value: 'share', child: _UiText('Paylaş')),
          const PopupMenuItem(value: 'trash', child: _UiText('Çöp kutusuna taşı')),
        ],
      ),
    ));
  }

  // Local copies remain in the existing private Tospik document library.
  // Device and cloud storage are accessed only through Android's file picker.
  void _configureFileSection(String section, {bool keepFilter = false}) {
    currentTab = 1;
    _filesOverview = false;
    _activeFolder = null;
    _showTrash = section == 'trash';
    _onlyFavorites = section == 'favorites';
    _onlyProcessed = section == 'processed';
    _fileSelection.clear();
    _fileQuery = '';
    if (!keepFilter) filesFilter = 'Tümü';
  }

  void _openFileSection(String section) {
    if (isBusy) return;
    setState(() => _configureFileSection(section));
  }

  void _openStorageOverview() {
    if (isBusy) return;
    setState(() {
      _filesOverview = true;
      _activeFolder = null;
      _showTrash = false;
      _onlyFavorites = false;
      _onlyProcessed = false;
      _fileSelection.clear();
      _fileQuery = '';
      filesFilter = 'Tümü';
    });
    unawaited(_refreshCloudCardsV662());
  }

  Widget _cloudIconV58(String name,IconData fallback,Color color){
    final asset=const {'Google Drive':'drive','Dropbox':'dropbox','OneDrive':'onedrive','SharePoint':'sharepoint'}[name];
    if(asset==null)return Icon(fallback,color:color);
    return ClipRRect(borderRadius:BorderRadius.circular(9),child:Image.asset(
      'assets/cloud_v598/$asset.png',width:42,height:42,fit:BoxFit.contain,
      errorBuilder:(_,__,___)=>Icon(fallback,color:color)));
  }
  Future<void> _refreshCloudCardsV662()async{
    if(_cloudCardsLoadingV662||!_commerce.cloudAccessV602)return;
    _cloudCardsLoadingV662=true;
    try{
      for(final name in ['Google Drive','Dropbox','OneDrive','SharePoint']){
        try{
          final r=await _channel.invokeListMethod<dynamic>('cloudV64',{'provider':name,'action':'accounts'});
          if(mounted)setState(()=>_cloudCardsV662[name]=(r??[]).map((e)=>Map<String,dynamic>.from(e as Map)).toList());
        }catch(_){}
      }
    }finally{_cloudCardsLoadingV662=false;}
  }
  Widget _cloudAvatarV662(String provider,Map<String,dynamic> a){
    final photo=a['photo']?.toString()??'',email=a['email']?.toString()??'';
    final fallback=CircleAvatar(radius:18,child:email.isEmpty?const Icon(Icons.person_outline):Text(email.substring(0,1).toUpperCase()));
    if(Uri.tryParse(photo)?.scheme=='https')return CircleAvatar(radius:18,backgroundColor:Theme.of(context).colorScheme.surfaceContainerHighest,foregroundImage:NetworkImage(photo),onForegroundImageError:(_,__) {},child:fallback);
    if(provider=='OneDrive'||provider=='SharePoint'){
      final key='$provider/${a['id']}';return FutureBuilder<Uint8List?>(future:_cloudAvatarsV662.putIfAbsent(key,()async{try{return await _channel.invokeMethod<Uint8List>('cloudV64',{'provider':provider,'accountId':a['id'],'action':'avatar'});}catch(_){return null;}}),builder:(_,s)=>s.data==null?fallback:CircleAvatar(radius:18,backgroundImage:MemoryImage(s.data!)));
    }
    return fallback;
  }
  Future<void> _cloudCardActionV662(String name,Map<String,dynamic> a,String action)async{
    if(action=='quota'){
      try{
        final info=Map<String,dynamic>.from(await _channel.invokeMethod<dynamic>('cloudV64',{'provider':name,'accountId':a['id'],'action':'account'}) as Map);
        if(!mounted)return;
        await _showQuotaV663(context,name,{...a,...info},avatar:_cloudAvatarV662(name,a));
      }catch(e){if(mounted)_notify(_errorV664(e));}return;
    }
    if(action=='remove'){
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const _UiText('Bulut hesabını kaldır?'),content:const _UiText('Buluttaki dosyalar silinmez.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Kaldır'))]));
      if(ok!=true)return;
      try{await _channel.invokeMethod<dynamic>('cloudV64',{'provider':name,'accountId':a['id'],'action':'disconnect'});_cloudAvatarsV662.remove('$name/${a['id']}');await _refreshCloudCardsV662();}catch(e){if(mounted)_notify(_errorV664(e));}
    }
  }
  Future<void> _openCloudProvider(String name,{String accountId='',bool add=false}) async {
    if(isBusy)return;
    if(!_commerce.cloudAccessV602){
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>PremiumPageV51(commerce:_commerce,onAccount:_openAccountV58)));
      if(mounted)await _refreshCloudCardsV662();
      return;
    }
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_CloudAccessV64(
      provider:name,channel:_channel,archive:List<ProcessedItem>.of(processedItems),
      initialAccount:accountId,autoConnect:add,
      canAccess:()=>_commerce.cloudAccessV602,testAccess:!_commerce.premium,
      onImport:(path,filename)async{if(!_commerce.cloudAccessV602)throw StateError('Premium erişimi sona erdi.');await _registerOutputs([path],'Bulut depolama',customName:filename);},
      onPicker:()=>_pickInputs('*/*',true),
      onView:(path,filename)async{
        if(!mounted)return;
        final mime=_mimeForPath(path);
        if(mime=='application/pdf')await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_PdfReaderPage(path:path,name:filename,channel:_channel,onShare:()=>sharePaths([path]),onSave:()=>savePaths([path]))));
        else if(mime.startsWith('image/')&&mime!='image/svg+xml')await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>Scaffold(appBar:AppBar(title:Text(filename)),body:Center(child:InteractiveViewer(child:Image.file(File(path),fit:BoxFit.contain,errorBuilder:(_,__,___)=>const _UiText('Bu görsel biçimi cihazda önizlenemedi.')))))));
        else await _viewItem(ProcessedItem(path:path,name:filename,tool:'Bulut depolama',mimeType:mime,createdAt:DateTime.now()));
      },
      onTool:(path,filename)async{
        if(!mounted||!_commerce.cloudAccessV602)return;
        await _chooseToolForFile(ProcessedItem(path:path,name:filename,tool:'Bulut depolama',mimeType:_mimeForPath(path),createdAt:DateTime.now()),includeConversions:true);
      },
      onTab:(i){if(!mounted)return;setState((){currentTab=i;fabMenuOpen=false;_fileSelection.clear();if(i==1){_filesOverview=true;_activeFolder=null;_showTrash=false;_onlyFavorites=false;_onlyProcessed=false;filesFilter="Tümü";_fileQuery="";}});if(i==1)unawaited(_refreshCloudCardsV662());},
    )));
    if(mounted)await _refreshCloudCardsV662();
  }

  Widget _archiveThumb(ProcessedItem item) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(borderRadius: BorderRadius.circular(8), child:ColoredBox(
      color:colors.surfaceContainerHighest, child: item.mimeType.startsWith('image/')
        ? Image.file(File(item.path),fit:BoxFit.contain,cacheWidth:220,errorBuilder:(_,__,___)=>const Icon(Icons.image_outlined))
        : item.ext=='PDF' ? _InputPdfThumb(key:ValueKey(item.path),path:item.path,channel:_channel)
        : Center(child:Text(item.ext,style:TextStyle(color:colors.primary,fontWeight:FontWeight.bold,fontSize:12)))));
  }

  List<ProcessedItem> _sortFiles(List<ProcessedItem> files) {
    final sizes=<String,int>{};
    int size(ProcessedItem item)=>sizes.putIfAbsent(item.path,(){
      try{return File(item.path).lengthSync();}catch(_){return -1;}
    });
    files.sort((a,b){
      final order=switch(_fileSort){
        'name'=>naturalFileCompareV64(a.name,b.name),
        'oldest'=>a.createdAt.compareTo(b.createdAt),
        'size'=>size(b).compareTo(size(a)),
        _=>b.createdAt.compareTo(a.createdAt),
      };
      return order==0?naturalFileCompareV64(a.name,b.name):order;
    });
    return files;
  }

  Future<String?> _newFolder() async {
    String name='';
    final value=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:_UiText(_tr('new_folder')),content:TextField(autofocus:true,maxLength:60,
        onChanged:(v)=>name=v,decoration:InputDecoration(labelText:_tr('folder_name'))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:_UiText(_tr('cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,name.trim()),child:_UiText(_tr('save')))]));
    if(!mounted||value==null)return null;
    if(!_folders.create(value)){_notify(_tr('folder_invalid'));return null;}
    setState((){});
    await _persistFileIndex();
    return value;
  }

  Future<void> _moveIntoFolder(List<ProcessedItem> items) async {
    if(items.isEmpty||isBusy)return;
    final options=_folders.names.toList()..sort();
    final selected=await showModalBottomSheet<String>(context:context,isScrollControlled:true,builder:(ctx)=>SafeArea(
      child: SizedBox(height:MediaQuery.sizeOf(ctx).height*.55,child:Column(children:[
        Padding(padding:const EdgeInsets.all(14),child:Text(_tr('move_folder'),style:Theme.of(ctx).textTheme.titleLarge)),
        ListTile(leading:const Icon(Icons.create_new_folder_outlined),title:Text(_tr('new_folder')),
          onTap:()=>Navigator.pop(ctx,'/new')),
        ListTile(leading:const Icon(Icons.folder_off_outlined),title:Text(_tr('no_folder')),
          onTap:()=>Navigator.pop(ctx,'')),
        Expanded(child:ListView.builder(itemCount:options.length,itemBuilder:(_,i)=>ListTile(
          leading:const Icon(Icons.folder_outlined),title:Text(options[i]),onTap:()=>Navigator.pop(ctx,options[i])))),
      ]))));
    if(!mounted||selected==null)return;
    final folder=selected=='/new'?await _newFolder():selected;
    if(!mounted||folder==null)return;
    setState((){_folders.move(items.map((i)=>i.path),folder.isEmpty?null:folder);_fileSelection.clear();});
    await _persistFileIndex();
  }

  Future<void> _removeFolder(String name) async {
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(_tr('remove_folder')),content:Text(_tr('remove_folder_body')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(_tr('cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(_tr('remove')))]));
    if(!mounted||ok!=true)return;
    setState(()=>_folders.removeFolder(name));
    await _persistFileIndex();
  }

  Widget _fileSortMenu() => PopupMenuButton<String>(
    tooltip:_tr('sort_files'),icon:const Icon(Icons.sort),enabled:!isBusy,
    onSelected:(value){setState(()=>_fileSort=value);_persistFileIndex();},
    itemBuilder:(_)=>[
      for(final mode in ['recent','oldest','name','size'])
        CheckedPopupMenuItem(value:mode,checked:_fileSort==mode,child:Text(_tr('sort_$mode'))),
    ]);

  Future<void> _internalStorageV598() async {
    await showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.folder_open),title:const _UiText('Dosya seç'),onTap:(){Navigator.pop(ctx);_importFiles(startLocation:'internal');}),
      ListTile(leading:const Icon(Icons.grid_view),title:const _UiText('Cihazdaki belgeler'),onTap:(){Navigator.pop(ctx);_allDeviceV54();}),
    ])));
  }

  Widget _storageCard(String title, IconData icon, String location) {
    final theme = Theme.of(context);
    return Expanded(child: Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: isBusy ? null : () => location=='internal'?_internalStorageV598():_importFiles(startLocation: location),
        child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RaisedIconV598(icon:icon,size:48),
            const SizedBox(height: 12),
            _UiText(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 3),
            _UiText('Dosya seç', style: theme.textTheme.bodySmall),
          ],
        )),
      ),
    ));
  }

  Widget _storageListRow(String label, IconData icon, int count, String section) {
    return ListTile(
      leading: RaisedIconV598(icon:icon,size:40),
      title: _UiText(label),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        _UiText('$count', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(width: 8),
        const Icon(Icons.chevron_right, size: 20),
      ]),
      onTap: isBusy ? null : () => _openFileSection(section),
    );
  }

  Widget _buildStorageOverview() {
    final processedCount = processedItems.where((i) => i.tool != 'İçe aktarıldı').length;
    final favoriteCount = processedItems.where((i) => _favorites.contains(i.path)).length;
    final cloudSources = <(String, IconData, Color)>[
      ('Google Drive', Icons.cloud_outlined, const Color(0xFF188038)),
      ('Dropbox', Icons.cloud_queue, const Color(0xFF0061FF)),
      ('OneDrive', Icons.cloud_outlined, const Color(0xFF0078D4)),
      ('SharePoint', Icons.folder_shared_outlined, const Color(0xFF087F8C)),
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
      if (isBusy) const LinearProgressIndicator(),
      _UiText('Cihazdaki dosyalar', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _storageCard('Dahili depolama', Icons.phone_android_outlined, 'internal'),
        const SizedBox(width: 10),
        _storageCard('İndirmeler', Icons.download_outlined, 'downloads'),
      ]),
      const SizedBox(height: 24),
      _UiText('Tospik arşivi', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Card(margin: EdgeInsets.zero, child: Column(children: [
        _storageListRow(_v670('İşlem yaptığınız dosyalar','Processed documents','Bearbeitete Dateien'), Icons.task_outlined, processedCount, 'processed'),
        const Divider(height: 1, indent: 56),
        _storageListRow('Favoriler', Icons.star_outline, favoriteCount, 'favorites'),
        const Divider(height: 1, indent: 56),
        _storageListRow('Çöp kutusu', Icons.delete_outline, _trashItems.length, 'trash'),
      ])),
      Card(child:Column(children:[ListTile(leading:const Icon(Icons.history),title:Text(_v670('İşlem geçmişi ve sürümler','Job and version history','Vorgangs- und Versionsverlauf')),onTap:isBusy?null:()=>_openSmartV669('jobs')),ListTile(leading:const Icon(Icons.lock_outline),title:Text(_v670('Şifreli kasa','Encrypted vault','Verschlüsselter Tresor')),onTap:isBusy?null:()=>_openSmartV669('vault'))])),
      const SizedBox(height: 18),
      Row(children:[
        Expanded(child:Text(_tr('folders'),style:Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.w700))),
        IconButton(tooltip:_tr('new_folder'),onPressed:isBusy?null:_newFolder,icon:const Icon(Icons.create_new_folder_outlined)),
      ]),
      if(_folders.names.isEmpty) Text(_tr('folders_empty'),style:Theme.of(context).textTheme.bodySmall),
      for(final folder in (_folders.names.toList()..sort())) Card(margin:const EdgeInsets.only(top:6),child:ListTile(
        leading:const Icon(Icons.folder_outlined),title:Text(folder,maxLines:1,overflow:TextOverflow.ellipsis),
        subtitle:Text('${processedItems.where((i)=>_folders.folderOf(i.path)==folder).length} ${_tr('files')}'),
        onTap:isBusy?null:()=>setState((){_configureFileSection('all');_activeFolder=folder;}),
        trailing:IconButton(tooltip:_tr('remove_folder'),onPressed:isBusy?null:()=>_removeFolder(folder),icon:const Icon(Icons.delete_outline)),
      )),
      const SizedBox(height: 24),
      _UiText('Bulut depolama' , style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      const SizedBox(height: 10),
      Card(margin: EdgeInsets.zero, child: Column(children: [
        for (var i = 0; i < cloudSources.length; i++) ...[
          if (i > 0) const Divider(height: 1, indent: 56),
          ListTile(
            leading: _cloudIconV58(cloudSources[i].$1,cloudSources[i].$2,cloudSources[i].$3),
            title: _UiText(cloudSources[i].$1),
            trailing: Row(mainAxisSize:MainAxisSize.min,children:[
              TextButton(onPressed:isBusy?null:()=>_openCloudProvider(cloudSources[i].$1,add:true),child:Text(commerceTextV51(context,'Hesap ekle','Add account','Konto hinzufügen'),style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12))),
              const SizedBox(width:5),const _PremiumCrownV66(size:29),
            ]),
            onTap: isBusy ? null : () => _openCloudProvider(cloudSources[i].$1,add:true),
          ),
          if(_commerce.cloudAccessV602)for(final a in (_cloudCardsV662[cloudSources[i].$1]??[]).where((a)=>a['connected']==true))
            Padding(padding:const EdgeInsets.fromLTRB(13,0,9,7),child:Card(elevation:0,color:Theme.of(context).colorScheme.surfaceContainerHighest,child:ListTile(
              dense:true,leading:_cloudAvatarV662(cloudSources[i].$1,a),title:Text((a['email']?.toString().isNotEmpty==true?a['email']:a['name']).toString(),maxLines:1,overflow:TextOverflow.ellipsis),
              onTap:()=>_openCloudProvider(cloudSources[i].$1,accountId:a['id'].toString()),
              trailing:PopupMenuButton<String>(onSelected:(v)=>_cloudCardActionV662(cloudSources[i].$1,a,v),itemBuilder:(_)=>[
                PopupMenuItem(value:'quota',child:Text(commerceTextV51(context,'Depo kapasitesi','Storage quota','Speicherplatz'))),
                PopupMenuItem(value:'remove',child:Text(commerceTextV51(context,'Hesabı kaldır','Disconnect account','Konto trennen'))),
              ]),
            ))),
        ],
      ])),
    ]);
  }

  Widget _buildFilesTab() {
    if (_filesOverview) return _buildStorageOverview();
    const filters = ['Tümü', 'PDF', 'DOCX', 'JPG', 'PNG', 'WEBP', 'TXT', 'PPTX', 'XLSX'];
    final base = _showTrash ? _trashItems : processedItems;
    final filtered = _sortFiles(base.where((e) =>
      (_activeFolder==null || _folders.folderOf(e.path)==_activeFolder) &&
      (_showTrash || !_onlyFavorites || _favorites.contains(e.path)) &&
      (!_onlyProcessed || e.tool != 'İçe aktarıldı') &&
      (filesFilter == 'Tümü' || e.ext == filesFilter) &&
      FileFoldersV52.fold(e.name).contains(FileFoldersV52.fold(_fileQuery.trim()))).toList());
    final chosen = filtered.where((i) => _fileSelection.contains(i.path)).toList();
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 0), child: Column(children: [
        Row(children: [
          IconButton(tooltip: _ui('Depolama konumlarına dön'), onPressed: isBusy ? null : _openStorageOverview,
            icon: const Icon(Icons.arrow_back)),
          Expanded(child: _activeFolder!=null ? Text(_activeFolder!,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w700)) : _UiText(_showTrash ? 'Çöp kutusu' : _onlyFavorites ? 'Favoriler' : _onlyProcessed ? _v670('İşlem yaptığınız dosyalar','Processed documents','Bearbeitete Dateien') : _v670('İşlem yaptığınız dosyalar','Processed documents','Bearbeitete Dateien'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          _fileSortMenu(),
          IconButton(tooltip:_ui(gridViewFiles?'Liste görünümü':'Izgara görünümü'),icon:Icon(gridViewFiles?Icons.view_list:Icons.grid_view),onPressed:(){setState(()=>gridViewFiles=!gridViewFiles);_persistFileIndex();}),
          if (!_showTrash) IconButton(tooltip: _ui('Dosya ekle'), onPressed: isBusy ? null : _importFiles, icon: const Icon(Icons.add_circle_outline)),
        ]),
        const SizedBox(height: 9),
        TextFormField(key: ValueKey((_showTrash, _onlyFavorites, _onlyProcessed,_activeFolder)), initialValue: _fileQuery, onChanged: (v) => setState(() { _fileQuery = v; _fileSelection.clear(); }),
          decoration: InputDecoration(hintText: _ui('Dosya adı ara'), prefixIcon: const Icon(Icons.search),
            isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final f in filters) Padding(padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(label: _UiText(f), selected: filesFilter == f, onSelected: (_) => setState(() {
              filesFilter = f; _fileSelection.clear();
            }))),

        ])),
        if (chosen.isNotEmpty) Row(children: [
          Expanded(child: _UiText('${chosen.length} seçili')),
          IconButton(tooltip: _ui('Tümünü seç'), onPressed: () => setState(() => _fileSelection.addAll(filtered.map((i) => i.path))), icon: const Icon(Icons.select_all)),
          PopupMenuButton<String>(
            enabled: !isBusy,
            onSelected: (a) {
              if (a == 'share') sharePaths(chosen.map((i) => i.path).toList());
              if (a == 'save') savePaths(chosen.map((i) => i.path).toList());
              if (a == 'trash') _moveToTrash(chosen);
              if (a == 'folder') _moveIntoFolder(chosen);
              if (a == 'restore') _restoreFiles(chosen);
              if (a == 'delete') _deleteForever(chosen);
              if (a == 'merge') {
                setState(() => _fileSelection.clear());
                _activateTool('PDF Birleştir', fromFiles: chosen);
              }
            },
            itemBuilder: (_) => _showTrash ? const [PopupMenuItem(value: 'restore', child: _UiText('Geri yükle')), PopupMenuItem(value: 'delete', child: _UiText('Kalıcı sil'))] : [
              if (chosen.length >= 2 && chosen.every((i) => i.ext == 'PDF'))
                const PopupMenuItem(value: 'merge', child: _UiText('PDF birleştir')),
              const PopupMenuItem(value: 'save', child: _UiText('Cihaza kaydet')),
              const PopupMenuItem(value: 'share', child: _UiText('Paylaş')),
              const PopupMenuItem(value: 'trash', child: _UiText('Çöp kutusuna taşı')),
              const PopupMenuItem(value: 'folder', child: _UiText('Klasöre taşı')),
            ],
          ),
          IconButton(tooltip: _ui('Seçimi iptal et'), onPressed: () => setState(() => _fileSelection.clear()), icon: const Icon(Icons.close)),
        ]),
      ])),
      if (isBusy) const LinearProgressIndicator(),
      Expanded(child: filtered.isEmpty
        ? Center(child: _UiText(_showTrash ? 'Çöp kutusu boş.' : 'Belge bulunamadı.'))
        : gridViewFiles
          ? GridView.builder(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), itemCount: filtered.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 8, mainAxisSpacing: 8, mainAxisExtent: 184),
            itemBuilder: (_, i) {
              final item = filtered[i];
              final chosen = _fileSelection.contains(item.path);
              return Card(child: InkWell(
                onTap: _fileSelection.isNotEmpty || _showTrash ? () => _toggleSelection(item) : () => _viewItem(item),
                onLongPress: isBusy ? null : () => _toggleSelection(item),
                child: Padding(padding: const EdgeInsets.all(10), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Expanded(child:Stack(fit:StackFit.expand,children:[_archiveThumb(item),if(chosen) const Align(alignment:Alignment.topRight,child:Icon(Icons.check_circle))])),
                  const SizedBox(height: 8),
                  Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
                  _UiText(item.ext, style: Theme.of(context).textTheme.labelSmall),
                ])),
              ));
            })
          : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 8, 16, 96), itemCount: filtered.length,
              itemBuilder: (_, i) => _fileRow(filtered[i]))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (!_indexReady) {
      body = const Center(child: CircularProgressIndicator());
    } else if (showProcessing) {
      body = _buildProcessingView();
    } else if (showCompleted) {
      body = _buildCompletedView();
    } else if (_bookTransitionV672) {
      body=Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const CircularProgressIndicator(),const SizedBox(height:16),Text(_v670('Kitap sayfaları hazırlanıyor','Preparing book pages','Buchseiten werden vorbereitet'))]));
    } else if (_toolSession) {
      body = _buildToolSession();
    } else {
      switch (currentTab) {
        case 0:
          body = _buildHomeTab();
          break;
        case 1:
          body = _buildFilesTab();
          break;
        case 2:
          body = _buildToolsTab();
          break;
        case 3:
          body = _buildScannerTab();
          break;
        default:
          body = _buildSettingsTab();
          break;
      }
    }

    final appTitle = switch (currentTab) {
      0 => _tr('home'),
      1 => _tr('files'),
      2 => _tr('tools'),
      3 => _tr('scanner'),
      _ => _tr('settings'),
    };

    final showFab = _indexReady && !showProcessing && !showCompleted && !_toolSession && currentTab == 3;

    return PopScope(
      canPop: !isBusy && !showProcessing && !_toolSession && !showCompleted && _fileSelection.isEmpty && (currentTab != 1 || _filesOverview),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || isBusy) return;
        if (showCompleted) {
          _leaveCompleted();
        } else if (_toolSession) {
          _closeTool();
        } else if (_fileSelection.isNotEmpty) {
          setState(() => _fileSelection.clear());
        } else if (currentTab == 1 && !_filesOverview) {
          _openStorageOverview();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        leading: showCompleted ? IconButton(tooltip:_tr('back'),icon:const Icon(Icons.arrow_back),onPressed:isBusy?null:_leaveCompleted) : _toolSession && !showProcessing ? IconButton(tooltip:_tr('back'),icon:const Icon(Icons.arrow_back),onPressed:isBusy?null:_closeTool) : null,
        title:!_toolSession&&!showProcessing&&!showCompleted
          ?Row(children:[const _TospikBrandV56(),const SizedBox(width:9),const Expanded(child:Text('TospikPDF',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontWeight:FontWeight.w800)))])
          :_toolSession&&!showProcessing&&!showCompleted?ToolTitleV676(tool:selectedTool,label:_toolTitle(selectedTool)):_UiText(showProcessing ? _tr('processing') : showCompleted ? _tr('completed') : _toolSession ? _toolTitle(selectedTool) : appTitle),
        centerTitle: false,
        actions: [
          if (!_toolSession && !showProcessing && !showCompleted && (currentTab == 0 || currentTab == 1 || currentTab == 3))IconButton(tooltip:_ui('Dosya adı ara'),onPressed:isBusy?null:_searchDocumentsV664,icon:const Icon(Icons.search)),
          if (!_toolSession && !showProcessing && !showCompleted && currentTab == 2)IconButton(tooltip:_tr('tool_search'),onPressed:isBusy?null:()=>_toolSearchFocusV664.requestFocus(),icon:const Icon(Icons.search)),
          if (!_toolSession && !showProcessing && !showCompleted && currentTab == 3)
            IconButton(tooltip: _tr('clear_cache'), onPressed: isBusy ? null : clearCache, icon: const Icon(Icons.cleaning_services_outlined)),
          if (!_toolSession && !showProcessing && !showCompleted && currentTab >= 0 && currentTab <= 3)
            IconButton(tooltip:commerceTextV51(context,'Hesabım','My account','Mein Konto'),onPressed:isBusy?null:_openAccountV58,icon:_AccountAvatarV58(account:_accountV58,premium:_commerce.premiumAppearance)),
        ],
      ),
      body: Stack(
        children: [
          body,
          if (fabMenuOpen && showFab)
            Positioned(
              right: 16,
              bottom: 84,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FloatingActionButton.extended(heroTag: 'cam_fab', backgroundColor: Colors.white, foregroundColor: Colors.black87, onPressed: openLiveCameraScanner, icon: const Icon(Icons.photo_camera), label: const _UiText('Kamera')),
                  const SizedBox(height: 10),
                  FloatingActionButton.extended(heroTag: 'gal_fab', backgroundColor: Colors.white, foregroundColor: Colors.black87, onPressed: pickGalleryForScanner, icon: const Icon(Icons.photo_library), label: const _UiText('Galeri')),
                ],
              ),
            ),
        ],
      ),
      floatingActionButton: showFab
          ? FloatingActionButton(
              backgroundColor: const Color(0xFF12695E),
              foregroundColor: Colors.white,
              onPressed: () => setState(() => fabMenuOpen = !fabMenuOpen),
              child: Icon(fabMenuOpen ? Icons.close : Icons.add),
            )
          : null,
      bottomNavigationBar: (showProcessing || showCompleted || _toolSession || _bookTransitionV672)
          ? null
          : NavigationBar(
              selectedIndex: currentTab,
              onDestinationSelected: (i) {
                if (isBusy || !_indexReady) return;
                setState(() {
                  currentTab = i;
                  fabMenuOpen = false;
                  _fileSelection.clear();
                  if (i == 1) {
                    _filesOverview = true;
                    _activeFolder = null;
                    _showTrash = false;
                    _onlyFavorites = false;
                    _onlyProcessed = false;
                    filesFilter = 'Tümü';
                    _fileQuery = '';
                  }
                });
                if(i==1)unawaited(_refreshCloudCardsV662());
              },
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: _tr('home')),
                NavigationDestination(icon: const Icon(Icons.folder_outlined), selectedIcon: const Icon(Icons.folder), label: _tr('files')),
                NavigationDestination(icon: const Icon(Icons.build_outlined), selectedIcon: const Icon(Icons.build), label: _tr('tools')),
                NavigationDestination(icon: const Icon(Icons.crop_free), selectedIcon: const Icon(Icons.document_scanner), label: _tr('scanner')),
                NavigationDestination(icon: const Icon(Icons.settings_outlined), selectedIcon: const Icon(Icons.settings), label: _tr('settings')),
              ],
            ),
      ),
    );
  }
}

class _ScannerTopCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _ScannerTopCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant, width: selected ? 2 : 1),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RaisedIconV598(icon:icon,size:44),
                const SizedBox(height: 8),
                _UiText(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
              ],
            ),
            if (count > 0)
              Positioned(
                right: 0,
                top: -4,
                child: CircleAvatar(
                  radius: 12,
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  child: _UiText('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onPrimaryContainer)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CornerCropStepPage extends StatefulWidget {
  final ScanPageDraft page;
  final Future<List<Offset>> Function() onAutoDetect;
  final Future<bool> Function(List<Offset>)? onPrepare;

  const _CornerCropStepPage({required this.page, required this.onAutoDetect, this.onPrepare});

  @override
  State<_CornerCropStepPage> createState() => _CornerCropStepPageState();
}

class _CornerCropStepPageState extends State<_CornerCropStepPage> {
  late List<Offset> _corners;
  int? _draggingCornerIndex;
  int? _draggingEdgeIndex; // 0: üst, 1: sağ, 2: alt, 3: sol
  Offset? _lastPanLocal;
  Size? _imageSize;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  bool _detecting = false;
  bool _imageFailed = false;
  bool _confirming = false;
  bool _preparing = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    final supplied = _validScanQuad(widget.page.corners);
    _corners = List<Offset>.from(supplied ? widget.page.corners : _fullScanFrame);
    _resolveImageSize();
    if (supplied && widget.page.captureFallback) {
      _notice = 'Canlı kamera çerçevesi aktarıldı. Köşeleri kontrol edin.';
    }
    if (widget.page.softFocus && supplied) _notice = 'Görüntü bulanık olabilir. Netliği kontrol edin.';
    if (!supplied) {
      if (widget.page.captureAnalyzed) {
        _notice = 'Belge algılanamadı. Köşeleri elle ayarlayın veya Kenarlık algıla seçeneğine dokunun.';
      } else {
        _autoDetect();
      }
    }
  }

  void _resolveImageSize() {
    final img = ResizeImage.resizeIfNeeded(1600, null, FileImage(File(widget.page.sourcePath)));
    final stream = img.resolve(const ImageConfiguration());
    final listener = ImageStreamListener((info, _) {
      final size = Size(info.image.width.toDouble(), info.image.height.toDouble());
      info.dispose();
      if (mounted) setState(() => _imageSize = size);
    }, onError: (Object error, StackTrace? stack) {
      if (mounted) setState(() => _imageFailed = true);
    });
    _imageStream = stream;
    _imageListener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    final listener = _imageListener;
    if (listener != null) _imageStream?.removeListener(listener);
    super.dispose();
  }

  Future<void> _autoDetect() async {
    if (_detecting || _imageFailed || _preparing) return;
    setState(() { _detecting = true; _notice = null; });
    List<Offset> pts = <Offset>[];
    try { pts = await widget.onAutoDetect(); } catch (_) {}
    if (!mounted) return;
    setState(() {
      _detecting = false;
      if (_validScanQuad(pts)) {
        _corners = List<Offset>.from(pts);
      } else {
        _notice = 'Belge algılanamadı. Köşeleri elle ayarlayın.';
      }
    });
  }

  void _setCorners(List<Offset> next) {
    if (_validScanQuad(next)) {
      setState(() { _corners = next; _notice = null; });
    }
  }

  void _finishDrag() {
    _draggingCornerIndex = null;
    _draggingEdgeIndex = null;
    _lastPanLocal = null;
  }

  Future<void> _confirmCrop() async {
    if (_detecting || _imageFailed || _imageSize == null || _preparing || _confirming) return;
    final result = List<Offset>.from(_corners);
    final prepare = widget.onPrepare;
    if (prepare != null) {
      setState(() { _preparing = true; _notice = 'Sayfa hazırlanıyor…'; });
      var success = false;
      try { success = await prepare(result); } catch (_) {}
      if (!mounted) return;
      if (!success) {
        setState(() { _preparing = false; _notice = 'Sayfa hazırlanamadı. Tekrar deneyin.'; });
        return;
      }
    }
    if (mounted) Navigator.pop(context, result);
  }

  Future<void> _discard() async {
    if (_confirming || _preparing) return;
    _confirming = true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const _UiText('Taramayı iptal et?'),
        content: const _UiText('Bu sayfadaki düzenlemeler kaydedilmeyecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const _UiText('DÜZENLEMEYE DÖN')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const _UiText('İPTAL ET')),
        ],
      ),
    );
    _confirming = false;
    if (ok == true && mounted) Navigator.pop(context);
  }

  double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
    if (lenSq <= 0.0001) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lenSq).clamp(0.0, 1.0);
    final proj = Offset(a.dx + t * ab.dx, a.dy + t * ab.dy);
    return (p - proj).distance;
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: PopScope<List<Offset>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _discard();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF232428),
        body: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(onPressed: _discard, icon: const Icon(Icons.arrow_back, color: Colors.white)),
                  const _UiText('Belge kenarlarını ayarla', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ],
              ),
              if (_detecting || _preparing)
                const LinearProgressIndicator(minHeight: 2),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: _UiText(_notice!, style: const TextStyle(color: Colors.white70)),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final container = Size(constraints.maxWidth, constraints.maxHeight);
                      final imageSize = _imageSize;
                      if (_imageFailed) {
                        return const Center(child: _UiText('Görsel açılamadı.', style: TextStyle(color: Colors.white)));
                      }
                      if (imageSize == null) return const Center(child: CircularProgressIndicator());
                      final imgRect = _containRect(container, imageSize);

                      List<Offset> screenPts() => _corners
                          .map((c) => Offset(
                                imgRect.left + c.dx * imgRect.width,
                                imgRect.top + c.dy * imgRect.height,
                              ))
                          .toList();

                      return GestureDetector(
                        onPanStart: (d) {
                          if (_detecting || _preparing) return;
                          final pts = screenPts();
                          _lastPanLocal = d.localPosition;
                          _draggingCornerIndex = null;
                          _draggingEdgeIndex = null;

                          var bestCorner = 0;
                          var bestCornerDist = double.infinity;
                          for (var i = 0; i < pts.length; i++) {
                            final dist = (pts[i] - d.localPosition).distance;
                            if (dist < bestCornerDist) {
                              bestCornerDist = dist;
                              bestCorner = i;
                            }
                          }
                          if (bestCornerDist < 42) {
                            _draggingCornerIndex = bestCorner;
                            return;
                          }

                          var bestEdge = 0;
                          var bestEdgeDist = double.infinity;
                          for (var i = 0; i < 4; i++) {
                            final dist = _distanceToSegment(
                              d.localPosition,
                              pts[i],
                              pts[(i + 1) % 4],
                            );
                            if (dist < bestEdgeDist) {
                              bestEdgeDist = dist;
                              bestEdge = i;
                            }
                          }
                          if (bestEdgeDist < 44) {
                            _draggingEdgeIndex = bestEdge;
                          }
                        },
                        onPanUpdate: (d) {
                          if (_detecting || _preparing) return;
                          final cIdx = _draggingCornerIndex;
                          if (cIdx != null) {
                            final nx = ((d.localPosition.dx - imgRect.left) / imgRect.width).clamp(0.0, 1.0);
                            final ny = ((d.localPosition.dy - imgRect.top) / imgRect.height).clamp(0.0, 1.0);
                            final next = List<Offset>.from(_corners);
                            next[cIdx] = Offset(nx, ny);
                            _setCorners(next);
                            _lastPanLocal = d.localPosition;
                            return;
                          }

                          final eIdx = _draggingEdgeIndex;
                          final prev = _lastPanLocal;
                          if (eIdx != null && prev != null) {
                            final dx = (d.localPosition.dx - prev.dx) / imgRect.width;
                            final dy = (d.localPosition.dy - prev.dy) / imgRect.height;
                            final i1 = eIdx;
                            final i2 = (eIdx + 1) % 4;
                            final next = List<Offset>.from(_corners);
                            for (final i in [i1, i2]) {
                              next[i] = Offset(
                                (next[i].dx + dx).clamp(0.0, 1.0),
                                (next[i].dy + dy).clamp(0.0, 1.0),
                              );
                            }
                            _setCorners(next);
                            _lastPanLocal = d.localPosition;
                          }
                        },
                        onPanEnd: (_) => _finishDrag(),
                        onPanCancel: _finishDrag,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColorFiltered(colorFilter: ColorFilter.matrix(_matrixForFilter(widget.page.filter, widget.page.contrast, widget.page.brightness)), child: Image.file(File(widget.page.sourcePath), fit: BoxFit.contain, cacheWidth: 1600, gaplessPlayback: true)),
                            CustomPaint(painter: _QuadOverlayPainter(_corners, imageRect: imgRect)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              if (widget.onPrepare != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(children: [
                    const _UiText('Filtre', style: TextStyle(color: Colors.white70)),
                    const Spacer(),
                    PopupMenuButton<ScanColorFilter>(
                      enabled: !_preparing,
                      initialValue: widget.page.colorFilterEnum,
                      tooltip: _ui('Bu sayfanın filtresini seç'),
                      onSelected: (filter) => setState(() => widget.page.filter = filter.nativeKey),
                      itemBuilder: (_) => [
                        for (final filter in ScanColorFilter.values)
                          PopupMenuItem(value: filter, child: _UiText(filter.label)),
                      ],
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        _UiText(widget.page.colorFilterEnum.label, style: const TextStyle(color: Colors.white)),
                        const Icon(Icons.arrow_drop_down, color: Colors.white),
                      ]),
                    ),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: _BottomBarBtn(
                        icon: Icons.open_in_full,
                        label: 'Tam kenarlık',
                        enabled: !_detecting && !_preparing && !_imageFailed && _imageSize != null,
                        onTap: () => _setCorners(List<Offset>.from(_fullScanFrame)),
                      ),
                    ),
                    Expanded(
                      child: _BottomBarBtn(
                        icon: Icons.grid_view_rounded,
                        label: 'Kenarlık algıla',
                        enabled: !_detecting && !_preparing && !_imageFailed && _imageSize != null,
                        onTap: _autoDetect,
                      ),
                    ),
                    SizedBox(
                      width: 60,
                      height: 60,
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF12695E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                        onPressed: _detecting || _preparing || _imageFailed || _imageSize == null ? null : _confirmCrop,
                        child: _preparing
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.check_rounded, color: Colors.white, size: 30),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }
}

@visibleForTesting
Widget scanRetouchPageV684(ScanPageDraft page,Future<String?> Function(ScanPageDraft,{int? maxSide}) render)=>_ScanPageEditorScreen(page:page,onDetectCorners:()async=>_fullScanFrame,onRenderCroppedPreview:render,initialEraseV680:true);

class _ScanPageEditorScreen extends StatefulWidget {
  final ScanPageDraft page;
  final Future<List<Offset>> Function() onDetectCorners;
  final Future<String?> Function(ScanPageDraft draft, {int? maxSide}) onRenderCroppedPreview;

  final bool initialEraseV680;
  const _ScanPageEditorScreen({
    this.initialEraseV680=false,
    required this.page,
    required this.onDetectCorners,
    required this.onRenderCroppedPreview,
  });

  @override
  State<_ScanPageEditorScreen> createState() => _ScanPageEditorScreenState();
}

class _ScanPageEditorScreenState extends State<_ScanPageEditorScreen> {
  late ScanPageDraft _draft;
  bool _leavingV715=false;
  void _finishPageV715(ScanPageDraft? result){
    if(!mounted||_leavingV715||ModalRoute.of(context)?.isCurrent!=true)return;
    _leavingV715=true;
    Navigator.of(context).pop<ScanPageDraft>(result);
  }
  bool _rendering = false;
  int _revision = 0;
  String? _renderError;
  String? _thumbnailPath;
  bool _originalV666=false;
  bool _adjustmentsV666=false;
  String? _thumbnailGeometry;
  bool _eraseMode674=false;
  Size? _eraseSize674;
  Offset? _eraseStart674;
  Rect? _eraseRect674;
  bool _brushModeV683=false;
  double _brushRadiusV683=.018;
  List<Offset> _brushPointsV683=[];
  double _eraseZoomV684=1;
  Offset? _eraseOriginV684;
  final _erasePointersV684=<int,Offset>{};
  bool _erasePinchV684=false;
  final _eraseUndoV684=<(List<Rect>,List<ScanBrushV683>)>[];
  final _eraseRedoV684=<(List<Rect>,List<ScanBrushV683>)>[];
  (List<Rect>,List<ScanBrushV683>) _eraseSnapshotV684()=> (List.of(_draft.eraseRegionsV674),List.of(_draft.eraseBrushV683));
  void _eraseRememberV684(){_eraseUndoV684.add(_eraseSnapshotV684());_eraseRedoV684.clear();}
  void _eraseHistoryV684(bool redo){
    final from=redo?_eraseRedoV684:_eraseUndoV684;
    final to=redo?_eraseUndoV684:_eraseRedoV684;
    if(from.isEmpty)return;
    setState((){
      to.add(_eraseSnapshotV684());final old=from.removeLast();
      _draft.eraseRegionsV674..clear()..addAll(old.$1);
      _draft.eraseBrushV683..clear()..addAll(old.$2);
      _originalV666=false;
    });unawaited(_refreshPreview());
  }


  @override
  void initState() {
    super.initState();
    _draft = widget.page;
    _brushModeV683=_draft.eraseBrushV683.isNotEmpty;
    final rectangles=<Rect>[],brushes=<ScanBrushV683>[];
    for(final r in _draft.eraseRegionsV674){_eraseUndoV684.add((List.of(rectangles),List.of(brushes)));rectangles.add(r);}
    for(final b in _draft.eraseBrushV683){_eraseUndoV684.add((List.of(rectangles),List.of(brushes)));brushes.add(b);}
    unawaited(_refreshPreview().then((_) async{if(mounted&&widget.initialEraseV680)await _toggleErase674();}));
  }

  Future<void> _refreshPreview() async {
    _revision++;
    if (_rendering) return;
    setState(() { _rendering = true; _renderError = null; });
    while (mounted) {
      final revision = _revision;
      final geometry = '${_draft.corners}:${_draft.rotateDeg}:${_draft.distortionEnabled}';
      final thumbnailDraft = ScanPageDraft(
        id: _draft.id, sourcePath: _draft.sourcePath,
        filter: 'original', contrast: 1, brightness: 0,
        rotateDeg: _draft.rotateDeg, distortionEnabled: _draft.distortionEnabled,
        corners: List<Offset>.from(_draft.corners),
      );
      // The method channel serializes the current settings before its first await.
      final out = await widget.onRenderCroppedPreview(_draft);
      if (!mounted) return;
      if (revision != _revision) {
        if (out != null) { try { await File(out).delete(); } catch (_) {} }
        continue;
      }
      String? thumbnail;
      if (out != null && _thumbnailGeometry != geometry) {
        thumbnail = await widget.onRenderCroppedPreview(thumbnailDraft, maxSide: 1100);
        if (!mounted) return;
        if (revision != _revision) {
          try { await File(out).delete(); } catch (_) {}
          if (thumbnail != null) { try { await File(thumbnail).delete(); } catch (_) {} }
          continue;
        }
      }
      setState(() {
        if (thumbnail != null) {
          _thumbnailPath = thumbnail;
          _thumbnailGeometry = geometry;
        }
        if (out != null && out.isNotEmpty) {
          _draft.processedPreviewPath = out;
          _renderError = null;
        } else {
          _renderError = 'Önizleme hazırlanamadı. Yeniden deneyin.';
        }
        _rendering = false;
      });
      return;
    }
  }

  Future<void> _signV675() async{
    const channel=MethodChannel('tospik/saf_picker');
    try{
      String? path=_draft.signaturePath;
      double x=_draft.signatureXV675,y=_draft.signatureYV675,width=_draft.signatureWidthV675;
      final choice=await showModalBottomSheet<String>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
        ListTile(leading:const Icon(Icons.draw),title:Text(_v670('İmza seç / oluştur','Choose / create signature','Unterschrift wählen / erstellen')),onTap:()=>Navigator.pop(ctx,'new')),
        if(path!=null)ListTile(leading:const Icon(Icons.open_with),title:Text(_v670('Konum ve boyut','Position and size','Position und Größe')),onTap:()=>Navigator.pop(ctx,'position')),
        if(path!=null)ListTile(leading:const Icon(Icons.bookmark_add),title:Text(_v670('Koleksiyona kaydet','Save to collection','In Sammlung speichern')),onTap:()=>Navigator.pop(ctx,'store')),
        if(path!=null)ListTile(leading:const Icon(Icons.delete_outline),title:const _UiText('Kaldır'),onTap:()=>Navigator.pop(ctx,'remove')),
      ])));
      if(!mounted||choice==null)return;
      if(choice=='remove'){setState(()=>_draft.signaturePath=null);await _refreshPreview();return;}
      if(choice=='store'){await channel.invokeMethod('signatureV671',{'action':'store','path':path});if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('İmza kaydedildi.','Signature saved.','Unterschrift gespeichert.'))));return;}
      if(choice=='new')path=await _pickScanSignatureV675(context,channel);
      if(!mounted||path==null)return;
      final selectedPath=path;
      // Render a clean, otherwise identical page so repositioning never shows a duplicate signature.
      final clean=duplicateScanPageV693(_draft,_draft.id)..signaturePath=null;
      final preview=await widget.onRenderCroppedPreview(clean);
      if(!mounted||preview==null)return;
      final previewBytes=await File(preview).readAsBytes();
      if(preview!=_draft.sourcePath&&preview!=_draft.processedPreviewPath){try{await File(preview).delete();}catch(_){}}
      if(!mounted)return;
      final placement=await _placeSignatureV701(context,previewBytes,selectedPath,x,y,width,_draft.signatureAngleV701);
      if(!mounted||placement==null)return;
      setState((){_draft.signaturePath=selectedPath;_draft.signatureXV675=placement.$1;_draft.signatureYV675=placement.$2;_draft.signatureWidthV675=placement.$3;_draft.signatureAngleV701=placement.$4;_originalV666=false;});
      await _refreshPreview();
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_errorV664(e))));}
  }

  Future<void> _pageDecorationsV715([String? direct])async{
    final choice=direct??await showModalBottomSheet<String>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.branding_watermark_rounded),title:Text(_v670('Filigran','Watermark','Wasserzeichen')),onTap:()=>Navigator.pop(ctx,'watermark')),
      ListTile(leading:const Icon(Icons.text_fields),title:Text(_v670('Metin ekle','Add text','Text hinzufügen')),onTap:()=>Navigator.pop(ctx,'text')),
      if(_draft.textOverlays.isNotEmpty)ListTile(leading:const Icon(Icons.delete_outline),title:Text(_v670('Eklenen metinleri kaldır','Remove added text','Hinzugefügten Text entfernen')),onTap:()=>Navigator.pop(ctx,'clearText')),
      ListTile(leading:const Icon(Icons.draw),title:Text(_v670('İmza','Signature','Unterschrift')),onTap:()=>Navigator.pop(ctx,'signature')),
    ])));
    if(!mounted||choice==null)return;
    if(choice=='signature'){await _signV675();return;}
    if(choice=='clearText'){setState(()=>_draft.textOverlays=[]);await _refreshPreview();return;}
    final watermark=choice=='watermark';
    if(!watermark&&_draft.textOverlays.length>=20)return;
    var value=watermark?(_draft.watermarkText??''):'';
    var position=.15;
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:Text(watermark?_v670('Filigran','Watermark','Wasserzeichen'):_v670('Metin ekle','Add text','Text hinzufügen')),
      scrollable:true,
      content:Column(mainAxisSize:MainAxisSize.min,children:[
        TextFormField(initialValue:value,maxLength:100,onChanged:(v)=>value=v,decoration:InputDecoration(labelText:_v670('Metin','Text','Text'))),
        if(!watermark)DropdownButton<double>(value:position,items:[
          DropdownMenuItem(value:.15,child:Text(_v670('Üst','Top','Oben'))),
          DropdownMenuItem(value:.5,child:Text(_v670('Orta','Middle','Mitte'))),
          DropdownMenuItem(value:.85,child:Text(_v670('Alt','Bottom','Unten'))),
        ],onChanged:(v){if(v!=null)update(()=>position=v);}),
      ]),actions:[
        if(watermark)TextButton(onPressed:(){value='';Navigator.pop(ctx,true);},child:const _UiText('Kaldır')),
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
        FilledButton(key:const ValueKey('scan-overlay-apply-v715'),onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Uygula')),
      ],
    )));
    if(!mounted||accepted!=true)return;
    final text=value.trim();
    setState((){if(watermark){_draft.watermarkText=text.isEmpty?null:text;}else if(text.isNotEmpty){_draft.textOverlays=[..._draft.textOverlays,TextOverlayItem(text:text,normalizedPos:Offset(.08,position),fontSize:24)];}_originalV666=false;});
    await _refreshPreview();
  }

  Future<void> _stamp674() async{
    final now=DateTime.now();
    String pad(int n)=>n.toString().padLeft(2,'0');
    final date='${now.year}-${pad(now.month)}-${pad(now.day)} ${pad(now.hour)}:${pad(now.minute)}';
    var value=_draft.stampV674??date;
    final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:const _UiText('Tarih / saat damgası'),
      content:TextFormField(initialValue:value,onChanged:(v)=>value=v,maxLength:100,decoration:InputDecoration(labelText:_ui('Tarih, saat veya isteğe bağlı konum'))),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,''),child:const _UiText('Kaldır')),
        TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,value.trim()),child:const _UiText('Uygula')),
      ],
    ));
    if(result!=null&&mounted){setState(()=>_draft.stampV674=result.isEmpty?null:result);await _refreshPreview();}
  }
  Future<void> _toggleErase674() async {
    if(_eraseMode674){setState(()=>_eraseMode674=false);return;}
    final path=_draft.processedPreviewPath;
    if(path==null||_rendering)return;
    if(!_draft.hasRetouchV683){
      final choice=await showDialog<bool>(context:context,builder:(ctx)=>SimpleDialog(title:Text(_v670('Silme modu','Retouch mode','Retuschemodus')),children:[
        SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,false),child:Text(_v670('Seçilen alanı sil','Remove selected area','Ausgewählten Bereich entfernen'))),
        SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,true),child:Text(_v670('Renkli mürekkep (kırmızı / mavi)','Colored ink (red / blue)','Farbige Tinte (rot / blau)'))),
      ]));
      if(!mounted||choice==null)return;
      setState((){_draft.inkOnlyV675=choice;_brushModeV683=!choice;});
    }
    try{
      final codec=await ui.instantiateImageCodec(await File(path).readAsBytes());
      try{
        final frame=await codec.getNextFrame();
        final size=Size(frame.image.width.toDouble(),frame.image.height.toDouble());
        frame.image.dispose();
        if(mounted)setState((){_eraseSize674=size;_eraseMode674=true;_originalV666=false;_eraseZoomV684=1;_eraseOriginV684=null;});
      }finally{codec.dispose();}
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Önizleme hazırlanamadı. Yeniden deneyin.')));}
  }
  Widget _erasePreview674(String path)=>LayoutBuilder(builder:(_,constraints){
    final size=_eraseSize674!;
    final viewport=Size(constraints.maxWidth,constraints.maxHeight);
    final fit=math.min(viewport.width/size.width,viewport.height/size.height);
    final base=Size(size.width*fit,size.height*fit);
    final page=base*_eraseZoomV684;
    final origin=_eraseOriginV684??Offset((viewport.width-page.width)/2,(viewport.height-page.height)/2);
    Offset normal(Offset p)=>Offset(((p.dx-origin.dx)/page.width).clamp(0,1).toDouble(),((p.dy-origin.dy)/page.height).clamp(0,1).toDouble());
    void clearDraft(){_eraseStart674=null;_eraseRect674=null;_brushPointsV683=[];}
    void commit(){
      final points=List<Offset>.of(_brushPointsV683);final r=_eraseRect674;
      setState(clearDraft);
      if(_brushModeV683){
        if(points.isEmpty||_draft.eraseBrushV683.length>=12)return;
        setState((){_eraseRememberV684();_draft.eraseBrushV683.add(ScanBrushV683(points,_brushRadiusV683));});
      }else{
        if(r==null||r.width<.006||r.height<.006)return;
        if(r.width*r.height>.20||_draft.eraseRegionsV674.length>=12||_draft.eraseRegionsV674.fold<double>(r.width*r.height,(sum,rect)=>sum+rect.width*rect.height)>=.65){
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Daha küçük bir alan seçin (en fazla 12 alan).')));return;
        }
        setState((){_eraseRememberV684();_draft.eraseRegionsV674.add(r);});
      }
      unawaited(_refreshPreview());
    }
    return ClipRect(child:Listener(
      key:const ValueKey('retouch-surface-v684'),
      behavior:HitTestBehavior.opaque,
      onPointerDown:(e){
        _erasePointersV684[e.pointer]=e.localPosition;
        if(_erasePointersV684.length>1){setState((){_erasePinchV684=true;clearDraft();});return;}
        if(_rendering||_originalV666||!(origin&page).contains(e.localPosition))return;
        setState((){_eraseStart674=normal(e.localPosition);if(_brushModeV683)_brushPointsV683=[_eraseStart674!];});
      },
      onPointerMove:(e){
        final old=_erasePointersV684[e.pointer];if(old==null)return;
        final before=_erasePointersV684.values.toList();_erasePointersV684[e.pointer]=e.localPosition;
        if(before.length>=2){
          final after=_erasePointersV684.values.toList();
          final d=(before[0]-before[1]).distance;
          if(d<2)return;
          final c=(before[0]+before[1])/2, next=(after[0]+after[1])/2;
          setState((){
            final zoom=(_eraseZoomV684*(after[0]-after[1]).distance/d).clamp(1.0,5.0).toDouble();
            final prevSize=base*_eraseZoomV684;
            final prev=_eraseOriginV684??Offset((viewport.width-prevSize.width)/2,(viewport.height-prevSize.height)/2);
            final newSize=base*zoom;
            final o=next-(c-prev)*(zoom/_eraseZoomV684);
            double bound(double x,double extent,double view)=>extent<=view?(view-extent)/2:x.clamp(view-extent,0.0).toDouble();
            _eraseZoomV684=zoom;_eraseOriginV684=Offset(bound(o.dx,newSize.width,viewport.width),bound(o.dy,newSize.height,viewport.height));
          });return;
        }
        if(_erasePinchV684||_rendering||_originalV666||_eraseStart674==null)return;
        setState((){
          final point=normal(e.localPosition);
          if(_brushModeV683){if(_brushPointsV683.length<512&&(point-_brushPointsV683.last).distance>.002)_brushPointsV683.add(point);}
          else{_eraseRect674=Rect.fromPoints(_eraseStart674!,point);}
        });
      },
      onPointerUp:(e){
        _erasePointersV684.remove(e.pointer);
        if(_erasePointersV684.isNotEmpty)return;
        if(!_erasePinchV684&&!_rendering&&!_originalV666&&_eraseStart674!=null){commit();}
        else{setState(clearDraft);}
        _erasePinchV684=false;
      },
      onPointerCancel:(e){_erasePointersV684.remove(e.pointer);if(_erasePointersV684.isEmpty)_erasePinchV684=false;setState(clearDraft);},
      child:Stack(children:[
        Positioned(left:origin.dx,top:origin.dy,width:page.width,height:page.height,child:Stack(fit:StackFit.expand,children:[
          Image.file(File(path),fit:BoxFit.fill,gaplessPlayback:true),
          if(_brushPointsV683.isNotEmpty)Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:_BrushPainterV683(_brushPointsV683,_brushRadiusV683)))),
          if(_eraseRect674!=null)Positioned(left:_eraseRect674!.left*page.width,top:_eraseRect674!.top*page.height,width:_eraseRect674!.width*page.width,height:_eraseRect674!.height*page.height,
            child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(color:Colors.teal.withValues(alpha:.28),border:Border.all(color:Colors.tealAccent,width:2))))),
        ])),
      ]),
    ));
  });
    void _adjustImage() => setState(()=>_adjustmentsV666=!_adjustmentsV666);
  void _toneV666({double? contrast,double? brightness}){
    setState((){
      _originalV666=false;
      if(contrast!=null)_draft.contrast=contrast;
      if(brightness!=null)_draft.brightness=brightness;
    });
    unawaited(_refreshPreview());
  }

  @override
  Widget build(BuildContext context) {
    final previewPath = _draft.processedPreviewPath;
    final hasCroppedPreview = previewPath != null && previewPath.isNotEmpty && File(previewPath).existsSync();
    final canConfirm = !_rendering && _renderError == null && hasCroppedPreview;

    return PopScope<ScanPageDraft>(canPop:false,onPopInvokedWithResult:(didPop,_) {if(!didPop)_finishPageV715(null);},
      child:AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: Scaffold(
      backgroundColor: const Color(0xFF232428),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(key:const ValueKey('scan-editor-back-v715'),icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: () => _finishPageV715(null)),
                  const Spacer(),
                  IconButton(onPressed:_thumbnailPath==null||_rendering?null:()=>setState(()=>_originalV666=!_originalV666),icon:Icon(Icons.compare,color:_originalV666?Colors.tealAccent:Colors.white),tooltip:_ui(_originalV666?'Orijinal':'Düzenlenen')),
                  IconButton(onPressed: _adjustImage,
                    tooltip: _ui('Kontrast ve parlaklık'), icon: const Icon(Icons.tune, color: Colors.white)),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (hasCroppedPreview&&_eraseMode674&&_eraseSize674!=null)
                      _erasePreview674(_originalV666?(_thumbnailPath??previewPath!):previewPath!)
                    else if (hasCroppedPreview)
                      InteractiveViewer(minScale:1,maxScale:5,child:Image.file(File(_originalV666?(_thumbnailPath??previewPath!):previewPath!), fit: BoxFit.contain, gaplessPlayback: true))
                    else if (_rendering)
                      const Center(child: CircularProgressIndicator(color: Colors.white))
                    else
                      const Center(child: _UiText('Önizleme yok', style: TextStyle(color: Colors.white70))),
                    if (_rendering && hasCroppedPreview)
                      const Positioned(
                        top: 8,
                        right: 8,
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if(_eraseMode674&&!_draft.inkOnlyV675)Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              ChoiceChip(label:Text(_v670('Fırça','Brush','Pinsel')),selected:_brushModeV683,onSelected:_rendering?null:(_)=>setState(()=>_brushModeV683=true)),
              const SizedBox(width:8),
              ChoiceChip(label:Text(_v670('Alan','Area','Bereich')),selected:!_brushModeV683,onSelected:_rendering?null:(_)=>setState(()=>_brushModeV683=false)),
              if(_brushModeV683)Expanded(child:Slider(value:_brushRadiusV683,min:.006,max:.06,onChanged:_rendering?null:(v)=>setState(()=>_brushRadiusV683=v))),
            ]),
            if(_eraseMode674)Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Row(children:[
              Expanded(child:Text(_draft.inkOnlyV675?_v670('Renkli mürekkep alanını seçin. El yazısı tanıma değildir.','Select colored ink region. Not handwriting recognition.','Farbtintenbereich wählen. Keine Handschrifterkennung.'):_ui('Silinecek küçük alanı sürükleyin. Kalıcı sansürleme değildir.'),style:const TextStyle(color:Colors.white70))),
              IconButton(tooltip:_ui('Geri al'),onPressed:_rendering||_eraseUndoV684.isEmpty?null:()=>_eraseHistoryV684(false),icon:const Icon(Icons.undo,color:Colors.white)),
              IconButton(tooltip:_v670('Yinele','Redo','Wiederholen'),onPressed:_rendering||_eraseRedoV684.isEmpty?null:()=>_eraseHistoryV684(true),icon:const Icon(Icons.redo,color:Colors.white)),
              IconButton(tooltip:_v670('Yakınlaştırmayı sıfırla','Reset zoom','Zoom zurücksetzen'),onPressed:()=>setState((){_eraseZoomV684=1;_eraseOriginV684=null;}),icon:const Icon(Icons.fit_screen,color:Colors.white)),
              TextButton(onPressed:_rendering?null:_toggleErase674,child:const _UiText('Bitti',style:TextStyle(color:Colors.white))),
            ])),
            if (_renderError != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: _UiText(_renderError!, style: const TextStyle(color: Colors.white70))),
                  TextButton(onPressed: _refreshPreview, child: const _UiText('Tekrar dene')),
                ],
              ),
            if(_adjustmentsV666)Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Column(mainAxisSize:MainAxisSize.min,children:[
              Row(children:[const SizedBox(width:96,child:_UiText('Kontrast',style:TextStyle(color:Colors.white))),Expanded(child:Slider(min:.6,max:2,value:_draft.contrast.clamp(.6,2).toDouble(),onChanged:(v)=>_toneV666(contrast:v))),Text(_draft.contrast.toStringAsFixed(2),style:const TextStyle(color:Colors.white))]),
              Row(children:[const SizedBox(width:96,child:_UiText('Parlaklık',style:TextStyle(color:Colors.white))),Expanded(child:Slider(min:-.25,max:.25,value:_draft.brightness.clamp(-.25,.25).toDouble(),onChanged:(v)=>_toneV666(brightness:v))),Text('${(_draft.brightness*100).round()}',style:const TextStyle(color:Colors.white))]),
              SwitchListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(_v670('Netlik artır','Sharpen','Schärfen'),style:const TextStyle(color:Colors.white)),value:_draft.sharpenV675,onChanged:(v){setState((){_draft.sharpenV675=v;_originalV666=false;});unawaited(_refreshPreview());}),
              TextButton(onPressed:(){_draft.sharpenV675=false;_toneV666(contrast:1,brightness:0);},child:const _UiText('Varsayılana dön',style:TextStyle(color:Colors.white))),
            ])),
            SizedBox(
              height: 92,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                scrollDirection: Axis.horizontal,
                itemCount: ScanColorFilter.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final f = ScanColorFilter.values[i];
                  final active = _draft.colorFilterEnum == f;
                  final thumbPath = _thumbnailPath ?? _draft.sourcePath;
                  return GestureDetector(
                    onTap: () async {
                      setState(() { _draft.filter = f.nativeKey;_originalV666=false; });
                      await _refreshPreview();
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: active ? Colors.white : Colors.white24, width: active ? 2.5 : 1),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if(active&&!_rendering&&_renderError==null&&_draft.processedPreviewPath!=null)
                                Image.file(File(_draft.processedPreviewPath!),fit:BoxFit.cover,cacheWidth:160)
                              else ColorFiltered(
                                colorFilter: ColorFilter.matrix(_matrixForFilter(f.nativeKey, _draft.contrast, _draft.brightness)),
                                child: Image.file(File(thumbPath), key: ValueKey('${thumbPath}_${f.nativeKey}'), fit: BoxFit.cover, cacheWidth: 160),
                              ),
                              if (active)
                                Container(color: Colors.black38, child: const Icon(Icons.check_circle, color: Colors.white, size: 24)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        _UiText(f.label, style: TextStyle(color: active ? Colors.white : Colors.white70, fontSize: 11)),
                      ],
                    ),
                  );
                },
              ),
            ),
            SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[
              TextButton.icon(key:const ValueKey('scan-signature-v715'),style:TextButton.styleFrom(foregroundColor:Colors.white),onPressed:_rendering||_eraseMode674?null:_signV675,icon:const Icon(Icons.draw),label:Text(_v670('İmza','Signature','Unterschrift'))),
              TextButton.icon(key:const ValueKey('scan-watermark-v715'),style:TextButton.styleFrom(foregroundColor:Colors.white),onPressed:_rendering||_eraseMode674?null:()=>_pageDecorationsV715('watermark'),icon:const Icon(Icons.branding_watermark_rounded),label:Text(_v670('Filigran','Watermark','Wasserzeichen'))),
              TextButton.icon(key:const ValueKey('scan-text-v715'),style:TextButton.styleFrom(foregroundColor:Colors.white),onPressed:_rendering||_eraseMode674?null:()=>_pageDecorationsV715('text'),icon:const Icon(Icons.text_fields),label:Text(_v670('Metin','Text','Text'))),
              if(_draft.textOverlays.isNotEmpty)IconButton(color:Colors.white,tooltip:_v670('Metin seçenekleri','Text options','Textoptionen'),onPressed:_rendering||_eraseMode674?null:()=>_pageDecorationsV715(),icon:const Icon(Icons.more_horiz)),
            ])),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: _BottomBarBtn(
                      icon: Icons.crop_free,
                      label: 'Kenar\nalgılama',
                      enabled:!_eraseMode674&&!_rendering,
                      onTap: () async {
                        if(_draft.hasRetouchV683){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Kırpma veya döndürmeden önce silmeleri geri alın.')));return;}
                        final res = await Navigator.push<List<Offset>>(
                          context,
                          MaterialPageRoute(builder: (_) => _CornerCropStepPage(page: _draft, onAutoDetect: widget.onDetectCorners)),
                        );
                        if (res != null && _validScanQuad(res) && mounted) {
                          setState(() => _draft.corners = res);
                          await _refreshPreview();
                        }
                      },
                    ),
                  ),
                  Expanded(
                    child: _BottomBarBtn(
                      icon: Icons.rotate_right,
                      label: 'Döndür',
                      enabled:!_eraseMode674&&!_rendering,
                      onTap: () async {
                        if(_draft.hasRetouchV683){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Kırpma veya döndürmeden önce silmeleri geri alın.')));return;}
                        setState(() => _draft.rotateDeg = (_draft.rotateDeg + 90) % 360);
                        await _refreshPreview();
                      },
                    ),
                  ),
                  Expanded(
                    child: _BottomBarBtn(
                      icon: Icons.grid_on,
                      label: _draft.distortionEnabled ? 'Perspektif\naçık' : 'Perspektif\nkapalı',
                      enabled:!_eraseMode674&&!_rendering,
                      onTap: () async {
                        if(_draft.hasRetouchV683){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Kırpma veya döndürmeden önce silmeleri geri alın.')));return;}
                        setState(() => _draft.distortionEnabled = !_draft.distortionEnabled);
                        await _refreshPreview();
                      },
                    ),
                  ),
                  Expanded(child:_BottomBarBtn(icon:Icons.auto_fix_high,label:'Akıllı sil',onTap:(){unawaited(_toggleErase674());})),
                  Expanded(child:_BottomBarBtn(icon:Icons.schedule,label:'Damga',enabled:!_rendering&&!_eraseMode674,onTap:(){unawaited(_stamp674());})),
                ],
              ),
            ),
            Padding(padding:const EdgeInsets.fromLTRB(14,0,14,12),child:SizedBox(width:double.infinity,
              child:FilledButton.icon(key:const ValueKey('scan-apply-v715'),
                style:FilledButton.styleFrom(backgroundColor:const Color(0xFF12695E)),
                onPressed:canConfirm?()=>_finishPageV715(_draft):null,icon:const Icon(Icons.check_rounded),
                label:Text(_v670('Sayfayı onayla','Apply page','Seite übernehmen'))))),
          ],
        ),
      ),
    )));
  }
}

class _BottomBarBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;

  const _BottomBarBtn({required this.icon, required this.label, required this.onTap, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final color = enabled ? Colors.white : Colors.white30;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            _UiText(label, textAlign: TextAlign.center, style: TextStyle(color: color, fontSize: 10.5, height: 1.1)),
          ],
        ),
      ),
    );
  }
}

class _QuadOverlayPainter extends CustomPainter {
  final List<Offset> corners;
  final Rect? imageRect;
  const _QuadOverlayPainter(this.corners, {this.imageRect});

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint, {double dash = 8, double gap = 6}) {
    final diff = end - start;
    final len = diff.distance;
    if (len <= 0) return;
    final dir = diff / len;
    double dist = 0;
    while (dist < len) {
      final dEnd = math.min(dist + dash, len);
      canvas.drawLine(start + dir * dist, start + dir * dEnd, paint);
      dist += dash + gap;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (corners.length != 4) return;
    final rect = imageRect ?? (Offset.zero & size);
    final pts = corners.map((c) => Offset(rect.left + c.dx * rect.width, rect.top + c.dy * rect.height)).toList();
    final path = Path()
      ..moveTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy)
      ..lineTo(pts[3].dx, pts[3].dy)
      ..close();

    final outer = Path()..addRect(Offset.zero & size);
    final mask = Path.combine(PathOperation.difference, outer, path);
    canvas.drawPath(mask, Paint()..color = Colors.black.withValues(alpha: 0.32));

    final borderPaint = Paint()
      ..color = const Color(0xFF35A7C6)
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, borderPaint);

    final gridPaint = Paint()
      ..color = const Color(0xFF78D7E9).withValues(alpha: 0.85)
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke;
    for (final t in [1 / 3, 2 / 3]) {
      _drawDashedLine(canvas, Offset.lerp(pts[0], pts[1], t)!, Offset.lerp(pts[3], pts[2], t)!, gridPaint);
      _drawDashedLine(canvas, Offset.lerp(pts[0], pts[3], t)!, Offset.lerp(pts[1], pts[2], t)!, gridPaint);
    }

    final midFill = Paint()..color = const Color(0xFF35A7C6);
    final midInner = Paint()..color = Colors.white;
    for (var i = 0; i < 4; i++) {
      final mid = Offset.lerp(pts[i], pts[(i + 1) % 4], 0.5)!;
      canvas.drawCircle(mid, 6.5, midFill);
      canvas.drawCircle(mid, 2.5, midInner);
    }

    for (final p in pts) {
      canvas.drawCircle(p, 11, Paint()..color = const Color(0xFF35A7C6));
      canvas.drawCircle(p, 4.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _QuadOverlayPainter oldDelegate) => true;
}

List<Offset> _smoothLiveQuadV596(List<Offset> old,List<Offset> next){
  if(old.length!=4||next.length!=4)return next;
  final delta=List.generate(4,(i)=>(old[i]-next[i]).distance).reduce(math.max);
  if(delta>.060)return next; // don't blend different documents
  if(delta<.003)return old;
  return List.generate(4,(i)=>Offset.lerp(old[i],next[i],delta > 0.02 ? 0.80 : 0.50)!);
}

class _AutoScanFramePainter extends CustomPainter {
  final List<Offset> corners;
  final bool docFound;
  final bool autoScan;

  const _AutoScanFramePainter({
    required this.corners,
    required this.docFound,
    required this.autoScan,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!docFound || corners.length != 4) {
      const inset = 28.0;
      const len = 34.0;
      final guidePaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.45)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      const l = inset;
      const t = inset;
      final r = size.width - inset;
      final b = size.height - inset;

      canvas.drawLine(Offset(l, t), Offset(l + len, t), guidePaint);
      canvas.drawLine(Offset(l, t), Offset(l, t + len), guidePaint);
      canvas.drawLine(Offset(r, t), Offset(r - len, t), guidePaint);
      canvas.drawLine(Offset(r, t), Offset(r, t + len), guidePaint);
      canvas.drawLine(Offset(r, b), Offset(r - len, b), guidePaint);
      canvas.drawLine(Offset(r, b), Offset(r, b - len), guidePaint);
      canvas.drawLine(Offset(l, b), Offset(l + len, b), guidePaint);
      canvas.drawLine(Offset(l, b), Offset(l, b - len), guidePaint);
      return;
    }

    final pts = corners
        .map((c) => Offset(c.dx.clamp(0.0, 1.0) * size.width, c.dy.clamp(0.0, 1.0) * size.height))
        .toList();
    final quadPath = Path()
      ..moveTo(pts[0].dx, pts[0].dy)
      ..lineTo(pts[1].dx, pts[1].dy)
      ..lineTo(pts[2].dx, pts[2].dy)
      ..lineTo(pts[3].dx, pts[3].dy)
      ..close();

    final outer = Path()..addRect(Offset.zero & size);
    final mask = Path.combine(PathOperation.difference, outer, quadPath);
    canvas.drawPath(mask, Paint()..color = Colors.black.withValues(alpha: 0.18));
    canvas.drawPath(quadPath, Paint()..color = const Color(0xFF35A7C6).withValues(alpha: 0.10));
    canvas.drawPath(
      quadPath,
      Paint()
        ..color = const Color(0xFF52D99B)
        ..strokeWidth = 2.6
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _AutoScanFramePainter oldDelegate) => true;
}

bool _cardProfileV677(String? profile)=>profile=='Kimlik Tara'||profile=='Ehliyet';
const _scanModesV677=<(String?,String,String,String)>[
  (null,'Belge','Document','Dokument'),('Kitap Tara','Kitap','Book','Buch'),
  ('Kimlik Tara','Kimlik','ID card','Ausweis'),('Ehliyet','Ehliyet','Driving licence','Führerschein'),
  ('Pasaport','Pasaport','Passport','Reisepass'),('QR','QR / Barkod','QR / Barcode','QR / Barcode'),
  ('Fiş ve Fatura Tara','Fiş / Fatura','Receipt','Beleg'),('Metin OCR','Metin / OCR','Text / OCR','Text / OCR'),
  ('İmza','İmza','Signature','Unterschrift'),
  ('Akıllı Sil','Akıllı Sil','Smart erase','Intelligent löschen'),
  ('Banka Kartı','Banka kartı','Bank card','Bankkarte'),('Genel Kart','Genel kart','General card','Allgemeine Karte'),('Sertifika','Sertifika','Certificate','Zertifikat'),('Beyaz Tahta','Beyaz tahta','Whiteboard','Whiteboard'),('Fotoğraf İyileştirme','Fotoğraf iyileştirme','Photo enhancement','Foto verbessern'),
  ('Vesikalık','Vesikalık','Portrait','Passfoto'),('Excel','Excel','Excel','Excel'),('Word','Word','Word','Word'),('PowerPoint','PowerPoint','PowerPoint','PowerPoint'),
  ('Akıllı Sayım','Akıllı Sayım','Smart Count','Smart zählen'),
];
String _scanModeLabelV677(String? profile){
  final mode=_scanModesV677.firstWhere((m)=>m.$1==profile,orElse:()=>_scanModesV677.first);
  return _v670(mode.$2,mode.$3,mode.$4);
}

class _LiveCameraScannerPage extends StatefulWidget {
  final MethodChannel channel;
  final List<ScanPageDraft> pages;
  final _ScanSessionSettings settings;
  final List<Offset> previousLiveCorners;
  final bool waitForNext;
  final Future<ScanPageDraft?> Function(_CapturedScan) onCrop;
  final String? profile;
  final int? retakeIdSide;
  final ValueChanged<String?>? onProfileV677;
  final Future<List<ScanPageDraft>> Function(int?)? onGalleryV693;

  const _LiveCameraScannerPage({required this.channel, required this.pages,
    required this.settings, required this.previousLiveCorners, required this.waitForNext, required this.onCrop,this.profile,this.retakeIdSide,this.onProfileV677,this.onGalleryV693});

  @override
  State<_LiveCameraScannerPage> createState() => _LiveCameraScannerPageState();
}

class _LiveCameraScannerPageState extends State<_LiveCameraScannerPage> {
  bool _capturing = false;
  bool _ready = false;
  bool _leaving = false;
  late String? _profileV677=widget.profile;
  bool get _idScanV666=>_cardProfileV677(_profileV677);
  bool get _codeV677=>_profileV677=='QR';
  late bool _batchV677=scannerBatchDefaultV693(widget.profile);
  late int _categoryV693=scannerCategoryV693(widget.profile);
  bool _gridV693=false;
  String _flashV693='auto';
  bool _switchingV677=false;
  List<String> _codesV677=[];
  int _codeRequestV697=0;
  bool _codeResettingV697=false;
  final _codeHistoryV693=<ScannerCodeV693>[];
  List<ScannerCodeV693> _currentCodesV693=[];
  Future<void> _persistCodesV694()async{
    try{await widget.channel.invokeMethod<void>('saveCodeHistoryV694',{'codes':[
      for(final c in _codeHistoryV693)if(codePersistableV694(c.value,c.format))
        {'value':c.value,'format':c.format,'time':c.time.millisecondsSinceEpoch,'name':c.name},
    ]});}catch(_){}
  }
  Future<void> _loadCodesV694()async{
    try{
      final rows=await widget.channel.invokeListMethod<dynamic>('loadCodeHistoryV694')??[];
      if(!mounted)return;
      for(final r in rows.whereType<Map>()){
        final v=r['value'],f=r['format'],t=r['time'];
        if(v is String&&f is String&&t is int&&codePersistableV694(v,f)&&!_codeHistoryV693.any((c)=>c.value==v)){
          _codeHistoryV693.add(ScannerCodeV693(v,f,time:DateTime.fromMillisecondsSinceEpoch(t))..name=r['name']?.toString()??'');
        }
      }
    }catch(_){}
  }
  Future<void> _showCodesV683({bool history=false})async{
    final records=history?List<ScannerCodeV693>.of(_codeHistoryV693):List<ScannerCodeV693>.of(_currentCodesV693);
    await _setScanPaused(true);
    if(!mounted)return;
    bool clearedCurrent=false;
    try{await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_ScannerCodeDetailsV693(codes:records,channel:widget.channel,history:history,onDelete:(code){
      if(_currentCodesV693.any((c)=>c.value==code.value))clearedCurrent=true;
      _codeHistoryV693.removeWhere((c)=>c.value==code.value);
      _currentCodesV693.removeWhere((c)=>c.value==code.value);
      _codesV677=_currentCodesV693.map((c)=>c.value).toList();
    })));}finally{await _persistCodesV694();if(mounted){if(clearedCurrent)await _clearCodesV693();await _setScanPaused(false);if(mounted)setState((){});}}
  }
  Future<void> _clearCodesV693()async{
    if(_codeResettingV697)return;
    _codeResettingV697=true;_codeRequestV697++;
    try{await widget.channel.invokeMethod<void>('setLiveCodeModeV677',{'enabled':true}).catchError((Object _){});
    if(mounted)setState((){_codesV677=[];_currentCodesV693=[];});
    }finally{_codeRequestV697++;_codeResettingV697=false;}
  }
  double _zoomV695=1,_minZoomV695=1,_maxZoomV695=1,_zoomStartV695=1;
  bool _pinchV695=false;
  double? _countScaleV706;
  int _lastZoomSendV695=0;
  void _sendZoomV695(double v,{bool force=false}){
    final now=DateTime.now().millisecondsSinceEpoch;
    if(!force&&now-_lastZoomSendV695<90)return;
    _lastZoomSendV695=now;
    unawaited(widget.channel.invokeMethod<void>('setCameraControlsV693',{'zoom':v}).catchError((Object _){}));
  }
  Future<void> _previewCreatedV695(int id)async{
    if(!mounted||_leaving)return;
    try{await widget.channel.invokeMethod<void>('setLiveCodeModeV677',{'enabled':_codeV677});}catch(_){}
    if(!mounted||_leaving)return;
    await _setScanPaused(false);await _syncAutoCaptureFlag();
  }
  Future<void> _cameraControlsV693()async{
    if(_capturing||!_ready)return;
    await _setScanPaused(true);
    if(!mounted)return;
    try{
      final data=await widget.channel.invokeMapMethod<String,dynamic>('cameraControlsV693')??{};
      if(!mounted)return;
      double zoom=(data['zoom'] as num?)?.toDouble()??1;
      final min=(data['minZoom'] as num?)?.toDouble()??1;
      final max=(data['maxZoom'] as num?)?.toDouble()??1;
      int exposure=(data['exposure'] as num?)?.toInt()??0;
      final lo=(data['minExposure'] as num?)?.toInt()??0;
      final hi=(data['maxExposure'] as num?)?.toInt()??0;
      await showModalBottomSheet<void>(context:context,showDragHandle:true,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>SafeArea(child:Padding(padding:const EdgeInsets.all(16),child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(_v670('Kamera ayarları','Camera controls','Kameraeinstellungen'),style:Theme.of(ctx).textTheme.titleLarge),
        if(max>min)...[Text(_v670('Yakınlaştırma','Zoom','Zoom')+' ${zoom.toStringAsFixed(1)}×'),Slider(min:min,max:max,value:zoom.clamp(min,max).toDouble(),onChanged:(v)=>update(()=>zoom=v),onChangeEnd:(v)async{try{await widget.channel.invokeMethod('setCameraControlsV693',{'zoom':v});}catch(_){}})],
        if(hi>lo)...[Text(_v670('Pozlama','Exposure','Belichtung')+' $exposure'),Slider(min:lo.toDouble(),max:hi.toDouble(),divisions:hi-lo,value:exposure.clamp(lo,hi).toDouble(),onChanged:(v)=>update(()=>exposure=v.round()),onChangeEnd:(v)async{try{await widget.channel.invokeMethod('setCameraControlsV693',{'exposure':v.round()});}catch(_){}})],
        SwitchListTile(title:Text(_v670('Izgara','Grid','Raster')),value:_gridV693,onChanged:(v){update(()=>_gridV693=v);if(mounted)setState(()=>_gridV693=v);}),
      ])))));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('Kamera ayarları kullanılamıyor.','Camera controls unavailable.','Kameraeinstellungen nicht verfügbar.'))));}
    finally{if(mounted){await _setScanPaused(false);_startLiveStatePolling();}}
  }
  Future<void> _galleryV693()async{
    if(_capturing||_switchingV677||_codeV677||widget.onGalleryV693==null)return;
    final limit=_idScanV666?(widget.retakeIdSide!=null?1:2)-_sessionPages.length:(!_batchV677?1:null);
    if(limit!=null&&limit<=0)return;
    setState(()=>_capturing=true);_livePollTimer?.cancel();
    await _setScanPaused(true);
    try{
      final pages=await widget.onGalleryV693!(limit);
      if(!mounted)return;
      setState((){_sessionPages.addAll(pages);_docFound=false;_stable=false;_liveCorners=[];_awaitingNext=true;});
      if(pages.isNotEmpty&&((_idScanV666&&_sessionPages.length>=(widget.retakeIdSide!=null?1:2))||(!_idScanV666&&!_batchV677))){_leaving=true;setState(()=>_capturing=false);Navigator.pop(context);return;}
    }catch(_){if(mounted)setState(()=>_error=_v670('Görsel eklenemedi.','Image could not be added.','Bild konnte nicht hinzugefügt werden.'));}
    finally{if(mounted&&!_leaving){await _setScanPaused(false);if(mounted){setState(()=>_capturing=false);_startLiveStatePolling();}}}
  }
  Future<void> _allModesV693()async{
    await _setScanPaused(true);
    if(!mounted)return;
    try{await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SafeArea(child:FractionallySizedBox(heightFactor:.7,child:ListView(padding:const EdgeInsets.all(16),children:[
      Text(_v670('Tüm tarama modları','All scan modes','Alle Scan-Modi'),style:Theme.of(ctx).textTheme.titleLarge),
      for(final c in scannerCategoriesV693)...[const SizedBox(height:12),Row(children:[Icon(c.$4),const SizedBox(width:8),Text(_v670(c.$1,c.$2,c.$3),style:Theme.of(ctx).textTheme.titleMedium)]),
        Wrap(spacing:6,children:[for(final m in _scanModesV677.where((m)=>c.$5.contains(m.$1)))ActionChip(label:Text(_v670(m.$2,m.$3,m.$4)),onPressed:(){Navigator.pop(ctx);unawaited(_changeModeV677(m.$1));})])],
    ]))));}finally{if(mounted)await _setScanPaused(false);}
  }
  Future<void> _changeModeV677(String? selected)async{
    if(_capturing||_switchingV677||_sessionPages.isNotEmpty||selected==_profileV677)return;
    _codeRequestV697++;
    setState((){_switchingV677=true;_profileV677=selected;_categoryV693=scannerCategoryV693(selected);_codesV677=[];_currentCodesV693=[];_error=null;_batchV677=scannerBatchDefaultV693(selected);if(selected=='Vesikalık'||selected=='QR'||selected=='Akıllı Sayım')_autoScan=false;_awaitingNext=false;_docFound=false;_stable=false;_liveCorners=[];_retryAfter=null;_focusRetries=0;_movedRetries=0;});
    widget.onProfileV677?.call(selected);
    try{await widget.channel.invokeMethod<void>('setLiveCodeModeV677',{'enabled':_codeV677});}
    catch(_){if(mounted&&_codeV677)setState(()=>_error=_v670('Kod okuyucu başlatılamadı.','Code reader unavailable.','Code-Leser nicht verfügbar.'));}
    await _setScanPaused(false);
    await _syncAutoCaptureFlag();
    if(mounted){setState(()=>_switchingV677=false);_startLiveStatePolling();}
  }
  late bool _autoScan = false;
  late bool _flashOff = widget.settings.flashOff;
  static const bool _screenModeV600=false;
  bool get _objectModeV602=>_profileV677=='Akıllı Sayım';
  late bool _awaitingNext = widget.waitForNext;
  late final List<ScanPageDraft> _sessionPages = List.of(widget.pages);
  late List<Offset> _previousLiveCorners = widget.previousLiveCorners;
  DateTime? _readySince;
  int _nextEvidence = 0;
  int _lastEvidenceFrame = 0;
  int _focusRetries = 0;
  int _movedRetries = 0;
  DateTime? _retryAfter;
  bool _docFound = false;
  bool _stable = false;
  bool _polling = false;
  String? _error;
  String _hintText = 'Belge aranıyor...';
  List<Offset> _liveCorners = const [];
  Timer? _livePollTimer;

  String get _flashModeName => _screenModeV600?'off':_flashV693;

  @override
  void initState() {
    super.initState();
    _flashV693=_flashOff?'off':'auto';
    unawaited(_initializeV693());
  }

  Future<void> _initializeV693()async{
    await _loadCodesV694();if(!mounted)return;
    await _syncFlashMode();if(!mounted)return;
    try{await widget.channel.invokeMethod<void>('setLiveCodeModeV677',{'enabled':_codeV677});}catch(_){}
    if(!mounted)return;await _setScanPaused(false);if(!mounted)return;await _syncAutoCaptureFlag();if(mounted)_startLiveStatePolling();
  }

  @override
  void dispose() {
    _leaving = true;
    _livePollTimer?.cancel();
    if(_codeV677)unawaited(widget.channel.invokeMethod<void>('setLiveCodeModeV677',{'enabled':false}).catchError((Object _){}));
    super.dispose();
  }

  Future<void> _syncFlashMode() async {
    widget.settings.flashOff = _flashOff;
    try {
      await widget.channel.invokeMethod<void>('setFlashMode', {'mode': _flashModeName});
    } catch (_) {}
  }

  Future<void> _setScanPaused(bool paused) async {
    try { await widget.channel.invokeMethod<void>('setLiveScanPausedV598', {'paused': paused}); } catch (_) {}
  }

  Future<void> _syncAutoCaptureFlag() async {
    widget.settings.autoScan = _autoScan;
    try {
      await widget.channel.invokeMethod<void>('setAutoCaptureEnabled', {'enabled': _autoScan&&!_codeV677});
    } catch (_) {}
  }

  void _startLiveStatePolling() {
    _livePollTimer?.cancel();
    _livePollTimer = Timer.periodic(const Duration(milliseconds: 65), (_) async {
      if (!mounted || _capturing || _polling || _leaving || _switchingV677 || _codeResettingV697 || ModalRoute.of(context)?.isCurrent != true) return;
      _polling = true;
      try {
        final requestV697=_codeRequestV697;
        final state = await widget.channel.invokeMapMethod<String, dynamic>('getLiveScanState');
        if (!mounted || _leaving || _capturing || state == null || ModalRoute.of(context)?.isCurrent != true) return;

        if(_switchingV677||_codeResettingV697||requestV697!=_codeRequestV697)return;
        final zr=(state['zoomV695'] as num?)?.toDouble()??1;
        final zl=(state['minZoomV695'] as num?)?.toDouble()??1;
        final zh=(state['maxZoomV695'] as num?)?.toDouble()??1;
        if(!_pinchV695&&(_zoomV695-zr).abs()>.025||_minZoomV695!=zl||_maxZoomV695!=zh){
          setState((){if(!_pinchV695)_zoomV695=zr;_minZoomV695=zl;_maxZoomV695=zh;});
        }
        if(_codeV677){
          final raw=state['codesV677'];final formats=state['codeFormatsV693'];
          final values=raw is List?raw.whereType<String>().toList():<String>[];
          String formatOf(String v)=>formats is Map?(formats[v] as String? ?? 'CODE'):'CODE';
          final changed=!listEquals(values,_codesV677)||_currentCodesV693.any((c)=>formatOf(c.value)!=c.format);
          if(_ready!=(state['ready']==true)||changed)setState((){
            _ready=state['ready']==true;
            if(changed){
              _codesV677=values;
              _currentCodesV693=[for(final v in values) ScannerCodeV693(v,formatOf(v))..name=(_codeHistoryV693.where((c)=>c.value==v&&c.format==formatOf(v)).firstOrNull?.name??'')];
              var historyChanged=false;
              for(final c in _currentCodesV693){if(!c.sensitive&&codePersistableV694(c.value,c.format)){
                _codeHistoryV693.removeWhere((old)=>old.value==c.value&&old.format==c.format);
                _codeHistoryV693.insert(0,c);historyChanged=true;
              }}
              if(_codeHistoryV693.length>100)_codeHistoryV693.removeRange(100,_codeHistoryV693.length);
              if(historyChanged)unawaited(_persistCodesV694());
            }
          });
          return;
        }
        final detected = state['detected'] == true;
        final stable = state['stable'] == true;
        final freshDetection = state['freshDetection'] == true;
        final frameTimestamp = (state['frameTimestamp'] as num?)?.toInt() ?? 0;
        final shouldAuto = state['shouldAutoCapture'] == true;
        final statusText = (state['statusText'] as String?) ?? 'Belge aranıyor...';

        final rawCorners = state['corners'];
        final parsed = <Offset>[];
        if (rawCorners is List && rawCorners.length == 4) {
          for (final item in rawCorners) {
            if (item is List && item.length >= 2) {
              parsed.add(Offset(
                (item[0] as num).toDouble().clamp(0.0, 1.0),
                (item[1] as num).toDouble().clamp(0.0, 1.0),
              ));
            }
          }
        }

        final ready = state['ready'] == true;
        final valid = !_objectModeV602 && detected && _validScanQuad(parsed) &&
          (!_idScanV666 || idCardGeometryV667(parsed, (state['imageAspectV669'] as num?)?.toDouble() ?? 3 / 4));
        if (ready) {
          _readySince ??= DateTime.now();
          if (_awaitingNext && frameTimestamp > _lastEvidenceFrame &&
              DateTime.now().difference(_readySince!).inMilliseconds >= 420) {
            _lastEvidenceFrame = frameTimestamp;
            final last = _previousLiveCorners;
            final moved = valid && freshDetection && _validScanQuad(last) &&
              List<double>.generate(4, (i) => (parsed[i] - last[i]).distance).any((delta) => delta > 0.075);
            // Do not immediately scan the same page after remount. A removed
            // or moved document (or the explicit ready action) rearms auto.
            _nextEvidence = (!valid || moved) ? _nextEvidence + 1 : 0;
            if (_nextEvidence >= 2) _awaitingNext = false;
          }
        }
        setState(() {
          _ready = ready;
          if (!_ready && state['error'] is String) _error = 'Kamera hazir degil.';
          _docFound = valid;
          _stable = _docFound && stable;
          _liveCorners = _docFound ? parsed : const [];
          _hintText = !_ready ? statusText : _profileV677=='Metin OCR'&&!valid ? _v670('Metni kadraja alıp çekin. Kenarlık gerekmez.','Frame the text and capture. No outline needed.','Text ins Bild nehmen und auslösen. Kein Rahmen nötig.') : !_autoScan
              ? (_objectModeV602?'Nesnenin tamamını kadraja alın; elle kırpın.':_screenModeV600?'Ekranın dört köşesini hizalayın; parlamayı azaltın.':'Belgeyi çerçeveye hizalayın ve çekin.')
              : _awaitingNext ? 'Sonraki sayfayı yerleştirin.' : statusText;
        });

        if (_autoScan && !_awaitingNext && shouldAuto && freshDetection && _docFound && !_capturing &&
            (_retryAfter == null || DateTime.now().isAfter(_retryAfter!))) {
          await _capture(automatic: true);
        }
      } catch (_) {
      } finally {
        _polling = false;
      }
    });
  }

  Future<void> _capture({bool automatic = false}) async {
    if (_capturing || _leaving || !_ready || _switchingV677 || _codeV677 || (automatic && !_autoScan)) return;
    _livePollTimer?.cancel();
    setState(() {
      _capturing = true;
      _error = null;
      _hintText = 'Çekim hazırlanıyor...';
    });
    try {
      final pending = widget.channel.invokeMapMethod<String, dynamic>(
        'captureLiveCameraFrame',
        {'flashMode': _flashModeName, 'automatic': automatic, 'screenModeV601': _screenModeV600, 'objectModeV602': _objectModeV602,'textFullFrameV684':_profileV677=='Metin OCR'&&!automatic},
      );
      // A stalled native camera must not trap the UI indefinitely.
      bool expired=false;
      final photo = await pending.then((value) async {
        if(expired){
          final latePath=value?['path'] as String?;
          if(latePath!=null)try{await File(latePath).delete();}catch(_){}
          return null;
        }
        return value;
      }).timeout(const Duration(seconds:25),onTimeout:(){
        expired=true;
        throw TimeoutException('Kamera yanıt vermedi.');
      });
      if (!mounted || _leaving || ModalRoute.of(context)?.isCurrent != true) return;
      final path = photo?['path'] as String?;
      if (path != null && path.isNotEmpty) {
        final photoCorners = _readScanQuad(photo?['corners']);
        final photoAspect = (photo?['imageAspectV667'] as num?)?.toDouble() ?? 0;
        final cardCorners = idCardGeometryV667(photoCorners, photoAspect)
            ? photoCorners : _fullScanFrame;
        final captured = _CapturedScan(path, _idScanV666 ? cardCorners : (_objectModeV602||_profileV677=='Kitap Tara'||(_profileV677=='Metin OCR'&&!automatic)) ? _fullScanFrame : photoCorners,
          !_objectModeV602 && !(_profileV677=='Metin OCR'&&!automatic) && photo?['source'] == 'live', _objectModeV602?const <Offset>[]:_readScanQuad(photo?['liveCorners']),softFocus:photo?['softFocusV600']==true,screenModeV601:_screenModeV600,objectModeV602:_objectModeV602);
        await _setScanPaused(true);
        if (!mounted || _leaving) return;
        ScanPageDraft? page;
        try { page = await widget.onCrop(captured); }
        finally { await _setScanPaused(false); }
        if (!mounted || _leaving) return;
        setState(() {
          if (page != null) _sessionPages.add(page!);
          _previousLiveCorners = captured.liveCorners;
          _capturing = false; _awaitingNext = true;
          _readySince = null; _lastEvidenceFrame = 0; _nextEvidence = 0;
          _focusRetries = 0; _movedRetries = 0; _retryAfter = null;
          _liveCorners = const []; _docFound = false; _stable = false;
          _hintText = _autoScan ? 'Sonraki sayfayı yerleştirin.' : 'Manuel çekim';
        });
        if((_idScanV666&&_sessionPages.length>=(widget.retakeIdSide!=null?1:2))||(!_idScanV666&&!_batchV677&&page!=null)){_leaving=true;Navigator.pop(context);return;}
        _startLiveStatePolling();
      } else {
        setState(() {
          _capturing = false;
          _autoScan = false;
          _error = 'Kare yakalanamadı. Manuel çekimi deneyin.';
        });
        _syncAutoCaptureFlag();
        _startLiveStatePolling();
      }
    } on PlatformException catch (e) {
      if (!mounted || _leaving) return;
      if (automatic && e.code == 'SCAN_FOCUS' && _focusRetries < 1) {
        _focusRetries++;
        _retryAfter = DateTime.now().add(const Duration(milliseconds: 450));
        setState(() {
          _capturing = false;
          _hintText = 'Netleme tekrar deneniyor, sabit tutun.';
        });
        _startLiveStatePolling();
        return;
      }
      if (e.code == 'SCAN_MOVED') {
        if(++_movedRetries >= 4){
          _movedRetries=0;
          _retryAfter=null;
          setState((){_capturing=false;_autoScan=false;_hintText='Manuel çekim';_error='Otomatik çekim doğrulanamadı. Belgeye dokunup çekin.';});
          await _syncAutoCaptureFlag();
          _startLiveStatePolling();return;
        }
        _retryAfter = DateTime.now().add(const Duration(milliseconds: 85));
        setState(() {
          _capturing = false;
          _hintText = 'Belgeyi sabit tutun.';
        });
        _startLiveStatePolling();
        return;
      }
      setState(() {
        _capturing = false;
        _autoScan = false;
        _error = _cameraError(e);
      });
      _syncAutoCaptureFlag();
      _startLiveStatePolling();
    } catch (e) {
      if (!mounted || _leaving) return;
      setState(() { _capturing = false; _autoScan = false; _error = e is TimeoutException ? 'Kamera yanıt vermedi. Manuel çekimi deneyin.' : 'Fotoğraf işlenemedi.'; });
      _syncAutoCaptureFlag();
      _startLiveStatePolling();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(value: SystemUiOverlayStyle.light, child: PopScope<_CapturedScan>(
      canPop: !_capturing,
      child: Scaffold(
      backgroundColor: const Color(0xFF1E1F24),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 4),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: _capturing ? null : () { _leaving = true; Navigator.pop(context); }),
                  _UiText(_scanModeLabelV677(_profileV677), style:const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 17)),
                  const Spacer(),
                  _UiText(_autoScan?'Otomatik':'Manuel',style:const TextStyle(color:Colors.white70,fontSize:11)),
                  IconButton(onPressed:_capturing||!_ready?null:_cameraControlsV693,icon:const Icon(Icons.tune,color:Colors.white),tooltip:_v670('Kamera ayarları','Camera controls','Kameraeinstellungen')),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Material(color: Colors.red.shade700, borderRadius: BorderRadius.circular(10), child: Padding(padding: const EdgeInsets.all(10), child: _UiText(_error!, style: const TextStyle(color: Colors.white)))),
              ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AndroidView(viewType: 'tospik/camerax_preview',onPlatformViewCreated:_previewCreatedV695),
                        LayoutBuilder(builder: (_, bounds) => GestureDetector(
                          behavior: _objectModeV602?HitTestBehavior.opaque:HitTestBehavior.translucent,
                          onTapUp: _capturing ? null : (details) async {
                            try { await widget.channel.invokeMethod<void>('focusLiveCameraAt', {
                              'x': (details.localPosition.dx / bounds.maxWidth).clamp(0.0, 1.0),
                              'y': (details.localPosition.dy / bounds.maxHeight).clamp(0.0, 1.0),
                            }); } catch (_) {}
                          },
                          onScaleStart:_capturing?null:(_){_zoomStartV695=_zoomV695;_countScaleV706=null;},
                          onScaleUpdate:_capturing?null:(d){
                            if(d.pointerCount<2||_maxZoomV695<=_minZoomV695)return;
                            if(_objectModeV602&&_countScaleV706==null){_countScaleV706=d.scale>0?d.scale:1;_zoomStartV695=_zoomV695;}
                            final target=(_zoomStartV695*d.scale/(_objectModeV602?(_countScaleV706??1):1)).clamp(_minZoomV695,_maxZoomV695).toDouble();
                            setState((){_pinchV695=true;_zoomV695=target;});
                            _sendZoomV695(target);
                          },
                          onScaleEnd:_capturing?null:(_){if(_pinchV695){_sendZoomV695(_zoomV695,force:true);setState(()=>_pinchV695=false);}},
                        )),
                        if(_ready)Positioned(top:10,right:10,child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(color:Colors.black54,borderRadius:BorderRadius.circular(13)),child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),child:Text('${_zoomV695.toStringAsFixed(1)}×',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w600)))))),
                        if (!_ready && _error == null)
                          const IgnorePointer(child: Center(child: CircularProgressIndicator(color: Colors.white))),
                        if(_gridV693)IgnorePointer(child:CustomPaint(painter:_ScannerGridV693())),
                        if(!_idScanV666&&!_docFound&&scannerGuideRatioV693(_profileV677)!=null)IgnorePointer(child:Center(child:FractionallySizedBox(widthFactor:.84,child:AspectRatio(aspectRatio:scannerGuideRatioV693(_profileV677)!,child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:Colors.white70,width:2),borderRadius:BorderRadius.circular(12))))))),
                        if(_idScanV666)IgnorePointer(child:Center(child:FractionallySizedBox(widthFactor:.88,child:AspectRatio(aspectRatio:85.6/54,child:Stack(clipBehavior:Clip.none,children:[
                          if(!_docFound)Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:Colors.white,width:2),borderRadius:BorderRadius.circular(12)))),
                          Positioned(top:-31,left:0,right:0,child:Center(child:Container(padding:const EdgeInsets.symmetric(horizontal:14,vertical:4),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(8)),child:_UiText((widget.retakeIdSide??_sessionPages.length)==0?'Ön yüz':'Arka yüz',style:const TextStyle(color:Colors.black,fontWeight:FontWeight.bold))))),
                        ]))))),
                        if(!_codeV677&&!_objectModeV602&&(_docFound||(!_idScanV666&&scannerGuideRatioV693(_profileV677)==null)))IgnorePointer(
                          child: CustomPaint(
                            painter: _AutoScanFramePainter(
                              corners: _liveCorners,
                              docFound: _docFound,
                              autoScan: _autoScan,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            if(_objectModeV602&&_maxZoomV695>_minZoomV695)Row(children:[const Icon(Icons.zoom_out,color:Colors.white),Expanded(child:Slider(min:_minZoomV695,max:_maxZoomV695,value:_zoomV695.clamp(_minZoomV695,_maxZoomV695).toDouble(),onChanged:_capturing?null:(v){setState((){_pinchV695=true;_zoomV695=v;});_sendZoomV695(v);},onChangeEnd:(v){_sendZoomV695(v,force:true);setState(()=>_pinchV695=false);})),const Icon(Icons.zoom_in,color:Colors.white)]),
            if(_codeV677)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Column(children:[
              Text(_codesV677.isEmpty?_v670('Kodu kameraya gösterin','Point at the code','Code in die Kamera halten'):(codeSensitiveV693(_codesV677.first)?sensitiveCodeLabelV697(_codesV677.first):_codesV677.first),maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white)),
              if(_currentCodesV693.isNotEmpty&&codePrimaryActionV698(_currentCodesV693.first).isNotEmpty)
                SizedBox(width:double.infinity,child:FilledButton.icon(style:qrPrimaryStyleV699(),onPressed:(){
                  final code=_currentCodesV693.first;performCodeActionV698(context,widget.channel,code,codePrimaryActionV698(code));
                },icon:Icon(_currentCodesV693.first.kind=='product'?Icons.search:Icons.open_in_new),label:Text(codeActionLabelV698(_currentCodesV693.first,codePrimaryActionV698(_currentCodesV693.first)),textAlign:TextAlign.center))),
              Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
                for(final a in <(IconData,String,VoidCallback?)>[
                  (Icons.info_outline,_v670('Bilgiler','Details','Details'),_codesV677.isEmpty?null:()=>_showCodesV683()),
                  (Icons.copy,_ui('Kopyala'),_codesV677.isEmpty||_codesV677.any(codeSensitiveV693)?null:()=>Clipboard.setData(ClipboardData(text:_codesV677.join('\n')))),
                  (Icons.refresh,_v670('Yeniden tara','Rescan','Neu scannen'),_clearCodesV693),
                  (Icons.history,_v670('Geçmiş','History','Verlauf'),()=>_showCodesV683(history:true)),
                ]) Expanded(child:TextButton(onPressed:a.$3,style:TextButton.styleFrom(foregroundColor:Colors.white,padding:const EdgeInsets.symmetric(vertical:6)),child:Column(mainAxisSize:MainAxisSize.min,children:[Icon(a.$1),Text(a.$2,textAlign:TextAlign.center,style:const TextStyle(fontSize:11))]))),
              ]),
            ]))else
            _UiText(
              _idScanV666?((widget.retakeIdSide??_sessionPages.length)==0?'Kimliğin ön yüzünü çerçeveye hizala.':'Kimliğin arka yüzünü çerçeveye hizala.'):_hintText,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _docFound ? Colors.white : Colors.white70,
                fontSize: 13.5,
                fontWeight: _docFound ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            if (!_codeV677 && _autoScan && _awaitingNext && _ready && !_capturing)
              TextButton(onPressed: () => setState(() { _awaitingNext = false; _nextEvidence = 0; }),
                child: const _UiText('Yeni sayfa hazır', style: TextStyle(color: Colors.white))),
            if (_sessionPages.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(File(_sessionPages.last.processedPreviewPath ?? _sessionPages.last.sourcePath),
                      width: 42, height: 52, fit: BoxFit.cover, cacheWidth: 160,
                      errorBuilder: (_, __, ___) => const Icon(Icons.description, color: Colors.white)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _UiText('${_sessionPages.length} sayfa hazır',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                  FilledButton.icon(
                    onPressed: _capturing ? null : () { _leaving = true; Navigator.pop(context); },
                    icon: const Icon(Icons.check_rounded), label: const _UiText('Bitir')),
                ]),
              ),
            if(!_codeV677&&!_idScanV666&&!_objectModeV602)Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
              for(final batch in [false,true])Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:ChoiceChip(label:Text(batch?_v670('Toplu','Batch','Stapel'):_v670('Tek','Single','Einzeln')),selected:_batchV677==batch,onSelected:_capturing?null:(_)=>setState(()=>_batchV677=batch))),
            ])),
            if(widget.onProfileV677!=null)...[
              SizedBox(height:42,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),children:[
                for(var i=0;i<scannerCategoriesV693.length;i++)Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text(_v670(scannerCategoriesV693[i].$1,scannerCategoriesV693[i].$2,scannerCategoriesV693[i].$3)),selected:_categoryV693==i,onSelected:_capturing||_switchingV677||_sessionPages.isNotEmpty?null:(_){if(scannerCategoriesV693[i].$5.length==1){_changeModeV677(scannerCategoriesV693[i].$5.single);}else{setState(()=>_categoryV693=i);}})),
                ActionChip(avatar:const Icon(Icons.apps,size:18),label:Text(_v670('Tümü','All','Alle')),onPressed:_capturing||_switchingV677||_sessionPages.isNotEmpty?null:_allModesV693),
              ])),
              if(scannerCategoriesV693[_categoryV693].$5.length!=1)SizedBox(height:44,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),children:[
                for(final m in _scanModesV677.where((m)=>scannerCategoriesV693[_categoryV693].$5.contains(m.$1)))Padding(padding:const EdgeInsets.only(right:5),child:ChoiceChip(label:Text(_v670(m.$2,m.$3,m.$4)),selected:_profileV677==m.$1,onSelected:_capturing||_switchingV677||_sessionPages.isNotEmpty?null:(_)=>_changeModeV677(m.$1))),
              ])),
            ],
            const SizedBox(height: 6),
            if(!_codeV677)Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if(widget.onGalleryV693!=null)IconButton(icon:const Icon(Icons.photo_library_outlined,color:Colors.white),tooltip:_ui('Galeri'),onPressed:_capturing||_switchingV677?null:_galleryV693),
                  Expanded(child:Column(
                    children: [
                      IconButton(
                        icon: Icon(_flashModeName=='off'?Icons.flash_off:_flashModeName=='on'?Icons.flash_on:Icons.flash_auto,color:Colors.white),
                        onPressed: _capturing || _screenModeV600 ? null : () {
                          setState((){_flashV693=switch(_flashV693){'auto'=>'on','on'=>'off',_=>'auto'};_flashOff=_flashV693=='off';});
                          _syncFlashMode();
                        },
                      ),
                      FittedBox(fit:BoxFit.scaleDown,child:_UiText(_flashModeName=='off'?'Flaş kapalı':_flashModeName=='on'?'Flaş açık':'Otomatik flaş', style: const TextStyle(color: Colors.white70, fontSize: 11.5))),
                    ],
                  )),
                  GestureDetector(
                    onTap: _capturing || !_ready ? null : () => _capture(),
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _stable && _docFound ? const Color(0xFF34C759) : Colors.white,
                          width: 5,
                        ),
                        color: _capturing || !_ready ? Colors.grey : Colors.white,
                      ),
                      child: _capturing ? const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()) : null,
                    ),
                  ),
                  Expanded(child:Column(
                    children: [
                      IconButton(
                        tooltip: _autoScan?_ui('Manuel çekim'):_ui('Otomatik tarama'),
                        style:IconButton.styleFrom(minimumSize:const Size(56,48),backgroundColor:_autoScan?const Color(0xff08734f):Colors.white24,foregroundColor:Colors.white),
                        icon: Icon(_autoScan ? Icons.autorenew : Icons.sync_disabled, color: Colors.white),
                        onPressed: _capturing || _objectModeV602 ? null : () {
                          setState(() {
                            _autoScan = !_autoScan;
                            _movedRetries=0;_focusRetries=0;_retryAfter=null;
                            _focusRetries = 0; _retryAfter = null;
                            if (_autoScan && _sessionPages.isEmpty) _awaitingNext = false;
                            _hintText = _autoScan ? 'Belge aranıyor...' : 'Belgeyi çerçeveye hizalayın ve çekin.';
                          });
                          _syncAutoCaptureFlag();
                        },
                      ),
                      FittedBox(fit:BoxFit.scaleDown,child:_UiText(_autoScan ? 'Otomatik tarama' : 'Manuel çekim', style: const TextStyle(color: Colors.white70, fontSize: 11.5))),
                    ],
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
    )));
  }
}


@visibleForTesting
Widget scanBatchTestPageV715(List<ScanPageDraft> pages,Future<ScanPageDraft?> Function(ScanPageDraft) edit,{Future<bool> Function(List<ScanPageDraft>)? checkpoint})=>_ScanBatchPage(initialPages:pages,capture:(_)async=>[],gallery:()async=>[],edit:edit,onCheckpointV714:checkpoint);
@visibleForTesting
Widget scanEditTestPageV715(ScanPageDraft page,Future<String?> Function(ScanPageDraft,{int? maxSide}) render)=>_ScanPageEditorScreen(page:page,onDetectCorners:()async=>_fullScanFrame,onRenderCroppedPreview:render);

class _ScanBatchPage extends StatefulWidget {
  final List<ScanPageDraft> initialPages;
  final Future<List<ScanPageDraft>> Function(List<ScanPageDraft>) capture;
  final Future<List<ScanPageDraft>> Function() gallery;
  final Future<ScanPageDraft?> Function(ScanPageDraft) edit;
  final bool idMode;
  final String? initialActionV677;
  final Future<List<ScanPageDraft>> Function(int)? retake;
  final Future<String?> Function(ScanPageDraft)? renderOcrV684;
  final Future<String?> Function(ScanPageDraft)? renderPreviewV693;
  final Future<bool> Function(List<ScanPageDraft>)? onCheckpointV714;
  final VoidCallback? onDiscardV714;
  final bool initialCheckpointV714,restoredV714;
  const _ScanBatchPage({required this.initialPages, required this.capture, required this.gallery, required this.edit,this.idMode=false,this.retake,this.initialActionV677,this.renderOcrV684,this.renderPreviewV693,this.onCheckpointV714,this.onDiscardV714,this.initialCheckpointV714=false,this.restoredV714=false});
  @override
  State<_ScanBatchPage> createState() => _ScanBatchPageState();
}

class _ScanBatchPageState extends State<_ScanBatchPage> {
  late final List<ScanPageDraft> _pages = List.of(widget.initialPages);
  bool _busy = false;
  bool _organize = false;
  int _selected = 0;
  late bool _draftStoredV714=widget.initialCheckpointV714;
  int _draftRevisionV714=0;
  bool _leavingV715=false;
  (int,ScanPageDraft)? _removedV715;
  Timer? _noticeTimerV715;
  bool _removedNoticeV715=false;
  void _removePageV715(int index){
    if(_busy||_pages.length<=1||index<0||index>=_pages.length)return;
    _noticeTimerV715?.cancel();
    setState((){_removedV715=(index,_pages.removeAt(index));_selected=math.min(index,_pages.length-1);_removedNoticeV715=true;});
    _noticeTimerV715=Timer(const Duration(seconds:1),(){if(mounted)setState(()=>_removedNoticeV715=false);});
    unawaited(_checkpointV714());
  }
  void _undoRemoveV715(){
    final removed=_removedV715;
    if(_busy||removed==null||_pages.any((p)=>p.id==removed.$2.id))return;
    _noticeTimerV715?.cancel();
    setState((){final at=math.min(removed.$1,_pages.length);_pages.insert(at,removed.$2);_selected=at;_removedV715=null;_removedNoticeV715=false;});
    unawaited(_checkpointV714());
  }
  void _finishBatchV715(List<ScanPageDraft>? result){
    if(!mounted||_leavingV715||ModalRoute.of(context)?.isCurrent!=true)return;
    _leavingV715=true;
    Navigator.of(context).pop<List<ScanPageDraft>>(result);
  }
  @override void dispose(){_noticeTimerV715?.cancel();super.dispose();}
  Future<void> _checkpointV714()async{
    final fn=widget.onCheckpointV714;if(fn==null)return;
    final revision=++_draftRevisionV714;
    if(mounted)setState(()=>_draftStoredV714=false);
    final saved=await fn(List<ScanPageDraft>.of(_pages));
    if(mounted&&revision==_draftRevisionV714)setState(()=>_draftStoredV714=saved);
  }
  @override void initState(){
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted||_pages.isEmpty||widget.restoredV714)return;
      if(widget.initialActionV677=='Metin OCR')unawaited(_act(()=>_scanTextV675(_pages.first)));
      if(['İmza','Görsel düzenle','Akıllı Sil'].contains(widget.initialActionV677))unawaited(_act(()=>_editPage(0)));
    });
  }
  Future<void> _applyFilterToAllV693(int index)async{
    final render=widget.renderPreviewV693;if(render==null||_pages.length<2)return;
    final source=_pages[index];
    final chosen=<int>{for(var i=0;i<_pages.length;i++)i};
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      title:Text(_v670('Filtre uygulanacak sayfalar','Pages to apply filter','Seiten für Filter')),
      content:SizedBox(width:320,height:math.min(360.0,56.0*(_pages.length+1)),child:ListView(children:[
        CheckboxListTile(value:chosen.length==_pages.length,onChanged:(v)=>update((){chosen.clear();if(v==true)chosen.addAll(List.generate(_pages.length,(i)=>i));}),title:Text(_v670('Tümü','All','Alle'))),
        for(var i=0;i<_pages.length;i++)CheckboxListTile(value:chosen.contains(i),onChanged:(v)=>update((){if(v==true){chosen.add(i);}else{chosen.remove(i);}}),title:Text('${_ui('Sayfa')} ${i+1}')),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:chosen.isEmpty?null:()=>Navigator.pop(ctx,true),child:Text(_v670('Uygula','Apply','Anwenden')))],
    )));
    if(confirmed!=true||!mounted)return;
    final staged=<ScanPageDraft>[];
    for(var i=0;i<_pages.length;i++){
      final old=_pages[i];if(!chosen.contains(i)||i==index){staged.add(old);continue;}
      final d=duplicateScanPageV693(old,old.id);
      d.filter=source.filter;d.brightness=source.brightness;d.contrast=source.contrast;d.sharpenV675=source.sharpenV675;
      final preview=await render(d);if(!mounted)return;
      if(preview==null)throw StateError(_v670('Önizleme oluşturulamadı.','Preview failed.','Vorschau fehlgeschlagen.'));
      d.processedPreviewPath=preview;staged.add(d);
    }
    if(mounted)setState(()=>_pages..clear()..addAll(staged));
  }
  void _movePage(int delta) {
    if (_busy || _pages.isEmpty) return;
    setState(() => _selected = (_selected + delta).clamp(0, _pages.length - 1).toInt());
  }
  Future<void> _editPage(int index) async {
    final updated = await widget.edit(_pages[index]);
    if (mounted && updated != null) setState(() { _pages[index] = updated; _selected=index; });
  }
  Future<void> _retakeIdV667(int index) async {
    final replacement=await widget.retake?.call(index);
    if(mounted&&replacement!=null&&replacement.length==1)setState(()=>_pages[index]=replacement.single);
  }
  Future<void> _scanTextV675(ScanPageDraft page)async{
    const channel=MethodChannel('tospik/saf_picker');
    final full=_validScanQuad(page.corners)&&List.generate(4,(i)=>(page.corners[i]-_fullScanFrame[i]).distance).every((d)=>d<.005);
    final useOriginal=full&&page.rotateDeg==0&&!page.hasRetouchV683&&page.filter=='original'&&page.contrast==1&&page.brightness==0;
    final high=useOriginal?null:await widget.renderOcrV684?.call(page);
    if(!mounted)return;
    String text;
    try{text=await channel.invokeMethod<String>('scanTextV675',{'path':useOriginal?page.sourcePath:high??page.processedPreviewPath??page.sourcePath}).timeout(const Duration(seconds:90))??'';}
    finally{if(high!=null&&high!=page.sourcePath&&high!=page.processedPreviewPath){try{await File(high).delete();}catch(_){}}}
    if(!mounted)return;
    if(text.trim().isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:_UiText('Okunabilir metin yok.')));return;}
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>_ExtractedTextPageV685(text:text,channel:channel)));
  }
  Future<void> _readCodes674(ScanPageDraft page) async{
    const channel=MethodChannel('tospik/saf_picker');
    final values=<String>{};
    for(final path in {if(page.processedPreviewPath!=null)page.processedPreviewPath!,page.sourcePath}){
      try{values.addAll(await channel.invokeListMethod<String>('readScanCodesV674',{'path':path})??[]);}catch(_){if(path==page.sourcePath&&values.isEmpty)rethrow;}
    }
    final codes=values.toList();
    if(!mounted)return;
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:const _UiText('QR ve barkod'),
      content:SizedBox(width:320,child:values.isEmpty?const _UiText('Okunabilir kod bulunamadı.'):ListView.separated(
        shrinkWrap:true,itemCount:values.length,separatorBuilder:(_,__)=>const Divider(),
        itemBuilder:(_,i)=>Row(children:[Expanded(child:SelectableText(codes[i])),IconButton(tooltip:_ui('Kopyala'),onPressed:()=>Clipboard.setData(ClipboardData(text:codes[i])),icon:const Icon(Icons.copy))]),
      )),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('Kapat'))],
    ));
  }
  Widget _pageReview() {
    if (_pages.isEmpty) return const Center(child: _UiText('Yeni sayfa ekleyin.'));
    final index = _selected.clamp(0, _pages.length - 1).toInt();
    final page = _pages[index];
    return Column(children: [
      if(widget.idMode)Padding(padding:const EdgeInsets.only(top:8),child:SegmentedButton<int>(
        segments:const [ButtonSegment(value:0,label:_UiText('Ön yüz')),ButtonSegment(value:1,label:_UiText('Arka yüz'))],
        selected:{index.clamp(0,1).toInt()},onSelectionChanged:_busy||_pages.length<2?null:(v)=>setState(()=>_selected=v.first))),
      Expanded(child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity.abs() > 100) _movePage(velocity < 0 ? 1 : -1);
          },
          child: Center(child: Container(padding:widget.idMode?const EdgeInsets.all(8):EdgeInsets.zero,decoration:widget.idMode?BoxDecoration(border:Border.all(color:Theme.of(context).colorScheme.primary,width:2),borderRadius:BorderRadius.circular(14)):null,child:Image.file(File(page.processedPreviewPath ?? page.sourcePath),
            key: ValueKey(page.processedPreviewPath ?? page.sourcePath),
            fit: BoxFit.contain, cacheWidth: 1300,
            errorBuilder: (_, __, ___) => const _UiText('Sayfa önizlemesi açılamadı.')))),
        ),
      )),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: index > 0 && !_busy ? () => _movePage(-1) : null,
          icon: const Icon(Icons.chevron_left), tooltip: _ui('Önceki sayfa')),
        _UiText('${index + 1} / ${_pages.length}', style: const TextStyle(fontWeight: FontWeight.w600)),
        IconButton(onPressed: index < _pages.length - 1 && !_busy ? () => _movePage(1) : null,
          icon: const Icon(Icons.chevron_right), tooltip: _ui('Sonraki sayfa')),
      ]),
      Wrap(alignment:WrapAlignment.center,crossAxisAlignment:WrapCrossAlignment.center,children:[
        TextButton.icon(key:const ValueKey('scan-edit-v715'),onPressed: _busy ? null : () => _act(() => _editPage(index)),
          icon: const Icon(Icons.tune), label: const _UiText('Sayfayı düzenle')),
        if(_pages.length>1&&widget.renderPreviewV693!=null)TextButton.icon(onPressed:_busy?null:()=>_act(()=>_applyFilterToAllV693(index)),icon:const Icon(Icons.playlist_add_check),label:Text(_v670('Toplu uygula','Batch','Stapel'))),
        if(!widget.idMode)TextButton.icon(key:const ValueKey('scan-duplicate-v715'),label:Text(_v670('Çoğalt','Duplicate','Duplizieren')),onPressed:_busy?null:(){setState((){_pages.insert(index+1,duplicateScanPageV693(page,'${DateTime.now().microsecondsSinceEpoch}-copy'));_selected=index+1;});unawaited(_checkpointV714());},icon:const Icon(Icons.control_point_duplicate)),
        if(!widget.idMode)TextButton.icon(key:const ValueKey('scan-delete-v715'),label:Text(_v670('Sil','Delete','Löschen')),onPressed:_busy||_pages.length<=1?null:()=>_removePageV715(index),icon:const Icon(Icons.delete_outline)),
      ]),
      if(widget.idMode)_IdQualityV675(key:ValueKey(page.processedPreviewPath??page.sourcePath),path:page.processedPreviewPath??page.sourcePath),
      if(widget.idMode&&page.softFocus)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Text(_v670('Netlik düşük olabilir. Yeniden çekebilirsiniz.','Focus may be poor. You can retake this side.','Die Schärfe könnte zu gering sein. Erneut aufnehmen.'),style:TextStyle(color:Theme.of(context).colorScheme.error))),
      if(widget.idMode&&widget.retake!=null)TextButton.icon(
        onPressed:_busy?null:()=>_act(()=>_retakeIdV667(index)),icon:const Icon(Icons.camera_alt_outlined),label:const _UiText('Bu yüzü yeniden çek')),
    ]);
  }
  bool _confirmingClose = false;
  Future<void> _confirmDiscard() async {
    if (_busy || _confirmingClose || _leavingV715 || ModalRoute.of(context)?.isCurrent!=true) return;
    if (_pages.isEmpty) { _finishBatchV715(null); return; }
    _confirmingClose = true;
    final discard = await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const _UiText('Taramayı bırak?'),
      content:_UiText('${_pages.length} kaydedilmemiş sayfa silinecek.'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('Devam et')),
        TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Taramayı bırak')),
      ],
    ));
    _confirmingClose = false;
    if(mounted && discard == true && ModalRoute.of(context)?.isCurrent==true) {widget.onDiscardV714?.call();_finishBatchV715(null);}
  }
  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try { await action(); if(mounted)await _checkpointV714(); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _UiText('Sayfa hatası: $e'))); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    return PopScope<List<ScanPageDraft>>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) { if(!didPop) _confirmDiscard(); },
      child: Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _busy ? null : _confirmDiscard),
        title: _UiText('Tarama • ${_pages.length} sayfa'),
        actions: [IconButton(key:const ValueKey('scan-undo-delete-v715'),tooltip:_v670('Geri al','Undo','Rückgängig'),icon:const Icon(Icons.undo),onPressed:_busy||_removedV715==null?null:_undoRemoveV715),IconButton(
          key:const ValueKey('scan-organize-v715'),onPressed: _busy ? null : () => setState(() => _organize = !_organize),
          icon: Icon(_organize ? Icons.description_outlined : Icons.format_list_numbered),
          tooltip: _ui(_organize ? 'Sayfa önizlemesi' : 'Sayfaları sırala ve sil'),
        )]),
      body: Column(children: [
        if(widget.onCheckpointV714!=null&&_draftStoredV714)Padding(padding:const EdgeInsets.fromLTRB(12,4,12,2),child:Text(_v670('Tarama taslağı cihazda saklandı','Scan draft stored on device','Scanentwurf lokal gespeichert'),style:Theme.of(context).textTheme.labelSmall)),
        if(_removedNoticeV715)Padding(key:const ValueKey('scan-delete-notice-v715'),padding:const EdgeInsets.symmetric(horizontal:12),child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[Text(_v670('Sayfa silindi','Page removed','Seite entfernt')),TextButton(onPressed:_busy?null:_undoRemoveV715,child:Text(_v670('Geri al','Undo','Rückgängig')))])),
        if (_organize)
          const Padding(padding: EdgeInsets.all(14), child: _UiText('Sayfaları sürükleyerek sırala.')),
        Expanded(child: !_organize ? _pageReview() : ReorderableListView.builder(
          itemCount: _pages.length,
          buildDefaultDragHandles: false,
          onReorder: (oldIndex, newIndex) {
            if (_busy) return;
            setState(() { if (newIndex > oldIndex) newIndex--; _pages.insert(newIndex, _pages.removeAt(oldIndex)); _selected = newIndex; });unawaited(_checkpointV714());
          },
          itemBuilder: (_, i) {
            final page = _pages[i];
            return Card(key: ValueKey(page.id), margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: ListTile(
                leading: Image.file(File(page.processedPreviewPath ?? page.sourcePath), width: 52, height: 66, fit: BoxFit.contain, cacheWidth: 200, errorBuilder: (_, __, ___) => const Icon(Icons.description)),
                title: _UiText('Sayfa ${i+1}'),
                subtitle: TextButton(key:ValueKey('scan-edit-list-v715-${page.id}'),onPressed: _busy ? null : () => _act(() => _editPage(i)),
                  child: const _UiText('Düzenle / yeniden kırp')),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(onPressed: _busy||_pages.length<=1 ? null : ()=>_removePageV715(i), icon: const Icon(Icons.delete_outline), tooltip: _ui('Sil')),
                  if (!_busy) ReorderableDragStartListener(index: i, child: const Icon(Icons.drag_handle)),
                ]),
              ));
          },
        )),
        SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _busy || (widget.idMode&&_pages.length>=2) ? null : () => _act(() async {
              final pages = await widget.capture(List<ScanPageDraft>.of(_pages));
              if (mounted) setState(() => _pages.addAll(pages));
            }), icon: const Icon(Icons.add_a_photo), label: const _UiText('Taramaya devam'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: _busy || (widget.idMode&&_pages.length>=2) ? null : () => _act(() async {
              final pages = await widget.gallery();
              if (!mounted)return;
              if(widget.idMode&&_pages.length+pages.length>2){
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:_UiText('Kimlik için en fazla iki görsel seçin.')));
                return;
              }
              setState(() => _pages.addAll(pages));
            }), icon: const Icon(Icons.photo_library), label: const _UiText('Galeri'))),
          ]),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton.icon(key:const ValueKey('scan-save-v715'),onPressed: _busy || _pages.isEmpty || (widget.idMode&&_pages.length!=2) ? null : () => _finishBatchV715(List<ScanPageDraft>.of(_pages)), icon: const Icon(Icons.picture_as_pdf), label: widget.initialActionV677=='Word'?Text(_v670('Word düzenleyiciyi aç','Open Word editor','Word-Editor öffnen')):widget.initialActionV677=='Excel'?Text(_v670('Excel düzenleyiciyi aç','Open Excel editor','Excel-Editor öffnen')):widget.initialActionV677=='PowerPoint'?Text(_v670('PowerPoint düzenleyiciyi aç','Open PowerPoint editor','PowerPoint-Editor öffnen')):_UiText('${_pages.length} sayfayı kaydet'))),
        ]))),
      ]),
    ));
  }
}

class _ScanSaveConfig {
  final String docName;
  final String format;
  bool get saveAsPdf=>format=='PDF';
  final String quality,idLayout;
  const _ScanSaveConfig(this.docName, this.format,this.quality,this.idLayout);
}

class _ScanFormatIconV667 extends StatelessWidget {
  final String format;
  const _ScanFormatIconV667({required this.format});
  @override Widget build(BuildContext context) {
    final color=format=='PDF'?const Color(0xffbe3745):format=='JPG'?const Color(0xff2977bb):const Color(0xff217e69);
    return Container(width:40,height:48,
      decoration:BoxDecoration(
        borderRadius:BorderRadius.circular(7),
        gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color.lerp(color,Colors.white,.38)!,color,Color.lerp(color,Colors.black,.22)!]),
        boxShadow:const [BoxShadow(color:Colors.black26,offset:Offset(2,3),blurRadius:4)]),
      child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Icon(format=='PDF'?Icons.description_outlined:Icons.image_outlined,color:Colors.white,size:21),
        Text(format,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w900)),
      ]));
  }
}

class _ScanSaveDialog extends StatefulWidget {
  final String defaultName;
  final int pageCount;
  final String initialFormat;
  final AppStrings strings;
  final String? profile;
  final String initialQuality;
  final String? portraitPath;
  const _ScanSaveDialog({required this.defaultName, required this.pageCount,this.initialFormat='PDF',required this.strings,this.profile,this.initialQuality='balanced',this.portraitPath});

  @override
  State<_ScanSaveDialog> createState() => _ScanSaveDialogState();
}

class _ScanSaveDialogState extends State<_ScanSaveDialog> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.defaultName);
  late String _format=widget.initialFormat;
  late String _quality=widget.initialQuality;
  late String _layout=widget.profile=='Vesikalık'?'portrait35x45':widget.profile=='Pasaport'?'passportSingle':'vertical';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: _UiText('${widget.pageCount} ${widget.strings.get('pages_ready')}'),
      scrollable:true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _ctrl, decoration: InputDecoration(labelText: widget.strings.get('doc_name'), border: const OutlineInputBorder())),
          const SizedBox(height: 10),
          for(final format in ['PDF','JPG','PNG'])
            Card(
              margin:const EdgeInsets.only(bottom:6),
              color:_format==format?Theme.of(context).colorScheme.primaryContainer:null,
              child:ListTile(
                key:ValueKey('scan-format-$format'),
                leading:_ScanFormatIconV667(format:format),
                title:Text(format,style:const TextStyle(fontWeight:FontWeight.w700)),
                subtitle:_UiText(format=='PDF'?'PDF belgesi':format=='JPG'?'JPEG görseli':'PNG görseli'),
                selected:_format==format,
                trailing:Icon(_format==format?Icons.check_circle:Icons.radio_button_unchecked),
                onTap:()=>setState(()=>_format=format),
              ),
            ),
          const SizedBox(height:8),
          _UiText(widget.strings.get(_format=='PDF'?'save_pdf_note':'save_image_note')),
          const SizedBox(height:12),
          const Align(alignment:Alignment.centerLeft,child:_UiText('Çıktı kalitesi')),
          Wrap(spacing:6,children:[for(final entry in const {'small':'Küçük dosya','balanced':'Dengeli','high':'Yüksek kalite'}.entries)ChoiceChip(label:_UiText(entry.value),selected:_quality==entry.key,onSelected:(_)=>setState(()=>_quality=entry.key))]),
          if(widget.pageCount==1&&widget.portraitPath!=null&&_format=='PDF')...[
            SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(_v670('Vesikalık baskı • A4','Portrait print • A4','Passbild-Druck • A4')),subtitle:Text(_v670('6 adet, 35 × 45 mm. Resmî uygunluk kontrolü değildir.','6 prints, 35 × 45 mm. Not official compliance validation.','6 Bilder, 35 × 45 mm. Keine amtliche Prüfung.')),value:_layout=='portrait35x45',onChanged:(v)=>setState(()=>_layout=v?'portrait35x45':'separate')),
            if(_layout=='portrait35x45')Center(child:SizedBox(width:105,height:135,child:Image.file(File(widget.portraitPath!),fit:BoxFit.cover))),
            SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(_v670('Pasaport tek sayfa • A4','Single passport page • A4','Einzelne Passseite • A4')),subtitle:Text(_v670('125 × 88 mm nominal','125 × 88 mm nominal','125 × 88 mm Nennmaß')),value:_layout=='passportSingle',onChanged:(v)=>setState(()=>_layout=v?'passportSingle':'separate')),
          ],
          if(_cardProfileV677(widget.profile)&&widget.pageCount==2&&_format=='PDF')... [
            const Divider(),const _UiText('Kimlik yerleşimi'),
            Row(children:[for(final e in const {'vertical':'A4 • Alt alta','horizontal':'A4 • Yan yana','separate':'Ayrı sayfalar'}.entries)Expanded(child:Padding(padding:const EdgeInsets.all(3),child:InkWell(onTap:()=>setState(()=>_layout=e.key),borderRadius:BorderRadius.circular(12),child:Container(padding:const EdgeInsets.all(6),decoration:BoxDecoration(color:_layout==e.key?Theme.of(context).colorScheme.primaryContainer:Theme.of(context).colorScheme.surfaceContainerLow,borderRadius:BorderRadius.circular(12),border:Border.all(color:_layout==e.key?Theme.of(context).colorScheme.primary:Theme.of(context).colorScheme.outlineVariant)),child:Column(children:[Icon(e.key=='vertical'?Icons.view_agenda_outlined:e.key=='horizontal'?Icons.view_column_outlined:Icons.copy_outlined),const SizedBox(height:4),_UiText(e.value,textAlign:TextAlign.center,style:const TextStyle(fontSize:11))])))))]),
            RadioListTile<String>(contentPadding:EdgeInsets.zero,title:Text(_v670('Pasaport • 125 × 88 mm (nominal)','Passport • 125 × 88 mm (nominal)','Reisepass • 125 × 88 mm (Nennmaß)')),value:'passport',groupValue:_layout,onChanged:(v)=>setState(()=>_layout=v!)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: _UiText(widget.strings.get('cancel'))),
        TextButton(
          onPressed: () {
            final name = _ctrl.text.trim();
            Navigator.pop(context, _ScanSaveConfig(name.isEmpty ? widget.defaultName : name, _format,_quality,_format=='PDF'&&((_cardProfileV677(widget.profile)&&widget.pageCount==2)||(widget.pageCount==1&&['portrait35x45','passportSingle'].contains(_layout)))?_layout:'separate'));
          },
          child: _UiText(widget.strings.get('save'),style:const TextStyle(fontWeight:FontWeight.bold)),
        ),
      ],
    );
  }
}

class _ScanDocumentDetailPage extends StatefulWidget {
  final ProcessedItem item;
  final MethodChannel channel;
  final VoidCallback onOpenFile;
  final VoidCallback onShareFile;
  final VoidCallback onSaveFile;
  final VoidCallback onAddPageFromCamera;
  final void Function(String newPath, String newName)? onRenamed;

  const _ScanDocumentDetailPage({
    required this.item,
    required this.channel,
    required this.onOpenFile,
    required this.onShareFile,
    required this.onSaveFile,
    required this.onAddPageFromCamera,
    this.onRenamed,
  });

  @override
  State<_ScanDocumentDetailPage> createState() => _ScanDocumentDetailPageState();
}

class _ScanDocumentDetailPageState extends State<_ScanDocumentDetailPage> {
  late String _docName;
  late String _docPath;

  @override
  void initState() {
    super.initState();
    _docName = widget.item.name.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '');
    _docPath = widget.item.path;
  }

  Future<void> _rename() async {
    final ctrl = TextEditingController(text: _docName);
    final next = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const _UiText('Yeniden adlandır'),
        content: TextField(controller: ctrl, decoration: InputDecoration(labelText: _ui('Belge adı'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const _UiText('İptal')),
          TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const _UiText('Tamam')),
        ],
      ),
    );
    ctrl.dispose();
    if (next == null || next.isEmpty) return;
    final file = File(_docPath);
    if (!await file.exists()) return;
    if (next.contains('/') || next.contains('\\') || next == '.' || next == '..') {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: _UiText('Geçersiz belge adı.')));
      return;
    }
    final cleanPdf = next.toLowerCase().endsWith('.pdf') ? next : '$next.pdf';
    final target = '${file.parent.path}/$cleanPdf';
    if (target == _docPath) return;
    if (await File(target).exists()) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: _UiText('Bu ad zaten kullanılıyor.')));
      return;
    }
    final renamed = await file.rename(target);
    if (!mounted) return;
    setState(() {
      _docPath = renamed.path;
      _docName = next;
    });
    widget.onRenamed?.call(renamed.path, cleanPdf);
  }

  Future<void> _ocr() async {
    final res = await widget.channel.invokeMapMethod<String, dynamic>('ocrPdfExtract', {'cachedPath': _docPath, 'sourceName': '$_docName.pdf'});
    if (!mounted) return;
    final text = (res?['text'] as String?) ?? '';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _UiText('Image to Text (OCR)', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ConstrainedBox(constraints: const BoxConstraints(maxHeight: 360), child: SingleChildScrollView(child: SelectableText(text.isEmpty ? _ui('Metin bulunamadı.') : text))),
              const SizedBox(height: 12),
              FilledButton(onPressed: () { Clipboard.setData(ClipboardData(text: text)); Navigator.pop(ctx); }, child: const _UiText('Metni Kopyala')),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final previews = widget.item.pagePreviewPaths;
    return Scaffold(
      appBar: AppBar(title: Text(_docName)),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF12695E),
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.pop(context);
          widget.onAddPageFromCamera();
        },
        tooltip: _ui('Yeni tarama'),
        child: const Icon(Icons.document_scanner),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < (previews.isEmpty ? 1 : previews.length); i++)
                SizedBox(
                  width: 128,
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _FullScreenPageViewer(path: previews.isNotEmpty ? previews[i] : null, pdfPath: _docPath))),
                        child: Container(
                          height: 170,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300), color: Colors.white),
                          clipBehavior: Clip.antiAlias,
                          child: previews.isNotEmpty
                              ? Image.file(File(previews[i]), fit: BoxFit.cover, cacheWidth: 320)
                              : const Center(child: Icon(Icons.picture_as_pdf, size: 44, color: Color(0xFFE53935))),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _UiText('Sayfa ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w500)),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert),
                        onSelected: (v) {
                          if (v == 'open') widget.onOpenFile();
                          if (v == 'share') widget.onShareFile();
                          if (v == 'save') widget.onSaveFile();
                          if (v == 'ocr') _ocr();
                          if (v == 'rename') _rename();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'open', child: _UiText('PDF aç')),
                          PopupMenuItem(value: 'share', child: _UiText('Paylaş')),
                          PopupMenuItem(value: 'save', child: _UiText('Kaydet')),
                          PopupMenuItem(value: 'ocr', child: _UiText('Image to Text')),
                          PopupMenuItem(value: 'rename', child: _UiText('Yeniden adla')),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FullScreenPageViewer extends StatelessWidget {
  final String? path;
  final String pdfPath;

  const _FullScreenPageViewer({this.path, required this.pdfPath});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF8E8E93),
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0),
      body: Center(
        child: path != null
            ? InteractiveViewer(child: Image.file(File(path!), fit: BoxFit.contain))
            : const Icon(Icons.picture_as_pdf, size: 96, color: Colors.white),
      ),
    );
  }
}

class _SignaturePadDialog extends StatefulWidget {
  const _SignaturePadDialog();

  @override
  State<_SignaturePadDialog> createState() => _SignaturePadDialogState();
}

class _SignaturePadDialogState extends State<_SignaturePadDialog> {
  final List<List<Offset>> _strokes = [];
  final List<List<Offset>> _redoStrokesV705=[];
  Color ink=const Color(0xFF102A43);double width=3.5;

  Future<void> _exportPng() async {
    if (_strokes.isEmpty) {
      Navigator.pop(context);
      return;
    }
    final points = _strokes.expand((s) => s).toList();
    if (points.isEmpty) return;
    final minX = points.map((p) => p.dx).reduce(math.min);
    final maxX = points.map((p) => p.dx).reduce(math.max);
    final minY = points.map((p) => p.dy).reduce(math.min);
    final maxY = points.map((p) => p.dy).reduce(math.max);
    final scale = 600.0 / math.max(maxX-minX+16, maxY-minY+16);
    final w = ((maxX-minX+16)*scale).ceil();
    final h = ((maxY-minY+16)*scale).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(scale)..translate(8-minX,8-minY);
    _SignaturePainter(_strokes,ink:ink,width:width).paint(canvas, Size(w.toDouble(),h.toDouble()));
    final picture = recorder.endRecording();
    final img = await picture.toImage(w,h);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose(); picture.dispose();
    if (!mounted) return;
    Navigator.pop(context, byteData?.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      insetPadding:const EdgeInsets.symmetric(horizontal:12,vertical:24),
      title: const _UiText('İmza Çiz'),
      content: Column(mainAxisSize:MainAxisSize.min,children:[Wrap(spacing:8,children:[for(final color in [const Color(0xFF102A43),Colors.black,Colors.blue.shade800,Colors.red.shade800])InkWell(onTap:()=>setState(()=>ink=color),child:CircleAvatar(radius:15,backgroundColor:color,child:ink==color?const Icon(Icons.check,color:Colors.white):null))]),Slider(value:width,min:1.5,max:7,onChanged:(v)=>setState(()=>width=v)),SizedBox(
        width: 340,
        height: math.min(340.0,MediaQuery.sizeOf(context).height*.38),
        child: Container(
          decoration: BoxDecoration(color: const Color(0xFFFDFEFE), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade400)),
          child: GestureDetector(
            onTapUp:(d)=>setState((){_redoStrokesV705.clear();_strokes.add([d.localPosition]);}),
            onPanStart: (d) => setState((){_redoStrokesV705.clear();_strokes.add([d.localPosition]);}),
            onPanUpdate: (d) => setState(() => _strokes.last.add(d.localPosition)),
            child: CustomPaint(painter: _SignaturePainter(_strokes,ink:ink,width:width), size: Size.infinite),
          ),
        ),
      )]),
      actions: [
        TextButton(onPressed: _strokes.isEmpty ? null : () => setState(() => _redoStrokesV705.add(_strokes.removeLast())), child: const _UiText('Geri al')),
        TextButton(onPressed:_redoStrokesV705.isEmpty?null:()=>setState(()=>_strokes.add(_redoStrokesV705.removeLast())),child:Text(_v670('Yinele','Redo','Wiederholen'))),
        TextButton(onPressed: () => setState((){_strokes.clear();_redoStrokesV705.clear();}), child: const _UiText('Temizle')),
        TextButton(onPressed: () => Navigator.pop(context), child: const _UiText('İptal')),
        FilledButton(onPressed: _strokes.isEmpty ? null : _exportPng, child: const _UiText('Ekle')),
      ],
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  final Color ink;final double width;
  const _SignaturePainter(this.strokes,{this.ink=const Color(0xFF102A43),this.width=3.5});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ink..strokeWidth = width..strokeCap = StrokeCap.round..style = PaintingStyle.stroke;
    for (final s in strokes) {
      if (s.isEmpty) continue;
      if (s.length == 1) {
        canvas.drawCircle(s.first, 2.0, paint..style = PaintingStyle.fill);
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final p = Path()..moveTo(s.first.dx, s.first.dy);
      for (var i = 1; i < s.length; i++) {
        final mid=Offset.lerp(s[i-1],s[i],.5)!;
        p.quadraticBezierTo(s[i-1].dx,s[i-1].dy,mid.dx,mid.dy);
      }
      p.lineTo(s.last.dx,s.last.dy);
      canvas.drawPath(p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}

class _ConfettiPainter extends CustomPainter {
  final double progress;
  final List<_ConfettiParticle> particles;

  const _ConfettiPainter({required this.progress, required this.particles});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width / 2, size.height * 0.34);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    final gravity = progress * progress * 140;

    for (final p in particles) {
      final dist = p.speed * Curves.easeOut.transform(progress);
      final dx = center.dx + math.cos(p.angle) * dist;
      final dy = center.dy + math.sin(p.angle) * dist + gravity;
      final paint = Paint()..color = p.color.withValues(alpha: opacity)..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(progress * p.spin);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6), const Radius.circular(2)), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}

class _SupportFormPage extends StatefulWidget {
  final MethodChannel channel;
  final String defaultName;
  final String defaultEmail;

  const _SupportFormPage({required this.channel, required this.defaultName, required this.defaultEmail});

  @override
  State<_SupportFormPage> createState() => _SupportFormPageState();
}

class _SupportFormPageState extends State<_SupportFormPage> {
  late final TextEditingController _nameCtrl = TextEditingController(text: widget.defaultName);
  late final TextEditingController _emailCtrl = TextEditingController(text: widget.defaultEmail);
  final TextEditingController _msgCtrl = TextEditingController();
  String _topic = 'Genel bilgi / İletişim';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendSupportMail() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final msg = _msgCtrl.text.trim();
    if (msg.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: _UiText('Lütfen mesaj alanını doldurun.')));
      return;
    }

    final subject = 'Tospik PDF - $_topic';
    final body = 'İsim: $name\nE-posta: $email\nKonu: $_topic\n\n$msg';

    try {
      await widget.channel.invokeMethod<void>('openMailTo', {'to': 'mazlovgs@gmail.com', 'subject': subject, 'body': body});
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: 'Alıcı: mazlovgs@gmail.com\nKonu: $subject\n\n$body'));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: _UiText('E-posta bilgileri mazlovgs@gmail.com için panoya kopyalandı.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final topics = const ['Genel bilgi / İletişim', 'Bize özellik tavsiye et', 'Problem bildir'];
    return Scaffold(
      appBar: AppBar(title: const _UiText('Yardım / İletişim')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: _ui('İsim'), border: OutlineInputBorder())),
          const SizedBox(height: 14),
          TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: _ui('E-posta'), border: OutlineInputBorder())),
          const SizedBox(height: 20),
          const _UiText('BİR KONU SEÇ...', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          const SizedBox(height: 6),
          for (final t in topics)
            RadioListTile<String>(contentPadding: EdgeInsets.zero, activeColor: const Color(0xFF12695E), title: _UiText(t), value: t, groupValue: _topic, onChanged: (v) { if (v != null) setState(() => _topic = v); }),
          const SizedBox(height: 10),
          TextField(controller: _msgCtrl, maxLines: 5, decoration: InputDecoration(labelText: _ui('Mesaj'), alignLabelWithHint: true, border: OutlineInputBorder())),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, height: 50, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF12695E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), onPressed: _sendSupportMail, child: const _UiText('Gönder', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)))),
        ],
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  final String text;
  const _SettingsSectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: _UiText(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary)));
  }
}

const String _tospikPrivacyText = '''
Tospik PDF — Gizlilik bilgisi (geliştirme sürümü)

Belgeler, taramalar ve üretilen dosyalar cihazınızda işlenir ve Tospik'in özel depolama alanında saklanır. Sistem dosya seçicisiyle bir belge seçtiğinizde uygulama işlem için bir yerel kopya oluşturabilir. Paylaşım ve dışa aktarma işlemleri kullanıcı tarafından başlatılır.

Bu geliştirme sürümünde Google Mobile Ads test reklamları ve Google UMP reklam izinleri kullanılır. Reklam SDK’sı ağ bağlantısı, cihaz/reklam tanımlayıcıları, reklam etkileşimi ve tanılama bilgilerini Google’a işleyebilir; Tospik belge içeriğini reklam SDK’sına göndermez. Reklam izinlerini Ayarlar > Gizlilik > Reklam gizlilik tercihleri bölümünde yönetebilirsiniz. Google Play mağaza bağlantısı ve ürün sorgulama isteğe bağlıdır. Hesap hizmeti yapılandırılırsa e-posta, profil adı ve kimlik doğrulama verileri Firebase tarafından işlenir; cihazdaki oturum şifreli saklanır. Üyelik doğrulaması yapılandırılırsa Google Play satın alma belirteci ve hesap kimliği Tospik sunucusuna iletilir. Profil fotoğrafının cihazdan seçilen kopyası cihazda kalır. Doğrudan Tospik bulut eşitlemesi henüz etkin değildir. Android sistem dosya sağlayıcıları, kendi hizmet koşullarına tabi olabilir. Destek e-postası yalnızca sizin gönderim işleminizle iletilir.

Önbelleği temizleme kaydedilmiş belgeleri silmez; geçici ve kaydedilmemiş çalışmaları kaldırır. Belgeleri çöp kutusundan kalıcı olarak silebilirsiniz.

İletişim: mazlovgs@gmail.com
Mağazaya sunulmadan önce nihai gizlilik politikası ve veri beyanı güncellenecektir.
''';

const String _tospikTermsText = '''
Tospik PDF — Kullanım bilgisi (geliştirme sürümü)

Tospik PDF belge tarama, PDF düzenleme ve dosya dönüştürme araçları sunar. Bu sürümde mevcut araçlar ücretsizdir. Önemli belgelerinizin asıl kopyasını koruyun; karmaşık dönüştürmelerin sonucunu kontrol edin.
İletişim: mazlovgs@gmail.com
Mağaza yayını öncesinde nihai kullanım şartları hazırlanacaktır.
''';

// The reader loads one rendered page at a time; it never rewrites the PDF.
class _PdfReaderPage extends StatefulWidget {
  final String path;
  final String name;
  final MethodChannel channel;
  final VoidCallback onShare;
  final VoidCallback onSave;
  final VoidCallback? onEdit;
  const _PdfReaderPage({super.key,required this.path, required this.name, required this.channel,
    required this.onShare, required this.onSave,this.onEdit});

  @override
  State<_PdfReaderPage> createState() => _PdfReaderPageState();
}

class _PdfReaderPageState extends State<_PdfReaderPage> {
  int _count = 0;
  int _index = 0;
  bool _loading = true;
  bool _searching = false;
  String? _error;
  Future<Uint8List?>? _page;
  final Map<String,Future<Uint8List?>> _readerCacheV597={};
  int _readerGeneration=0;
  final TransformationController _zoom = TransformationController();
  List<int> _matches = [];
  String? _searchStatus;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    try {
      final count = await widget.channel.invokeMethod<int>('pdfReaderInfo', {'path': widget.path});
      if (!mounted) return;
      if (count == null || count < 1) throw StateError('PDF sayfası bulunamadı.');
      setState(() {
        _count = count; _loading = false; _error = null;
        _page = _loadPage(0);
        _prefetchReaderV597(0);
      });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _error = 'PDF açılamadı. Belge parolalı veya hasarlı olabilir.\n$e'; });
    }
  }

  Future<Uint8List?> _loadPage(int index, {int maxSide = 2000}) {
    final key='$index/$maxSide';
    final prior=_readerCacheV597.remove(key);
    if(prior!=null){_readerCacheV597[key]=prior;return prior;}
    late final Future<Uint8List?> request;
    request=widget.channel.invokeMethod<Uint8List>('pdfReaderPage', {
      'path':widget.path,'page':index,'maxSide':maxSide,
    }).then((data){
      if(data==null&&identical(_readerCacheV597[key],request))_readerCacheV597.remove(key);
      return data;
    },onError:(Object error,StackTrace stack){
      if(identical(_readerCacheV597[key],request))_readerCacheV597.remove(key);
      Error.throwWithStackTrace(error,stack);
    });
    _readerCacheV597[key]=request;
    // Keep at most five large pages and eighteen small thumbnails.
    final full=maxSide>=1000;
    final same=_readerCacheV597.keys.where((k)=>(int.parse(k.split('/').last)>=1000)==full).toList();
    while(same.length>(full?5:18)){_readerCacheV597.remove(same.removeAt(0));}
    return request;
  }

  Future<void> _prefetchReaderV597(int index) async {
    final generation=++_readerGeneration;
    try {
      await _loadPage(index);
      if(!mounted||generation!=_readerGeneration)return;
      if(index+1<_count)await _loadPage(index+1);
      if(!mounted||generation!=_readerGeneration)return;
      if(index>0)await _loadPage(index-1);
    }catch(_){ /* a prefetch error never replaces the visible page */ }
  }

  void _go(int index) {
    if (index < 0 || index >= _count || index == _index) return;
    _zoom.value = Matrix4.identity();
    setState(() { _index = index; _page = _loadPage(index); });
    _prefetchReaderV597(index);
  }

  Future<void> _jump() async {
    final ctrl = TextEditingController(text: '${_index + 1}');
    final next = await showDialog<int>(context: context, builder: (ctx) => AlertDialog(
      title: _UiText('Sayfaya git (1–$_count)'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, autofocus: true,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const _UiText('İptal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)), child: const _UiText('Git'))],
    ));
    ctrl.dispose();
    if (next != null && mounted) {
      if (next < 1 || next > _count) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: _UiText('Geçerli bir sayfa numarası yazın.')));
      } else {
        _go(next - 1);
      }
    }
  }

  Future<void> _search() async {
    final ctrl = TextEditingController();
    final query = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      title: const _UiText('PDF içinde ara'),
      content: TextField(controller: ctrl, autofocus: true, decoration: InputDecoration(hintText: _ui('Sözcük veya cümle')),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim())),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const _UiText('İptal')),
        FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const _UiText('Ara'))],
    ));
    ctrl.dispose();
    if (!mounted || query == null || query.isEmpty) return;
    setState(() { _searching = true; _searchStatus = null; _matches = []; });
    try {
      final matches = await widget.channel.invokeListMethod<int>('pdfReaderSearch', {
        'path': widget.path, 'query': query,
      }) ?? [];
      if (!mounted) return;
      setState(() {
        _matches = matches;
        _searchStatus = matches.isEmpty
          ? 'Sonuç bulunamadı. Görsel sayfalarda önce OCR gerekir.'
          : '${matches.length} eşleşen sayfa';
      });
      if (matches.isNotEmpty) _go(matches.first);
    } catch (e) {
      if (mounted) setState(() => _searchStatus = 'Arama yapılamadı: $e');
    } finally { if (mounted) setState(() => _searching = false); }
  }

  Future<void> _thumbnails() async {
    final selected = await showModalBottomSheet<int>(
      context: context, isScrollControlled: true,
      builder: (ctx) => SafeArea(child: SizedBox(
        height: MediaQuery.sizeOf(ctx).height * .72,
        child: Column(children: [
          const Padding(padding: EdgeInsets.all(14), child: _UiText('Sayfalar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          Expanded(child: GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, childAspectRatio: .68, crossAxisSpacing: 8, mainAxisSpacing: 8),
            itemCount: _count,
            itemBuilder: (_, i) => InkWell(
              key: ValueKey(i),
              onTap: () => Navigator.pop(ctx, i),
              child: _ReaderThumbnail(index: i, selected: _index == i, load: () => _loadPage(i, maxSide: 300)),
            ),
          )),
        ]),
      )),
    );
    if (selected != null && mounted) _go(selected);
  }

  @override
  void dispose() { _readerGeneration++;_readerCacheV597.clear();_zoom.dispose(); super.dispose(); }

  Future<void> _verifySignatureV682() async {
    if(_searching)return;
    setState(()=>_searching=true);
    try{
      final rows=await widget.channel.invokeListMethod<dynamic>('verifySignatureV682',{'path':widget.path})??[];
      if(!mounted)return;
      String yes(bool ok)=>ok?_v670('Evet','Yes','Ja'):_v670('Hayır','No','Nein');
      await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
        title:Text(_v670('Dijital imza doğrulama','Digital signature verification','Digitale Signaturprüfung')),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          if(rows.isEmpty)Text(_v670('Dijital imza bulunamadı.','No digital signature found.','Keine digitale Signatur gefunden.')),
          for(final raw in rows.whereType<Map>())...[
            Text(raw['subject']?.toString()??raw['type']?.toString()??'',style:const TextStyle(fontWeight:FontWeight.bold)),
            Text(_v670('Kriptografik bütünlük','Cryptographic integrity','Kryptografische Integrität')+': '+yes(raw['integrity']==true)),
            Text(_v670('Dosyanın tamamını kapsıyor','Covers entire file','Deckt gesamte Datei ab')+': '+yes(raw['coversFile']==true)),
            Text(_v670('Sertifika tarih aralığı geçerli','Certificate dates valid','Zertifikatszeitraum gültig')+': '+yes(raw['certificateCurrent']==true)),
            const Divider(),
          ],
          Text(_v670('Sertifika güveni, iptal ve nitelikli imza statüsü kontrol edilmedi.','Trust, revocation and qualified signature status were not checked.','Vertrauen, Widerruf und qualifizierter Signaturstatus wurden nicht geprüft.')),
        ])),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('Tamam'))]));
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('İmza doğrulanamadı.','Signature verification unavailable.','Signaturprüfung nicht verfügbar.'))));}
    finally{if(mounted)setState(()=>_searching=false);}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.name, overflow: TextOverflow.ellipsis), actions: [
        IconButton(tooltip: _ui('Metin ara'), onPressed: _count > 0 && !_searching ? _search : null, icon: const Icon(Icons.search)),
        if(widget.onEdit!=null)IconButton(tooltip:_ui('Metin Düzenle'),icon:const Icon(Icons.edit_outlined),onPressed:_count>0&&!_searching?(){Navigator.pop(context);widget.onEdit!();}:null),
        PopupMenuButton<String>(onSelected: (a) {
          if (a == 'share') widget.onShare();
          if (a == 'save') widget.onSave();
          if (a == 'verify_signature') _verifySignatureV682();
        }, itemBuilder: (_) => [
          PopupMenuItem(value: 'save', child: _UiText('Cihaza kaydet')),
          PopupMenuItem(value: 'share', child: _UiText('Paylaş')),
          PopupMenuItem(value:'verify_signature',enabled:!_searching,child:Text(_v670('Dijital imzayı doğrula','Verify digital signature','Digitale Signatur prüfen'))),
        ]),
      ]),
      body: Column(children: [
        if (_searching) const LinearProgressIndicator(),
        if (_searchStatus != null) Padding(padding: const EdgeInsets.all(8), child: Column(children: [
          Row(children: [
            Expanded(child: _UiText(_searchStatus!)),
            IconButton(tooltip: _ui('Aramayı kapat'), onPressed: () => setState(() { _searchStatus = null; _matches = []; }),
              icon: const Icon(Icons.close)),
          ]),
          if (_matches.isNotEmpty) SizedBox(height: 40, child: ListView.separated(
            scrollDirection: Axis.horizontal, itemCount: _matches.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ChoiceChip(label: _UiText('Sayfa ${_matches[i] + 1}'),
              selected: _matches[i] == _index, onSelected: (_) => _go(_matches[i])),
          )),
        ])),
        Expanded(child: _loading ? const Center(child: CircularProgressIndicator()) :
          _error != null ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Column(
            mainAxisSize: MainAxisSize.min,children:[
              _UiText(_error!,textAlign:TextAlign.center),
              const SizedBox(height:12),
              OutlinedButton.icon(onPressed:() async {
                try { await widget.channel.invokeMethod<void>('openFile', {'sourcePath':widget.path,'mimeType':'application/pdf'}); }
                catch(e){if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Dosya açılamadı: $e')));}
              },icon:const Icon(Icons.open_in_new),label:const _UiText('Başka PDF okuyucuda aç')),
            ]))) :
          ColoredBox(color: Theme.of(context).colorScheme.surfaceContainerHighest, child: Center(
            child: FutureBuilder<Uint8List?>(
              key: ValueKey(_index), future: _page,
              builder: (_, snap) {
                if (snap.connectionState != ConnectionState.done) return const Center(child:LinearProgressIndicator());
                if (snap.hasError || !snap.hasData) return Column(mainAxisSize:MainAxisSize.min,children:[const _UiText('Sayfa görüntülenemedi.'),TextButton(onPressed:(){setState(()=>_page=_loadPage(_index));_prefetchReaderV597(_index);},child:const _UiText('Tekrar dene'))]);
                return PdfSwipePageV718(
                  controller: _zoom, onStep: (delta)=>_go(_index+delta),
                  child: SizedBox.expand(child: Image.memory(snap.data!, fit: BoxFit.contain)),
                );
              },
            ),
          )),
        ),
        if(_count>1) SizedBox(height:72,child:Center(child:SingleChildScrollView(scrollDirection:Axis.horizontal,
          child:Row(mainAxisSize:MainAxisSize.min,children:[
            for(int i=math.max(0,_index-2).toInt();i<=math.min(_count-1,_index+2);i++)
              Padding(key:ValueKey('reader-rail-$i'),padding:const EdgeInsets.symmetric(horizontal:3,vertical:4),child:SizedBox(width:47,
                child:InkWell(onTap:()=>_go(i),child:_ReaderThumbnail(index:i,selected:_index==i,load:()=>_loadPage(i,maxSide:160))))),
          ])))),
        if (_count > 0) SafeArea(top: false, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(tooltip: _ui('Küçük önizlemeler'), onPressed: _thumbnails, icon: const Icon(Icons.grid_view)),
            IconButton(tooltip: _ui('Önceki sayfa'), onPressed: _index > 0 ? () => _go(_index - 1) : null, icon: const Icon(Icons.chevron_left)),
            TextButton(onPressed: _jump, child: _UiText('${_index + 1} / $_count')),
            IconButton(tooltip: _ui('Sonraki sayfa'), onPressed: _index + 1 < _count ? () => _go(_index + 1) : null, icon: const Icon(Icons.chevron_right)),
            IconButton(tooltip: _ui('Yakınlaştırmayı sıfırla'), onPressed: () => _zoom.value = Matrix4.identity(), icon: const Icon(Icons.fit_screen)),
          ]))),
      ]),
    );
  }
}

class _ReaderThumbnail extends StatefulWidget {
  final int index;
  final bool selected;
  final Future<Uint8List?> Function() load;
  const _ReaderThumbnail({required this.index, required this.selected, required this.load});

  @override
  State<_ReaderThumbnail> createState() => _ReaderThumbnailState();
}

class _ReaderThumbnailState extends State<_ReaderThumbnail> {
  late final Future<Uint8List?> _bytes = widget.load();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(border: Border.all(
      color: widget.selected ? Theme.of(context).colorScheme.primary : Theme.of(context).dividerColor,
      width: widget.selected ? 2 : 1), borderRadius: BorderRadius.circular(9)),
    child: Column(children: [
      Expanded(child: FutureBuilder<Uint8List?>(future: _bytes, builder: (_, snap) {
        if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        if (snap.hasError || !snap.hasData) return const Icon(Icons.picture_as_pdf_outlined);
        return Image.memory(snap.data!, fit: BoxFit.contain);
      })),
      _UiText('${widget.index + 1}'),
    ]),
  );
}

class _PdfEditEntry {
  final int id, index, rotation;
  final String? path;
  final String name;
  const _PdfEditEntry({required this.id, this.path, required this.name, this.index = 0, this.rotation = 0});
  bool get blank => path == null;
  _PdfEditEntry copy({int? id, int? rotation}) => _PdfEditEntry(
    id: id ?? this.id, path: path, name: name, index: index, rotation: rotation ?? this.rotation);
  Map<String, dynamic> toMap() => {'blank': blank, if (!blank) 'path': path,
    'index': index, 'rotation': rotation};
}

class _PdfPageThumb extends StatefulWidget {
  final MethodChannel channel;
  final String? path;
  final int index, rotation;
  const _PdfPageThumb({super.key, required this.channel, this.path, required this.index, this.rotation = 0});
  @override
  State<_PdfPageThumb> createState() => _PdfPageThumbState();
}

class _PdfPageThumbState extends State<_PdfPageThumb> {
  late final Future<Uint8List?> _bytes = widget.path == null
    ? Future<Uint8List?>.value(null)
    : widget.channel.invokeMethod<Uint8List>('pdfReaderPage',
      {'path': widget.path, 'page': widget.index, 'maxSide': 260});
  @override
  Widget build(BuildContext context) {
    if (widget.path == null) return const Center(child: Icon(Icons.note_add_outlined, size: 38));
    return FutureBuilder<Uint8List?>(future: _bytes, builder: (_, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
      }
      if (!snap.hasData || snap.hasError) return const Center(child: Icon(Icons.picture_as_pdf_outlined));
      return RotatedBox(quarterTurns: widget.rotation ~/ 90, child: Image.memory(snap.data!, fit: BoxFit.contain));
    });
  }
}

class _SplitPagePicker extends StatefulWidget {
  final MethodChannel channel;
  final String path;
  final int count;
  final List<int> initial;
  final bool removing;
  const _SplitPagePicker({required this.channel, required this.path, required this.count,
    required this.initial, required this.removing});
  @override
  State<_SplitPagePicker> createState() => _SplitPagePickerState();
}

class _SplitPagePickerState extends State<_SplitPagePicker> {
  late final Set<int> _selected = widget.initial.where((p) => p >= 0 && p < widget.count).toSet();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cannotRemoveAll = widget.removing && _selected.length == widget.count;
    return Scaffold(
      appBar: AppBar(title: _UiText(widget.removing ? 'Silinecek sayfalar' : 'Çıkarılacak sayfalar'), actions: [
        IconButton(tooltip: _ui('Tümünü seç'), onPressed: () => setState(() {
          _selected.addAll(List<int>.generate(widget.count, (i) => i));
        }), icon: const Icon(Icons.select_all)),
        IconButton(tooltip: _ui('Seçimi temizle'), onPressed: () => setState(_selected.clear), icon: const Icon(Icons.deselect)),
      ]),
      body: GridView.builder(padding: const EdgeInsets.all(14), itemCount: widget.count,
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 195,
          childAspectRatio: .70, crossAxisSpacing: 8, mainAxisSpacing: 8),
        itemBuilder: (_, i) {
          final selected = _selected.contains(i);
          return InkWell(borderRadius: BorderRadius.circular(12), onTap: () => setState(() {
            if (!_selected.remove(i)) _selected.add(i);
          }), child: Container(padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
              border: Border.all(color: selected ? theme.colorScheme.primary : theme.dividerColor, width: selected ? 2 : 1),
              color: selected ? theme.colorScheme.primaryContainer : theme.colorScheme.surface),
            child: Column(children: [
              Expanded(child: _PdfPageThumb(key: ValueKey(i), channel: widget.channel, path: widget.path, index: i)),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                _UiText('${i + 1}'), Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: theme.colorScheme.primary, size: 20),
              ]),
            ])));
        }),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(14), child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (cannotRemoveAll) const _UiText('En az bir sayfa kalmalıdır.', textAlign: TextAlign.center),
          FilledButton(onPressed: cannotRemoveAll||_selected.isEmpty ? null : () {
            final pages = _selected.toList()..sort();
            Navigator.pop(context, pages);
          }, child: _UiText('Uygula (${_selected.length}/${widget.count})')),
        ],
      ))),
    );
  }
}

class _OrganizePdfEditor extends StatefulWidget {
  final MethodChannel channel;
  final List<_PdfEditEntry> initial;
  final Future<List<_PdfEditEntry>> Function() onAddPdf;
  final bool mergeOnly;
  const _OrganizePdfEditor({required this.channel, required this.initial, required this.onAddPdf,this.mergeOnly=false});
  @override
  State<_OrganizePdfEditor> createState() => _OrganizePdfEditorState();
}

class _OrganizePdfEditorState extends State<_OrganizePdfEditor> {
  late List<_PdfEditEntry> _entries = List.of(widget.initial);
  late int _nextId = widget.initial.fold<int>(0, (m, e) => e.id > m ? e.id : m) + 1;
  final List<List<_PdfEditEntry>> _undo = [];
  bool _adding = false;
  bool _grid=true;
  void _change(void Function() action) {
    setState(() {
      _undo.add(List.of(_entries));
      if (_undo.length > 20) _undo.removeAt(0);
      action();
    });
  }
  Future<void> _addPdf() async {
    if (_adding) return;
    setState(() => _adding = true);
    try {
      final result = await widget.onAddPdf();
      if (mounted && result.isNotEmpty) {
        _change(() => _entries.addAll(result.map((e) => e.copy(id: _nextId++))));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: _UiText(e.toString())));
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: _UiText(widget.mergeOnly?'Sayfaları sırala':'Sayfaları organize et'), actions: [
        IconButton(tooltip:_ui(_grid?'Liste görünümü':'Izgara görünümü'),
          icon:Icon(_grid?Icons.view_list:Icons.grid_view),
          onPressed:_adding?null:()=>setState(()=>_grid=!_grid)),
        IconButton(tooltip: _ui('Geri al'), icon: const Icon(Icons.undo),
          onPressed: _adding || _undo.isEmpty ? null : () => setState(() => _entries = _undo.removeLast())),
        IconButton(tooltip: _ui('Başlangıca dön'), icon: const Icon(Icons.restart_alt),
          onPressed: _adding ? null : () => _change(() => _entries = List.of(widget.initial))),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 8), child: _UiText(
          _grid?_ui('Sayfayı basılı tut ve sürükle.'):'${_entries.length} sayfa • Sıralamak için tutamacı sürükle.',
          style: Theme.of(context).textTheme.bodyMedium)),
        Expanded(child: _grid?GridView.builder(
          padding:const EdgeInsets.all(10),itemCount:_entries.length,
          gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:210,
            mainAxisExtent:236,mainAxisSpacing:8,crossAxisSpacing:8),
          itemBuilder:(_,i){
            final entry=_entries[i];
            return Card(key:ValueKey(entry.id),margin:EdgeInsets.zero,child:Padding(
              padding:const EdgeInsets.all(8),child:Column(children:[
              Expanded(child:DragTarget<int>(
                onWillAcceptWithDetails:(d)=>!_adding&&d.data!=entry.id,
                onAcceptWithDetails:(d){
                  final from=_entries.indexWhere((e)=>e.id==d.data);
                  final to=_entries.indexWhere((e)=>e.id==entry.id);
                  if(from>=0&&to>=0&&from!=to)_change(()=>_entries.insert(to,_entries.removeAt(from)));
                },
                builder:(ctx,candidates,rejected)=>DecoratedBox(
                  decoration:BoxDecoration(border:Border.all(color:candidates.isNotEmpty?Theme.of(ctx).colorScheme.primary:Colors.transparent,width:2)),
                  child:LongPressDraggable<int>(data:entry.id,maxSimultaneousDrags:_adding?0:1,
                    feedback:Material(elevation:6,child:SizedBox(width:96,height:132,
                      child:_PdfPageThumb(channel:widget.channel,path:entry.path,index:entry.index,rotation:entry.rotation))),
                    childWhenDragging:const Center(child:Icon(Icons.drag_indicator)),
                    child:_PdfPageThumb(key:ValueKey(entry.id),channel:widget.channel,path:entry.path,index:entry.index,rotation:entry.rotation))))),
              _UiText('Sayfa ${i+1}',style:const TextStyle(fontWeight:FontWeight.w700)),
              Text(entry.blank?_ui('Boş A4 sayfası'):'${entry.name} • ${entry.index+1}',maxLines:1,
                overflow:TextOverflow.ellipsis),
              Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
                IconButton(visualDensity:VisualDensity.compact,tooltip:_ui('Öne taşı'),icon:const Icon(Icons.arrow_back),
                  onPressed:_adding||i==0?null:()=>_change(()=>_entries.insert(i-1,_entries.removeAt(i)))),
                IconButton(visualDensity:VisualDensity.compact,tooltip:_ui('90° döndür'),icon:const Icon(Icons.rotate_right),
                  onPressed:_adding?null:()=>_change(()=>_entries[i]=entry.copy(rotation:(entry.rotation+90)%360))),
                IconButton(visualDensity:VisualDensity.compact,tooltip:_ui('Arkaya taşı'),icon:const Icon(Icons.arrow_forward),
                  onPressed:_adding||i==_entries.length-1?null:()=>_change(()=>_entries.insert(i+1,_entries.removeAt(i)))),
              ]),
              if(!widget.mergeOnly)Row(mainAxisAlignment:MainAxisAlignment.center,children:[
                IconButton(visualDensity:VisualDensity.compact,tooltip:_ui('Çoğalt'),icon:const Icon(Icons.copy),
                  onPressed:_adding?null:()=>_change(()=>_entries.insert(i+1,entry.copy(id:_nextId++)))),
                IconButton(visualDensity:VisualDensity.compact,tooltip:_ui('Sayfayı sil'),icon:const Icon(Icons.delete_outline),
                  onPressed:_adding||_entries.length==1?null:()=>_change(()=>_entries.removeAt(i))),
              ]),
            ])));
          }):ReorderableListView.builder(
          buildDefaultDragHandles: false, padding: const EdgeInsets.all(10),
          itemCount: _entries.length,
          onReorder: (oldIndex, newIndex) {
            if (_adding || oldIndex == newIndex) return;
            _change(() {
              if (newIndex > oldIndex) newIndex--;
              _entries.insert(newIndex, _entries.removeAt(oldIndex));
            });
          },
          itemBuilder: (_, i) {
            final entry = _entries[i];
            return Card(key: ValueKey(entry.id), child: Padding(padding: const EdgeInsets.all(9),
              child: Row(children: [
                SizedBox(width: 88, height: 118, child: _PdfPageThumb(
                  key: ValueKey(entry.id), channel: widget.channel, path: entry.path,
                  index: entry.index, rotation: entry.rotation)),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _UiText('Sayfa ${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  _UiText(entry.blank ? 'Boş A4 sayfası' : '${entry.name} • ${entry.index + 1}',
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                  Wrap(spacing: 2, children: [
                    IconButton(tooltip: _ui('90° döndür'), icon: const Icon(Icons.rotate_right), iconSize: 21,
                      onPressed: _adding ? null : () => _change(() => _entries[i] = entry.copy(rotation: (entry.rotation + 90) % 360))),
                    if(!widget.mergeOnly)IconButton(tooltip: _ui('Çoğalt'), icon: const Icon(Icons.copy), iconSize: 20,
                      onPressed: _adding ? null : () => _change(() => _entries.insert(i + 1, entry.copy(id: _nextId++)))),
                    if(!widget.mergeOnly)IconButton(tooltip: _ui('Sayfayı sil'), icon: const Icon(Icons.delete_outline), iconSize: 21,
                      onPressed: _adding || _entries.length == 1 ? null : () => _change(() => _entries.removeAt(i))),
                  ]),
                ])),
                ReorderableDragStartListener(index: i, enabled: !_adding, child: const Padding(
                  padding: EdgeInsets.all(8), child: Icon(Icons.drag_handle))),
              ])));
          },
        )),
      ]),
      bottomNavigationBar: SafeArea(child: Padding(padding: const EdgeInsets.all(12), child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_adding) const LinearProgressIndicator(),
          if(!widget.mergeOnly) Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _adding ? null : _addPdf,
              icon: const Icon(Icons.picture_as_pdf_outlined), label: const _UiText('PDF ekle'))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: _adding ? null : () => _change(() {
              _entries.add(_PdfEditEntry(id: _nextId++, name: 'Boş sayfa'));
            }), icon: const Icon(Icons.note_add_outlined), label: const _UiText('Boş sayfa'))),
          ]),
          const SizedBox(height: 8),
          FilledButton(onPressed: _adding ? null : () => Navigator.pop(context, List<_PdfEditEntry>.of(_entries)),
            child: _UiText('Uygula (${_entries.length} sayfa)')),
        ],
      ))),
    );
  }
}

String? _v43Operation(String tool) {
  switch (tool) {
    case 'Sayfa Numaraları': return 'number';
    case 'Filigran': return 'watermark';
    case 'PDF Döndür': return 'rotate';
    case "PDF'yi Kırp": return 'crop';
    default: return null;
  }
}

class _PdfV43Options extends StatefulWidget {
  final MethodChannel channel;
  final String path, name, operation;
  final Map<String, dynamic> values;
  final bool busy;
  final ValueChanged<bool> onBusy;
  final Future<_ToolInput?> Function() pickImage;
  const _PdfV43Options({super.key, required this.channel, required this.path, required this.name,
    required this.operation, required this.values, required this.busy, required this.onBusy, required this.pickImage});
  @override
  State<_PdfV43Options> createState() => _PdfV43OptionsState();
}

class _PdfV43OptionsState extends State<_PdfV43Options> {
  int _index = 0, _count = 0;
  bool _working = false, _modified = false;
  String? _error;
  Uint8List? _image,_sourceImage;
  Size? _pagePoints;
  Offset? _decorStartFocalV705,_decorStartCenterV705;
  double _decorStartSizeV705=40,_decorStartAngleV705=0;
  Map<String, dynamic> get v => widget.values;
  bool get disabled => widget.busy || _working;

  @override
  void initState() {
    super.initState();
    _loadCount();
  }

  Future<void> _loadCount() async {
    try {
      final count = await widget.channel.invokeMethod<int>('pdfReaderInfo', {'path': widget.path});
      if (!mounted) return;
      setState(() => _count = count ?? 0);
      if (_count > 0) await _original();
    } catch (e) { if (mounted) setState(() => _error = 'Sayfa okunamadı: $e'); }
  }

  Future<void> _original() async {
    final page = _index;
    try {
      final data = await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',
        {'path':widget.path, 'page':page,'maxSide': 800});
      Size? points;
      if(widget.operation=='number'||widget.operation=='watermark'){
        try {
          final size=await widget.channel.invokeListMethod<num>('pdfReaderSizeV50',{'path':widget.path,'page':page});
          if(size!=null&&size.length==2&&size[0]>0&&size[1]>0)points=Size(size[0].toDouble(),size[1].toDouble());
        }catch(_){}
      }
      if (mounted && page == _index && !_working) setState(() { _image = data; _sourceImage=data; _modified = false; _pagePoints=points; });
    } catch (e) { if (mounted && page == _index) setState(() => _error = 'Sayfa okunamadı: $e'); }
  }

  void _set(String key, dynamic value) => setState(() {
    v[key] = value;
    _modified = false;
    _image = _sourceImage;
    _error = null;
  });

  Future<void> _preview() async {
    if (disabled || _count == 0) return;
    setState(() { _working = true; _error = null; });
    widget.onBusy(true);
    try {
      final bytes = await widget.channel.invokeMethod<Uint8List>('pdfDecorPreview', {
        ...v, 'operation': widget.operation, 'path':widget.path, 'name':widget.name, 'previewPage':_index,
      });
      if (mounted) setState(() { _image = bytes; _modified = true; });
    } catch(e) { if (mounted) setState(() { _error = e is PlatformException ? e.message : e.toString(); _modified = false; }); }
    finally {
      if (mounted) { setState(() => _working = false); widget.onBusy(false); }
    }
  }

  Future<void> _chooseImage() async {
    if (disabled) return;
    setState(() => _working = true); widget.onBusy(true);
    try {
      final file = await widget.pickImage();
      if (mounted && file != null) {
        final size=await _v48ImageSize(await File(file.path).readAsBytes());
        if(!mounted)return;
        setState(()=>v['imageRatio']=size.width/size.height);
        _set('image', file.path); _set('imageName',file.name);
      }
    } catch(e) { if (mounted) setState(() => _error = e.toString()); }
    finally { if (mounted) { setState(() => _working = false); widget.onBusy(false); } }
  }

  Future<void> _openCropFull() async {
    final bytes=_sourceImage;
    if(bytes==null||disabled)return;
    final draft=Map<String,dynamic>.of(v);
    final result=await Navigator.push<Map<String,dynamic>>(context,MaterialPageRoute(builder:(ctx)=>StatefulBuilder(
      builder:(ctx,refresh)=>Scaffold(appBar:AppBar(title:const _UiText('Belgeyi kırp'),actions:[
        IconButton(tooltip:_ui('Sıfırla'),onPressed:()=>refresh(()=>draft.addAll({'left':0,'top':0,'right':0,'bottom':0})),icon:const Icon(Icons.restart_alt)),
      ]),body:Column(children:[
        Expanded(child:LayoutBuilder(builder:(_,box)=>_CropPreviewV48(bytes:bytes,values:draft,
          height:box.maxHeight,disabled:false,onChange:(m)=>refresh(()=>draft.addAll(m))))),
        const Padding(padding:EdgeInsets.all(8),child:_UiText('Kırpma köşelerini sürükle.')),
        SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(12),child:SizedBox(width:double.infinity,
          child:FilledButton(onPressed:()=>Navigator.pop(ctx,draft),child:const _UiText('Uygula'))))),
      ])))));
    if(mounted&&result!=null)setState((){v.addAll(result);_modified=false;_image=_sourceImage;});
  }

  Widget _slider(String key, String title, int initial, int min, int max, {String unit = ''}) {
    final value = (v[key] as int? ?? initial).clamp(min,max).toInt();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _UiText('$title: $value$unit'),
      Slider(value: value.toDouble(), min: min.toDouble(), max: max.toDouble(), divisions: max-min,
        label:'$value$unit', onChanged: disabled ? null : (n) => _set(key,n.round())),
    ]);
  }

  int? _livePageOrder(){
    final range=(v['range'] as String? ?? '').trim();
    if(range.isEmpty)return _index;
    final selected=<int>{};
    for(final section in range.split(',')){
      final match=RegExp(r'^\s*(\d+)\s*(?:-\s*(\d+)\s*)?$').firstMatch(section);
      if(match==null)return null;
      final start=int.tryParse(match.group(1)??'')??0,end=int.tryParse(match.group(2)??'')??start;
      if(start<1||end<start||end>_count)return null;
      for(var i=start;i<=end;i++)selected.add(i-1);
    }
    final sorted=selected.toList()..sort();
    final index=sorted.indexOf(_index);return index<0?null:index;
  }

  Widget _positionPreview(bool number){
    final bytes=_image!;
    if(bytes.length<24||_modified)return Image.memory(bytes,fit:BoxFit.contain);
    final data=ByteData.sublistView(bytes);
    final iw=data.getUint32(16),ih=data.getUint32(20);
    if(iw==0||ih==0)return Image.memory(bytes,fit:BoxFit.contain);
    return LayoutBuilder(builder:(_,box){
      final ratio=iw/ih;
      final w=math.min(box.maxWidth,box.maxHeight*ratio),h=w/ratio;
      final points=_pagePoints??Size(842*math.min(1.0,ratio),842*math.min(1.0,1/ratio));
      final scale=w/points.width;
      final imageMode=!number&&v['kind']=='image';
      final order=_livePageOrder();
      final n=(v['start'] as int? ?? 1)+(order??0);
      final value=number?(v['total']==true?'$n / $_count':'$n'):(v['text'] as String? ?? 'TOSPİK');
      final r=number?0.0:-(v['angle'] as int? ?? 35)*math.pi/180;
      final alpha=number?1.0:((v['opacity'] as int? ?? 30)/100).clamp(0.0,1.0).toDouble();
      final textSize=(v['size'] as int? ?? (number?14:40))*scale;
      final color=Color(0xff000000|(v['color'] as int? ?? 0x333333));
      final painter=TextPainter(text:TextSpan(text:value,style:TextStyle(fontSize:textSize,fontFamily:'Roboto',height:1.25,color:color)),textDirection:TextDirection.ltr)..layout();
      final imageWidth=math.min(w,h)*(v['imageSize'] as int? ?? 40)/100;
      final rawW=imageMode?imageWidth:math.max(1.0,painter.width);
      final rawH=imageMode?imageWidth/((v['imageRatio'] as num?)?.toDouble()??1).clamp(.01,100):math.max(1.0,painter.height);
      painter.dispose();
      final bw=rawW*math.cos(r).abs()+rawH*math.sin(r).abs(),bh=rawW*math.sin(r).abs()+rawH*math.cos(r).abs();
      final pad=math.min(w,h)*.035;
      final f=math.min(1.0,math.min((w-2*pad)/math.max(.1,bw),(h-2*pad)/math.max(.1,bh)));
      final ew=bw*f,eh=bh*f;
      final tiled=!number&&v['tile']==true;
      final spacing=(v['tileSpacing'] as int? ?? 30)/100;
      final cols=tiled?math.max(1,math.min(12,((w-2*pad)/(ew+math.min(w,h)*spacing)).floor())):1;
      final rows=tiled?math.max(1,math.min(12,((h-2*pad)/(eh+math.min(w,h)*spacing)).floor())):1;
      final position=(v['position'] as String? ?? (number?'bottom_center':'middle_center')).split('_');
      double anchor(String name,double available,double extent){
        return name=='left'||name=='top'?pad+extent/2:name=='right'||name=='bottom'?available-pad-extent/2:available/2;
      }
      final x=(v['positionX'] as num?)?.toDouble(),y=(v['positionY'] as num?)?.toDouble();
      final cx=(x==null?anchor(position.last,w,ew):x*w).clamp(pad+ew/2,math.max(pad+ew/2,w-pad-ew/2)).toDouble();
      final cy=(y==null?anchor(position.first,h,eh):y*h).clamp(pad+eh/2,math.max(pad+eh/2,h-pad-eh/2)).toDouble();
      void place(Offset point){
        if(disabled||tiled)return;
        setState((){
          v['positionX']=(point.dx/w).clamp(0.0,1.0).toDouble();
          v['positionY']=(point.dy/h).clamp(0.0,1.0).toDouble();
          _modified=false;_image=_sourceImage;
        });
      }
      return Center(child:SizedBox(width:w,height:h,child:GestureDetector(
        behavior:HitTestBehavior.opaque,
        onTapDown:disabled||!number?null:(d)=>place(d.localPosition),
        onPanUpdate:disabled||!number?null:(d)=>place(d.localPosition),
        onTapUp:disabled||number||tiled?null:(d)=>place(d.localPosition),
        onScaleStart:disabled||number||tiled?null:(d){
          _decorStartFocalV705=d.localFocalPoint;_decorStartCenterV705=Offset(cx,cy);
          _decorStartSizeV705=(v[imageMode?'imageSize':'size'] as num? ?? 40).toDouble();
          _decorStartAngleV705=(v['angle'] as num? ?? 35).toDouble();
        },
        onScaleUpdate:disabled||number||tiled?null:(d){
          final start=_decorStartFocalV705,center=_decorStartCenterV705;if(start==null||center==null)return;
          final target=center+d.localFocalPoint-start;
          setState((){
            v[imageMode?'imageSize':'size']=(_decorStartSizeV705*d.scale).round().clamp(imageMode?10:8,imageMode?95:120).toInt();
            // PDF y points upwards, while touch rotation is screen-clockwise.
            v['angle']=(_decorStartAngleV705-d.rotation*180/math.pi).round().clamp(-90,90).toInt();
            v['positionX']=(target.dx/w).clamp(0.0,1.0).toDouble();v['positionY']=(target.dy/h).clamp(0.0,1.0).toDouble();
            _modified=false;_image=_sourceImage;
          });
        },
        onScaleEnd:disabled||number||tiled?null:(_){_decorStartFocalV705=null;_decorStartCenterV705=null;},
        child:Stack(children:[
          Positioned.fill(child:Image.memory(bytes,fit:BoxFit.fill)),
          if(order!=null&&(!imageMode||v['image'] is String))for(var iy=0;iy<rows;iy++)for(var ix=0;ix<cols;ix++)
          Positioned(left:(tiled?pad+(w-2*pad)*(ix+.5)/cols:cx)-ew/2,top:(tiled?pad+(h-2*pad)*(iy+.5)/rows:cy)-eh/2,width:ew,height:eh,
            child:IgnorePointer(child:Opacity(opacity:alpha,child:OverflowBox(
              minWidth:rawW*f,maxWidth:rawW*f,minHeight:rawH*f,maxHeight:rawH*f,
              child:Transform.rotate(angle:r,child:imageMode
                ?Image.file(File(v['image'] as String),fit:BoxFit.contain,cacheWidth:400,errorBuilder:(_,__,___)=>const SizedBox.shrink())
                :Text(value,textAlign:TextAlign.center,maxLines:1,softWrap:false,overflow:TextOverflow.clip,
                  style:TextStyle(fontSize:textSize*f,fontFamily:'Roboto',height:1.25,color:color))))))),
        ]),
      )));
    });
  }

  Widget _positions(String fallback) {
    const rows = ['top','middle','bottom'];
    const cols = ['left','center','right'];
    const rowLabels = ['Üst','Orta','Alt'];
    const colLabels = ['sol','orta','sağ'];
    final chosen = v['position'] ?? fallback;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const _UiText('Konum',style: TextStyle(fontWeight: FontWeight.w600)),
      for (var y=0;y<3;y++) Row(children: [
        for(var x=0;x<3;x++) Expanded(child: Padding(padding:const EdgeInsets.all(3),child:
          ChoiceChip(label:_UiText('${rowLabels[y]} ${colLabels[x]}',style:const TextStyle(fontSize:11)),
            selected:v['positionX']==null&&chosen=='${rows[y]}_${cols[x]}',
            onSelected:disabled?null:(_){v.remove('positionX');v.remove('positionY');_set('position','${rows[y]}_${cols[x]}');}))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final number = widget.operation == 'number';
    final watermark = widget.operation == 'watermark';
    final rotate = widget.operation == 'rotate';
    final crop = widget.operation == 'crop';
    final image = v['kind']=='image';
    final panels=<_WorkbenchPanelV668>[
      if(rotate)_WorkbenchPanelV668('Döndür',Icons.rotate_right,_horizontalV668([
        for(final degrees in [90,180,270])ChoiceChip(label:Text('$degrees°'),selected:(v['degrees']??90)==degrees,onSelected:disabled?null:(_)=>_set('degrees',degrees)),
      ])),
      if(crop)...[
        _WorkbenchPanelV668('Kırp',Icons.crop,_controlGroupV668([
          FilledButton.tonalIcon(onPressed:disabled||_sourceImage==null?null:_openCropFull,icon:const Icon(Icons.fullscreen),label:const _UiText('Tam ekranda kırp')),
          const _UiText('Kırpma sayfanın görünür alanını değiştirir. Gizlenen içerik PDF’de kalabilir; güvenli sansür değildir.'),
        ])),
        for(final edge in const [('left','Sol kenar'),('top','Üst kenar'),('right','Sağ kenar'),('bottom','Alt kenar')])
          _WorkbenchPanelV668(edge.$2,Icons.crop,_slider(edge.$1,edge.$2,0,0,45,unit:'%')),
      ],
      if(number)...[
        _WorkbenchPanelV668('Numara',Icons.pin,_controlGroupV668([
          TextFormField(initialValue:'${v['start']??1}',keyboardType:TextInputType.number,enabled:!disabled,
            decoration:InputDecoration(labelText:_ui('Başlangıç numarası'),border:const OutlineInputBorder()),onChanged:(s)=>_set('start',int.tryParse(s)??0)),
          SwitchListTile(contentPadding:EdgeInsets.zero,title:_UiText('Toplam belge sayfasını göster (1 / $_count)'),value:v['total']==true,onChanged:disabled?null:(s)=>_set('total',s)),
        ])),
      ],
      if(watermark)...[
        _WorkbenchPanelV668('Filigran',Icons.water_drop_outlined,_controlGroupV668([
          SegmentedButton<String>(segments:const [ButtonSegment(value:'text',label:_UiText('Metin')),ButtonSegment(value:'image',label:_UiText('Resim'))],
            selected:{image?'image':'text'},onSelectionChanged:disabled?null:(s)=>_set('kind',s.first)),
          const SizedBox(height:8),
          if(image)OutlinedButton.icon(onPressed:disabled?null:_chooseImage,icon:const Icon(Icons.image),label:_UiText(v['imageName'] as String? ?? 'Filigran resmi seç'))
          else TextFormField(initialValue:v['text'] as String? ?? 'TOSPİK',enabled:!disabled,maxLength:180,onChanged:(s)=>_set('text',s),decoration:InputDecoration(labelText:_ui('Filigran metni'),border:const OutlineInputBorder())),
        ])),
        _WorkbenchPanelV668(_v670('Çoklu filigran','Repeated watermark','Mehrfaches Wasserzeichen'),Icons.grid_on,_controlGroupV668([
          SwitchListTile(title:Text(_v670('Sayfaya tekrarla','Repeat across page','Auf Seite wiederholen')),value:v['tile']==true,onChanged:disabled?null:(b)=>_set('tile',b)),
          if(v['tile']==true)_slider('tileSpacing',_v670('Aralık','Spacing','Abstand'),30,5,60,unit:'%'),
        ])),
        _WorkbenchPanelV668('Opaklık',Icons.opacity,_slider('opacity','Opaklık',30,5,100,unit:'%')),
        _WorkbenchPanelV668('Açı',Icons.rotate_right,_slider('angle','Açı',35,-90,90,unit:'°')),
        _WorkbenchPanelV668('Katman',Icons.layers_outlined,_controlGroupV668([
          SwitchListTile(contentPadding:EdgeInsets.zero,title:const _UiText('İçeriğin arkasına yerleştir'),value:v['behind']==true,onChanged:disabled?null:(s)=>_set('behind',s)),
          if(v['behind']==true)const _UiText('Sayfada opak bir arka plan varsa filigran görünmeyebilir.'),
        ])),
      ],
      if(number||watermark)...[
        if(number||v['tile']!=true)_WorkbenchPanelV668('Konum',Icons.open_with,_positions(number?'bottom_center':'middle_center')),
        _WorkbenchPanelV668('Boyut',Icons.format_size,image&&watermark?_slider('imageSize','Resim boyutu',40,10,95,unit:'%'):_slider('size','Yazı boyutu',number?14:40,8,number?36:120,unit:' pt')),
        if(number||!image)_WorkbenchPanelV668('Renk',Icons.palette,_horizontalV668([
          for(final color in [0x333333,0x000000,0x6834B6,0xC62828,0x1565C0,0x2E7D32])
            ChoiceChip(label:CircleAvatar(radius:11,backgroundColor:Color(0xFF000000|color)),selected:(v['color']??0x333333)==color,onSelected:disabled?null:(_)=>_set('color',color)),
        ])),
      ],
      _WorkbenchPanelV668('Sayfalar',Icons.filter_9_plus,TextFormField(key:const ValueKey('v43-range'),initialValue:v['range'] as String? ?? '',enabled:!disabled,onChanged:(s)=>_set('range',s),
        decoration:InputDecoration(labelText:_ui('Sayfa aralıkları'),hintText:'1-3,5,7',helperText:_ui('Boş bırakılırsa tüm sayfalar.'),border:const OutlineInputBorder()))),
    ];
    return LayoutBuilder(builder:(context,limits){
      final keyboard=MediaQuery.viewInsetsOf(context).bottom>0;
      return Column(children:[
        if(_working)const LinearProgressIndicator(),
        if(!keyboard&&limits.maxHeight>280)...[
          Expanded(flex:5,child:ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:LayoutBuilder(builder:(_,box){
            if(_image==null)return const Center(child:CircularProgressIndicator());
            return crop&&!_modified?_CropPreviewV48(bytes:_image!,values:v,height:box.maxHeight,disabled:disabled,onChange:(m)=>setState(()=>v.addAll(m))):
              rotate&&!_modified?Center(child:RotatedBox(quarterTurns:(v['degrees'] as int? ??90)~/90,child:Image.memory(_image!,fit:BoxFit.contain))):
              number||watermark?_positionPreview(number):Center(child:Image.memory(_image!,fit:BoxFit.contain));
          }))),
          if(number||watermark)const _UiText('Canlı önizleme (yaklaşık)',style:TextStyle(fontSize:11)),
          if(watermark&&v['tile']!=true&&!_modified)Text(_v670('Filigranı sürükleyin; iki parmakla boyutlandırın ve döndürün.','Drag the watermark; pinch to resize and rotate.','Wasserzeichen ziehen; mit zwei Fingern skalieren und drehen.'),textAlign:TextAlign.center,style:const TextStyle(fontSize:11)),
          Row(children:[
            IconButton(tooltip:_ui('Önceki sayfa'),onPressed:disabled||_index<=0?null:(){setState((){_index--;_image=null;_sourceImage=null;_modified=false;});_original();},icon:const Icon(Icons.chevron_left)),
            Expanded(child:_UiText('${_count==0?0:_index+1} / $_count',textAlign:TextAlign.center)),
            IconButton(tooltip:_ui('Sonraki sayfa'),onPressed:disabled||_index>=_count-1?null:(){setState((){_index++;_image=null;_sourceImage=null;_modified=false;});_original();},icon:const Icon(Icons.chevron_right)),
            IconButton(tooltip:_ui(_modified?'Düzenlemeye dön':'Önizlemeyi oluştur'),onPressed:disabled||_count==0?null:_modified?()=>setState((){_modified=false;_image=_sourceImage;}):_preview,icon:Icon(_modified?Icons.edit:Icons.visibility_outlined)),
          ]),
        ],
        Expanded(flex:4,child:_WorkbenchDeckV668(panels:panels,busy:disabled)),
        if(_error!=null)_UiText(_error!,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      ]);
    });
  }
}

String? _v44Operation(String tool) {
  switch(tool) {
    case 'PDF İmzala': return 'sign';
    case "PDF'yi Düzenle":
    case 'Metin Düzenle': return 'edit';
    case "PDF'yi Koru": return 'protect';
    case 'PDF Kilidini Aç': return 'unlock';
    case "PDF'yi Onar": return 'repair';
    default: return null;
  }
}

class _PdfV44Options extends StatefulWidget {
  final MethodChannel channel;
  final String path,name,operation;
  final Map<String,dynamic> values;
  final bool busy;
  final ValueChanged<bool> onBusy;
  const _PdfV44Options({super.key,required this.channel,required this.path,required this.name,
    required this.operation,required this.values,required this.busy,required this.onBusy});
  @override
  State<_PdfV44Options> createState()=>_PdfV44OptionsState();
}

class _PdfV44OptionsState extends State<_PdfV44Options> {
  int _count=0,_index=0;
  bool _working=false,_previewed=false,_showPassword=false;
  String? _error,_signature;
  Uint8List? _image;
  Map<String,dynamic> get v=>widget.values;
  bool get disabled=>widget.busy||_working;
  bool get _sign=>widget.operation=='sign';
  List<Map<String,dynamic>> get _placements =>
    (v['placements'] ??= <Map<String,dynamic>>[]) as List<Map<String,dynamic>>;

  @override
  void initState(){
    super.initState();
    if(_sign||widget.operation=='edit') _load();
  }
  Future<void> _load() async {
    try{
      final count=await widget.channel.invokeMethod<int>('pdfReaderInfo',{'path':widget.path});
      if(!mounted)return;
      setState(()=>_count=count??0);
      if(_count>0)await _original();
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
  }
  Future<void> _original()async{
    final index=_index;
    try{
      final bytes=await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':widget.path,'page':index,'maxSide':900});
      if(mounted&&index==_index&&!_working)setState((){_image=bytes;_previewed=false;});
    }catch(e){if(mounted&&index==_index)setState(()=>_error=e.toString());}
  }
  void _update(String key,dynamic value)=>setState((){v[key]=value;_previewed=false;_error=null;_image=null;});
  void _page(int i){
    setState((){_index=i;v['page']=i;_previewed=false;_image=null;_error=null;});
    _original();
  }
  Future<void> _draw() async {
    final png=await showDialog<Uint8List>(context:context,builder:(_)=>const _SignaturePadDialog());
    if(png==null||png.isEmpty||!mounted)return;
    setState(()=>_working=true);widget.onBusy(true);
    try {
      final path=await widget.channel.invokeMethod<String>('saveSignaturePng',{'bytes':png});
      if(mounted)setState((){_signature=path;_error=null;});
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  Future<void> _add()async{
    final signature=_signature;final index=_index;
    if(signature==null||_count==0||disabled)return;
    try{
      final bytes=await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':widget.path,'page':index,'maxSide':1200});
      if(!mounted||bytes==null||index!=_index)return;
      final placement=await _placeSignatureV701(context,bytes,signature,.75,.85,.28,0,pdf:true);
      if(!mounted||placement==null||index!=_index)return;
      setState((){_placements.add({'page':index,'image':signature,'x':placement.$1*100,'y':placement.$2*100,'width':placement.$3*100,'angleV701':placement.$4});_image=null;_previewed=false;_error=null;});
      await _preview();
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
  }
  Future<void> _preview() async{
    if(disabled||_count==0)return;
    setState((){_working=true;_error=null;});widget.onBusy(true);
    try{
      final bytes=await widget.channel.invokeMethod<Uint8List>('editPdfV44Preview',{
        ...v,'path':widget.path,'name':widget.name,'operation':widget.operation,'previewPage':_index,
      });
      if(mounted)setState((){_image=bytes;_previewed=true;});
    }catch(e){if(mounted)setState((){_error=e is PlatformException?e.message:e.toString();_previewed=false;});}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  Widget _slider(String key,String label,int defaultValue,int min,int max,{String unit='%'}) {
    final value=(v[key] as int? ?? defaultValue).clamp(min,max).toInt();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      _UiText('$label: $value$unit'),
      Slider(value:value.toDouble(),min:min.toDouble(),max:max.toDouble(),divisions:max-min,
        onChanged:disabled?null:(n)=>_update(key,n.round())),
    ]);
  }
  Widget _field(String key,String label,{bool secret=false,int lines=1,int? maxLength}) => TextFormField(
    key:ValueKey(key),initialValue:v[key] as String? ?? '',obscureText:secret&&!_showPassword,
    enableSuggestions:!secret,autocorrect:!secret,maxLines:lines,maxLength:maxLength,enabled:!disabled,
    decoration:InputDecoration(labelText:_ui(label),border:const OutlineInputBorder()),
    onChanged:(s)=>_update(key,s),
  );

  @override
  Widget build(BuildContext context){
    final protect=widget.operation=='protect',unlock=widget.operation=='unlock',repair=widget.operation=='repair';
    final edit=widget.operation=='edit',replace=v['mode']=='replace';
    return Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(protect||unlock)...[
        _ControlGroupsV668(busy:disabled,groups:[
          _WorkbenchPanelV668(protect?'Yeni parola':'Belge sahibi parolası',Icons.lock_outline,_controlGroupV668([
            _field('password',protect?'Yeni parola (en az 8 karakter)':'Belge sahibi parolası',secret:true),
            if(protect)...[const SizedBox(height:8),_field('confirmation','Parolayı tekrar gir',secret:true)],
            SwitchListTile(contentPadding:EdgeInsets.zero,title:const _UiText('Parolayı göster'),value:_showPassword,onChanged:disabled?null:(s)=>setState(()=>_showPassword=s)),
          ])),
          _WorkbenchPanelV668('Güvenlik',Icons.security,_controlGroupV668([
            _UiText(protect?'AES-256 ile açılış parolası uygulanır. Parolanı güvenli bir yerde sakla; geri alınamaz.':'Yalnızca doğru belge sahibi parolasıyla kilit kaldırılır. Parola kırma yapılmaz.'),
            const _UiText('Parola yalnızca bu işlem için kullanılır.'),
          ])),
        ]),
      ] else if(repair)...[
        const _UiText('PDF yeniden oluşturma',style:TextStyle(fontSize:17,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        const _UiText('Okunabilen PDF nesneleri ve çapraz başvuru tablosu yeniden kaydedilir. Çıktı tekrar açılır ve sayfa içerikleri kontrol edilir. Ağır hasarlı veya eksik belgeler kurtarılamayabilir. Orijinal dosya korunur.'),
      ] else ...[
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          IconButton(tooltip:_ui('Önceki sayfa'),onPressed:disabled||_index<=0?null:()=>_page(_index-1),icon:const Icon(Icons.chevron_left)),
          _UiText('Sayfa ${_count==0?0:_index+1} / $_count',style:const TextStyle(fontWeight:FontWeight.w600)),
          IconButton(tooltip:_ui('Sonraki sayfa'),onPressed:disabled||_index>=_count-1?null:()=>_page(_index+1),icon:const Icon(Icons.chevron_right)),
        ]),
        if(_image!=null) Container(height:300,color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Image.memory(_image!,fit:BoxFit.contain)),
        if(_image!=null) _UiText(_previewed?'PDF çıktı önizlemesi':'Kaynak sayfa',textAlign:TextAlign.center),
        if(_sign)...[
          const SizedBox(height:8),
          const _UiText('El yazısı imza görselidir; sertifikalı dijital imza değildir.'),
          OutlinedButton.icon(onPressed:disabled?null:_draw,icon:const Icon(Icons.gesture),label:_UiText(_signature==null?'İmza çiz':'Yeni imza çiz')),
          if(_signature!=null) SizedBox(height:70,child:Image.file(File(_signature!),fit:BoxFit.contain)),
          FilledButton.tonalIcon(onPressed:disabled||_signature==null||_count==0?null:_add,icon:const Icon(Icons.add),label:const _UiText('Belge üzerinde imzayı yerleştir')),
          const SizedBox(height:8),
          _UiText('${_placements.length} yerleştirilen imza',style:const TextStyle(fontWeight:FontWeight.w600)),
          for(var i=0;i<_placements.length;i++)
            ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:const Icon(Icons.gesture),
              title:_UiText('Sayfa ${(_placements[i]['page'] as int)+1}'),
              subtitle:_UiText('Konum: ${_placements[i]['x']}%, ${_placements[i]['y']}% • Genişlik: ${_placements[i]['width']}%'),
              onTap:disabled?null:()=>_page(_placements[i]['page'] as int),
              trailing:IconButton(tooltip:_ui('İmzayı kaldır'),onPressed:disabled?null:()=>setState((){_placements.removeAt(i);_image=null;_previewed=false;}),icon:const Icon(Icons.delete_outline))),
        ],
        if(edit)...[
          const SizedBox(height:12),
          SegmentedButton<String>(segments:const [
            ButtonSegment(value:'add',label:_UiText('Metin ekle')),
            ButtonSegment(value:'replace',label:_UiText('Metni değiştir')),
          ],selected:{replace?'replace':'add'},onSelectionChanged:disabled?null:(s)=>_update('mode',s.first)),
          const SizedBox(height:12),
          if(replace)...[
            _field('find','Mevcut tam metin (tek parça)',maxLength:300),
            const SizedBox(height:8),_field('replacement','Yeni metin (boşsa sil)',maxLength:300),
            const _UiText('Yalnızca tek, benzersiz ve desteklenen yazı tipiyle yazılmış metin parçaları değiştirilebilir. Yeni metin eski alandan geniş olamaz. Taranmış, parçalı veya özel fontlu PDF desteklenmeyebilir.'),
          ]else...[
            _field('text','Eklenecek metin',lines:3,maxLength:4000),
            _slider('x','Soldan konum',10,0,95),
            _slider('y','Üstten konum',10,0,95),
            _slider('size','Yazı boyutu',14,8,72,unit:' pt'),
            const _UiText('Renk'),
            Wrap(spacing:8,children:[
              for(final c in [0x000000,0x333333,0x6834B6,0xC62828,0x1565C0,0x2E7D32])
                ChoiceChip(label:Container(width:22,height:22,decoration:BoxDecoration(color:Color(0xFF000000|c),shape:BoxShape.circle)),
                  selected:(v['color']??0x000000)==c,onSelected:disabled?null:(_)=>_update('color',c)),
            ]),
          ],
        ],
        if(_working)const LinearProgressIndicator(),
        OutlinedButton.icon(onPressed:disabled||_count==0?null:_preview,icon:const Icon(Icons.visibility_outlined),label:const _UiText('Önizlemeyi oluştur')),
        if(_error!=null)_UiText(_error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      ],
    ])));
  }
}

const Map<String,String> _v45Scripts = {
  'latin':'Latin — Türkçe, İngilizce, Almanca, Fransızca…',
  'zh':'Çince',
  'ja':'Japonca',
  'ko':'Korece',
  'hi':'Devanagari — Hintçe, Marathi, Nepalce…',
};
String _v45Script(Set<String> langs) {
  for(final script in ['latin','zh','ja','ko','hi']) {
    if(langs.contains(script)) return script;
  }
  if(langs.contains('zh_tw'))return 'zh';
  return 'latin';
}
String? _v45Operation(String tool) {
  switch(tool){
    case 'OCR PDF': return 'ocr';
    case 'TXT Dışa Aktar': return 'txt';
    case 'PDF -> PDF/A': return 'pdfa';
    case 'PDF Oluştur': return 'create';
    case 'Metinden DOCX': return 'docx';
    default:return null;
  }
}

class _DocumentV45Options extends StatefulWidget {
  final String operation,defaultScript;
  final Map<String,dynamic> values;
  final bool busy;
  const _DocumentV45Options({super.key,required this.operation,required this.values,required this.busy,required this.defaultScript});
  @override
  State<_DocumentV45Options> createState()=>_DocumentV45OptionsState();
}
class _DocumentV45OptionsState extends State<_DocumentV45Options>{
  Map<String,dynamic> get v=>widget.values;
  void _set(String key,dynamic value)=>setState(()=>v[key]=value);
  Widget _slider(String key,String label,int def,int min,int max,{String unit=''}) {
    final value=(v[key] as int? ?? def).clamp(min,max).toInt();
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      _UiText('$label: $value$unit'),
      Slider(value:value.toDouble(),min:min.toDouble(),max:max.toDouble(),divisions:max-min,
        onChanged:widget.busy?null:(n)=>_set(key,n.round())),
    ]);
  }
  Widget _toggle(String key,String title,{bool def=false})=>SwitchListTile(contentPadding:EdgeInsets.zero,
    title:_UiText(title),value:v[key] as bool? ?? def,onChanged:widget.busy?null:(n)=>_set(key,n));
  Widget _quality()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const _UiText('Görüntü işleme çözünürlüğü',style:TextStyle(fontWeight:FontWeight.w600)),
    Wrap(spacing:8,children:[
      for(final entry in [(150,'Hızlı'),(220,'Dengeli'),(300,'Ayrıntılı')])
        ChoiceChip(label:_UiText(entry.$2),selected:(v['dpi']??220)==entry.$1,onSelected:widget.busy?null:(_)=>_set('dpi',entry.$1)),
    ]),
  ]);
  @override
  Widget build(BuildContext context){
    final op=widget.operation;
    final create=op=='create'||op=='docx';
    final txt=op=='txt';
    Widget panel(List<Widget> children)=>_controlGroupV668(children);
    return _ControlGroupsV668(busy:widget.busy,groups:[
      if(create)...[
        _WorkbenchPanelV668('Kağıt boyutu',Icons.description_outlined,panel([
          _horizontalV668([for(final size in ['A4','A5','Letter'])
            ChoiceChip(label:_UiText(size),selected:(v['paper']??'A4')==size,onSelected:widget.busy?null:(_)=>_set('paper',size))]),
          _toggle('landscape','Yatay sayfa'),
        ])),
        _WorkbenchPanelV668('Kenar boşluğu',Icons.crop,_slider('margin','Kenar boşluğu',36,18,72,unit:' pt')),
        _WorkbenchPanelV668('Yazı boyutu',Icons.format_size,panel([_slider('size','Yazı boyutu',14,8,32,unit:' pt'),_toggle('bold','Kalın metin')])),
        _WorkbenchPanelV668('Satır aralığı',Icons.format_line_spacing,_slider('spacing','Satır aralığı',130,100,200,unit:'%')),
        _WorkbenchPanelV668('Hizalama',Icons.format_align_left,_horizontalV668([
          for(final entry in [('left','Sol'),('center','Orta'),('right','Sağ')])
            ChoiceChip(label:_UiText(entry.$2),selected:(v['align']??'left')==entry.$1,onSelected:widget.busy?null:(_)=>_set('align',entry.$1)),
        ])),
        _WorkbenchPanelV668('Yazı rengi',Icons.palette,_horizontalV668([
          for(final c in [0x222222,0x000000,0x673AB7,0xC62828,0x1565C0,0x2E7D32])
            ChoiceChip(label:CircleAvatar(radius:11,backgroundColor:Color(0xFF000000|c)),selected:(v['color']??0x222222)==c,onSelected:widget.busy?null:(_)=>_set('color',c)),
        ])),
        _WorkbenchPanelV668('Sayfa numarası',Icons.pin,_toggle('numbers','Sayfa numarası ekle')),
      ]else if(op=='pdfa')...[
        _WorkbenchPanelV668('PDF/A',Icons.archive_outlined,_controlGroupV668([
          for(final profile in ['1b','2b','3b'])RadioListTile<String>(dense:true,value:profile,groupValue:v['profile'] as String? ?? '2b',title:Text('PDF/A-$profile'),subtitle:Text(_v670('Doğrulanmamış arşiv adayı','Unvalidated archive candidate','Ungeprüfter Archivkandidat')),onChanged:widget.busy?null:(a)=>_set('profile',a)),
          Text(_v670('1a, 2a, 2u, 3a, 3u, 4, 4e ve 4f henüz desteklenmiyor.','1a, 2a, 2u, 3a, 3u, 4, 4e and 4f are not supported yet.','1a, 2a, 2u, 3a, 3u, 4, 4e und 4f werden noch nicht unterstützt.')),
        ])),
        _WorkbenchPanelV668('Kalite',Icons.tune,_quality()),
        _WorkbenchPanelV668('OCR',Icons.document_scanner,_toggle('searchable','Latin OCR ile aranabilir metin ekle')),
        const _WorkbenchPanelV668('Bilgi',Icons.info_outline,_UiText('PDF/A arşiv adayı — sRGB renk profili ve arşiv meta verisi eklenir. Sayfalar görsel tabanlı yeniden oluşturulur; etkileşimli öğeler korunmaz. Standart uygunluğu harici doğrulayıcı ile kontrol edilmelidir.')),
      ]else...[
        if(txt)...[
          _WorkbenchPanelV668('OCR modeli',Icons.language,DropdownButtonFormField<String>(value:v['script'] as String? ?? widget.defaultScript,
            isExpanded:true,items:[for(final entry in _v45Scripts.entries)DropdownMenuItem(value:entry.key,child:_UiText(entry.value,overflow:TextOverflow.ellipsis))],
            onChanged:widget.busy?null:(value){if(value!=null)_set('script',value);})),
          _WorkbenchPanelV668('Metin kaynağı',Icons.text_fields,panel([
            for(final entry in [('auto','Mevcut metin + taranan sayfalarda OCR'),('native','Yalnızca mevcut PDF metni'),('force','Tüm seçili sayfalarda OCR')])
              RadioListTile<String>(dense:true,contentPadding:EdgeInsets.zero,title:_UiText(entry.$2),value:entry.$1,
                groupValue:v['mode'] as String? ?? 'auto',onChanged:widget.busy?null:(a)=>_set('mode',a)),
          ])),
          _WorkbenchPanelV668('Sayfa başlıkları',Icons.short_text,_toggle('headers','Sayfa başlıkları ekle',def:true)),
        ],
        _WorkbenchPanelV668('Sayfa aralığı',Icons.filter_9_plus,TextFormField(initialValue:v['range'] as String? ?? '',enabled:!widget.busy,
          decoration:InputDecoration(labelText:_ui('Sayfa aralığı'),hintText:'1-3,5',helperText:_ui('Boş bırakılırsa tüm sayfalar.'),border:const OutlineInputBorder()),
          onChanged:(a)=>_set('range',a))),
        _WorkbenchPanelV668('Kalite',Icons.tune,_quality()),
        _WorkbenchPanelV668('Bilgi',Icons.info_outline,_UiText(txt?'Çevrimdışı modeller tek alfabe ailesi seçer; Arapça, Rusça gibi diğer alfabeler OCR kapsamında değildir. Mevcut PDF metni varsa yine dışa aktarılabilir.':'Latin OCR — Türkçe, Almanca, İngilizce ve diğer Latin alfabeli diller. Metni olmayan sayfalara görünmez aranabilir metin katmanı eklenir. Mevcut PDF metni ve görsel içerik korunur. Diğer OCR alfabeleri TXT aracında kullanılabilir.')),
      ],
    ]);
  }
}

class _StorageV47Page extends StatefulWidget {
  final MethodChannel channel;
  final AppStrings strings;
  final String Function(int?) formatSize;
  final Future<void> Function() clear;
  const _StorageV47Page({required this.channel,required this.strings,required this.formatSize,required this.clear});
  @override
  State<_StorageV47Page> createState()=>_StorageV47PageState();
}
class _StorageV47PageState extends State<_StorageV47Page> {
  late Future<Map<String,dynamic>?> _data;
  bool _busy=false;
  String t(String key)=>widget.strings.get(key);
  Future<Map<String,dynamic>?> _read()=>widget.channel.invokeMapMethod<String,dynamic>('storageInfoV47');
  @override
  void initState(){super.initState();_data=_read();}
  void _reload(){if(mounted)setState(()=>_data=_read());}
  Future<void> _clear() async {
    if(_busy)return;
    setState(()=>_busy=true);
    try{await widget.clear();}finally{if(mounted)setState((){_busy=false;_data=_read();});}
  }
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return Scaffold(appBar:AppBar(title:_UiText(t('storage')),actions:[
      IconButton(tooltip:t('refresh'),onPressed:_busy?null:_reload,icon:const Icon(Icons.refresh))]),
      body:FutureBuilder<Map<String,dynamic>?>(future:_data,builder:(ctx,snap){
        if(snap.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());
        if(snap.hasError||snap.data==null)return Center(child:OutlinedButton.icon(onPressed:_reload,icon:const Icon(Icons.refresh),label:_UiText(t('refresh'))));
        final data=snap.data!;
        final saved=(data['documents'] as num?)?.toInt()??0;
        final temp=(data['temporary'] as num?)?.toInt()??0;
        final free=(data['available'] as num?)?.toInt()??0;
        final total=saved+temp;
        return ListView(padding:const EdgeInsets.all(16),children:[
          Card(child:Padding(padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            _UiText(widget.formatSize(total),style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),
            const SizedBox(height:12),
            ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(
              value:total==0?0:saved/total,minHeight:12,color:colors.primary,backgroundColor:colors.tertiaryContainer)),
            const SizedBox(height:16),
            ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.folder_copy_outlined,color:colors.primary),title:_UiText(t('saved')),subtitle:_UiText(widget.formatSize(saved))),
            ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.timelapse,color:colors.tertiary),title:_UiText(t('temporary')),subtitle:_UiText(widget.formatSize(temp))),
          ]))),
          Card(child:ListTile(leading:const Icon(Icons.storage_outlined),title:_UiText(t('free_space')),subtitle:_UiText(widget.formatSize(free)))),
          const SizedBox(height:12),
          FilledButton.icon(onPressed:_busy?null:_clear,icon:const Icon(Icons.cleaning_services_outlined),label:_UiText(t('clear_cache'))),
          const SizedBox(height:8),_UiText(t('clear_cache_sub'),textAlign:TextAlign.center),
          if(_busy)const Padding(padding:EdgeInsets.all(12),child:LinearProgressIndicator()),
        ]);
      }));
  }
}

/// Dedicated source selection screen shared by every file-based tool.
/// Device providers remain in the native Android system document chooser.
class _ToolFilePickerV47 extends StatefulWidget {
  final String title;
  final AppStrings strings;
  final List<_ToolInput> files;
  final bool multiple;
  final FileFoldersV52 folders;
  final MethodChannel channel;
  final Future<List<_ToolInput>> Function() onBrowse;
  const _ToolFilePickerV47({required this.title,required this.strings,required this.files,
    required this.multiple,required this.onBrowse,required this.folders,required this.channel});
  @override
  State<_ToolFilePickerV47> createState()=>_ToolFilePickerV47State();
}
class _ToolFilePickerV47State extends State<_ToolFilePickerV47> {
  final List<_ToolInput> _selected=[];
  String _query='';
  String _folder='';
  bool _busy=false;
  String t(String key)=>widget.strings.get(key);
  bool _has(_ToolInput file)=>_selected.any((v)=>v.path==file.path);
  void _toggle(_ToolInput file){
    if(_busy)return;
    if(!widget.multiple){setState((){final had=_has(file);_selected.clear();if(!had)_selected.add(file);});return;}
    setState((){if(_has(file))_selected.removeWhere((v)=>v.path==file.path);else _selected.add(file);});
  }
  Future<void> _browse() async {
    if(_busy)return;
    setState(()=>_busy=true);
    try{
      final files=await widget.onBrowse();
      if(!mounted)return;
      if(files.isEmpty)return;
      if(!widget.multiple){setState(()=>_selected..clear()..add(files.first));return;}
      setState((){
        for(final file in files){if(!_has(file))_selected.add(file);}
      });
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('${t('file_error')} $e')));
    }finally{if(mounted)setState(()=>_busy=false);}
  }
  @override
  Widget build(BuildContext context){
    final all=[...widget.files,..._selected.where((v)=>!widget.files.any((f)=>f.path==v.path))];
    final files=all.where((v)=>(_folder.isEmpty||widget.folders.folderOf(v.path)==_folder)&&FileFoldersV52.fold(v.name).contains(FileFoldersV52.fold(_query.trim()))).toList();
    final colors=Theme.of(context).colorScheme;
    return PopScope(canPop:!_busy,child:Scaffold(
      appBar:AppBar(title:_UiText(widget.title),leading:IconButton(icon:const Icon(Icons.arrow_back),tooltip:t('back'),onPressed:_busy?null:()=>Navigator.pop(context))),
      body:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Padding(padding:const EdgeInsets.fromLTRB(16,12,16,6),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          _UiText(t('file_pick'),style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w700)),
          const SizedBox(height:12),
          FilledButton.icon(onPressed:_busy?null:_browse,icon:const Icon(Icons.folder_open_outlined),label:_UiText(t('browse'))),
          const SizedBox(height:14),
          TextField(enabled:!_busy,onChanged:(value)=>setState(()=>_query=value),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:t('search'))),
          const SizedBox(height:12),
          if(widget.multiple)Row(children:[Expanded(child:_UiText('${_selected.length} ${t('selected')}',style:const TextStyle(fontWeight:FontWeight.w700))),TextButton(onPressed:_busy||files.isEmpty?null:()=>setState((){for(final f in files){if(!_has(f))_selected.add(f);}}),child:const _UiText('Tümünü seç')),TextButton(onPressed:_busy||_selected.isEmpty?null:()=>setState(_selected.clear),child:const _UiText('Temizle'))]),
          if(widget.folders.names.isNotEmpty) DropdownButton<String>(isExpanded:true,value:_folder,items:[
            DropdownMenuItem(value:'',child:Text(t('all'))),
            for(final folder in(widget.folders.names.toList()..sort())) DropdownMenuItem(value:folder,child:Text(folder,overflow:TextOverflow.ellipsis)),
          ],onChanged:_busy?null:(v)=>setState(()=>_folder=v??'')),
        ])),
        if(_busy)const LinearProgressIndicator(),
        Expanded(child:files.isEmpty?Center(child:_UiText(t('empty'))):ListView.separated(
          padding:const EdgeInsets.fromLTRB(16,4,16,18),itemCount:files.length,
          separatorBuilder:(_,__)=>const Divider(height:1),
          itemBuilder:(ctx,index){
            final file=files[index];final chosen=_has(file);
            final ext=file.name.contains('.')?file.name.split('.').last.toUpperCase():'';
            final image=['JPG','JPEG','PNG','WEBP','HEIC','GIF'].contains(ext);
            return ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:6,vertical:3),
              leading:Container(width:45,height:49,decoration:BoxDecoration(color:colors.surfaceContainer,borderRadius:BorderRadius.circular(9)),
                child:image?ClipRRect(borderRadius:BorderRadius.circular(9),child:Image.file(File(file.path),fit:BoxFit.cover,cacheWidth:120,errorBuilder:(_,__,___)=>const Icon(Icons.image_outlined))):
                  ext=='PDF'?_InputPdfThumb(key:ValueKey(file.path),path:file.path,channel:widget.channel):Icon(Icons.description_outlined,color:colors.primary)),
              title:Text(file.name,maxLines:2,overflow:TextOverflow.ellipsis),
              subtitle:_UiText('$ext${file.size==null?'':' • ${(file.size!/1024).toStringAsFixed(1)} KB'}'),
              selected:chosen,onTap:_busy?null:()=>_toggle(file),
              trailing:Icon(chosen?Icons.check_circle:Icons.radio_button_unchecked,color:chosen?colors.primary:null),
            );
          })),
        if(widget.multiple && _selected.isNotEmpty) SizedBox(height:50,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:16),itemCount:_selected.length,separatorBuilder:(_,__)=>const SizedBox(width:6),itemBuilder:(_,i){final file=_selected[i];return InputChip(label:ConstrainedBox(constraints:const BoxConstraints(maxWidth:145),child:Text(file.name,overflow:TextOverflow.ellipsis)),onDeleted:_busy?null:()=>_toggle(file));})),
        SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(16),child:FilledButton(
          onPressed:_busy||_selected.isEmpty?null:()=>Navigator.pop(context,List<_ToolInput>.of(_selected)),
          child:_UiText('${_ui('Tamam')} (${_selected.length})')))),
      ]),
    ));
  }
}

class _InputPdfThumb extends StatefulWidget {
  final String path;
  final MethodChannel channel;
  const _InputPdfThumb({super.key,required this.path,required this.channel});
  @override
  State<_InputPdfThumb> createState()=>_InputPdfThumbState();
}
class _InputPdfThumbState extends State<_InputPdfThumb>{
  late final Future<Uint8List?> _image=widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':widget.path,'page':0,'maxSide':220});
  @override
  Widget build(BuildContext context)=>FutureBuilder<Uint8List?>(future:_image,builder:(ctx,snap)=>
    snap.hasData?Image.memory(snap.data!,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Icon(Icons.picture_as_pdf_outlined)):
    Icon(Icons.picture_as_pdf_outlined,color:Theme.of(context).colorScheme.primary));
}

String _ui(String text) => UiStringsV472.translate(text);
String _errorV664(Object e) {
  final raw=e is PlatformException?(e.message??e.code):e.toString();
  final clean=raw.replaceFirst(RegExp(r'^(Bad state: |Exception: )'),'');
  final translated=_ui(clean);
  if(UiStringsV472.language=='tr'||translated!=clean) return translated;
  if(RegExp(r'^Bulut işlemi başarısız \(HTTP [0-9]+\)\.$').hasMatch(clean))return _ui('Bulut işlemi başarısız.')+' ('+RegExp(r'[0-9]+').firstMatch(clean)!.group(0)!+')';
  return _ui('İşlem tamamlanamadı. Lütfen dosyayı ve izinleri kontrol edip tekrar deneyin.');
}

class _UiText extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  const _UiText(this.data, {this.style, this.textAlign, this.maxLines, this.overflow});
  @override
  Widget build(BuildContext context) => Text(
    UiStringsV472.translate(data, Localizations.localeOf(context).languageCode),
    style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow,
  );
}

String _cameraError(PlatformException e) {
  debugPrint('Camera error: ${e.code}: ${e.message}');
  return switch (e.code) {
    'SCAN_FOCUS' => 'Netlik sağlanamadı. Belgeye dokunup manuel çekin.',
    'CAM_PERM' => 'Kamera izni istendi, tekrar dene.',
    'CAM_NOT_READY' => 'Kamera hazir degil.',
    'CAM_CAPTURE' => 'Fotoğraf çekilemedi.',
    _ => 'Fotoğraf işlenemedi.',
  };
}


class _TospikBrandV56 extends StatelessWidget{
  final double size;
  const _TospikBrandV56({this.size=36});
  @override Widget build(BuildContext context)=>ClipRRect(borderRadius:BorderRadius.circular(9),
    child:Image.asset('assets/tospik_brand_v592.png',width:size,height:size,fit:BoxFit.contain));
}
class _TospikLogoV56 extends CustomPainter{
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/36,size.height/36);
    final paper=Path()..moveTo(11,7)..lineTo(21,7)..lineTo(27,13)..lineTo(27,26)..quadraticBezierTo(27,29,24,29)..lineTo(12,29)..quadraticBezierTo(9,29,9,26)..lineTo(9,10)..quadraticBezierTo(9,7,11,7)..close();
    canvas.drawPath(paper,Paint()..color=const Color(0xfff8f2de));
    canvas.drawPath(Path()..moveTo(21,7)..lineTo(21,13)..lineTo(27,13)..close(),Paint()..color=const Color(0xffe6b961));
    final stroke=Paint()..color=const Color(0xff12695e)..style=PaintingStyle.stroke..strokeWidth=1.8..strokeCap=StrokeCap.round;
    canvas.drawArc(const Rect.fromLTWH(12,14,12,13),math.pi,math.pi,false,stroke);
    canvas.drawLine(const Offset(12,21),const Offset(24,21),stroke);
    canvas.drawLine(const Offset(18,16),const Offset(18,21),stroke);
    final pdf=TextPainter(text:const TextSpan(text:'PDF',style:TextStyle(color:Color(0xffc62828),fontSize:5.7,fontWeight:FontWeight.w900,height:1)),textDirection:TextDirection.ltr)..layout();
    pdf.paint(canvas,Offset(18-pdf.width/2,23));
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _TospikLogoV56 oldDelegate)=>false;
}

/// Private key selection uses Android's document picker, not the application archive.
class CertificateDialogV682 extends StatefulWidget {
  final MethodChannel channel;
  const CertificateDialogV682({super.key,required this.channel});
  @override State<CertificateDialogV682> createState()=>_CertificateDialogV682State();
}
class _CertificateDialogV682State extends State<CertificateDialogV682> {
  final _password=TextEditingController();
  String? _uri;
  bool _picking=false;
  @override void dispose(){_password.clear();_password.dispose();super.dispose();}
  Future<void> _pick() async {
    setState(()=>_picking=true);
    try{
      final uri=await widget.channel.invokeMethod<String>('pickCertificateV682');
      if(mounted&&uri!=null)setState(()=>_uri=uri);
    }catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('Sertifika seçilemedi.','Certificate selection failed.','Zertifikatauswahl fehlgeschlagen.'))));}
    finally{if(mounted)setState(()=>_picking=false);}
  }
  @override Widget build(BuildContext context)=>AlertDialog(
    title:Text(_v670('Sertifikalı dijital imza','Certificate-based digital signature','Zertifikatsbasierte digitale Signatur')),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(_v670('Kaynak PDF imzalanır; bekleyen görsel düzenlemeler bu işleme dahil değildir. Önce onları kaydedin.','Signs the source PDF, not unsaved visual changes. Save those first.','Signiert die Quell-PDF, nicht ungespeicherte visuelle Änderungen. Diese zuerst speichern.')),
      const SizedBox(height:12),
      OutlinedButton.icon(onPressed:_picking?null:_pick,icon:Icon(_uri==null?Icons.key:Icons.check_circle_outline),label:Text(_uri==null?_v670('PKCS#12 seç (.p12 / .pfx)','Select PKCS#12 (.p12 / .pfx)','PKCS#12 wählen (.p12 / .pfx)'):_v670('Sertifika seçildi','Certificate selected','Zertifikat gewählt'))),
      TextField(controller:_password,obscureText:true,enableSuggestions:false,autocorrect:false,decoration:InputDecoration(labelText:_v670('Sertifika parolası','Certificate password','Zertifikatspasswort'))),
      const SizedBox(height:12),
      Text(_v670('Özel anahtar arşivlenmez. Sertifika güveni veya nitelikli imza statüsü garanti edilmez.','Private key is not archived. Trust or qualified signature status is not guaranteed.','Privater Schlüssel wird nicht archiviert. Vertrauen oder qualifizierter Signaturstatus werden nicht garantiert.')),
    ])),
    actions:[TextButton(onPressed:_picking?null:()=>Navigator.pop(context),child:const _UiText('İptal')),
      FilledButton(onPressed:_uri==null||_picking?null:()=>Navigator.pop(context,(_uri!,_password.text)),child:Text(_v670('Dijital olarak imzala','Sign digitally','Digital signieren')))]);
}

class _OfficeProgressArtV688 extends StatefulWidget {
  const _OfficeProgressArtV688({required this.progress});final double progress;
  @override State<_OfficeProgressArtV688> createState()=>_OfficeProgressArtV688State();
}
class _OfficeProgressArtV688State extends State<_OfficeProgressArtV688> with SingleTickerProviderStateMixin {
  late final AnimationController controller=AnimationController(vsync:this,duration:const Duration(milliseconds:1700));
  @override void didChangeDependencies(){super.didChangeDependencies();if(MediaQuery.disableAnimationsOf(context)){controller.stop();}else if(!controller.isAnimating){controller.repeat(reverse:true);}}
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:controller,builder:(_,__)=>CustomPaint(painter:_OfficeProgressPainterV688(controller.value,widget.progress)));
}
class _OfficeProgressPainterV688 extends CustomPainter {
  const _OfficeProgressPainterV688(this.phase,this.progress);final double phase,progress;
  @override void paint(Canvas canvas,Size size){
    final rect=RRect.fromRectAndRadius(Rect.fromLTWH(size.width*.18,3,size.width*.64,size.height-6),const Radius.circular(9));
    canvas.drawRRect(rect.shift(const Offset(2,3)),Paint()..color=const Color(0x30214C43));
    canvas.drawRRect(rect,Paint()..color=const Color(0xFFF9FBF2));
    canvas.drawRRect(rect,Paint()..color=const Color(0xFF087D66)..style=PaintingStyle.stroke..strokeWidth=1.6);
    for(int i=0;i<5;i++){final y=15.0+i*10;canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(size.width*.25,y,size.width*(i==0 ? .33 : .45),3),const Radius.circular(2)),Paint()..color=const Color(0x55397A61));}
    final scan=Rect.fromLTWH(size.width*.20,6+phase*(size.height-15),size.width*.60,5);canvas.drawRRect(RRect.fromRectAndRadius(scan,const Radius.circular(3)),Paint()..shader=const LinearGradient(colors:[Color(0x0000A878),Color(0xFF00A878),Color(0xFFF0CB68),Color(0x0000A878)]).createShader(scan));
  }
  @override bool shouldRepaint(_OfficeProgressPainterV688 old)=>old.phase!=phase||old.progress!=progress;
}
