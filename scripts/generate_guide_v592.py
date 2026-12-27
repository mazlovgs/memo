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
 if mode in (0,1,2):
  box(c,x+17,y+57,w-34,h-144,'#DCE9E1',r=9)
  doc(c,x+28,y+77,w-56,h-181,mode)
  if mode==0:
   for xx,yyy,dx,dy in [(x+23,y+72,1,1),(x+w-23,y+72,-1,1),(x+23,y+h-104,1,-1),(x+w-23,y+h-104,-1,-1)]:
    rule(c,xx,yyy,xx+dx*13,yyy,'#168A77',3);rule(c,xx,yyy,xx,yyy+dy*13,'#168A77',3)
   rule(c,x+25,y+h*.51,x+w-25,y+h*.51,'#168A77',2)
 elif mode in (3,4,5,6):
  for j in range(2):
   for k in range(2):
    doc(c,x+15+j*(w-26)/2,y+70+k*70,(w-40)/2,61,[0,3,4,5][(j+k)%4])
 else:
  box(c,x+14,y+64,w-28,h-154,green,r=12)
  text(c,'PREMIUM',x+24,y+h-120,13,'Bold','#F5CE7E')
  for j in range(3):rule(c,x+24,y+h-146-j*20,x+w-25,y+h-146-j*20,'#A9DAC6',2)
 box(c,x+16,y+18,w-32,26,'#197D6D',r=9)
 text(c,{'tr':'Devam','en':'Continue','de':'Weiter'}[lang],x+28,y+26,9,'Bold','#FFFFFF')
def doc(c,x,y,w,h,mode=0):
 box(c,x+3,y-3,w,h,'#CBDCD3',r=5)
 box(c,x,y,w,h,'#FFFFFF','#DAE5DE',5)
 box(c,x+7,y+h-14,max(8,w*.48),5,[green,red,'#4279A0',gold][mode%4],r=2)
 for j in range(5):
  yy=y+h-25-j*10
  if yy>y+8:rule(c,x+8,yy,x+w-8-(j%2)*5,yy,'#B8CCC2',1.1)
 if mode==1 and h>75:
  box(c,x+8,y+h-39,w*.65,9,'#F7D57D',r=2)
  c.setStrokeColor(color('#197D6D'));c.setLineWidth(2);p=c.beginPath();p.moveTo(x+10,y+17);p.curveTo(x+23,y+42,x+30,y+6,x+43,y+23);p.lineTo(x+w-9,y+29);c.drawPath(p)
 if mode==2 and h>75:
  for j in range(3):
   yy=y+h-27-j*13;box(c,x+7,yy,w*.66,8,'#D6E8F4','#4188AA',2)
 if mode==5:
  for j in range(1,4):rule(c,x+j*w/4,y+7,x+j*w/4,y+h-20,'#CBDCD3',.7)
def art(c,i,lang):
 box(c,36,142,523,380,'#DCF0E7',r=23)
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
  phone(c,231,173,170,316,1 if i==0 else 7,lang)
  doc(c,92,235,112,150,0);doc(c,109,282,112,150,2)
  box(c,411,282,103,63,green,r=12);text(c,'PDF',430,304,22,'Bold','#FFFFFF')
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
def build(lang,indices,kind):
 rows=D[lang];f=base/f'{kind}_{lang}.pdf'
 c=canvas.Canvas(str(f),pagesize=(W,H));c.setTitle('TospikPDF — '+kind);c.setAuthor('TospikPDF')
 labels={'tr':('KULLANIM KILAVUZU','UYGULAMA AKIŞI','TOSPIKPDF İLE DENE'),
         'en':('USER GUIDE','WORKFLOW','TRY IT WITH TOSPIKPDF'),
         'de':('BENUTZERHANDBUCH','ABLAUF','MIT TOSPIKPDF TESTEN')}[lang]
 for pos,i in enumerate(indices):
  title,body,action=rows[i]
  box(c,0,0,W,H,'#F9FAF6')
  box(c,0,824,W,18,'#125A50')
  brand(c,36,765)
  text(c,labels[0],355,780,9,'Bold',gray)
  if pos==0:
   box(c,36,564,523,179,'#103F38',r=20)
   wrap(c,title,57,689,476,32,'Bold','#FFFFFF',37)
   wrap(c,body,57,603,473,15,'Body','#D8F1E5',21)
  else:
   y=wrap(c,title,36,704,523,32,'Bold',green,38)-12
   wrap(c,body,36,y,523,14,'Body',dark,21)
  art(c,i,lang)
  box(c,36,64,523,58,'#FFFFFF','#D3E5D8',12)
  text(c,labels[2] if i==8 else labels[1],50,100,9,'Bold',green)
  wrap(c,action,50,80,487,11,'Bold',red,14)
  rule(c,36,45,559,45);text(c,'TospikPDF  /  V5.9.2',36,24,9,'Bold',gray);text(c,f'{pos+1} / {len(indices)}',510,24,10,'Body',gray)
  c.showPage()
 c.save()
 with fitz.open(f) as docu:
  assert len(docu)==len(indices)
  if kind=='guide':docu[0].get_pixmap(matrix=fitz.Matrix(.65,.65),alpha=False).save(str(base/f'cover_{lang}.jpg'))
for lang in D:
 build(lang,list(range(10)),'guide')
 build(lang,[0,1,2,4,6,8,9],'quick')
