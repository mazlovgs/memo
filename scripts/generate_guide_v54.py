from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit
from pathlib import Path
pdfmetrics.registerFont(TTFont("Body","/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"))
pdfmetrics.registerFont(TTFont("Bold","/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"))
out=Path('native/tospik_v54')
# Each independently authored language has 15 specific sections.
data={
'tr':[
('Tospik PDF ile tanış','Belgelerini tara, düzenle, dönüştür ve tek bir yerde sakla.','Bu kılavuzu açtığın anda uygulamayı denemeye başlayabilirsin.','Tara|Düzenle|Kaydet'),
('Belgelerini bul','Ana sayfadaki İndirmeler bölümünde erişilebilir cihaz dosyaları görünür.','Klasör bağla ile bir klasöre kalıcı okuma izni ver. Açılan dosyalar arşive kopyalanır.','İndirmeler|Açıldı|İşlendi'),
('Kamera ile tara','Kâğıdı düz bir yere koy ve dört köşenin kadrajda kalmasını sağla.','Tarayıcıdan belgeyi yakala, kırpmayı kontrol et ve sayfaları kaydet.','Çek|Kırp|Kaydet'),
('Filtreleri kullan','Belgeye göre renkli, gri veya siyah-beyaz filtreyi seç.','Asıl görüntüyü de kontrol et; okunabilirlik bazı belgelerde renk kadar önemlidir.','Renkli|Gri|Siyah-beyaz'),
('PDF düzenle','PDF düzenleyiciyi aç ve belge üzerinde metin, resim veya çizim ekle.','Önizlemeyi açarak kaydetmeden önce sonucu kontrol et.','Metin|Resim|Önizleme'),
('Kalem ve vurgulama','Kalemi seç, rengini ve kalınlığını ayarla. Parmağınla sayfa üzerinde çiz.','Vurgula ile önemli alanı işaretle. Dikdörtgen ile bir bölümü çerçevele.','Kalem|Vurgula|Şekil'),
('İmza ekle','İmza çiz aracını aç ve kendi imzanı oluştur.','İmzayı belgeye yerleştir, boyutunu ve açısını ayarla. Bu özellik sertifikalı dijital imza değildir.','Çiz|Yerleştir|Döndür'),
('OCR ile metin bul','Metni değiştir seçeneği sayfada tanınan metinleri gösterir.','Kelime bazında tara daha küçük seçimler sağlar. Taranmış metin değişiklikleri görsel olabilir.','Tara|Seç|Kontrol et'),
('PDF birleştir','Birden fazla PDF seç. Sayfaları liste veya ızgarada incele.','Bir sayfayı basılı tutup sürükle veya sıra oklarını kullan. Sonucu yeni bir PDF olarak kaydet.','Seç|Sırala|Birleştir'),
('PDF ayır ve organize et','Sayfa aralığı seçebilir veya tek tek sayfaları ayırabilirsin.','Organize et aracında sayfaları döndür, çoğalt, sil veya yeniden sırala.','Ayır|Döndür|Sırala'),
('Dosya dönüştür','Desteklenen PDF, Office ve görsel dönüştürme araçlarını kullan.','Karmaşık tablolar ve yazı tipleri dönüştürmede değişebilir. Sonucu mutlaka açıp kontrol et.','Seç|Dönüştür|Kontrol et'),
('Dosyaları yönet','Arşivde klasör oluştur, dosyaları ada veya tarihe göre sırala.','Çalıştığın dosyaları uzun basarak ilgili araçlarla açabilirsin.','Klasör|Ara|Paylaş'),
('Gizlilik ve izinler','Tospik yalnızca Android’in izin verdiği dosyaları görebilir.','Klasör yetkisi vermek, telefonun tamamına erişim vermek değildir. Belgeyi paylaşmadan önce kontrol et.','İzin|Kopya|Kontrol'),
('Deneme alanı','Bu sayfayı PDF düzenleyicide aç. Kalemle çiz, bir metin ekle veya alanı vurgula.','Geri al ve yinele araçlarını dene. Kaydettiğinde ayrı bir dosya oluşur.','Kalem|Metin|Geri al'),
('Hazırsın!','Artık kendi belgelerinle çalışabilirsin.','Bu kılavuz sana her zaman ana sayfadan ulaşılabilir. Not ve kontrol listesi şablonlarını da deneyebilirsin.','Tara|Düzenle|Paylaş')],
'en':[
('Meet Tospik PDF','Scan, edit, convert and organize documents in one place.','Open this guide to start practising in the app.','Scan|Edit|Save'),
('Find your documents','Accessible device documents appear in the Downloads section.','Connect a folder to grant lasting read access. Opened files are copied to your library.','Downloads|Opened|Processed'),
('Scan with the camera','Put the sheet on a flat surface and keep all four corners in view.','Capture it in the scanner, check the crop and save your pages.','Capture|Crop|Save'),
('Use scan filters','Choose color, grayscale or black and white for the document.','Check the original image as well; readability matters more than a strong effect.','Color|Gray|B&W'),
('Edit PDF','Open the PDF editor and add text, images or drawings on the page.','Use the output preview before saving.','Text|Image|Preview'),
('Pen and highlight','Select Pen, choose a color and thickness, then draw on the page.','Highlight important areas or use Rectangle to outline a section.','Pen|Highlight|Shape'),
('Add a signature','Open Draw signature and create your own signature.','Place it on the page, adjust its size and angle. This is not a certified digital signature.','Draw|Place|Rotate'),
('Find text with OCR','Replace text shows the words or lines recognized on the page.','Word recognition allows smaller selections. Edits to scanned text may be visual only.','Recognize|Select|Review'),
('Merge PDFs','Choose multiple PDFs and inspect their pages in a list or grid.','Hold a page and drag it, or use the arrows. Save the result as a new PDF.','Select|Order|Merge'),
('Split and organize','Select page ranges or extract individual pages.','Use Organize to rotate, duplicate, delete or reorder pages.','Split|Rotate|Order'),
('Convert files','Use the supported PDF, Office and image conversion tools.','Complex tables and fonts may change during conversion. Always inspect the result.','Select|Convert|Review'),
('Manage your files','Create folders in the library and sort files by name or date.','Long-press a saved file to choose a compatible tool.','Folder|Search|Share'),
('Privacy and access','Tospik can only see files permitted by Android.','Connecting a folder does not grant access to the whole phone. Review documents before sharing.','Access|Copy|Review'),
('Practice here','Open this page in the PDF editor. Draw, add text or highlight an area.','Try Undo and Redo. Saving creates a separate file.','Pen|Text|Undo'),
('You are ready!','Start working with your own documents.','Return to this guide from the home screen and try the note and checklist templates.','Scan|Edit|Share')],
'de':[
('Tospik PDF kennenlernen','Scanne, bearbeite, konvertiere und verwalte Dokumente an einem Ort.','Öffne diese Anleitung und probiere die App direkt aus.','Scannen|Bearbeiten|Speichern'),
('Dokumente finden','Zugängliche Gerätedokumente erscheinen im Bereich Downloads.','Verbinde einen Ordner für dauerhaften Lesezugriff. Geöffnete Dateien werden ins Archiv kopiert.','Downloads|Geöffnet|Bearbeitet'),
('Mit der Kamera scannen','Lege das Blatt flach hin und behalte alle vier Ecken im Bild.','Erfasse das Dokument, prüfe den Zuschnitt und speichere die Seiten.','Erfassen|Zuschnitt|Speichern'),
('Scanfilter verwenden','Wähle Farbe, Graustufen oder Schwarzweiß passend zum Dokument.','Prüfe auch das Originalbild. Lesbarkeit ist wichtiger als ein starker Effekt.','Farbe|Grau|S/W'),
('PDF bearbeiten','Öffne den PDF-Editor und füge Text, Bilder oder Zeichnungen hinzu.','Prüfe das Ergebnis in der Vorschau, bevor du es speicherst.','Text|Bild|Vorschau'),
('Stift und Markierung','Wähle den Stift, Farbe und Strichstärke und zeichne auf der Seite.','Markiere wichtige Bereiche oder umrahme sie mit einem Rechteck.','Stift|Markieren|Form'),
('Unterschrift hinzufügen','Öffne das Werkzeug zum Zeichnen deiner eigenen Unterschrift.','Platziere sie und passe Größe und Winkel an. Dies ist keine zertifizierte digitale Signatur.','Zeichnen|Platzieren|Drehen'),
('Text mit OCR finden','Text ersetzen zeigt erkannte Wörter oder Zeilen der Seite.','Die Worterkennung erlaubt kleinere Auswahlen. Änderungen an Scans können rein visuell sein.','Erkennen|Auswählen|Prüfen'),
('PDFs zusammenführen','Wähle mehrere PDFs und prüfe die Seiten in Liste oder Raster.','Halte eine Seite gedrückt und ziehe sie oder nutze die Pfeile. Speichere eine neue PDF-Datei.','Wählen|Sortieren|Verbinden'),
('PDF trennen und ordnen','Wähle Seitenbereiche oder extrahiere einzelne Seiten.','Beim Organisieren kannst du Seiten drehen, duplizieren, löschen und umsortieren.','Trennen|Drehen|Sortieren'),
('Dateien konvertieren','Nutze die unterstützten PDF-, Office- und Bildwerkzeuge.','Komplexe Tabellen und Schriften können sich ändern. Prüfe immer das Ergebnis.','Wählen|Konvertieren|Prüfen'),
('Dateien verwalten','Erstelle Archivordner und sortiere Dateien nach Name oder Datum.','Halte eine gespeicherte Datei gedrückt, um ein passendes Werkzeug zu wählen.','Ordner|Suche|Teilen'),
('Datenschutz und Zugriff','Tospik sieht nur Dateien, die Android freigibt.','Ein verbundener Ordner erlaubt keinen Zugriff auf das ganze Telefon. Prüfe Dateien vor dem Teilen.','Zugriff|Kopie|Prüfen'),
('Hier ausprobieren','Öffne diese Seite im PDF-Editor. Zeichne, ergänze Text oder markiere einen Bereich.','Teste Rückgängig und Wiederholen. Beim Speichern entsteht eine separate Datei.','Stift|Text|Rückgängig'),
('Du bist bereit!','Arbeite jetzt mit deinen eigenen Dokumenten.','Die Anleitung bleibt auf der Startseite verfügbar. Probiere auch Notiz- und Checklisten-Vorlagen.','Scannen|Bearbeiten|Teilen')]
}
W,H=595,842
navy='#202938'; muted='#586777'; accent='#94504a'; soft='#F5E9E5'; pale='#F1F4F7'
def box(c,x,y,w,h,fill,stroke=None,r=12):
 c.setFillColor(HexColor(fill));c.setStrokeColor(HexColor(stroke or fill));c.roundRect(x,y,w,h,r,fill=1,stroke=int(stroke is not None))
def txt(c,t,x,y,size=13,font='Body',color=navy):
 c.setFont(font,size);c.setFillColor(HexColor(color));c.drawString(x,y,t)
def wrap(c,t,x,y,width,size=15,font='Body',color=navy,leading=23):
 for line in simpleSplit(t,font,size,width):
  txt(c,line,x,y,size,font,color);y-=leading
 return y
def header(c,i,n):
 c.setFillColor(HexColor('#FFFFFF'));c.rect(0,0,W,H,fill=1,stroke=0)
 box(c,36,765,39,39,accent,r=10);txt(c,'T',48,776,24,'Bold','#FFFFFF')
 txt(c,'Tospik PDF',86,779,16,'Bold')
 c.setStrokeColor(HexColor('#DDE2E7'));c.line(36,750,559,750);c.line(36,57,559,57)
 txt(c,'Tospik PDF  /  V5.4',36,36,9,'Body',muted);txt(c,f'{i:02} / {n:02}',500,36,9,'Bold',muted)
def flow(c,labels,y):
 for j,label in enumerate(labels.split('|')):
  x=36+j*180;box(c,x,y,163,76,pale,r=11)
  txt(c,str(j+1),x+12,y+48,12,'Bold',accent)
  wrap(c,label,x+12,y+25,142,12,'Bold',navy,15)
for lang,sections in data.items():
 c=canvas.Canvas(str(out/f'guide_{lang}.pdf'),pagesize=(W,H))
 c.setTitle('Tospik PDF')
 for i,(title,lead,desc,steps) in enumerate(sections,1):
  header(c,i,15)
  y=wrap(c,title,36,702,523,29,'Bold',navy,36)-21
  y=wrap(c,lead,36,y,523,17,'Body',navy,25)-15
  box(c,36,y-100,523,100,soft)
  wrap(c,desc,52,y-25,491,13,'Body',navy,20)
  flow(c,steps,y-205)
  # Page illustration / practical area.
  top=y-235
  if i==14:
   box(c,36,85,523,top-85,'#FFFFFF','#CCD3DB',r=8)
   for yy in range(120,int(top-20),34):
    c.setStrokeColor(HexColor('#DDE2E7'));c.line(55,yy,540,yy)
  else:
   box(c,36,90,523,top-90,pale)
   # Illustrated document, selection and editing marks, not a copied app UI.
   px=190;py=112;pw=217;ph=max(95,top-125)
   box(c,px,py,pw,ph,'#FFFFFF','#D0D9E1',r=7)
   c.setStrokeColor(HexColor('#C8D1DA'));c.setLineWidth(4)
   for k in range(5):
    yy=py+ph-24-k*18
    if yy>py+15:c.line(px+22,yy,px+pw-22-(k%2)*30,yy)
   if i in (5,6,7,8):
    c.setFillColor(HexColor('#FBE79A'));c.rect(px+18,py+ph-51,pw-36,15,fill=1,stroke=0)
    c.setStrokeColor(HexColor(accent));c.setLineWidth(2);c.roundRect(px+18,py+10,pw-36,25,5,fill=0,stroke=1)
  c.showPage()
 c.save()
 for kind in ['notes','checklist']:
  name={'tr':['Not sayfası','Kontrol listesi'],'en':['Notes','Checklist'],'de':['Notizseite','Checkliste']}[lang][kind=='checklist']
  c=canvas.Canvas(str(out/f'{kind}_{lang}.pdf'),pagesize=(W,H));header(c,1,1);txt(c,name,36,695,29,'Bold')
  for y in range(644,95,-36):
   if kind=='checklist':
    c.setStrokeColor(HexColor(accent));c.rect(42,y-4,14,14,stroke=1,fill=0)
   c.setStrokeColor(HexColor('#CBD5DF'));c.setLineWidth(.7);c.line(70 if kind=='checklist' else 36,y,559,y)
  c.showPage();c.save()
