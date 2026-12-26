# Raporları almak ve çalışmayı saklamak

Bir tasarım ancak başkası onu kontrol edebildiğinde işe yarar. Bu aşamada sonuçlarını belgelere dökersin. Projeni de saklarsın, böylece bir ay sonra kaldığın yerden sürdürürsün.

## Hangi sayfalar?

| Sayfa | Ne yazar? | Kime yarar? |
| --- | --- | --- |
| {{tool reports.project}} | Girdilerini saklayan proje dosyası | Sana ve seninle çalışana |
| {{tool reports.report}} | Bütün hesap adımları ve şekiller, HTML ve PDF olarak | Tasarımı okuyup değerlendirene |
| {{tool reports.excel}} | Sonuç tabloları, tek Excel dosyasında | Sayılarla çalışana |
| {{tool reports.script}} | Tasarımı MATLAB’de yeniden hesaplayan betik | Hesabı yinelemek isteyene |
| {{tool reports.package}} | Bütün çıktılar, tek klasörde | Hocana, mühendis kontrolünden sonra atölyeye |

Tek bir sayfanın sonucunu almak için bu gruba gelmen gerekmez. Sonucu olan bir sayfanın sağ üstündeki {{ui page_export_pdf}} düğmesi o sayfanın raporunu yazar.

## Hangi sırayla?

### 1. Projeyi en baştan kaydet

Projeyi ilk hesaptan sonra kaydet, sonra her önemli karardan sonra yeniden kaydet. Proje dosyası girdilerini ve onların kaynağını saklar. Sonuçları saklamaz. Dosyayı açınca uygulama tasarımı yeniden hesaplar.

{{shot flow_reports_project}}

### 2. Sonucun güncel olduğunu gör

Raporu yazmadan önce sonucun yanında {{ui ui_stale_mark}} yazmadığından emin ol. Uygulama eski bir sonuçtan dosya yazmaz, çünkü rapordaki girdiler ile sonuçlar birbirini tutmazdı. Böyle bir durumda tasarımı yeniden hesapla.

### 3. Raporu al ve oku

Raporu kimseye vermeden önce kendin oku. Şu üç soruyu sor:

- Girdiler benim girdilerim mi, kaynakları yazıyor mu?
- Uygun olmayan ya da değerlendirilemeyen bir kontrol var mı? Varsa nedenini açıklayabilir miyim?
- Sonuç, bildiğim bir motorun dişli kutusuna benziyor mu?

### 4. Tabloları al

Excel dosyası her sayıyı birimiyle verir. Kendi çizimini ya da karşılaştırmanı onunla yaparsın. Dosyada değiştirdiğin bir sayı uygulamaya geri dönmez.

### 5. Paketi en son oluştur

Üretim paketi bütün sayfaların son hâlini alır. Bu yüzden önce diğer sayfalardaki işini bitir. Paket hazır olunca uygulama dosyaları yeniden okuyup kontrol eder.

## Vereceğin kararlar

| Karar | Nasıl düşünmelisin? |
| --- | --- |
| Hangi belge? | Hesabını soran biri rapor ister. Sayılarla çalışan biri Excel ister. Parçayı yapacak atölye üretim paketini ister, ama ondan önce çizimleri bir mühendis kontrol etmeli. |
| Hangi dil? | Raporlar uygulamanın o anki dilinde yazılır. Yazmadan önce dil listesinden okurun dilini seç. |
| Hangi klasör? | Her tasarım için ayrı bir klasör aç. Böylece eski ve yeni dosyalar karışmaz. |

## Bitirmeden önce

- {{tool design.audit}} sayfasını aç. Uygun olmayan ve değerlendirilemeyen koşulları raporu vereceğin kişiye söyle.
- Proje dosyasını son hâliyle kaydet.
- Raporda ve Excel dosyasında aynı kütleyi ve aynı oranı gör. Farklıysa biri eski bir hesaptan kalmıştır.
- Başkasına vereceğin belgeye bir not ekle. Bu bir ön tasarımdır. Uçuşa uygunluk için ayrıntılı analiz, test ve onay gerekir.

## Tasarım değişirse

Girdiyi değiştir, yeniden hesapla ve belgeleri yeniden yaz. {{tool design.compare}} sayfası iki hesap arasında neyin değiştiğini ve nedenini açıklar. {{tool design.history}} sayfasında eski hesaplarını bulursun.
