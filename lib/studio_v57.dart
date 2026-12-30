part of 'main.dart';

String compactFileNameV57(String name,{int limit=18}){
  if(name.runes.length<=limit||limit<10)return name;
  final dot=name.lastIndexOf('.');
  final ext=dot>0&&name.length-dot<=8?name.substring(dot):'';
  final stem=(ext.isEmpty?name:name.substring(0,dot)).runes.toList();
  final space=limit-ext.runes.length-1,tail=math.min(4,space~/2);
  return String.fromCharCodes(stem.take(space-tail))+'…'+String.fromCharCodes(stem.skip(stem.length-tail))+ext;
}
const _templateNamesV57=<String,List<String>>{
 'blank':['Boş','Blank','Leer'],'ruled':['Çizgili','Ruled','Liniert'],'grid':['Kareli','Grid','Kariert'],
 'dots':['Noktalı','Dotted','Punkte'],'notebook':['Defter','Notebook','Notizbuch'],'meeting':['Toplantı','Meeting','Besprechung'],
 'checklist':['Kontrol listesi','Checklist','Checkliste'],'music':['Nota defteri','Music staff','Notenblatt'],
 'labels':['Etiketler','Labels','Etiketten'],'invoice':['Fatura','Invoice','Rechnung'],
 'cv':['Özgeçmiş','Resume','Lebenslauf'],'weekly':['Haftalık plan','Weekly planner','Wochenplan'],
 'daily':['Günlük plan', 'Daily planner', 'Tagesplan'],
 'budget':['Bütçe', 'Budget', 'Budget'],
 'expenses':['Masraf listesi', 'Expense log', 'Ausgabenliste'],
 'shopping':['Alışveriş listesi', 'Shopping list', 'Einkaufsliste'],
 'attendance':['Katılım çizelgesi', 'Attendance', 'Anwesenheitsliste'],
 'schedule':['Ders programı', 'Class schedule', 'Stundenplan'],
 'project':['Proje planı', 'Project plan', 'Projektplan'],
 'contact':['İletişim listesi', 'Contact list', 'Kontaktliste'],
 'inventory':['Envanter', 'Inventory', 'Inventarliste'],
 'order':['Sipariş formu', 'Order form', 'Bestellformular'],
 'minutes':['Görüşme kaydı', 'Meeting record', 'Gesprächsprotokoll'],
 'letter':['Mektup', 'Letter', 'Brief'],
 'certificate':['Sertifika','Certificate','Zertifikat'],
 'contract':['Sözleşme','Agreement','Vereinbarung'],
 'petition':['Dilekçe','Application','Antrag'],
 'calendar':['Aylık takvim','Monthly calendar','Monatskalender'],

  "job_letter":["İş başvurusu", "Job application", "Bewerbung"],
  "cover_letter":["Ön yazı", "Cover letter", "Anschreiben"],
  "reference":["Referans mektubu", "Reference letter", "Referenzschreiben"],
  "resignation":["İstifa bildirimi", "Resignation notice", "Kündigungsschreiben"],
  "complaint":["Şikayet yazısı", "Complaint letter", "Beschwerde"],
  "invitation":["Davet", "Invitation", "Einladung"],
  "thankyou":["Teşekkür", "Thank you", "Danksagung"],
  "confirmation":["Randevu onayı", "Appointment confirmation", "Terminbestätigung"],
  "quotation":["Fiyat teklifi", "Quotation", "Angebot"],
  "delivery":["İrsaliye", "Delivery note", "Lieferschein"],
  "payment_receipt":["Ödeme makbuzu", "Payment receipt", "Zahlungsbeleg"],
  "credit_note":["İade belgesi", "Credit note", "Gutschrift"],
  "timesheet":["Puantaj", "Timesheet", "Stundenzettel"],
  "travel_expense":["Seyahat masrafı", "Travel expenses", "Reisekosten"],
  "cash_book":["Kasa defteri", "Cash book", "Kassenbuch"],
  "stock_count":["Stok sayımı", "Stock count", "Inventurzählung"],
  "purchase_request":["Satın alma talebi", "Purchase request", "Bestellanforderung"],
  "supplier_review":["Tedarikçi değerlendirme", "Supplier review", "Lieferantenbewertung"],
  "service_report":["Servis raporu", "Service report", "Servicebericht"],
  "inspection":["Kontrol tutanağı", "Inspection report", "Prüfprotokoll"],
  "incident":["Olay tutanağı", "Incident report", "Vorfallbericht"],
  "handover":["Devir teslim", "Handover", "Übergabeprotokoll"],
  "maintenance":["Bakım kaydı", "Maintenance log", "Wartungsprotokoll"],
  "quality":["Kalite kontrol", "Quality checklist", "Qualitätscheckliste"],
  "agenda":["Toplantı gündemi", "Meeting agenda", "Tagesordnung"],
  "action_plan":["Eylem planı", "Action plan", "Aktionsplan"],
  "risk_log":["Risk kaydı", "Risk register", "Risikoregister"],
  "milestones":["Proje kilometre taşı", "Milestones", "Meilensteine"],
  "brief":["Proje özeti", "Project brief", "Projektsteckbrief"],
  "brainstorm":["Fikir panosu", "Brainstorm board", "Ideenboard"],
  "study":["Çalışma planı", "Study plan", "Lernplan"],
  "lesson":["Ders planı", "Lesson plan", "Unterrichtsplan"],
  "homework":["Ödev takip", "Homework tracker", "Hausaufgabenplan"],
  "reading":["Okuma günlüğü", "Reading log", "Lesetagebuch"],
  "vocabulary":["Kelime kartları", "Vocabulary sheet", "Vokabelliste"],
  "exam":["Sınav hazırlığı", "Exam preparation", "Prüfungsvorbereitung"],
  "grade":["Not çizelgesi", "Grade record", "Notenliste"],
  "research":["Araştırma notu", "Research notes", "Forschungsnotiz"],
  "lab":["Deney kaydı", "Lab record", "Versuchsprotokoll"],
  "course_certificate":["Katılım belgesi", "Certificate of attendance", "Teilnahmebestätigung"],
  "award":["Takdir belgesi", "Recognition award", "Auszeichnung"],
  "training":["Eğitim kaydı", "Training record", "Schulungsnachweis"],
  "habit":["Alışkanlık takibi", "Habit tracker", "Gewohnheitstracker"],
  "meal_plan":["Yemek planı", "Meal planner", "Speiseplan"],
  "recipe":["Tarif kartı", "Recipe card", "Rezeptkarte"],
  "packing":["Valiz listesi", "Packing list", "Packliste"],
  "itinerary":["Gezi planı", "Itinerary", "Reiseplan"],
  "event_plan":["Etkinlik planı", "Event plan", "Veranstaltungsplan"],
  "guest_list":["Misafir listesi", "Guest list", "Gästeliste"],
  "gift":["Hediye planı", "Gift planner", "Geschenkplan"],
  "home_inventory":["Ev envanteri", "Home inventory", "Hausinventar"],
  "cleaning":["Temizlik planı", "Cleaning checklist", "Reinigungsplan"],
  "moving":["Taşınma listesi", "Moving checklist", "Umzugscheckliste"],
  "garden":["Bahçe günlüğü", "Garden journal", "Gartentagebuch"],
  "pet_care":["Evcil hayvan bakımı", "Pet care plan", "Haustierpflege"],
  "savings":["Birikim hedefi", "Savings goal", "Sparziel"],
  "bill_tracker":["Fatura takibi", "Bill tracker", "Rechnungsübersicht"],
  "subscription":["Abonelik takibi", "Subscription tracker", "Aboübersicht"],
  "donation":["Bağış kaydı", "Donation record", "Spendennachweis"],
  "rent_record":["Kira ödeme takibi", "Rent payment log", "Mietzahlungsübersicht"],
  "appointment_log":["Randevu listesi", "Appointment log", "Terminliste"],
  "feedback":["Geri bildirim", "Feedback form", "Feedbackbogen"],
  "survey":["Anket", "Survey", "Umfrage"],
  "visitor":["Ziyaretçi kaydı", "Visitor log", "Besucherliste"],
  "equipment_loan":["Ekipman teslimi", "Equipment loan", "Geräteausleihe"],
  "key_register":["Anahtar kaydı", "Key register", "Schlüsselregister"],
  "permission":["İzin talebi", "Leave request", "Urlaubsantrag"],
  "application":["Başvuru formu", "Application form", "Antragsformular"],
  "meeting_signin":["Toplantı katılımı", "Meeting attendance", "Anwesenheitsliste"],
  "decision_log":["Karar kaydı", "Decision log", "Beschlussliste"],
  "portfolio":["Portfolyo sayfası", "Portfolio sheet", "Portfolioseite"],
  "creative_brief":["Tasarım özeti", "Creative brief", "Kreativbriefing"],
};
const _templateSpecsV673=<String,(String,List<List<String>>)>{
  "job_letter":("letter",[["Pozisyon", "Position", "Stelle"], ["Deneyim", "Experience", "Erfahrung"], ["Motivasyon", "Motivation", "Motivation"]]),
  "cover_letter":("letter",[["Alıcı", "Recipient", "Empfänger"], ["Yetkinlikler", "Qualifications", "Qualifikationen"], ["İletişim", "Contact", "Kontakt"]]),
  "reference":("letter",[["Aday", "Candidate", "Bewerber"], ["İlişki", "Relationship", "Beziehung"], ["Tavsiye", "Recommendation", "Empfehlung"]]),
  "resignation":("letter",[["İşveren", "Employer", "Arbeitgeber"], ["Son iş günü", "Last working day", "Letzter Arbeitstag"], ["Teslim", "Handover", "Übergabe"]]),
  "complaint":("letter",[["İlgili ürün", "Item concerned", "Betroffener Artikel"], ["Sorun", "Issue", "Problem"], ["Çözüm talebi", "Requested remedy", "Gewünschte Lösung"]]),
  "invitation":("card",[["Etkinlik", "Event", "Veranstaltung"], ["Yer ve saat", "Place and time", "Ort und Zeit"], ["Katılım", "RSVP", "Rückmeldung"]]),
  "thankyou":("card",[["Alıcı", "Recipient", "Empfänger"], ["Mesaj", "Message", "Nachricht"], ["Gönderen", "Sender", "Absender"]]),
  "confirmation":("letter",[["Randevu", "Appointment", "Termin"], ["Adres", "Address", "Adresse"], ["İletişim", "Contact", "Kontakt"]]),
  "quotation":("table",[["Hizmet", "Service", "Leistung"], ["Adet", "Quantity", "Menge"], ["Birim fiyat", "Unit price", "Einzelpreis"], ["Toplam", "Total", "Gesamt"]]),
  "delivery":("table",[["Ürün", "Item", "Artikel"], ["Kod", "Code", "Code"], ["Adet", "Quantity", "Menge"], ["Teslim alan", "Received by", "Empfänger"]]),
  "payment_receipt":("form",[["Ödeyen", "Payer", "Zahlender"], ["Tutar", "Amount", "Betrag"], ["Ödeme nedeni", "Purpose", "Zweck"], ["Ödeme yöntemi", "Method", "Zahlungsart"]]),
  "credit_note":("table",[["Fatura no", "Invoice no", "Rechnungsnr."], ["Açıklama", "Description", "Beschreibung"], ["Tutar", "Amount", "Betrag"]]),
  "timesheet":("table",[["Tarih", "Date", "Datum"], ["Başlangıç", "Start", "Beginn"], ["Bitiş", "End", "Ende"], ["Saat", "Hours", "Stunden"]]),
  "travel_expense":("table",[["Tarih", "Date", "Datum"], ["Güzergah", "Route", "Strecke"], ["Masraf türü", "Expense type", "Kostenart"], ["Tutar", "Amount", "Betrag"]]),
  "cash_book":("table",[["Tarih", "Date", "Datum"], ["Açıklama", "Description", "Beschreibung"], ["Gelir", "Income", "Einnahme"], ["Gider", "Expense", "Ausgabe"]]),
  "stock_count":("table",[["Ürün", "Item", "Artikel"], ["Beklenen", "Expected", "Soll"], ["Sayılan", "Counted", "Ist"], ["Fark", "Difference", "Differenz"]]),
  "purchase_request":("form",[["Talep eden", "Requester", "Antragsteller"], ["Ürün ve miktar", "Item and quantity", "Artikel und Menge"], ["Gerekçe", "Justification", "Begründung"], ["Bütçe", "Budget", "Budget"]]),
  "supplier_review":("form",[["Tedarikçi", "Supplier", "Lieferant"], ["Kalite", "Quality", "Qualität"], ["Teslimat", "Delivery", "Lieferung"], ["Karar", "Decision", "Entscheidung"]]),
  "service_report":("form",[["Müşteri", "Customer", "Kunde"], ["Arıza", "Fault", "Störung"], ["Yapılan işlem", "Work performed", "Arbeiten"], ["Sonuç", "Result", "Ergebnis"]]),
  "inspection":("check",[["Görsel kontrol", "Visual check", "Sichtprüfung"], ["İşlev testi", "Functional test", "Funktionstest"], ["Güvenlik", "Safety", "Sicherheit"], ["Notlar", "Notes", "Notizen"]]),
  "incident":("form",[["Tarih ve yer", "Date and place", "Datum und Ort"], ["Olay", "Incident", "Vorfall"], ["Tanıklar", "Witnesses", "Zeugen"], ["Önlem", "Action", "Maßnahme"]]),
  "handover":("check",[["Belge ve anahtarlar", "Documents and keys", "Dokumente und Schlüssel"], ["Ekipman", "Equipment", "Ausrüstung"], ["Açık işler", "Open tasks", "Offene Aufgaben"], ["Onay", "Approval", "Bestätigung"]]),
  "maintenance":("table",[["Cihaz", "Equipment", "Gerät"], ["Tarih", "Date", "Datum"], ["İşlem", "Task", "Arbeit"], ["Sonraki bakım", "Next service", "Nächste Wartung"]]),
  "quality":("check",[["Ölçü", "Dimensions", "Maße"], ["Yüzey", "Surface", "Oberfläche"], ["Paketleme", "Packaging", "Verpackung"], ["Sonuç", "Result", "Ergebnis"]]),
  "agenda":("plan",[["Açılış", "Opening", "Eröffnung"], ["Konular", "Topics", "Themen"], ["Kararlar", "Decisions", "Beschlüsse"], ["Sorumlular", "Owners", "Verantwortliche"]]),
  "action_plan":("plan",[["Hedef", "Goal", "Ziel"], ["Adımlar", "Steps", "Schritte"], ["Sorumlu", "Owner", "Verantwortlicher"], ["Tarih", "Deadline", "Frist"]]),
  "risk_log":("table",[["Risk", "Risk", "Risiko"], ["Olasılık", "Likelihood", "Wahrscheinlichkeit"], ["Etki", "Impact", "Auswirkung"], ["Önlem", "Mitigation", "Maßnahme"]]),
  "milestones":("table",[["Aşama", "Stage", "Phase"], ["Tarih", "Date", "Datum"], ["Sorumlu", "Owner", "Verantwortlicher"], ["Durum", "Status", "Status"]]),
  "brief":("form",[["Amaç", "Purpose", "Zweck"], ["Kapsam", "Scope", "Umfang"], ["Teslimatlar", "Deliverables", "Ergebnisse"], ["Kısıtlar", "Constraints", "Einschränkungen"]]),
  "brainstorm":("plan",[["Fikirler", "Ideas", "Ideen"], ["Öncelik", "Priority", "Priorität"], ["Denemeler", "Experiments", "Versuche"], ["Sonuç", "Outcome", "Ergebnis"]]),
  "study":("plan",[["Ders", "Subject", "Fach"], ["Hedef", "Goal", "Ziel"], ["Tekrar", "Revision", "Wiederholung"], ["Sınav", "Exam", "Prüfung"]]),
  "lesson":("form",[["Konu", "Topic", "Thema"], ["Öğrenme hedefi", "Learning objective", "Lernziel"], ["Etkinlikler", "Activities", "Aktivitäten"], ["Değerlendirme", "Assessment", "Auswertung"]]),
  "homework":("table",[["Ders", "Subject", "Fach"], ["Ödev", "Assignment", "Aufgabe"], ["Teslim", "Due", "Fällig"], ["Durum", "Status", "Status"]]),
  "reading":("table",[["Kitap", "Book", "Buch"], ["Sayfalar", "Pages", "Seiten"], ["Tarih", "Date", "Datum"], ["Not", "Notes", "Notiz"]]),
  "vocabulary":("table",[["Kelime", "Word", "Wort"], ["Anlam", "Meaning", "Bedeutung"], ["Örnek", "Example", "Beispiel"]]),
  "exam":("plan",[["Konu", "Topic", "Thema"], ["Eksikler", "Gaps", "Lücken"], ["Alıştırma", "Practice", "Übung"], ["Tekrar", "Review", "Wiederholung"]]),
  "grade":("table",[["Öğrenci", "Student", "Schüler"], ["Görev", "Task", "Aufgabe"], ["Puan", "Score", "Punkte"], ["Not", "Grade", "Note"]]),
  "research":("form",[["Soru", "Question", "Frage"], ["Kaynak", "Source", "Quelle"], ["Bulgular", "Findings", "Ergebnisse"], ["Sonuç", "Conclusion", "Fazit"]]),
  "lab":("form",[["Hipotez", "Hypothesis", "Hypothese"], ["Yöntem", "Method", "Methode"], ["Gözlem", "Observation", "Beobachtung"], ["Sonuç", "Conclusion", "Ergebnis"]]),
  "course_certificate":("card",[["Katılımcı", "Participant", "Teilnehmer"], ["Kurs", "Course", "Kurs"], ["Tarih ve imza", "Date and signature", "Datum und Unterschrift"]]),
  "award":("card",[["Ad soyad", "Full name", "Name"], ["Başarı", "Achievement", "Leistung"], ["Veren", "Presented by", "Verliehen von"]]),
  "training":("table",[["Eğitim", "Training", "Schulung"], ["Tarih", "Date", "Datum"], ["Süre", "Duration", "Dauer"], ["Eğitmen", "Instructor", "Trainer"]]),
  "habit":("table",[["Alışkanlık", "Habit", "Gewohnheit"], ["Hedef", "Goal", "Ziel"], ["Tamamlanan", "Completed", "Erledigt"], ["Not", "Note", "Notiz"]]),
  "meal_plan":("plan",[["Kahvaltı", "Breakfast", "Frühstück"], ["Öğle", "Lunch", "Mittagessen"], ["Akşam", "Dinner", "Abendessen"], ["Alışveriş", "Shopping", "Einkauf"]]),
  "recipe":("form",[["Malzemeler", "Ingredients", "Zutaten"], ["Hazırlık", "Preparation", "Vorbereitung"], ["Pişirme", "Cooking", "Zubereitung"], ["Porsiyon", "Servings", "Portionen"]]),
  "packing":("check",[["Belgeler", "Documents", "Dokumente"], ["Kıyafet", "Clothing", "Kleidung"], ["Elektronik", "Electronics", "Elektronik"], ["Kişisel", "Personal", "Persönliches"]]),
  "itinerary":("table",[["Tarih", "Date", "Datum"], ["Yer", "Place", "Ort"], ["Ulaşım", "Transport", "Verkehr"], ["Rezervasyon", "Booking", "Buchung"]]),
  "event_plan":("plan",[["Konsept", "Concept", "Konzept"], ["Program", "Schedule", "Programm"], ["Misafirler", "Guests", "Gäste"], ["Hazırlık", "Setup", "Aufbau"]]),
  "guest_list":("table",[["Ad", "Name", "Name"], ["Kişi sayısı", "Party size", "Personen"], ["Katılım", "RSVP", "Zusage"], ["Not", "Note", "Notiz"]]),
  "gift":("table",[["Kişi", "Recipient", "Empfänger"], ["Hediye", "Gift", "Geschenk"], ["Bütçe", "Budget", "Budget"], ["Durum", "Status", "Status"]]),
  "home_inventory":("table",[["Eşya", "Item", "Gegenstand"], ["Oda", "Room", "Raum"], ["Değer", "Value", "Wert"], ["Belge", "Document", "Beleg"]]),
  "cleaning":("check",[["Mutfak", "Kitchen", "Küche"], ["Banyo", "Bathroom", "Bad"], ["Oturma alanı", "Living area", "Wohnbereich"], ["Diğer", "Other", "Sonstiges"]]),
  "moving":("check",[["Paketleme", "Packing", "Packen"], ["Adres değişikliği", "Address change", "Adressänderung"], ["Taşıma", "Transport", "Transport"], ["Teslim", "Handover", "Übergabe"]]),
  "garden":("table",[["Bitki", "Plant", "Pflanze"], ["Ekim", "Planting", "Aussaat"], ["Bakım", "Care", "Pflege"], ["Hasat", "Harvest", "Ernte"]]),
  "pet_care":("plan",[["Beslenme", "Feeding", "Fütterung"], ["Yürüyüş", "Walk", "Spaziergang"], ["Bakım", "Grooming", "Pflege"], ["Randevu", "Appointment", "Termin"]]),
  "savings":("table",[["Hedef", "Goal", "Ziel"], ["Tarih", "Date", "Datum"], ["Ayrılan", "Deposited", "Eingezahlt"], ["Kalan", "Remaining", "Restbetrag"]]),
  "bill_tracker":("table",[["Fatura", "Bill", "Rechnung"], ["Vade", "Due", "Fälligkeit"], ["Tutar", "Amount", "Betrag"], ["Ödendi", "Paid", "Bezahlt"]]),
  "subscription":("table",[["Hizmet", "Service", "Dienst"], ["Yenileme", "Renewal", "Verlängerung"], ["Ücret", "Fee", "Gebühr"], ["Durum", "Status", "Status"]]),
  "donation":("form",[["Bağışçı", "Donor", "Spender"], ["Alıcı", "Recipient", "Empfänger"], ["Tutar ve tarih", "Amount and date", "Betrag und Datum"], ["Amaç", "Purpose", "Zweck"]]),
  "rent_record":("table",[["Ay", "Month", "Monat"], ["Tutar", "Amount", "Betrag"], ["Ödeme tarihi", "Paid on", "Zahldatum"], ["Not", "Note", "Notiz"]]),
  "appointment_log":("table",[["Tarih", "Date", "Datum"], ["Saat", "Time", "Uhrzeit"], ["Kişi", "Person", "Person"], ["Yer", "Place", "Ort"]]),
  "feedback":("form",[["Konu", "Subject", "Thema"], ["Beğenilenler", "What worked", "Positives"], ["İyileştirme", "Improvements", "Verbesserungen"], ["Öneri", "Suggestion", "Vorschlag"]]),
  "survey":("form",[["Soru 1", "Question 1", "Frage 1"], ["Soru 2", "Question 2", "Frage 2"], ["Soru 3", "Question 3", "Frage 3"], ["Yorum", "Comment", "Kommentar"]]),
  "visitor":("table",[["Ad", "Name", "Name"], ["Giriş", "Arrival", "Ankunft"], ["Çıkış", "Departure", "Abfahrt"], ["Ziyaret nedeni", "Purpose", "Zweck"]]),
  "equipment_loan":("form",[["Ekipman", "Equipment", "Gerät"], ["Teslim alan", "Borrower", "Entleiher"], ["İade tarihi", "Return date", "Rückgabe"], ["Durum", "Condition", "Zustand"]]),
  "key_register":("table",[["Anahtar", "Key", "Schlüssel"], ["Alan", "Area", "Bereich"], ["Teslim alan", "Holder", "Inhaber"], ["İade", "Return", "Rückgabe"]]),
  "permission":("form",[["Talep eden", "Applicant", "Antragsteller"], ["Başlangıç", "Start", "Beginn"], ["Bitiş", "End", "Ende"], ["Onay", "Approval", "Genehmigung"]]),
  "application":("form",[["Ad soyad", "Full name", "Name"], ["İletişim", "Contact", "Kontakt"], ["Başvuru konusu", "Subject", "Anliegen"], ["Ekler", "Attachments", "Anlagen"]]),
  "meeting_signin":("table",[["Ad", "Name", "Name"], ["Kurum", "Organization", "Organisation"], ["Saat", "Time", "Uhrzeit"], ["İmza", "Signature", "Unterschrift"]]),
  "decision_log":("table",[["Karar", "Decision", "Beschluss"], ["Tarih", "Date", "Datum"], ["Sorumlu", "Owner", "Verantwortlicher"], ["Durum", "Status", "Status"]]),
  "portfolio":("form",[["Proje", "Project", "Projekt"], ["Rol", "Role", "Rolle"], ["Sonuç", "Outcome", "Ergebnis"], ["Bağlantı", "Link", "Link"]]),
  "creative_brief":("form",[["Hedef kitle", "Audience", "Zielgruppe"], ["Mesaj", "Message", "Botschaft"], ["Stil", "Style", "Stil"], ["Teslim", "Delivery", "Lieferung"]]),
};
List<String> templateIdsV673()=>List.unmodifiable(_templateNamesV57.keys);
String _studioLangV57(BuildContext ctx,List<String> t)=>t[switch(Localizations.localeOf(ctx).languageCode){'de'=>2,'en'=>1,_=>0}];
/// Normalized drawing instructions shared by preview and PDF export.
List<Map<String,dynamic>> templateCommandsV57(String kind,int accent,String lang,{int variant=0}){
  final result=<Map<String,dynamic>>[];
  final ix=lang=='en'?1:lang=='de'?2:0;
  String tr(List<String> labels)=>labels[ix];
  const muted=0x9aaca7,ink=0x203e39;
  void line(double x,double y,double x2,double y2,[int color=muted])=>result.add({'type':'line','x':x,'y':y,'x2':x2,'y2':y2,'color':color});
  void rect(double x,double y,double w,double h,int color,{bool fill=false})=>result.add({'type':'rect','x':x,'y':y,'w':w,'h':h,'color':color,'fill':fill});
  void label(double x,double y,String text,{double size=.025,int color=ink})=>result.add({'type':'text','x':x,'y':y,'text':text,'size':size,'color':color});
  void header(String text){rect(.06,.06,.88,.075,accent,fill:true);label(.085,.108,text,size:.035,color:0xffffff);}
  void rows(double start,double end,[double step=.05]){for(double y=start;y<=end+.0001;y+=step){line(.08,y,.92,y);}}
  switch(kind){
    case 'daily':
      header(tr(['GÜNLÜK PLAN','DAILY PLAN','TAGESPLAN']));
      label(.08,.18,tr(['Tarih','Date','Datum']));line(.08,.22,.92,.22);
      for(int i=0;i<14;i++){final y=.27+i*.046;label(.09,y+.027,'${i+7}:00',size:.018);line(.08,y,.92,y);line(.25,y,.25,y+.046);}line(.08,.914,.92,.914);break;
    case 'budget':
      header(tr(['BÜTÇE','BUDGET','BUDGET']));
      label(.09,.19,tr(['Gelir','Income','Einnahmen']));rows(.23,.36,.065);
      label(.09,.43,tr(['Gider','Expenses','Ausgaben']));rows(.47,.80,.055);
      line(.66,.22,.66,.80);label(.09,.87,tr(['Kalan','Balance','Saldo']));line(.65,.9,.92,.9);break;
    case 'expenses':
    case 'shopping':
    case 'attendance':
    case 'contact':
    case 'inventory':
    case 'order':
      header(tr(_templateNamesV57[kind]!));
      final cols=switch(kind){
        'expenses'=>[tr(['Tarih','Date','Datum']),tr(['Açıklama','Description','Beschreibung']),tr(['Tutar','Amount','Betrag'])],
        'shopping'=>[tr(['Ürün','Item','Artikel']),tr(['Adet','Qty','Menge']),tr(['Alındı','Done','Erledigt'])],
        'attendance'=>[tr(['Ad soyad','Name','Name']),tr(['Tarih','Date','Datum']),tr(['İmza','Signature','Unterschrift'])],
        'contact'=>[tr(['Ad soyad','Name','Name']),tr(['Telefon','Phone','Telefon']),tr(['E-posta','Email','E-Mail'])],
        'inventory'=>[tr(['Ürün','Item','Artikel']),tr(['Kod','Code','Code']),tr(['Adet','Qty','Menge'])],
        _=>[tr(['Ürün','Item','Artikel']),tr(['Adet','Qty','Menge']),tr(['Fiyat','Price','Preis'])],
      };
      rect(.08,.19,.84,.71,muted);rect(.08,.19,.84,.065,accent,fill:true);
      label(.095,.23,cols[0],size:.020,color:0xffffff);label(.48,.23,cols[1],size:.020,color:0xffffff);label(.72,.23,cols[2],size:.020,color:0xffffff);
      for(double y=.255;y<.9;y+=.052){line(.08,y,.92,y);}line(.46,.19,.46,.9);line(.70,.19,.70,.9);break;
    case 'schedule':
      header(tr(['DERS PROGRAMI','CLASS SCHEDULE','STUNDENPLAN']));
      final days=[['Pzt','Mon','Mo'],['Sal','Tue','Di'],['Çar','Wed','Mi'],['Per','Thu','Do'],['Cum','Fri','Fr']];
      for(int i=0;i<5;i++){final x=.08+i*.168;rect(x,.18,.168,.72,muted);label(x+.025,.22,tr(days[i]),size:.021);}
      rows(.25,.88,.09);break;
    case 'project':
      header(tr(['PROJE PLANI','PROJECT PLAN','PROJEKTPLAN']));
      label(.08,.20,tr(['Amaç','Goal','Ziel']));rows(.25,.40,.05);
      label(.08,.47,tr(['Görevler','Tasks','Aufgaben']));rows(.52,.86,.057);line(.64,.51,.64,.86);line(.80,.51,.80,.86);break;
    case 'minutes':
      header(tr(['GÖRÜŞME KAYDI','MEETING RECORD','GESPRÄCHSPROTOKOLL']));
      label(.08,.20,tr(['Katılımcılar','Participants','Teilnehmer']));rows(.25,.35,.05);
      label(.08,.43,tr(['Notlar','Notes','Notizen']));rows(.48,.72,.05);
      label(.08,.79,tr(['Sonraki adımlar','Next steps','Nächste Schritte']));rows(.84,.94,.05);break;
    case 'letter':
      label(.63,.12,tr(['Tarih','Date','Datum']));line(.63,.15,.92,.15);
      label(.08,.18,tr(['Alıcı','Recipient','Empfänger']));rows(.22,.32,.05);
      label(.08,.39,tr(['Konu','Subject','Betreff']));rows(.43,.78,.05);
      label(.60,.88,tr(['İmza','Signature','Unterschrift']));line(.60,.92,.92,.92);break;
    case 'blank':break;
    case 'ruled':rows(.1,.94,.045);break;
    case 'grid':rows(.08,.92,.035);for(double x=.08;x<=.92;x+=.05){line(x,.08,x,.92);}break;
    case 'dots':for(double y=.08;y<.94;y+=.035){for(double x=.08;x<.94;x+=.05){rect(x,y,.0028,.0028,muted,fill:true);}}break;
    case 'notebook':header(tr(['NOTLAR','NOTES','NOTIZEN']));rows(.22,.94,.047);line(.17,.18,.17,.94,accent);break;
    case 'meeting':
      header(tr(['TOPLANTI NOTLARI','MEETING NOTES','BESPRECHUNGSNOTIZEN']));
      label(.08,.19,tr(['Tarih / Katılımcılar','Date / Participants','Datum / Teilnehmer']));line(.08,.23,.92,.23);
      label(.08,.29,tr(['Gündem','Agenda','Agenda']));rows(.34,.55);
      label(.08,.62,tr(['Kararlar ve görevler','Decisions and tasks','Beschlüsse und Aufgaben']));rows(.68,.94);break;
    case 'checklist':header(tr(['KONTROL LİSTESİ','CHECKLIST','CHECKLISTE']));for(double y=.20;y<.94;y+=.065){rect(.08,y,.035,.025,accent);line(.15,y+.027,.92,y+.027);}break;
    case 'music':
      label(.08,.063,tr(['Nota çalışması','Music practice','Notenübung']));
      for(double y=.10;y<.89;y+=.15){for(int i=0;i<5;i++){line(.08,y+i*.013,.92,y+i*.013,ink);}
        line(.08,y,.08,y+.052,ink);line(.92,y,.92,y+.052,ink);
        // A vector treble-clef guide, not a prewritten musical passage.
        final clef=[Offset(.119,y+.055),Offset(.135,y+.042),Offset(.137,y+.021),Offset(.125,y+.005),Offset(.117,y-.012),Offset(.123,y-.022),Offset(.137,y-.016),Offset(.133,y+.045),Offset(.119,y+.037),Offset(.111,y+.025),Offset(.123,y+.020),Offset(.137,y+.031),Offset(.148,y+.045),Offset(.138,y+.064),Offset(.121,y+.066)];
        for(int i=1;i<clef.length;i++){line(clef[i-1].dx,clef[i-1].dy,clef[i].dx,clef[i].dy,ink);}
      }
      // Isolated quarter-note example on the first staff, remaining staves blank.
      final note=Offset(.22,.139);
      final oval=List.generate(25,(i)=>note+Offset(.011*math.cos(i*math.pi/12),.005*math.sin(i*math.pi/12)));
      for(int i=1;i<oval.length;i++){line(oval[i-1].dx,oval[i-1].dy,oval[i].dx,oval[i].dy,ink);}
      for(int i=0;i<5;i++){final y=note.dy-.003+i*.0015;line(note.dx-.008,y,note.dx+.008,y,ink);}
      line(note.dx+.010,note.dy,note.dx+.010,note.dy-.039,ink);break;
    case 'labels':for(int row=0;row<5;row++){for(int col=0;col<2;col++){rect(.07+col*.45,.09+row*.17,.40,.145,accent);}}break;
    case 'invoice':
      header(tr(['FATURA','INVOICE','RECHNUNG']));label(.08,.20,tr(['Gönderen','From','Absender']));label(.55,.20,tr(['Alıcı','Bill to','Empfänger']));
      for(double y=.24;y<=.35;y+=.045){line(.08,y,.45,y);line(.55,y,.92,y);}
      label(.08,.43,tr(['Açıklama','Description','Beschreibung']));label(.70,.43,tr(['Tutar','Amount','Betrag']));
      rect(.08,.455,.84,.34,muted);line(.65,.455,.65,.795);rows(.51,.78,.055);
      label(.64,.86,tr(['Toplam','Total','Gesamt']));line(.64,.90,.92,.90);break;
    case 'cv':
      rect(.0,.0,.32,1,accent,fill:true);rect(.39,.075,.53,.003,accent,fill:true);
      label(.39,.14,tr(['AD SOYAD','FULL NAME','VOR- UND NACHNAME']),size:.045);
      label(.39,.18,tr(['Mesleki unvan','Professional title','Berufsbezeichnung']),color:accent,size:.025);
      label(.045,.15,tr(['İLETİŞİM','CONTACT','KONTAKT']),color:0xffffff);
      label(.045,.19,'email@example.com',color:0xffffff,size:.017);
      label(.045,.23,'+00 000 000',color:0xffffff,size:.019);
      label(.045,.34,tr(['BECERİLER','SKILLS','KENNTNISSE']),color:0xffffff);
      label(.045,.39,tr(['İletişim','Communication','Kommunikation']),color:0xffffff,size:.018);
      label(.045,.43,tr(['Takım çalışması','Teamwork','Teamarbeit']),color:0xffffff,size:.018);
      label(.39,.28,tr(['PROFİL','PROFILE','PROFIL']),color:accent,size:.027);
      label(.39,.33,tr(['Kısa mesleki özet','Professional summary','Berufliches Profil']),size:.019);
      label(.39,.43,tr(['DENEYİM','EXPERIENCE','ERFAHRUNG']),color:accent,size:.027);
      label(.39,.48,tr(['Pozisyon • Şirket','Role • Company','Position • Firma']),size:.023);
      label(.39,.52,'2023 – 2026',size:.018,color:muted);
      label(.39,.56,tr(['Görev ve başarılar','Responsibilities and achievements','Aufgaben und Erfolge']),size:.017);
      label(.39,.68,tr(['EĞİTİM','EDUCATION','AUSBILDUNG']),color:accent,size:.027);
      label(.39,.73,tr(['Okul / Üniversite','School / University','Schule / Universität']),size:.023);
      label(.39,.77,'2019 – 2023',size:.018,color:muted);break;
    case 'certificate':
      rect(.035,.035,.93,.93,accent);rect(.055,.055,.89,.89,0xb89c62);
      label(.18,.22,tr(['BAŞARI SERTİFİKASI','CERTIFICATE OF ACHIEVEMENT','ERFOLGSZERTIFIKAT']),size:.037,color:accent);
      label(.18,.36,tr(['Bu belge','This certifies that','Hiermit wird bestätigt']),size:.026);
      label(.18,.49,tr(['AD SOYAD','FULL NAME','VOR- UND NACHNAME']),size:.055);
      line(.18,.51,.82,.51,accent);label(.18,.60,tr(['Başarıyla tamamlamıştır.','has successfully completed the program.','hat das Programm erfolgreich abgeschlossen.']),size:.024);
      line(.16,.83,.40,.83,accent);line(.60,.83,.84,.83,accent);
      label(.16,.87,tr(['Tarih','Date','Datum']),size:.021);label(.60,.87,tr(['İmza','Signature','Unterschrift']),size:.021);break;
    case 'contract':
      header(tr(['SÖZLEŞME','AGREEMENT','VEREINBARUNG']));
      label(.08,.19,tr(['Taraflar','Parties','Vertragsparteien']));rows(.23,.32);
      label(.08,.39,tr(['Kapsam ve koşullar','Scope and terms','Umfang und Bedingungen']));rows(.44,.72);
      label(.08,.80,tr(['Tarih ve imzalar','Date and signatures','Datum und Unterschriften']));line(.08,.90,.44,.90);line(.56,.90,.92,.90);break;
    case 'petition':
      label(.08,.12,tr(['İLGİLİ MAKAMA','TO WHOM IT MAY CONCERN','AN DIE ZUSTÄNDIGE STELLE']),size:.030,color:accent);
      label(.08,.22,tr(['Konu','Subject','Betreff']));line(.08,.255,.92,.255);
      label(.08,.32,tr(['Sayın yetkili,','Dear Sir or Madam,','Sehr geehrte Damen und Herren,']));rows(.37,.73,.053);
      label(.62,.84,tr(['Ad soyad / imza','Name / signature','Name / Unterschrift']));line(.62,.90,.92,.90);break;
    case 'calendar':
      header(tr(['AYLIK TAKVİM','MONTHLY CALENDAR','MONATSKALENDER']));
      label(.08,.18,tr(['Ay / Yıl','Month / year','Monat / Jahr']));line(.32,.185,.92,.185);
      final days=[['Pzt','Mon','Mo'],['Sal','Tue','Di'],['Çar','Wed','Mi'],['Per','Thu','Do'],['Cum','Fri','Fr'],['Cmt','Sat','Sa'],['Paz','Sun','So']];
      for(int i=0;i<7;i++){final x=.08+i*.12;label(x+.01,.23,tr(days[i]),size:.020);rect(x,.25,.12,.60,muted);}
      for(int i=1;i<6;i++)line(.08,.25+i*.10,.92,.25+i*.10);
      label(.08,.90,tr(['Notlar','Notes','Notizen']));line(.22,.91,.92,.91);break;
    case 'weekly':
      header(tr(['HAFTALIK PLAN','WEEKLY PLAN','WOCHENPLAN']));
      final days=[['Pzt','Mon','Mo'],['Sal','Tue','Di'],['Çar','Wed','Mi'],['Per','Thu','Do'],['Cum','Fri','Fr'],['Cmt','Sat','Sa'],['Paz','Sun','So']];
      for(int i=0;i<7;i++){final y=.17+i*.109;rect(.08,y,.84,.10,muted);rect(.08,y,.16,.10,accent,fill:true);label(.10,y+.06,tr(days[i]),color:0xffffff);}break;
    default:
      final spec=_templateSpecsV673[kind];
      if(spec==null)break;
      final fields=spec.$2.map(tr).toList();
      final title=tr(_templateNamesV57[kind]!);
      final style=spec.$1;
      if(style=='card'){
        rect(.045,.035,.91,.93,accent);rect(.062,.052,.876,.896,0xb89c62);
        rect(.11,.14,.78,.014,accent,fill:true);label(.11,.23,title,size:.043,color:accent);
        for(int i=0;i<fields.length;i++){final y=.36+i*.17;label(.15,y,fields[i],size:.025,color:accent);line(.15,y+.085,.85,y+.085);}
      }else if(style=='table'){
        rect(.055,.055,.89,.012,accent,fill:true);label(.075,.13,title,size:.041,color:accent);
        label(.075,.19,tr(['Tarih / belge no','Date / document no.','Datum / Belegnr.']),size:.019);line(.43,.195,.925,.195);
        final step=.85/fields.length;
        rect(.075,.235,.85,.059,accent,fill:true);
        for(int i=0;i<fields.length;i++){final x=.075+i*step;label(x+.012,.27,fields[i],size:.018,color:0xffffff);}
        for(int i=0;i<12;i++){final y=.294+i*.051;if(i%2==0)rect(.075,y,.85,.051,0xf0f6f4,fill:true);line(.075,y,.925,y);}
        for(int i=1;i<fields.length;i++)line(.075+i*step,.294,.075+i*step,.906);rect(.075,.235,.85,.671,muted);
      }else if(style=='letter'){
        rect(.06,.06,.012,.88,accent,fill:true);label(.10,.12,title,size:.043,color:accent);
        label(.67,.19,tr(['Tarih','Date','Datum']),size:.019);line(.67,.21,.92,.21);
        final h=.65/fields.length;
        for(int i=0;i<fields.length;i++){final y=.26+i*h;label(.10,y,fields[i],size:.025,color:accent);for(double yy=y+.055;yy<y+h-.02;yy+=.045)line(.10,yy,.92,yy);}
        line(.62,.94,.92,.94,accent);
      }else if(style=='plan'){
        header(title);final h=.72/fields.length;
        for(int i=0;i<fields.length;i++){final y=.18+i*h;rect(.075,y,.85,h-.018,0xeaf4f1,fill:true);rect(.075,y,.012,h-.018,accent,fill:true);label(.10,y+.04,fields[i],size:.026,color:accent);for(double yy=y+.085;yy<y+h-.02;yy+=.045)line(.10,yy,.90,yy);}
      }else if(style=='check'){
        header(title);
        final h=.72/fields.length;
        for(int i=0;i<fields.length;i++){final y=.18+i*h;rect(.08,y,.035,.025,accent);label(.14,y+.025,fields[i],size:.026);for(double yy=y+.07;yy<y+h-.015;yy+=.045)line(.14,yy,.92,yy);}
      }else{
        rect(.055,.055,.89,.012,accent,fill:true);label(.075,.13,title,size:.041,color:accent);
        final h=.72/fields.length;
        for(int i=0;i<fields.length;i++){final y=.19+i*h;rect(.075,y,.85,h-.015,muted);rect(.075,y,.85,.04,0xeaf4f1,fill:true);label(.09,y+.027,fields[i],size:.022,color:accent);for(double yy=y+.085;yy<y+h-.012;yy+=.045)line(.09,yy,.91,yy);}
      }
      break;
  }
  if(variant>0&&variant<5){
    // Four practical layout variants share the same vector command stream
    // with export, including the allocated notes/filing space.
    final (sx,sy,dx,dy)=switch(variant){
      1=>(.88,1.0,.11,0.0), // binding margin
      2=>(.77,1.0,.02,0.0), // notes column
      3=>(1.0,.82,0.0,.02), // notes at bottom
      _=>(1.0,.84,0.0,.14), // document metadata at top
    };
    for(final cmd in result){
      for(final k in ['x','x2']){if(cmd.containsKey(k))cmd[k]=(cmd[k] as num)*sx+dx;}
      for(final k in ['y','y2']){if(cmd.containsKey(k))cmd[k]=(cmd[k] as num)*sy+dy;}
      if(cmd.containsKey('w'))cmd['w']=(cmd['w'] as num)*sx;
      if(cmd.containsKey('h'))cmd['h']=(cmd['h'] as num)*sy;
      if(cmd.containsKey('size'))cmd['size']=(cmd['size'] as num)*math.min(sx,sy);
    }
    if(variant==1){line(.08,.06,.08,.94,accent);}
    if(variant==2){
      line(.79,.07,.79,.94,accent);label(.81,.09,tr(['Not','Notes','Notiz']),size:.022);
      for(double y=.14;y<.95;y+=.045){line(.81,y,.95,y);}
    }
    if(variant==3){
      line(.06,.84,.94,.84,accent);label(.08,.87,tr(['Notlar','Notes','Notizen']),size:.022);line(.08,.91,.92,.91);line(.08,.95,.92,.95);
    }
    if(variant==4){
      label(.08,.065,tr(['Belge / konu','Document / subject','Dokument / Thema']),size:.023);line(.08,.10,.55,.10,accent);
      label(.68,.065,tr(['Tarih','Date','Datum']),size:.022);line(.68,.10,.92,.10,accent);
    }
  }
  return result;
}
/// Text box metrics used by both hit testing and the live preview.
(TextPainter,Rect) _paragraphLayoutV673(Map<String,dynamic> cmd,Size size){
  final x=(cmd['x'] as num).toDouble()*size.width,y=(cmd['y'] as num).toDouble()*size.height;
  final w=math.max(1.0,math.min((cmd['wrapWidth'] as num).toDouble()*size.width,size.width-x));
  final h=math.max(1.0,math.min((cmd['boxHeight'] as num? ?? .18).toDouble()*size.height,size.height-y));
  double fs=(cmd['size'] as num).toDouble()*size.width;
  final minSize=math.min(fs,size.width*.007);
  TextPainter layout(double f)=>TextPainter(text:TextSpan(text:cmd['text'] as String,style:TextStyle(fontSize:f,height:1.15,color:Color(0xff000000|(cmd['color'] as int)),fontFamily:_canvasFontV669(cmd['font']),fontWeight:cmd['bold']==true?FontWeight.bold:FontWeight.normal,fontStyle:cmd['italic']==true?FontStyle.italic:FontStyle.normal,decoration:TextDecoration.combine([if(cmd['underline']==true)TextDecoration.underline,if(cmd['strike']==true)TextDecoration.lineThrough]))),textDirection:TextDirection.ltr,textAlign:switch(cmd['align']){'center'=>TextAlign.center,'right'=>TextAlign.right,'justify'=>TextAlign.justify,_=>TextAlign.left})..layout(minWidth:w,maxWidth:w);
  var tp=layout(fs);
  while(tp.height>h&&fs>minSize){fs=math.max(minSize,fs*.94);tp.dispose();tp=layout(fs);}
  return (tp,Rect.fromLTWH(x,y,w,h));
}
class _TemplatePainterV57 extends CustomPainter{
  final List<Map<String,dynamic>> commands;final int background;final int? selected;final bool showRegions;
  _TemplatePainterV57(this.commands,this.background,{this.selected,this.showRegions=false});
  @override void paint(Canvas canvas,Size size){
    canvas.drawRect(Offset.zero & size,Paint()..color=Color(0xff000000|background));
    for(final cmd in commands){
      if(cmd['deleted']==true)continue;
      double n(String k)=>(cmd[k] as num).toDouble();
      final color=Color(0xff000000|(cmd['color'] as int));
      final p=Paint()..color=color..strokeWidth=math.max(.55,size.width*.0012);
      final x=n('x')*size.width,y=n('y')*size.height;
      if(cmd['type']=='line')canvas.drawLine(Offset(x,y),Offset(n('x2')*size.width,n('y2')*size.height),p);
      if(cmd['type']=='rect'){p.style=cmd['fill']==true?PaintingStyle.fill:PaintingStyle.stroke;canvas.drawRect(Rect.fromLTWH(x,y,n('w')*size.width,n('h')*size.height),p);}
      if(cmd['type']=='text'){
        canvas.save();canvas.translate(x,y);canvas.rotate((cmd['rotation'] as num? ?? 0)*math.pi/180);canvas.translate(-x,-y);
        if(cmd['wrapWidth']!=null){
          final (tp,box)=_paragraphLayoutV673(cmd,size);
          canvas.save();canvas.clipRect(box);tp.paint(canvas,box.topLeft);canvas.restore();
          if(showRegions||(selected!=null&&selected!<commands.length&&identical(commands[selected!],cmd)))canvas.drawRect(box,Paint()..color=(tp.height>box.height?Colors.red:Colors.blueAccent)..style=PaintingStyle.stroke..strokeWidth=1.5);
          tp.dispose();canvas.restore();continue;
        }
        final tp=TextPainter(text:TextSpan(text:cmd['text'] as String,style:TextStyle(fontSize:n('size')*size.width,color:color,height:1,fontFamily:_canvasFontV669(cmd['font']),fontWeight:cmd['bold']==true?FontWeight.bold:FontWeight.normal,fontStyle:cmd['italic']==true?FontStyle.italic:FontStyle.normal,decoration:TextDecoration.combine([if(cmd['underline']==true)TextDecoration.underline,if(cmd['strike']==true)TextDecoration.lineThrough]))),textDirection:TextDirection.ltr,maxLines:1)..layout();
        final available=math.max(1.0,size.width-x-size.width*.013);
        final scale=tp.width>available?available/tp.width:1.0;
        canvas.save();canvas.translate(x,y);canvas.scale(scale);tp.paint(canvas,Offset(0,-tp.height));canvas.restore();
        if(showRegions||(selected!=null&&selected!<commands.length&&identical(commands[selected!],cmd)))canvas.drawRect(Rect.fromLTWH(x,y-tp.height*scale,tp.width*scale,tp.height*scale).inflate(2),Paint()..color=Colors.blueAccent..style=PaintingStyle.stroke..strokeWidth=1.5);tp.dispose();canvas.restore();
      }
    }
  }
  @override bool shouldRepaint(covariant _TemplatePainterV57 old)=>true;
}
class TemplateStudioV57 extends StatefulWidget{
  const TemplateStudioV57({super.key,required this.onCreate,required this.onClassic,required this.busy,this.initial});
  final Map<String,dynamic>? initial;
  final Future<void> Function(Map<String,dynamic>) onCreate;
  final VoidCallback onClassic;final bool busy;
  @override State<TemplateStudioV57> createState()=>_TemplateStudioV57State();
}
class _TemplateStudioV57State extends State<TemplateStudioV57>{
  String kind='blank',paper='A4';bool landscape=false;
  bool editingV672=false;
  final undoV672=<Map<String,dynamic>>[];
  final redoV673=<Map<String,dynamic>>[];
  Map<String,dynamic> snapshotV673()=>{'edits':{for(final e in edits.entries)e.key:Map<String,dynamic>.from(e.value)},'extra':[for(final e in extra)Map<String,dynamic>.from(e)],'background':background,'accent':accent,'paper':paper,'landscape':landscape,'count':count};
  void checkpointV673(){undoV672.add(snapshotV673());if(undoV672.length>60)undoV672.removeAt(0);redoV673.clear();}
  void restoreV673(Map<String,dynamic> value){
    edits..clear()..addAll((value['edits'] as Map).cast<String,Map<String,dynamic>>());
    extra..clear()..addAll((value['extra'] as List).cast<Map<String,dynamic>>());
    background=value['background'] as int;accent=value['accent'] as int;paper=value['paper'] as String;landscape=value['landscape'] as bool;count=value['count'] as int;selected=null;
  }
  int count=1,accent=0x12695e,background=0xffffff,variant=0;
  final name=TextEditingController();
  final edits=<String,Map<String,dynamic>>{};
  String editKey(int index)=>'$kind/$variant/$index';
  int? selected;
  String templateQueryV673='';
  final textField=TextEditingController();
  List<Map<String,dynamic>>? restored;
  final extra=<Map<String,dynamic>>[];
  @override void initState(){
    super.initState();
    final initial=widget.initial;
    if(initial!=null){
      editingV672=true;
      paper=initial['paper'] as String? ?? 'A4';landscape=initial['landscape']==true;
      count=(initial['count'] as num? ?? 1).toInt().clamp(1,50).toInt();
      background=(initial['background'] as num? ?? 0xffffff).toInt();
      name.text=initial['name'] as String? ?? '';
      restored=(initial['commands'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
    }
  }
  Map<String,dynamic>? selectionStartV679;
  List<Map<String,dynamic>>? selectionUndoV679,selectionRedoV679;
  bool exitPromptV679=false;
  bool get dirtyV679=>edits.isNotEmpty||extra.isNotEmpty||
      name.text.trim()!=(widget.initial?['name'] as String? ?? '')||
      paper!=(widget.initial?['paper'] as String? ?? 'A4')||landscape!=(widget.initial?['landscape']==true)||
      count!=(widget.initial?['count'] as num? ?? 1)||background!=(widget.initial?['background'] as num? ?? 0xffffff)||accent!=0x12695e;
  bool consumeBackV679(){
    if(widget.busy)return true;
    if(MediaQuery.viewInsetsOf(context).bottom>0){FocusManager.instance.primaryFocus?.unfocus();return true;}
    if(selected!=null){finishTextV678();return true;}
    if(editingV672&&widget.initial==null){setState(()=>editingV672=false);return true;}
    return false;
  }
  Future<bool> confirmLeaveV679()async{
    if(!dirtyV679)return true;
    if(exitPromptV679)return false;
    exitPromptV679=true;
    final value=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(_v670('Değişiklikler silinsin mi?','Discard changes?','Änderungen verwerfen?')),
      content:Text(_v670('Kaydedilmemiş düzenlemeler kaybolacak.','Unsaved edits will be lost.','Ungespeicherte Änderungen gehen verloren.')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(_v670('Vazgeç','Discard','Verwerfen')))]));
    exitPromptV679=false;return value==true;
  }
  Future<void> backStandaloneV679()async{
    if(consumeBackV679())return;
    if(await confirmLeaveV679()&&mounted)widget.onClassic();
  }
  void cancelTextV679(){
    final start=selectionStartV679;
    FocusManager.instance.primaryFocus?.unfocus();
    setState((){if(start!=null)restoreV673(start);if(selectionUndoV679!=null){undoV672..clear()..addAll(selectionUndoV679!);redoV673..clear()..addAll(selectionRedoV679!);}selected=null;selectionStartV679=null;selectionUndoV679=null;selectionRedoV679=null;});
  }
  void editText(int index,Map<String,dynamic> command,{Map<String,dynamic>? before,List<Map<String,dynamic>>? beforeUndo,List<Map<String,dynamic>>? beforeRedo}){
    if(selected==index)return;
    selectionStartV679=before??snapshotV673();selectionUndoV679=beforeUndo??List.of(undoV672);selectionRedoV679=beforeRedo??List.of(redoV673);

    textField.text=command['text'] as String;
    setState((){editingV672=true;selected=index;});
  }
  void finishTextV678(){
    FocusManager.instance.primaryFocus?.unfocus();
    setState((){selected=null;selectionStartV679=null;selectionUndoV679=null;selectionRedoV679=null;});
  }
  // Existing vector object is updated in place, not appended as a second label.
  void updateTextV678(Map<String,dynamic> command,String value,double aspect){
    final i=selected;if(i==null)return;
    checkpointV673();
    setState((){
      final edit=edits.putIfAbsent(editKey(i),()=>{});
      edit['text']=value;
      final measure=TextPainter(text:TextSpan(text:value,style:TextStyle(
        fontSize:(command['size'] as num).toDouble()*1000,
        fontFamily:_canvasFontV669(command['font']),
        fontWeight:command['bold']==true?FontWeight.bold:FontWeight.normal,
        fontStyle:command['italic']==true?FontStyle.italic:FontStyle.normal,
      )),textDirection:TextDirection.ltr,maxLines:1)..layout();
      final tooWide=measure.width>1000*(1-(command['x'] as num).toDouble()-.013)*1.15;
      measure.dispose();
      if(command['wrapWidth']==null&&(value.length>150||value.contains('\n')||tooWide)){
        final x=(command['x'] as num).toDouble();
        final y=(command['y'] as num).toDouble();
        // Single-line coordinates use the baseline; paragraph coordinates use the top.
        edit['y']=math.max(0.0,y-(command['size'] as num).toDouble()*aspect);
        edit['wrapWidth']=math.min(.90,1-x);
        edit['boxHeight']=math.min(.36,1-(edit['y'] as double));
      }
    });
  }
  void changeSelected(String field,dynamic value){
    final i=selected;if(i==null)return;
    if(field!='x'&&field!='y')checkpointV673();
    setState(()=>edits.putIfAbsent(editKey(i),()=>{})[field]=value);
  }
  void hitText(Offset local,Size size,List<Map<String,dynamic>> commands){
    for(var i=commands.length-1;i>=0;i--){
      final cmd=commands[i];if(cmd['type']!='text'||cmd['deleted']==true)continue;
      final anchor=Offset((cmd['x'] as num).toDouble()*size.width,(cmd['y'] as num).toDouble()*size.height);final delta=local-anchor;final angle=-(cmd['rotation'] as num? ?? 0)*math.pi/180;final point=anchor+Offset(delta.dx*math.cos(angle)-delta.dy*math.sin(angle),delta.dx*math.sin(angle)+delta.dy*math.cos(angle));
      if(cmd['wrapWidth']!=null){final (tp,rect)=_paragraphLayoutV673(cmd,size);tp.dispose();if(rect.inflate(4).contains(point)){editText(i,cmd);return;}continue;}
      final x=(cmd['x'] as num).toDouble()*size.width,y=(cmd['y'] as num).toDouble()*size.height,font=(cmd['size'] as num).toDouble()*size.width;
      final p=TextPainter(text:TextSpan(text:cmd['text'] as String,style:TextStyle(fontSize:font,height:1,fontFamily:_canvasFontV669(cmd['font']),fontWeight:cmd['bold']==true?FontWeight.bold:FontWeight.normal,fontStyle:cmd['italic']==true?FontStyle.italic:FontStyle.normal,decoration:TextDecoration.combine([if(cmd['underline']==true)TextDecoration.underline,if(cmd['strike']==true)TextDecoration.lineThrough]))),textDirection:TextDirection.ltr,maxLines:1)..layout();
      final available=math.max(1.0,size.width-x-size.width*.013);final scale=p.width>available?available/p.width:1.0;
      final rect=Rect.fromLTWH(x,y-p.height*scale,p.width*scale,p.height*scale).inflate(5);p.dispose();
      if(rect.contains(point)){editText(i,cmd);return;}
    }
    if(selected!=null)finishTextV678();
  }
  @override void dispose(){name.dispose();textField.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    String tr(List<String> t)=>_studioLangV57(context,t);
    final lang=Localizations.localeOf(context).languageCode;
    final ratio=switch(paper){'A5'=>148/210,'Letter'=>612/792,'Legal'=>612/1008,_=>210/297};
    final aspect=landscape?1/ratio:ratio;
    final pageWidthPt=landscape?(paper=='A5'?595:paper=='Letter'?792:paper=='Legal'?1008:842):(paper=='A5'?420:paper=='Letter'||paper=='Legal'?612:595);
    final keyboard=MediaQuery.viewInsetsOf(context).bottom>0;
    final base=[...(restored??templateCommandsV57(kind,accent,lang,variant:variant)),...extra];
    final commands=[for(var i=0;i<base.length;i++) <String,dynamic>{...base[i],...?edits[editKey(i)]}];
    final availableTemplates=_templateNamesV57.entries.where((e)=>tr(e.value).toLowerCase().contains(templateQueryV673.toLowerCase())).toList();
    return PopScope(canPop:widget.initial==null,onPopInvokedWithResult:(didPop,_) {if(!didPop&&widget.initial!=null)backStandaloneV679();},child:Column(children:[

      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
        if(selected!=null)IconButton(key:const ValueKey('template-text-back-v678'),tooltip:_v670('Düzenleyiciye dön','Back to editor','Zum Editor zurück'),onPressed:widget.busy?null:consumeBackV679,icon:const Icon(Icons.arrow_back)),
        if(editingV672)IconButton(tooltip:_ui('Geri al'),onPressed:widget.busy||undoV672.isEmpty?null:()=>setState((){redoV673.add(snapshotV673());restoreV673(undoV672.removeLast());}),icon:const Icon(Icons.undo)),
        if(editingV672)IconButton(tooltip:tr(['Yinele','Redo','Wiederholen']),onPressed:widget.busy||redoV673.isEmpty?null:()=>setState((){undoV672.add(snapshotV673());restoreV673(redoV673.removeLast());}),icon:const Icon(Icons.redo)),
        Expanded(child:Text(tr(['Belge tasarla','Design document','Dokument gestalten']),style:Theme.of(context).textTheme.titleMedium,maxLines:1,overflow:TextOverflow.ellipsis)),
        if(selected==null)TextButton(onPressed:widget.busy?null:(widget.initial!=null?backStandaloneV679:widget.onClassic),child:Text(widget.initial!=null?_ui('Geri'):tr(['Klasik oluştur','Classic creation','Klassisch erstellen']))),
      ])),
      Expanded(child:ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Center(child:Padding(padding:const EdgeInsets.all(14),child:AspectRatio(aspectRatio:aspect,child:DecoratedBox(decoration:const BoxDecoration(boxShadow:[BoxShadow(color:Colors.black26,blurRadius:6)]),child:LayoutBuilder(builder:(_,box)=>GestureDetector(onTapUp:widget.busy?null:(d)=>hitText(d.localPosition,box.biggest,commands),onPanStart:widget.busy||selected==null?null:(_)=>checkpointV673(),onPanUpdate:widget.busy||selected==null||selected!>=commands.length?null:(d){
        final cmd=commands[selected!];
        changeSelected('x',((cmd['x'] as num)+d.delta.dx/box.maxWidth).clamp(.015,.94).toDouble());
        changeSelected('y',((cmd['y'] as num)+d.delta.dy/box.maxHeight).clamp(.04,.97).toDouble());
      },child:CustomPaint(painter:_TemplatePainterV57(commands,background,selected:selected,showRegions:editingV672)))))))))),
      if(selected!=null&&selected!<commands.length) ...[
        Padding(padding:const EdgeInsets.fromLTRB(12,5,12,0),child:Row(children:[
          Expanded(child:TextField(controller:textField,maxLines:commands[selected!]['wrapWidth']!=null?3:1,maxLength:1000,decoration:InputDecoration(labelText:_v670('Metin','Text','Text'),counterText:''),onChanged:(v)=>updateTextV678(commands[selected!],v,aspect))),
          IconButton(tooltip:_ui('İptal'),onPressed:widget.busy?null:cancelTextV679,icon:const Icon(Icons.close)),
          IconButton(tooltip:_ui('Tamam'),onPressed:widget.busy?null:finishTextV678,icon:const Icon(Icons.check_circle,color:Color(0xff12695e))),
        ])),
        if(!keyboard)SizedBox(height:50,child:_horizontalV668([
          SizedBox(width:145,child:DropdownButton<String>(isExpanded:true,value:_canvasFontV669(commands[selected!]['font']),items:[for(final f in fontFamiliesV669)DropdownMenuItem(value:f,child:Text(f,overflow:TextOverflow.ellipsis,style:TextStyle(fontFamily:f)))],onChanged:(v)=>changeSelected('font',v))),
          IconButton(isSelected:commands[selected!]['bold']==true,onPressed:()=>changeSelected('bold',commands[selected!]['bold']!=true),icon:const Icon(Icons.format_bold)),
          IconButton(isSelected:commands[selected!]['italic']==true,onPressed:()=>changeSelected('italic',commands[selected!]['italic']!=true),icon:const Icon(Icons.format_italic)),
          IconButton(tooltip:tr(['Altı çizili','Underline','Unterstrichen']),isSelected:commands[selected!]['underline']==true,onPressed:()=>changeSelected('underline',commands[selected!]['underline']!=true),icon:const Icon(Icons.format_underlined)),
          IconButton(tooltip:tr(['Üstü çizili','Strikethrough','Durchgestrichen']),isSelected:commands[selected!]['strike']==true,onPressed:()=>changeSelected('strike',commands[selected!]['strike']!=true),icon:const Icon(Icons.format_strikethrough)),
          IconButton(tooltip:tr(['Paragraf kutusu','Paragraph box','Absatzfeld']),isSelected:commands[selected!]['wrapWidth']!=null,onPressed:(){
            final c=commands[selected!];if(c['wrapWidth']==null){checkpointV673();setState(()=>edits.putIfAbsent(editKey(selected!),()=>{}).addAll({'wrapWidth':.72,'boxHeight':.18,'y':math.max(0.0,(c['y'] as num).toDouble()-(c['size'] as num).toDouble()*aspect)}));}else if(!textField.text.contains('\n')&&textField.text.length<=150){checkpointV673();setState(()=>edits.putIfAbsent(editKey(selected!),()=>{}).addAll({'wrapWidth':null,'boxHeight':null,'y':math.min(.99,(c['y'] as num).toDouble()+(c['size'] as num).toDouble()*aspect)}));}
          },icon:const Icon(Icons.notes_rounded)),
          if(commands[selected!]['wrapWidth']!=null)for(final alignment in ['left','center','right','justify'])IconButton(isSelected:(commands[selected!]['align']??'left')==alignment,onPressed:()=>changeSelected('align',alignment),icon:Icon(switch(alignment){'center'=>Icons.format_align_center,'right'=>Icons.format_align_right,'justify'=>Icons.format_align_justify,_=>Icons.format_align_left})),
          for(final color in [0x111111,0xffffff,0x12695e,0x1565c0,0xc62828])IconButton(onPressed:()=>changeSelected('color',color),icon:Icon(Icons.circle,color:Color(0xff000000|color))),
        ])),
        if(!keyboard&&commands[selected!]['wrapWidth']!=null)SizedBox(height:44,child:_horizontalV668([
          Text(tr(['Genişlik','Width','Breite'])),SizedBox(width:126,child:Slider(min:.12,max:.95,value:(commands[selected!]['wrapWidth'] as num).toDouble().clamp(.12,.95).toDouble(),onChanged:(v)=>changeSelected('wrapWidth',v))),
          Text(tr(['Yükseklik','Height','Höhe'])),SizedBox(width:126,child:Slider(min:.045,max:.75,value:(commands[selected!]['boxHeight'] as num).toDouble().clamp(.045,.75).toDouble(),onChanged:(v)=>changeSelected('boxHeight',v))),
        ])),
        if(!keyboard)SizedBox(height:44,child:_horizontalV668([
          Text('${tr(['Boyut','Size','Größe'])} · ${((commands[selected!]['size'] as num)*pageWidthPt).toStringAsFixed(1)} pt'),
          SizedBox(width:145,child:Slider(min:.012,max:.075,value:(commands[selected!]['size'] as num).toDouble().clamp(.012,.075).toDouble(),onChanged:(v)=>changeSelected('size',v))),
          Text(tr(['Konum X','Position X','Position X'])),
          SizedBox(width:126,child:Slider(min:.015,max:.94,value:(commands[selected!]['x'] as num).toDouble().clamp(.015,.94).toDouble(),onChangeStart:(_)=>checkpointV673(),onChanged:(v)=>changeSelected('x',v))),
          Text(tr(['Konum Y','Position Y','Position Y'])),
          SizedBox(width:126,child:Slider(min:.04,max:.97,value:(commands[selected!]['y'] as num).toDouble().clamp(.04,.97).toDouble(),onChangeStart:(_)=>checkpointV673(),onChanged:(v)=>changeSelected('y',v))),
          Text(tr(['Döndür','Rotate','Drehen'])),
          SizedBox(width:145,child:Slider(min:-180,max:180,value:(commands[selected!]['rotation'] as num? ?? 0).toDouble().clamp(-180,180).toDouble(),onChanged:(v)=>changeSelected('rotation',v))),
          IconButton(tooltip:tr(['Çoğalt','Duplicate','Duplizieren']),onPressed:base.length>=1500?null:(){
            final c=Map<String,dynamic>.from(commands[selected!]);
            c['x']=((c['x'] as num)+.025).clamp(.015,.94).toDouble();c['y']=((c['y'] as num)+.035).clamp(.04,.97).toDouble();
            final before=snapshotV673(),u=List<Map<String,dynamic>>.of(undoV672),r=List<Map<String,dynamic>>.of(redoV673);checkpointV673();setState(()=>extra.add(c));editText(base.length,c,before:before,beforeUndo:u,beforeRedo:r);
          },icon:const Icon(Icons.copy)),
          IconButton(tooltip:tr(['Sil','Delete','Löschen']),onPressed:(){changeSelected('deleted',true);finishTextV678();},icon:const Icon(Icons.delete_outline)),
        ])),
      ] else ...[
      if(editingV672)Row(mainAxisAlignment:MainAxisAlignment.center,children:[TextButton.icon(onPressed:widget.busy||base.length>=1500?null:(){
        final index=base.length;
        final command=<String,dynamic>{'type':'text','x':.12,'y':.30+(extra.length%12)*.045,'size':.03,'text':_v670('Yeni metin','New text','Neuer Text'),'color':0x111111};
        final before=snapshotV673(),u=List<Map<String,dynamic>>.of(undoV672),r=List<Map<String,dynamic>>.of(redoV673);checkpointV673();setState(()=>extra.add(command));editText(index,command,before:before,beforeUndo:u,beforeRedo:r);
      },icon:const Icon(Icons.add),label:const _UiText('Metin ekle')),
      TextButton.icon(onPressed:widget.busy||base.length>=1500?null:(){
        final index=base.length;
        final command=<String,dynamic>{'type':'text','x':.12,'y':.32,'size':.027,'wrapWidth':.74,'boxHeight':.22,'text':tr(['Paragraf yaz','Write a paragraph','Absatz schreiben']),'color':0x111111};
        final before=snapshotV673(),u=List<Map<String,dynamic>>.of(undoV672),r=List<Map<String,dynamic>>.of(redoV673);checkpointV673();setState(()=>extra.add(command));editText(index,command,before:before,beforeUndo:u,beforeRedo:r);
      },icon:const Icon(Icons.notes_rounded),label:Text(tr(['Paragraf ekle','Add paragraph','Absatz hinzufügen'])))]),
      if(!editingV672)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:SizedBox(height:40,child:TextField(onChanged:(v)=>setState(()=>templateQueryV673=v),decoration:InputDecoration(isDense:true,prefixIcon:const Icon(Icons.search),hintText:tr(['100 şablonda ara','Search 100 templates','100 Vorlagen durchsuchen']),border:const OutlineInputBorder())))),
      if(!editingV672)SizedBox(height:100,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.all(8),itemCount:availableTemplates.length,separatorBuilder:(_,__)=>const SizedBox(width:8),itemBuilder:(_,i){
        final entry=availableTemplates[i];
        return InkWell(onTap:widget.busy?null:()async{if(entry.key==kind)return;if((edits.isNotEmpty||extra.isNotEmpty)&&!await confirmLeaveV679())return;if(!mounted)return;setState((){kind=entry.key;restored=null;extra.clear();edits.clear();undoV672.clear();redoV673.clear();selected=null;});},child:Container(width:86,padding:const EdgeInsets.all(5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(9),border:Border.all(color:kind==entry.key?Theme.of(context).colorScheme.primary:Theme.of(context).colorScheme.outlineVariant,width:kind==entry.key?2:1)),child:Column(children:[
          Expanded(child:AspectRatio(aspectRatio:.71,child:CustomPaint(painter:_TemplatePainterV57(templateCommandsV57(entry.key,accent,lang),background)))),
          Text(tr(entry.value),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11)),
        ])));
      })),
      if(!editingV672&&!keyboard)SizedBox(height:42,child:_horizontalV668([
        for(final v in [(0,['Klasik','Classic','Klassisch']),(1,['Cilt payı','Binding','Bindung']),(2,['Yan notlar','Side notes','Randnotizen']),(3,['Alt notlar','Bottom notes','Fußnotizen']),(4,['Başlık alanı','Header fields','Kopffelder'])])
          ChoiceChip(label:Text(tr(v.$2)),selected:variant==v.$1,onSelected:widget.busy?null:(_)async{if(v.$1==variant)return;if((edits.isNotEmpty||extra.isNotEmpty)&&!await confirmLeaveV679())return;if(mounted)setState((){variant=v.$1;restored=null;extra.clear();edits.clear();undoV672.clear();redoV673.clear();selected=null;});}),
      ])),
      if(!keyboard)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        Expanded(child:DropdownButton<String>(isExpanded:true,value:paper,items:['A4','A5','Letter','Legal'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:widget.busy?null:(v)=>setState(()=>paper=v!))),
        IconButton(tooltip:tr(['Yön','Orientation','Ausrichtung']),onPressed:widget.busy?null:()=>setState(()=>landscape=!landscape),icon:Icon(landscape?Icons.stay_current_landscape:Icons.stay_current_portrait)),
        IconButton(onPressed:widget.busy||count<=1?null:()=>setState(()=>count--),icon:const Icon(Icons.remove_circle_outline)),
        Text(count.toString()+' '+tr(['sayfa','pages','Seiten'])),
        IconButton(onPressed:widget.busy||count>=50?null:()=>setState(()=>count++),icon:const Icon(Icons.add_circle_outline)),
      ])),
      if(!keyboard)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        Text(tr(['Zemin','Paper','Papier'])),
        for(final v in [0xffffff,0xfff3dd,0xeaf4f1,0xe9efff]) Padding(padding:const EdgeInsets.all(3),child:InkWell(onTap:widget.busy?null:()=>setState(()=>background=v),child:CircleAvatar(radius:12,backgroundColor:Color(0xff000000|v),child:Icon(background==v?Icons.check:Icons.circle_outlined,size:16,color:Colors.black54)))),
        const Spacer(),
        PopupMenuButton<int>(tooltip:tr(['Şablon rengi','Template color','Vorlagenfarbe']),icon:Icon(Icons.palette,color:Color(0xff000000|accent)),onSelected:(v)=>setState(()=>accent=v),enabled:!widget.busy,itemBuilder:(_)=>[for(final v in [0x12695e,0xc62828,0x1565c0,0x555555,0xa56b29]) PopupMenuItem(value:v,child:Icon(Icons.circle,color:Color(0xff000000|v)))]),
      ])),
      if(!keyboard)TextButton.icon(onPressed:widget.busy?null:()async{
        final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(tr(['Dosya adı','File name','Dateiname'])),content:TextField(controller:name,maxLength:60),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,name.text),child:const _UiText('Tamam'))]));
        if(mounted&&result!=null)setState((){});
      },icon:const Icon(Icons.drive_file_rename_outline),label:Text(name.text.trim().isEmpty?tr(['Dosya adı (isteğe bağlı)','File name (optional)','Dateiname (optional)']):compactFileNameV57(name.text,limit:28))),
      ],
      SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(12),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:widget.busy?null:()async{if(!editingV672){setState(()=>editingV672=true);return;}await widget.onCreate({'commands':commands.where((c)=>c['deleted']!=true).toList(),'paper':paper,'landscape':landscape,'count':count,'background':background,'name':name.text.trim().isEmpty?tr(_templateNamesV57[kind]!):name.text.trim()});},icon:const Icon(Icons.note_add_outlined),label:Text(editingV672?tr(['PDF olarak kaydet','Save as PDF','Als PDF speichern']):tr(['Oluştur ve düzenle','Create and edit','Erstellen und bearbeiten'])))))) ,
    ]));
  }
}
