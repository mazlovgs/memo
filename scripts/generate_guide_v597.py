"""Original editorial field guide and compact practical workbook, in TR/EN/DE."""
from pathlib import Path
import fitz
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.utils import simpleSplit
from PIL import Image
pdfmetrics.registerFont(TTFont("Body","/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"))
pdfmetrics.registerFont(TTFont("Bold","/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"))
base=Path('native/tospik_v54');logo=Path('native/tospik_launcher_v57.png')
W,H=595,842
green='#12483F'; dark='#13362E'; gold='#D8AF58'; red='#B94042'; paper='#F6F4ED'; line='#D3DCD2'; gray='#46645A'
D={
'tr':[
('Belgelerin için tek çalışma alanı','Kâğıttan dijital belgeye, adım adım.','Tara • Düzenle • Dönüştür • Sakla'),
('Kamera ile belge tara','Kâğıdın dört köşesi görünür olsun. Otomatik algılama sonrası kırpmayı ve netliği denetle. Algılama takılırsa manuel çekimi kullan.','Tarayıcı → Çekim → Filtre → Kaydet'),
('PDF üzerinde çalış','Kalem, metin, resim ve imza ekle. Silgiyi çizginin üzerinde sürükle; geri al ile son hareketi geri al.','Düzenle → Önizleme → Kaydet'),
('Metin ve OCR','Metin katmanı destekleniyorsa mevcut yazı tipi ve renk korunabilir. Tarama görselinde OCR ile tanınan metin düzenlemesi yaklaşık görünür; asıl içerik kalabilir.','Özgün metin / OCR görsel düzenleme'),
('Sayfaları yeniden düzenle','Birleştir, ayır, döndür ve sırala. Çıktı önizlemesini kontrol et; orijinal dosyaları sakla.','Seç → Sırala → Yeni PDF'),
('Dosya dönüştür','PDF, Office ve görsel biçimleri arasında desteklenen araçları kullan. Karmaşık biçimler değişebilir.','Dosyayı seç → Dönüştür → İncele'),
('Sıfırdan belge oluştur','Boş sayfa, çizgili notlar, kontrol listesi, nota defteri ve diğer şablonları seç. Kağıt boyutunu ve rengi ayarla.','Şablon → Önizleme → Oluştur'),
('Dosyaların nerede?','Cihaz erişimi isteğe bağlıdır. Android dosya seçiciyle bulut sağlayıcının hesabından belge seçebilirsin; doğrudan eşitleme değildir.','İndirmeler / Arşiv / Dosya seçici'),
('Birlikte deneyelim','Bu örnek sayfayı düzenleyicide aç. İki görevi işaretle, kenara bir not yaz, ardından geri al ve kaydet.','Çalışma planı'),
('Premium ve son kontrol','Premium ekranından üyelik durumunu ve mevcut planları incele. Paylaşmadan önce belgeyi ve kişisel bilgileri kontrol et; orijinali sakla.','Üyelik → Kontrol → Paylaş')],
'en':[
('One workspace for your documents','From paper to digital documents, step by step.','Scan • Edit • Convert • Organize'),
('Scan with your camera','Keep all four corners visible. After automatic detection, check the crop and sharpness. If detection stalls, use manual capture.','Scanner → Capture → Filter → Save'),
('Work on the PDF','Add pen marks, text, images and signatures. Drag the eraser along a stroke and undo the last gesture if needed.','Edit → Preview → Save'),
('Text and OCR','Supported text layers can retain original fonts and colors. OCR edits on scanned images are approximate visual changes; original content may remain.','Original text / visual OCR edit'),
('Rearrange pages','Merge, split, rotate and reorder. Review the output and keep original files.','Select → Order → New PDF'),
('Convert files','Use supported PDF, Office and image conversion tools. Complex formatting can change.','Select → Convert → Review'),
('Create a document','Choose blank pages, ruled notes, checklists, music staff or another template. Set paper size and color.','Template → Preview → Create'),
('Where are your files?','Device access is optional. Android’s picker can select files from your cloud provider; it is not direct synchronization.','Downloads / Library / Picker'),
('Try it here','Open this sample in the editor. Mark two tasks, write a note, then try Undo and Save.','Work plan'),
('Premium and final check','Review membership status and available plans on the Premium screen. Before sharing, check the document and personal information; keep the original.','Membership → Review → Share')],
'de':[
('Ein Arbeitsbereich für Dokumente','Vom Papier zum digitalen Dokument, Schritt für Schritt.','Scannen • Bearbeiten • Umwandeln • Ordnen'),
('Mit der Kamera scannen','Alle vier Ecken sichtbar halten. Nach der automatischen Erkennung Zuschnitt und Schärfe prüfen. Bei Problemen manuell erfassen.','Scanner → Erfassen → Filter → Speichern'),
('Auf dem PDF arbeiten','Stift, Text, Bilder und Unterschriften ergänzen. Den Radierer über die Linie ziehen; den letzten Vorgang rückgängig machen.','Bearbeiten → Vorschau → Speichern'),
('Text und OCR','Bei unterstütztem Text bleiben Schrift und Farbe erhalten. OCR-Änderungen in Scans sind visuelle Annäherungen; Originalinhalte können bleiben.','Originaltext / visuelle OCR-Bearbeitung'),
('Seiten neu ordnen','Verbinden, trennen, drehen und sortieren. Ausgabe prüfen und Originaldateien behalten.','Wählen → Ordnen → Neues PDF'),
('Dateien umwandeln','Unterstützte PDF-, Office- und Bildwerkzeuge nutzen. Komplexe Formatierungen können sich ändern.','Wählen → Umwandeln → Prüfen'),
('Dokument erstellen','Leere Seiten, Notizen, Checklisten, Notenblatt oder andere Vorlagen wählen. Papierformat und Farbe einstellen.','Vorlage → Vorschau → Erstellen'),
('Wo sind die Dateien?','Gerätezugriff ist optional. Über die Android-Dateiauswahl können Cloud-Dateien gewählt werden; keine direkte Synchronisierung.','Downloads / Archiv / Dateiauswahl'),
('Hier ausprobieren','Diese Seite im Editor öffnen. Zwei Aufgaben markieren, eine Notiz schreiben, dann Rückgängig und Speichern testen.','Arbeitsplan'),
('Premium und letzte Kontrolle','Mitgliedschaft und verfügbare Tarife im Premium-Bereich prüfen. Vor dem Teilen Dokument und persönliche Daten prüfen; Original behalten.','Mitgliedschaft → Prüfen → Teilen')]
}
Q={
'tr':[
('İlk belgen, birkaç dokunuş','Bir dosya seç, kameradan tara veya boş bir PDF oluştur. Bu yedi sayfada kendi iş akışını keşfet.','Bir başlangıç seç'),
('Kâğıdı dijitale taşı','Kâğıt, ekran veya düz ambalaj yüzeyinin kenarlarını görünür tut. Otomatik çekimden sonra köşeleri düzeltip filtreyi seç.','Tara → Köşeleri kontrol et'),
('Belgene kendi dokunuşunu kat','Kalemle bir bölümü vurgula, bir imza veya kısa not ekle. Silgiyle çizgiyi düzelt ve sonucu yeni dosya olarak kaydet.','İşaretle → Düzenle → Kaydet'),
('Sayfaları tek dosyada topla','Birleştirme ve sıralama araçlarıyla birden fazla sayfayı düzenli bir PDF’ye dönüştür.','Dosyaları seç → Sırala'),
('Kendi çalışma sayfanı hazırla','Not, çizgili sayfa, kontrol listesi veya nota şablonu seç. Sayfanı ihtiyaçlarına göre düzenle.','Şablon seç → Oluştur'),
('Küçük bir alıştırma','Aşağıdaki kutuları PDF düzenleyicide işaretle. Not alanına bir cümle yaz; böylece araçları gerçek bir belge üzerinde denemiş olursun.','Bu sayfayı düzenle'),
('Hazırsın!','Dosyalarını aç, paylaş veya arşivle. Premium avantajlarını istediğin zaman inceleyebilirsin; temel işlerin için üyelik zorunlu değildir.','Belgelerine dön')],
'en':[
('Your first document, in a few taps','Choose a file, scan with your camera, or create a blank PDF. Discover your own workflow in seven pages.','Choose a starting point'),
('Bring paper into digital form','Keep the edges of a sheet, screen or flat package visible. After automatic capture, check corners and choose a filter.','Scan → Check corners'),
('Make the document your own','Highlight a section, add a signature or note. Use the eraser to correct a stroke and save a new document.','Mark → Edit → Save'),
('Collect pages in one file','Use merge and reorder tools to arrange several pages into a single PDF.','Select files → Reorder'),
('Prepare your own work page','Choose notes, ruled paper, a checklist or music staff. Adjust the page for your needs.','Choose a template → Create'),
('A small exercise','Tick the boxes below in the PDF editor. Write a sentence in the notes area to practise on a real document.','Edit this page'),
('You are ready!','Open, share or archive files. Explore Premium whenever you like; membership is not required for basic tasks.','Return to your documents')],
'de':[
('Dein erstes Dokument','Eine Datei wählen, mit der Kamera scannen oder ein leeres PDF erstellen. Entdecke deinen Ablauf auf sieben Seiten.','Startpunkt wählen'),
('Papier wird digital','Die Kanten von Papier, Bildschirm oder flacher Verpackung sichtbar halten. Nach der Aufnahme Ecken prüfen und Filter wählen.','Scannen → Ecken prüfen'),
('Mach das Dokument zu deinem','Markiere einen Bereich, ergänze eine Unterschrift oder Notiz. Linien radieren und als neues Dokument speichern.','Markieren → Bearbeiten → Speichern'),
('Seiten in einer Datei sammeln','Mit Verbinden und Sortieren mehrere Seiten zu einem übersichtlichen PDF zusammenstellen.','Dateien wählen → Sortieren'),
('Dein eigenes Arbeitsblatt','Notizen, liniertes Papier, Checkliste oder Notenblatt auswählen. Die Seite an deine Bedürfnisse anpassen.','Vorlage wählen → Erstellen'),
('Eine kleine Übung','Die Kästchen unten im PDF-Editor abhaken. Einen Satz in das Notizfeld schreiben und so an einem echten Dokument üben.','Diese Seite bearbeiten'),
('Du bist bereit!','Dateien öffnen, teilen oder archivieren. Premium-Vorteile jederzeit ansehen; für grundlegende Aufgaben ist kein Abo nötig.','Zurück zu deinen Dokumenten')]}
def color(x):return HexColor(x)
def box(c,x,y,w,h,fill,stroke=None,r=0):
 c.setFillColor(color(fill));c.setStrokeColor(color(stroke or fill))
 if r:c.roundRect(x,y,w,h,r,fill=1,stroke=int(bool(stroke)))
 else:c.rect(x,y,w,h,fill=1,stroke=int(bool(stroke)))
def text(c,s,x,y,n=13,font='Body',col=dark):
 c.setFont(font,n);c.setFillColor(color(col));c.drawString(x,y,s)
def wrap(c,s,x,y,w,n=15,font='Body',col=dark,leading=None):
 for t in simpleSplit(s,font,n,w):text(c,t,x,y,n,font,col);y-=leading or n*1.45
 return y
def rule(c,x,y,xx,yy,col=line,sw=1):
 c.setStrokeColor(color(col));c.setLineWidth(sw);c.line(x,y,xx,yy)
def brand(c,x,y):
 c.drawImage(str(logo),x,y,48,48,mask='auto');text(c,'TospikPDF',x+60,y+15,20,'Bold',green)
# Custom visual language: off-center editorial layout, dark phone hardware,
# mint / amber workspace, numbered steps and an actual practice form.
def phone(c,x,y,w,h,mode,lang):
 box(c,x+8,y-7,w,h,'#B7CEC4',r=27)
 box(c,x,y,w,h,'#183C36',r=27)
 box(c,x+6,y+6,w-12,h-12,'#F8FAF8',r=22)
 box(c,x+w*.39,y+h-15,w*.22,5,'#183C36',r=2)
 c.drawImage(str(logo),x+14,y+h-43,20,20,mask='auto');text(c,'TospikPDF',x+39,y+h-37,10,'Bold',green)
 yy=y+h-52;rule(c,x+12,yy,x+w-12,yy)
 label={'tr':['Tarayıcı','PDF düzenle','Metni bul','Sayfalar','Dönüştür','Şablonlar','Dosyalar','Premium'], 'en':['Scanner','Edit PDF','Find text','Pages','Convert','Templates','Files','Premium'], 'de':['Scanner','PDF bearbeiten','Text finden','Seiten','Umwandeln','Vorlagen','Dateien','Premium']}[lang][mode%8]
 text(c,label,x+14,yy-21,10,'Bold',green)
 # An original, schematic in-app workspace: controls, selected state and real task labels.
 labels={'tr':('Çek','Kaydet','Ara','Uygula','Dönüştür','Oluştur','Dosyalar','Planları gör','Kalem','Metin','Silgi','Arşiv','İndirilenler'),
 'en':('Capture','Save','Search','Apply','Convert','Create','Files','See plans','Pen','Text','Eraser','Archive','Downloads'),
 'de':('Erfassen','Speichern','Suchen','Anwenden','Umwandeln','Erstellen','Dateien','Tarife','Stift','Text','Radierer','Archiv','Downloads')}[lang]
 if mode in (0,1,2):
  box(c,x+12,y+62,w-24,h-145,'#344B45' if mode==0 else '#DCE9E1',r=8)
  doc(c,x+27,y+87,w-54,h-190,mode)
  if mode==0:
   for xx,yyy,dx,dy in [(x+23,y+82,1,1),(x+w-23,y+82,-1,1),(x+23,y+h-101,1,-1),(x+w-23,y+h-101,-1,-1)]:
    rule(c,xx,yyy,xx+dx*13,yyy,'#43D6AC',3);rule(c,xx,yyy,xx,yyy+dy*13,'#43D6AC',3)
   rule(c,x+25,y+h*.51,x+w-25,y+h*.51,'#43D6AC',2)
   c.setStrokeColor(color('#FFFFFF'));c.setLineWidth(2);c.circle(x+w/2,y+48,12,stroke=1,fill=0)
   c.setFillColor(color('#FFFFFF'));c.circle(x+w/2,y+48,8,stroke=0,fill=1)
  elif mode==1:
   for j,l in enumerate(labels[8:11]):
    box(c,x+12+j*(w-24)/3,y+42,(w-30)/3,17,'#D6EBDD' if j==0 else '#FFFFFF',r=4)
    text(c,l,x+17+j*(w-24)/3,y+47,6.7,'Bold',green)
  else:
   box(c,x+16,y+43,w-32,15,'#E7F1FB',r=4);text(c,'OCR  •  3',x+22,y+47,8,'Bold','#356787')
 elif mode==3:
  for j in range(2):
   for k in range(2):
    xx=x+17+j*(w-30)/2; py=y+63+k*84
    doc(c,xx,py,(w-44)/2,71,(j+k)%3)
    text(c,str(3-2*k+j),xx+3,py-10,8,'Bold',green)
 elif mode==4:
  for j,(fmt,accent) in enumerate([('PDF',red),('DOCX','#376FA6'),('JPG','#B77F27')]):
   yy=y+h-119-j*56
   box(c,x+16,yy,w-32,43,'#FFFFFF','#C4DDD3',7);box(c,x+22,yy+8,42,27,accent,r=5)
   text(c,fmt,x+26,yy+17,10,'Bold','#FFFFFF');text(c,'→',x+74,yy+15,14,'Bold',green)
 elif mode==5:
  for j in range(2):
   for k in range(2):
    xx=x+17+j*(w-30)/2;py=y+65+k*84
    doc(c,xx,py,(w-44)/2,70,[5,0,3,4][j+2*k])
 elif mode==6:
  for j,(title,ext,col) in enumerate([('Guide','PDF',red),('Notes','DOCX','#376FA6'),('Scan','JPG','#B77F27')]):
   yy=y+h-120-j*50
   box(c,x+15,yy,w-30,42,'#FFFFFF','#D3E5D8',7)
   box(c,x+20,yy+6,30,30,col,r=5);text(c,ext,x+22,yy+17,7,'Bold','#FFFFFF')
   text(c,title+'.'+ext.lower(),x+56,yy+22,9,'Bold',green)
   text(c,'1  •  128 KB',x+56,yy+10,7,'Body',gray)
  text(c,labels[11]+'  /  '+labels[12],x+17,y+57,8,'Bold',green)
 else:
  box(c,x+12,y+57,w-24,h-139,'#191D1B',r=12)
  c.saveState();c.translate(x+w/2,y+h-148);c.rotate(13)
  c.drawImage(str(logo),-34,-34,68,68,mask='auto');c.restoreState()
  box(c,x+22,y+h-196,w-44,22,'#D8AF58',r=5)
  text(c,'PREMIUM',x+33,y+h-189,12,'Bold','#191D1B')
  for j in range(3):rule(c,x+24,y+h-218-j*13,x+w-25,y+h-218-j*13,'#8E9B91',2)
 box(c,x+16,y+17,w-32,24,'#197D6D' if mode!=7 else '#D8AF58',r=8)
 text(c,labels[mode],x+27,y+25,9,'Bold','#FFFFFF' if mode!=7 else '#191D1B')
# Fictional documents demonstrate the operation without using customer records.
LANG='tr'
def doc(c,x,y,w,h,mode=0):
 accent=[green,red,'#4279A0',gold][mode%4]
 box(c,x+5,y-5,w,h,'#AAC3B6',r=3)
 box(c,x,y,w,h,'#FFFFFF','#CAD7D0',3)
 if w<100 or h<100:
  box(c,x+7,y+h-14,max(8,w*.48),5,accent,r=2)
  for j in range(5):
   yy=y+h-25-j*10
   if yy>y+8:rule(c,x+8,yy,x+w-8-(j%2)*5,yy,'#B8CCC2',1.1)
  if mode==5:
   for j in range(1,4):rule(c,x+j*w/4,y+7,x+j*w/4,y+h-20,'#CBDCD3',.7)
  return
 copy={'tr':('ÖRNEK BELGE','Proje özeti','Hazırlık','İnceleme','Son kontrol','Belgeyi gözden geçir.','Notlar'),
       'en':('SAMPLE DOCUMENT','Project brief','Preparation','Review','Final check','Review the document.','Notes'),
       'de':('MUSTERDOKUMENT','Projektübersicht','Vorbereitung','Prüfung','Letzte Kontrolle','Dokument prüfen.','Notizen')}[LANG]
 k=min(w/170,h/234);c.saveState();c.translate(x+(w-170*k)/2,y+(h-234*k)/2);c.scale(k,k)
 box(c,10,205,150,18,accent,r=2)
 text(c,copy[0],16,211,7,'Bold','#FFFFFF')
 text(c,copy[1],12,182,14,'Bold',dark)
 text(c,'01 / 2026',12,167,8,'Body',gray)
 rule(c,12,160,158,160,'#CFDAD3')
 for j,label in enumerate(copy[2:5]):
  yy=139-j*27
  box(c,12,yy-5,146,23,'#F0F5F1' if j%2==0 else '#FFFFFF',r=3)
  box(c,17,yy+1,8,8,'#FFFFFF',accent,2)
  if mode==1 and j==1:
   box(c,30,yy,107,11,'#F7D57D',r=2)
  text(c,label,31,yy+2,9,'Bold',dark)
  if mode==2:
   c.setStrokeColor(color('#4188AA'));c.setLineWidth(.9);c.rect(29,yy,111,12,stroke=1,fill=0)
 text(c,copy[5],12,51,8,'Body',gray)
 if mode==1:
  c.setStrokeColor(color('#197D6D'));c.setLineWidth(1.7)
  sig=c.beginPath();sig.moveTo(20,25);sig.curveTo(34,63,38,12,49,32);sig.curveTo(57,49,60,21,75,31);sig.lineTo(115,36);c.drawPath(sig)
 else:
  text(c,copy[6],12,33,8,'Bold',green);rule(c,12,24,158,24,'#C6D5CD')
 text(c,'TospikPDF  /  01',12,9,6,'Body',gray)
 c.restoreState()
def art(c,i,lang):
 box(c,36,142,523,380,'#E4EFE9',r=23)
 c.setFillColor(color('#C5E5D8'));c.circle(128,415,75,fill=1,stroke=0)
 c.setFillColor(color('#CDE1E9'));c.circle(450,238,88,fill=1,stroke=0)
 if i==8:
  labels={'tr':['Taslağı hazırla','Metni kontrol et','PDF olarak kaydet','Not alanı'],'en':['Prepare draft','Review text','Save as PDF','Notes'],'de':['Entwurf erstellen','Text prüfen','Als PDF speichern','Notizen']}[lang]
  box(c,62,165,470,337,'#FFFFFF',r=14)
  for j,task in enumerate(labels[:3]):
   yy=448-j*64;box(c,85,yy,22,22,'#FFFFFF',green,4);text(c,task,124,yy+5,16,'Bold')
   rule(c,85,yy-15,507,yy-15)
  text(c,labels[3],85,252,13,'Bold',green)
  for j in range(3):rule(c,85,232-j*22,505,232-j*22)
 elif i in (0,9):
  phone(c,239,164,179,340,6 if i==0 else 7,lang)
  doc(c,75,231,127,178,0)
  c.saveState();c.translate(146,346);c.rotate(12)
  c.drawImage(str(logo),-45,-45,90,90,mask='auto');c.restoreState()
  box(c,432,277,100,62,green if i==0 else '#D8AF58',r=12)
  text(c,'PDF' if i==0 else 'PRO',450,300,22,'Bold','#FFFFFF' if i==0 else '#191D1B')
  if i==9:
   text(c,'1,49 €',442,250,15,'Bold',dark)
   text(c,'14,99 €',442,226,15,'Bold',dark)
   text(c,{'tr':'Planlanan','en':'Planned','de':'Geplant'}[lang],443,205,9,'Body',gray)
 else:
  mode=i-1
  phone(c,74,164,179,340,mode,lang)
  if i in (1,2,3):
   doc(c,313,226,171,234,mode)
   if i==1:
    for x,y,dx,dy in [(306,218,1,1),(491,218,-1,1),(306,466,1,-1),(491,466,-1,-1)]:
     rule(c,x,y,x+dx*19,y,'#197D6D',4);rule(c,x,y,x,y+dy*19,'#197D6D',4)
    rule(c,309,336,488,336,'#197D6D',3)
  else:
   for j in range(2):
    for k in range(2):doc(c,310+j*91,204+k*124,78,108,(j+k+mode)%6)
def quick_art(c,i,lang):
 palette={0:'#F6DECC',1:'#CEE5EB',2:'#F7E5AB',4:'#E5DDF1',6:'#D2E8DA',8:'#F9E6D8',9:'#D9E7E0'}
 accent={0:'#B94042',1:'#2E758A',2:'#B07825',4:'#6C589B',6:'#197D6D',8:'#B94042',9:'#103F38'}[i]
 box(c,36,142,523,380,palette[i],r=23)
 c.setFillColor(color('#FFFFFF'));c.circle(436,400,91,fill=1,stroke=0)
 c.setFillColor(color(accent));c.circle(110,225,47,fill=1,stroke=0)
 if i==0:
  c.saveState();c.translate(202,336);c.rotate(-12)
  box(c,-90,-119,191,236,'#D6A9A1',r=14);box(c,-99,-111,191,236,'#FFFFFF',r=14)
  c.drawImage(str(logo),-76,-43,145,145,mask='auto')
  for j in range(3):rule(c,-65,-63-j*13,59-j*12,-63-j*13,'#CED8CE',2)
  c.restoreState()
  phone(c,329,174,157,316,6,lang)
 elif i==1:
  doc(c,79,250,169,221,0)
  phone(c,307,167,174,337,0,lang)
  for x,y,dx,dy in [(72,244,1,1),(255,244,-1,1),(72,477,1,-1),(255,477,-1,-1)]:
   rule(c,x,y,x+dx*18,y,accent,4);rule(c,x,y,x,y+dy*18,accent,4)
  rule(c,255,353,294,353,accent,4);rule(c,284,361,294,353,accent,4);rule(c,284,345,294,353,accent,4)
 elif i==2:
  doc(c,87,215,200,267,1)
  phone(c,343,170,155,330,1,lang)
  c.saveState();c.translate(284,220);c.rotate(34)
  box(c,0,0,17,137,accent,r=7);box(c,0,115,17,22,'#22453E',r=2);c.restoreState()
 elif i==4:
  for j in range(3):
   c.saveState();c.translate(122+j*104,286+(j%2)*30);c.rotate((j-1)*-9);doc(c,-57,-68,112,151,j);c.restoreState()
  box(c,399,245,104,161,accent,r=11);doc(c,408,260,86,127,0)
  for z in range(2):rule(c,341,326+z*2,390,326+z*2,accent,3)
  rule(c,378,335,390,326,accent,3);rule(c,378,317,390,326,accent,3)
 elif i==6:
  phone(c,65,167,176,337,5,lang)
  for j in range(2):
   for k in range(2):
    x=288+j*112;y=198+k*137
    box(c,x+3,y-4,86,115,'#B3C9C0',r=8);box(c,x,y,86,115,'#FFFFFF',r=8)
    for a in range(5):rule(c,x+11,y+17+a*16,x+75,y+17+a*16,accent if j==1 else '#BFD4CA',1)
    if k==1 and j==0:
     for a in range(4):box(c,x+11,y+16+a*17,8,8,'#FFFFFF',accent,2)
 elif i==8:
  labels={'tr':['Taslağı hazırla','Metni kontrol et','PDF olarak kaydet','Not alanı'],'en':['Prepare draft','Review text','Save as PDF','Notes'],'de':['Entwurf erstellen','Text prüfen','Als PDF speichern','Notizen']}[lang]
  box(c,70,169,459,327,'#FFFFFF',r=15)
  for j,task in enumerate(labels[:3]):
   yy=444-j*61;box(c,94,yy,23,23,'#FFFFFF',accent,5);text(c,task,133,yy+5,16,'Bold')
   rule(c,94,yy-14,504,yy-14)
  text(c,labels[3],94,248,14,'Bold',accent)
  for j in range(3):rule(c,94,226-j*22,504,226-j*22)
 else:
  phone(c,83,166,171,337,6,lang)
  c.saveState();c.translate(392,337);c.rotate(9);doc(c,-66,-90,132,180,0);c.restoreState()
  c.setFillColor(color(accent));c.circle(454,242,48,fill=1,stroke=0)
  rule(c,432,243,449,225,'#FFFFFF',7);rule(c,449,225,479,259,'#FFFFFF',7)
# Editorial photographs are original generated illustrations, not screenshots.
ART={0:'guide',1:'tool_30',2:'flow_19',3:'flow_11',4:'flow_22',5:'flow_03',6:'flow_12',7:'tool_24',8:'flow_10',9:'premium'}
PALETTE=['#103F38','#173D68','#A74841','#256D83','#69508E','#584478','#38614B','#43593D','#936239','#103F38']
def photo(c,name,x,y,w,h):
 c.saveState()
 path=c.beginPath();path.roundRect(x,y,w,h,14);c.clipPath(path,stroke=0,fill=0)
 side=max(w,h)
 c.drawImage('assets/visual_v597/'+name+'.jpg',x+(w-side)/2,y+(h-side)/2,side,side)
 c.restoreState()
def build(lang,indices,kind):
 global LANG
 LANG=lang
 quick=kind=='quick';rows=D[lang];f=base/f'{kind}_{lang}.pdf'
 names={'tr':('Kullanım kılavuzu','Araçlarla oku'),'en':('User guide','Explore the tools'),'de':('Benutzerhandbuch','Werkzeuge entdecken')}[lang]
 guideName=names[1 if quick else 0]
 c=canvas.Canvas(str(f),pagesize=(W,H));c.setTitle('TospikPDF — '+guideName);c.setAuthor('TospikPDF')
 labels={'tr':('İŞ AKIŞI','Temsili görsel','Uygulamada dene'),'en':('WORKFLOW','Illustrative visual','Try it in the app'),'de':('ABLAUF','Illustrative Darstellung','In der App testen')}[lang]
 for pos,i in enumerate(indices):
  title,body,action=Q[lang][pos] if quick else rows[i]
  accent=PALETTE[i];basecol='#FFF7F2' if quick else '#F6F8F5'
  box(c,0,0,W,H,basecol)
  if pos==0:
   box(c,0,0,W,H,'#B94042' if quick else '#103F38')
   c.drawImage(str(logo),36,752,61,61,mask='auto');text(c,'TospikPDF',111,779,26,'Bold','#FFFFFF')
   text(c,guideName.upper(),37,719,13,'Bold','#F7D89A')
   wrap(c,title,37,684,521,34,'Bold','#FFFFFF',41)
   photo(c,'intro' if quick else 'guide',37,214,521,390)
   c.drawImage(str(logo),437,227,98,98,mask='auto')
   wrap(c,body,37,177,520,15,'Body','#FFFFFF',21)
   text(c,action,37,80,13,'Bold','#F8DFA5')
   text(c,labels[1],37,51,9,'Body','#FFFFFF')
  else:
   box(c,0,815,W,27,accent)
   c.drawImage(str(logo),36,764,40,40,mask='auto');text(c,'TospikPDF',85,780,17,'Bold',accent)
   text(c,guideName,36,740,11,'Bold',accent)
   y=wrap(c,title,36,702,523,29,'Bold',accent,35)-7
   wrap(c,body,36,y,523,14,'Body',dark,21)
   if i==8:
    # A full editable practice sheet, not a decorative screenshot.
    photo(c,'flow_10',36,375,523,190)
    labels2={'tr':['Taslağı hazırla','Metni kontrol et','PDF olarak kaydet','Not alanı'],'en':['Prepare draft','Review text','Save as PDF','Notes'],'de':['Entwurf erstellen','Text prüfen','Als PDF speichern','Notizen']}[lang]
    box(c,36,132,523,224,'#FFFFFF',r=12)
    for j,task in enumerate(labels2[:3]):
     yy=316-j*41;box(c,59,yy,17,17,'#FFFFFF',accent,3);text(c,task,89,yy+3,13,'Bold')
    text(c,labels2[3],59,180,11,'Bold',accent)
    rule(c,59,163,535,163);rule(c,59,145,535,145)
   elif quick:
    photo(c,ART[i],36,196,523,369)
    text(c,labels[1],42,182,8,'Body',gray)
   else:
    # Reference chapters combine distinct scene with a schematic app view.
    photo(c,ART[i],36,243,310,321)
    phone(c,365,224,169,340,(i-1)%8,lang)
    text(c,labels[1],42,229,8,'Body',gray)
    box(c,36,141,523,62,'#FFFFFF',r=12)
    text(c,labels[2],51,179,11,'Bold',accent)
    wrap(c,action,51,160,487,11,'Body',dark,14)
   box(c,36,66,523,48,accent,r=11)
   text(c,labels[0],49,96,9,'Bold','#FFFFFF')
   wrap(c,action,49,78,496,11,'Bold','#FFFFFF',13)
  rule(c,36,42,559,42,'#D6C9B2' if pos==0 else '#CDDCD1')
  text(c,'TospikPDF  /  V5.9.7',36,22,9,'Bold','#FFFFFF' if pos==0 else gray)
  text(c,f'{pos+1} / {len(indices)}',510,22,10,'Body','#FFFFFF' if pos==0 else gray)
  c.showPage()
 c.save()
 with fitz.open(f) as docu:
  assert len(docu)==len(indices)
  if kind=='guide':docu[0].get_pixmap(matrix=fitz.Matrix(.65,.65),alpha=False).save(str(base/f'cover_{lang}.jpg'))
for lang in D:
 build(lang,list(range(10)),'guide')
 build(lang,[0,1,2,4,6,8,9],'quick')
