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
# V5.7: original editorial design, example documents, task-specific illustrations.
import fitz
W,H=595,842
ink='#143C37'; green='#12695E'; rust='#A56B29'; cream='#F8F2DE'; muted='#54706F'; line='#D5DFD8'; white='#FFFFFF'; yellow='#F4D568'
def col(s):return HexColor(s)
def rect(c,x,y,w,h,fill,stroke=None,r=0):
 c.setFillColor(col(fill));c.setStrokeColor(col(stroke or fill))
 if r:c.roundRect(x,y,w,h,r,fill=1,stroke=int(stroke is not None))
 else:c.rect(x,y,w,h,fill=1,stroke=int(stroke is not None))
def txt(c,t,x,y,size=12,font='Body',color=ink):
 c.setFillColor(col(color));c.setFont(font,size);c.drawString(x,y,t)
def wrap(c,t,x,y,width,size=13,font='Body',color=ink,leading=None):
 for l in simpleSplit(t,font,size,width):
  txt(c,l,x,y,size,font,color);y-=leading or size*1.45
 return y
def rule(c,x,y,x2,y2,color=line,sw=1):
 c.setStrokeColor(col(color));c.setLineWidth(sw);c.line(x,y,x2,y2)
def logo(c,x,y,scale=1):
 rect(c,x,y,38*scale,38*scale,green,r=9*scale)
 rect(c,x+9*scale,y+7*scale,18*scale,23*scale,cream,r=3*scale)
 c.setFillColor(col('#E6B961'))
 p=c.beginPath();p.moveTo(x+21*scale,y+30*scale);p.lineTo(x+21*scale,y+24*scale);p.lineTo(x+27*scale,y+24*scale);p.close();c.drawPath(p,fill=1,stroke=0)
 c.setStrokeColor(col(green));c.setLineWidth(1.8*scale)
 c.arc(x+12*scale,y+10*scale,x+24*scale,y+24*scale,0,180)
 c.line(x+12*scale,y+17*scale,x+24*scale,y+17*scale)
 c.line(x+18*scale,y+17*scale,x+18*scale,y+22*scale)
 txt(c,'PDF',x+10*scale,y+9*scale,5.7*scale,'Bold','#C62828')
 txt(c,'TospikPDF',x+48*scale,y+10*scale,15*scale,'Bold',white)
def doc(c,x,y,w,h,title,rows,accent=green):
 rect(c,x+5,y-5,w,h,'#E1E7DE',r=6);rect(c,x,y,w,h,white,line,r=6)
 rect(c,x+12,y+h-19,w-24,5,accent,r=2)
 yy=y+h-37
 yy=wrap(c,title,x+12,yy,w-24,max(9,w/15),'Bold',ink,13)-5
 for row in rows:
  if yy<y+14:break
  yy=wrap(c,row,x+12,yy,w-24,max(7,min(11,w/19)),'Body',muted,13)-4
 return yy
def example(c,x,y,w,h,lang):
 labels={'tr':('Atölye planı',['Salı • 10:00','Malzeme: kâğıt ve kalem','Toplantı: 14:30','Teslim: Cuma','Not: taslak kontrolü']),
 'en':('Studio plan',['Tuesday • 10:00','Materials: paper and pen','Meeting: 14:30','Delivery: Friday','Note: review draft']),
 'de':('Atelierplan',['Dienstag • 10:00','Material: Papier und Stift','Termin: 14:30','Abgabe: Freitag','Notiz: Entwurf prüfen'])}[lang]
 return doc(c,x,y,w,h,*labels)
def arrow(c,x,y,x2,y2):
 rule(c,x,y,x2,y2,rust,2);rule(c,x2,y2,x2-7,y2+4,rust,2);rule(c,x2,y2,x2-7,y2-4,rust,2)
def header(c,i):
 rect(c,0,0,W,H,cream);rect(c,0,782,W,60,ink);logo(c,36,794,.8)
 rule(c,36,53,559,53);txt(c,'TOSPIK PDF  /  V5.7',36,32,9,'Bold',muted);txt(c,f'{i:02} / 15',506,32,9,'Bold',muted)
def practice(c,lang):
 a={'tr':('DENEME BELGESİ','Haftalık çalışma planı','Görev','Sorumlu','Durum',['Taslağı hazırla','Metni kontrol et','PDF olarak kaydet'],['Deniz','Alex','Mira'],'İmza / not alanı'),
 'en':('PRACTICE DOCUMENT','Weekly work plan','Task','Owner','Status',['Prepare the draft','Review the text','Save as PDF'],['Deniz','Alex','Mira'],'Signature / notes'),
 'de':('ÜBUNGSDOKUMENT','Wochenplan','Aufgabe','Person','Status',['Entwurf erstellen','Text prüfen','Als PDF speichern'],['Deniz','Alex','Mira'],'Unterschrift / Notizen')}[lang]
 rect(c,36,92,523,385,white,line,r=12);txt(c,a[0],56,446,10,'Bold',rust);txt(c,a[1],56,414,21,'Bold')
 rect(c,56,367,483,29,green)
 for x,t in zip([66,310,425],a[2:5]):txt(c,t,x,377,11,'Bold',white)
 for i,(task,who) in enumerate(zip(a[5],a[6])):
  yy=335-i*42;rect(c,56,yy-9,483,40,cream if i%2==0 else white);txt(c,task,66,yy+5,11);txt(c,who,310,yy+5,11);rect(c,433,yy+2,12,12,white,green)
 txt(c,a[7],56,196,12,'Bold');rule(c,56,142,539,142)
def tools(c,lang):
 names={
 'tr':[['PDF Birleştir','PDF Ayır','PDF Sıkıştır','PDF Döndür','Sayfa Numaraları','Filigran','PDF İmzala','PDF Oluştur','PDF’yi Düzenle','PDF Kilidini Aç','PDF’yi Koru','PDF Organize Et','PDF’yi Onar','PDF’yi Kırp'],
 ['PDF → Word','Word → PDF','OCR PDF','TXT Dışa Aktar','PDF → PowerPoint','PDF → Excel','PowerPoint → PDF','Excel → PDF','PDF → PDF/A','Metinden DOCX'],
 ['PDF → JPG','JPG → PDF','Resim Sıkıştır','JPG’ye Dönüştür','JPG’den Dönüştür','Resmi Boyutlandır','Tarayıcı']],
 'en':[['Merge PDF','Split PDF','Compress PDF','Rotate PDF','Page numbers','Watermark','Sign PDF','Create PDF','Edit PDF','Unlock PDF','Protect PDF','Organize PDF','Repair PDF','Crop PDF'],
 ['PDF → Word','Word → PDF','OCR PDF','Export TXT','PDF → PowerPoint','PDF → Excel','PowerPoint → PDF','Excel → PDF','PDF → PDF/A','Text to DOCX'],
 ['PDF → JPG','JPG → PDF','Compress image','Convert to JPG','Convert from JPG','Resize image','Scanner']],
 'de':[['PDF verbinden','PDF trennen','PDF komprimieren','PDF drehen','Seitenzahlen','Wasserzeichen','PDF unterschreiben','PDF erstellen','PDF bearbeiten','PDF entsperren','PDF schützen','PDF organisieren','PDF reparieren','PDF zuschneiden'],
 ['PDF → Word','Word → PDF','OCR PDF','TXT exportieren','PDF → PowerPoint','PDF → Excel','PowerPoint → PDF','Excel → PDF','PDF → PDF/A','Text zu DOCX'],
 ['PDF → JPG','JPG → PDF','Bild komprimieren','In JPG umwandeln','Aus JPG umwandeln','Bildgröße ändern','Scanner']]}[lang]
 for j,group in enumerate(names):
  x=36+j*176;rect(c,x,112,166,382,white,line,r=9);rect(c,x,460,166,34,green,r=8)
  txt(c,['PDF','OFFICE',{'tr':'GÖRSEL','en':'IMAGE','de':'BILD'}[lang]][j],x+12,472,12,'Bold',white)
  for k,t in enumerate(group):
   yy=438-k*22;txt(c,t,x+9,yy,9.3,'Body');rule(c,x+9,yy-7,x+157,yy-7)
def illustration(c,i,lang,steps):
 # Deliberately different visual examples, rather than a repeated placeholder.
 if i==14:practice(c,lang);return
 if i==15:tools(c,lang);return
 rect(c,36,92,523,390,'#E6EDE4',r=15)
 labels=steps.split('|')
 if i in (2,9,10,11,12):
  for j,label in enumerate(labels):
   x=57+j*169
   doc(c,x,169,143,224,label,[['PDF','JPG','DOCX'][j],'01  /  02','•  •  •'],[green,rust,muted][j])
   if j<2:arrow(c,x+146,277,x+165,277)
  if i==10:
   for j in range(3):txt(c,str(3-j),112+j*169,140,21,'Bold',rust)
 elif i in (3,4):
  for j in range(3):
   x=54+j*168;example(c,x,156,145,250,lang)
   if i==3:
    for xx,yy,dx,dy in [(x-5,151,1,1),(x+150,151,-1,1),(x-5,411,1,-1),(x+150,411,-1,-1)]:
     rule(c,xx,yy,xx+dx*18,yy,rust,3);rule(c,xx,yy,xx,yy+dy*18,rust,3)
   elif j>0:
    rect(c,x+12,178,121,8,'#778C87' if j==1 else '#182827')
   txt(c,labels[j],x,128,10,'Bold')
 elif i in (5,6,7,8):
  example(c,83,124,266,326,lang)
  if i in (5,6):
   rect(c,96,349,192,15,yellow);txt(c,{'tr':'Önemli not','en':'Important note','de':'Wichtige Notiz'}[lang],99,351,10,'Bold')
   c.setStrokeColor(col(rust));c.setLineWidth(3);c.roundRect(97,291,186,35,5,stroke=1,fill=0)
   p=c.beginPath();p.moveTo(108,210);p.curveTo(148,264,168,173,210,226);p.curveTo(247,261,274,201,307,241);c.drawPath(p)
  if i==7:
   p=c.beginPath();p.moveTo(111,210);p.curveTo(142,277,173,180,185,234);p.curveTo(200,265,215,181,300,218);c.setStrokeColor(col(green));c.setLineWidth(2);c.drawPath(p);rule(c,103,198,325,198)
  if i==8:
   for yy,ww in [(371,135),(341,176),(311,113)]:rect(c,94,yy,ww,14,'#BFDDE0',green,r=2)
  for j,label in enumerate(labels):
   rect(c,370,392-j*87,166,64,white,r=9);wrap(c,label,382,428-j*87,142,13,'Bold',green,16)
 elif i==13:
  for j,label in enumerate(labels):
   rect(c,65,363-j*90,465,67,white,r=9);rect(c,80,378-j*90,39,39,green,r=10);txt(c,'✓',89,389-j*90,19,'Bold',white);txt(c,label,137,391-j*90,16,'Bold')
for lang,sections in data.items():
 # Revised file access and editing guidance in the actual languages.
 sections[1]= (sections[1][0],sections[1][1],{'tr':'İzin verirsen cihazdaki belgeler otomatik listelenir. İzin vermezsen dosya seçici ve klasör bağlantısı kullanılabilir.','en':'Allow file access to list device documents automatically. Without it, use the file picker or connect a folder.','de':'Mit Dateizugriff werden Gerätedokumente automatisch angezeigt. Ohne ihn stehen Dateiauswahl und Ordnerverbindung bereit.'}[lang],sections[1][3])
 sections[5]=(sections[5][0],sections[5][1],{'tr':'Silgi, çizimin yalnızca dokunduğun bölümünü siler. Şekiller menüsünden çizgi, daire ve dikdörtgen ekle.','en':'Erase only the part of a drawing you touch. Add lines, circles and rectangles from Shapes.','de':'Radiere nur den berührten Teil einer Zeichnung. Füge Linien, Kreise und Rechtecke über Formen hinzu.'}[lang],sections[5][3])
 sections[12]=(sections[12][0],sections[12][1],{'tr':'Geniş erişim isteğe bağlıdır. Belgeler yalnızca açıldığında arşive kopyalanır; orijinal dosyalar değiştirilmez.','en':'Broad access is optional. Files are copied into the archive only when opened; original files are not changed.','de':'Der breite Zugriff ist optional. Dateien werden erst beim Öffnen ins Archiv kopiert; Originale bleiben unverändert.'}[lang],sections[12][3])
 sections[14]=({'tr':'Bütün araçlar, tek uygulama','en':'All tools, one app','de':'Alle Werkzeuge, eine App'}[lang],{'tr':'Belge araçları ve ayrı tarayıcı sekmesi.','en':'Document tools plus the scanner tab.','de':'Dokumentwerkzeuge und der eigene Scanner-Tab.'}[lang],{'tr':'Araçlar ekranında ihtiyacın olan işlemi seç.','en':'Choose the action you need in the Tools tab.','de':'Wähle die gewünschte Aktion im Werkzeug-Tab.'}[lang],sections[14][3])
 c=canvas.Canvas(str(out/f'guide_{lang}.pdf'),pagesize=(W,H));c.setTitle('Tospik PDF V5.7');c.setAuthor('Tospik PDF')
 for i,(title,lead,desc,steps) in enumerate(sections,1):
  if i==1:
   rect(c,0,0,W,H,ink);logo(c,42,752,1.15);rect(c,42,692,116,28,rust,r=14);txt(c,'V5.7  /  GUIDE',54,702,10,'Bold',white)
   y=wrap(c,title,42,634,499,47,'Bold',white,54)-16
   wrap(c,lead,44,y,475,19,'Body','#D6E4DC',28)
   for j,(x,yy,angle) in enumerate([(347,156,-10),(255,106,7),(129,114,-4)]):
    c.saveState();c.translate(x,yy);c.rotate(angle);example(c,0,0,175,252,lang);c.restoreState()
   txt(c,{'tr':'TARA  /  DÜZENLE  /  SAKLA','en':'SCAN  /  EDIT  /  ORGANIZE','de':'SCANNEN  /  BEARBEITEN  /  ORDNEN'}[lang],42,51,13,'Bold','#D6E4DC')
  else:
   header(c,i);txt(c,f'{i-1:02}',36,740,17,'Bold',rust)
   y=wrap(c,title,36,699,523,31,'Bold',ink,37)-8
   y=wrap(c,lead,36,y,523,15,'Body',ink,22)-11
   wrap(c,desc,36,y,523,12,'Body',muted,18)
   illustration(c,i,lang,steps)
  c.showPage()
 c.save()
 with fitz.open(out/f'guide_{lang}.pdf') as pdf:
  pdf[0].get_pixmap(matrix=fitz.Matrix(.65,.65),alpha=False).save(str(out/f'cover_{lang}.jpg'))
