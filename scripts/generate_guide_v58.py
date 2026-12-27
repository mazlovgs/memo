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
('Kamera ile belge tara','Kâğıdın dört köşesi görünür olsun. Otomatik algılama sonrası kırpmayı ve netliği denetle.','Tarayıcı → Çekim → Filtre → Kaydet'),
('PDF üzerinde çalış','Kalem, metin, resim ve imza ekle. Silgiyi çizginin üzerinde sürükle; geri al ile son hareketi geri al.','Düzenle → Önizleme → Kaydet'),
('Metin ve OCR','Metin katmanı destekleniyorsa mevcut yazı tipi ve renk korunabilir. Tarama görselinde OCR ile tanınan metin düzenlemesi yaklaşık görünür; asıl içerik kalabilir.','Özgün metin / OCR görsel düzenleme'),
('Sayfaları yeniden düzenle','Birleştir, ayır, döndür ve sırala. Çıktı önizlemesini kontrol et; orijinal dosyaları sakla.','Seç → Sırala → Yeni PDF'),
('Dosya dönüştür','PDF, Office ve görsel biçimleri arasında desteklenen araçları kullan. Karmaşık biçimler değişebilir.','Dosyayı seç → Dönüştür → İncele'),
('Sıfırdan belge oluştur','Boş sayfa, çizgili notlar, kontrol listesi, nota defteri ve diğer şablonları seç. Kağıt boyutunu ve rengi ayarla.','Şablon → Önizleme → Oluştur'),
('Dosyaların nerede?','Cihaz erişimi isteğe bağlıdır. Android dosya seçiciyle bulut sağlayıcının hesabından belge seçebilirsin; doğrudan eşitleme değildir.','İndirmeler / Arşiv / Dosya seçici'),
('Birlikte deneyelim','Bu örnek sayfayı düzenleyicide aç. İki görevi işaretle, kenara bir not yaz, ardından geri al ve kaydet.','Çalışma planı'),
('Son kontrol','Belgeyi paylaşmadan önce sayfa sırası, okunabilirlik ve kişisel bilgileri kontrol et. Orijinal dosyaya erişimini koru.','Hazır olduğunda paylaş')],
'en':[
('One workspace for your documents','From paper to digital documents, step by step.','Scan • Edit • Convert • Organize'),
('Scan with your camera','Keep all four corners visible. After automatic detection, check the crop and sharpness.','Scanner → Capture → Filter → Save'),
('Work on the PDF','Add pen marks, text, images and signatures. Drag the eraser along a stroke and undo the last gesture if needed.','Edit → Preview → Save'),
('Text and OCR','Supported text layers can retain original fonts and colors. OCR edits on scanned images are approximate visual changes; original content may remain.','Original text / visual OCR edit'),
('Rearrange pages','Merge, split, rotate and reorder. Review the output and keep original files.','Select → Order → New PDF'),
('Convert files','Use supported PDF, Office and image conversion tools. Complex formatting can change.','Select → Convert → Review'),
('Create a document','Choose blank pages, ruled notes, checklists, music staff or another template. Set paper size and color.','Template → Preview → Create'),
('Where are your files?','Device access is optional. Android’s picker can select files from your cloud provider; it is not direct synchronization.','Downloads / Library / Picker'),
('Try it here','Open this sample in the editor. Mark two tasks, write a note, then try Undo and Save.','Work plan'),
('Final check','Check page order, readability and personal information before sharing. Keep access to your original document.','Share when ready')],
'de':[
('Ein Arbeitsbereich für Dokumente','Vom Papier zum digitalen Dokument, Schritt für Schritt.','Scannen • Bearbeiten • Umwandeln • Ordnen'),
('Mit der Kamera scannen','Alle vier Ecken sichtbar halten. Nach der automatischen Erkennung Zuschnitt und Schärfe prüfen.','Scanner → Erfassen → Filter → Speichern'),
('Auf dem PDF arbeiten','Stift, Text, Bilder und Unterschriften ergänzen. Den Radierer über die Linie ziehen; den letzten Vorgang rückgängig machen.','Bearbeiten → Vorschau → Speichern'),
('Text und OCR','Bei unterstütztem Text bleiben Schrift und Farbe erhalten. OCR-Änderungen in Scans sind visuelle Annäherungen; Originalinhalte können bleiben.','Originaltext / visuelle OCR-Bearbeitung'),
('Seiten neu ordnen','Verbinden, trennen, drehen und sortieren. Ausgabe prüfen und Originaldateien behalten.','Wählen → Ordnen → Neues PDF'),
('Dateien umwandeln','Unterstützte PDF-, Office- und Bildwerkzeuge nutzen. Komplexe Formatierungen können sich ändern.','Wählen → Umwandeln → Prüfen'),
('Dokument erstellen','Leere Seiten, Notizen, Checklisten, Notenblatt oder andere Vorlagen wählen. Papierformat und Farbe einstellen.','Vorlage → Vorschau → Erstellen'),
('Wo sind die Dateien?','Gerätezugriff ist optional. Über die Android-Dateiauswahl können Cloud-Dateien gewählt werden; keine direkte Synchronisierung.','Downloads / Archiv / Dateiauswahl'),
('Hier ausprobieren','Diese Seite im Editor öffnen. Zwei Aufgaben markieren, eine Notiz schreiben, dann Rückgängig und Speichern testen.','Arbeitsplan'),
('Letzte Kontrolle','Vor dem Teilen Reihenfolge, Lesbarkeit und persönliche Informationen prüfen. Zugriff auf das Original erhalten.','Teilen, wenn alles passt')]
}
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
def mini(c,x,y,w,h,accent=green):
 box(c,x+5,y-5,w,h,'#E0E4DA',r=6);box(c,x,y,w,h,'#FFFFFF',line,6)
 box(c,x+14,y+h-26,w-28,8,accent,r=3)
 for i in range(5):rule(c,x+14,y+h-48-i*20,x+w-14-(i%3)*16,y+h-48-i*20,gray if i==0 else line,2)
def graphic(c,i,lang):
 box(c,36,117,523,377,'#E5EDE2',r=20)
 if i==8:
  labels={'tr':['Taslağı hazırla','Metni kontrol et','PDF olarak kaydet','Notlar'],'en':['Prepare draft','Review text','Save as PDF','Notes'],'de':['Entwurf erstellen','Text prüfen','Als PDF speichern','Notizen']}[lang]
  box(c,65,141,465,324,'#FFFFFF',line,12)
  for j,task in enumerate(labels[:3]):
   yy=415-j*65;box(c,85,yy,22,22,'#FFFFFF',green,3);text(c,task,125,yy+5,16,'Bold')
   rule(c,85,yy-14,508,yy-14)
  text(c,labels[3],85,218,12,'Bold');rule(c,85,175,508,175)
 elif i in (1,2,3):
  mini(c,172,147,250,310)
  if i==1:
   for x,y,dx,dy in [(158,134,1,1),(436,134,-1,1),(158,469,1,-1),(436,469,-1,-1)]:
    rule(c,x,y,x+dx*25,y,green,5);rule(c,x,y,x,y+dy*25,green,5)
  elif i==2:
   box(c,190,340,178,18,'#F9D568',r=3);rule(c,196,280,386,280,red,4)
   c.setStrokeColor(color(green));c.setLineWidth(4);p=c.beginPath();p.moveTo(194,214);p.curveTo(225,269,270,186,320,235);p.curveTo(340,250,356,211,394,243);c.drawPath(p)
  else:
   box(c,190,340,182,21,'#D6E8F4','#4188AA',3);box(c,190,301,145,21,'#D6E8F4','#4188AA',3);box(c,190,262,190,21,'#D6E8F4','#4188AA',3)
 elif i==6:
  for j in range(3):
   for k in range(2):
    x=62+j*164;y=304-k*154
    mini(c,x,y,140,130,[green,red,'#517A8B'][j])
 elif i==7:
  for j,label in enumerate(['PDF','JPG','DOCX']):
   x=70+j*158;box(c,x,185,142,234,'#FFFFFF',line,10);box(c,x+12,362,118,36,[red,green,'#517A8B'][j],r=6);text(c,label,x+22,373,16,'Bold','#FFFFFF')
   for k in range(5):rule(c,x+15,332-k*28,x+125,332-k*28)
 else:
  for j,label in enumerate(['PDF','PDF','PDF'] if i!=5 else ['PDF','DOCX','JPG']):
   x=57+j*169;mini(c,x,180,145,244,[green,red,'#517A8B'][j]);text(c,label,x+20,202,18,'Bold')
   if j<2:rule(c,x+147,302,x+165,302,red,3)
def build(lang,indices,kind):
 rows=D[lang];f=base/f'{kind}_{lang}.pdf'
 c=canvas.Canvas(str(f),pagesize=(W,H));c.setTitle('TospikPDF — '+kind);c.setAuthor('TospikPDF')
 for pos,i in enumerate(indices):
  title,body,action=rows[i]
  box(c,0,0,W,H,paper);brand(c,36,764)
  rule(c,36,750,559,750)
  if pos==0:
   box(c,36,487,523,232,green,r=18)
   text(c,'TOSPIKPDF  /  V5.8',56,681,12,'Bold','#D9E7D7')
   y=wrap(c,title,56,632,480,34,'Bold','#FFFFFF',41)-14
   wrap(c,body,56,y,475,16,'Body','#FFFFFF',24)
   for j,(xx,yy) in enumerate([(94,156),(220,191),(345,145)]):mini(c,xx,yy,156,244,[green,red,'#517A8B'][j])
  else:
   y=wrap(c,title,36,705,523,31,'Bold',green,36)-15
   wrap(c,body,36,y,523,14,'Body',dark,21)
   graphic(c,i,lang)
  wrap(c,action,36,86,470,11,'Bold',red,16)
  rule(c,36,53,559,53);text(c,'TOSPIKPDF',36,32,9,'Bold',gray);text(c,f'{pos+1} / {len(indices)}',505,32,10,'Body',gray)
  c.showPage()
 c.save()
 with fitz.open(f) as doc:
  assert len(doc)==len(indices)
  if kind=='guide':doc[0].get_pixmap(matrix=fitz.Matrix(.65,.65),alpha=False).save(str(base/f'cover_{lang}.jpg'))
for lang in D:
 build(lang,list(range(10)),'guide')
 build(lang,[0,1,2,4,6,8,9],'quick')
