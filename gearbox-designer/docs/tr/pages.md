[Belgeler](../README.md) · [English](../en/pages.md) · **Türkçe**

# Sayfaların listesi

Uygulamada <!-- sayi:pages -->67<!-- /sayi --> sayfa vardır. Hepsi soldaki menüdedir. Ctrl+K ile bir sayfayı adıyla ararsın.

## Tasarım

- **Motor ve görev:** Kendi motorunu, pervaneni, uçuş görevini ve sınırlarını girersin. Bir örnekle de başlayabilirsin: kütüphanede <!-- sayi:engines -->6<!-- /sayi --> örnek motor ve <!-- sayi:propellers -->22<!-- /sayi --> pervane vardır. Her değerin yanında kaynağı yazar.
- **Düzen karşılaştırma:** Uygulama beş dişli düzenini dener ve uyanları hafiften ağıra sıralar. Uymayanların nedenini de yazar.
- **Hedefler:** Uygulama en hafif tasarım yerine başka bir hedefe göre de arar. Hedef verim, ömür, boyut, maliyet, dayanım ya da sessizlik olabilir.
- **Tasarım sonucu ve Hesap adımları:** Seçilen tasarımı ve ona götüren bütün hesabı görürsün. Her adımda formül, girdiler, sonuç ve kaynak vardır.
- **Malzemeler:** Her parçanın malzemesi, neden seçildiği ve yerine ne konabileceği yazar.
- **Aksesuarlar ve Aksesuar dişli kutusu:** Pompalar ve jeneratör gibi yardımcı makineleri seçersin. Uygulama onları çeviren ikinci dişli kutusunu boyutlandırır.
- **Tam denetim:** Tasarımı havacılıkta aranan <!-- sayi:conditions -->100<!-- /sayi --> koşulla karşılaştırır. Hangisi sağlanıyor, hangisi sağlanmıyor ve neden, tek sayfada okursun.
- **Parçaların durumu:** Her parça için hangi adımın bittiğini ve bir değişiklikten sonra neyi yeniden doğrulayacağını tek tabloda görürsün.
- **Neden değişti?:** İki hesabı yan yana koyar ve farkı adım adım anlatır.
- **3B görünüm ve hareket, Duyarlılık, Geçmiş, Doğrulama, FEA sonuçları:** Tasarımı döndürür, girdilerin etkisini ölçer ve sonucu gerçek dişli kutularıyla karşılaştırırsın.

![3B görünüm ve hareket: çevirebildiğin dişli kutusu](../screenshots/tr/2_view_3d.png)

## Hesaplar

Bir tasarım olmadan da kullanabileceğin <!-- sayi:calculators -->17<!-- /sayi --> hesap sayfası vardır:

- Dişliler: dişli çifti (ISO 6336), planet kademesi, yağ filmi ve yenme, gürültü.
- Pervane: pal hesabı, itki, verim ve göbeğe gelen yük.
- Yataklar ve miller: rulman ömrü (ISO 281), kaymalı yatak (ISO 7902), mil, mil–göbek bağlantıları, cıvatalı bağlantı.
- Isı ve yağ: verim ve ısı, yağlama sistemi, sıcaklık ve genleşme, arıza ve aşırı yük (Özel durumlar).
- Ölçüler: ISO geçmeleri (ISO 286), geometrik toleranslar, tolerans yığılması.

## İleri analiz

Diş dibi, planet taşıyıcı ve gövde sonlu elemanlar yöntemiyle (FEA) hesaplanır. Bu yöntem parçayı küçük elemanlara böler ve her birinin gerilmesini bulur. İki sayfa daha vardır: gövdenin ısınınca nasıl şekil değiştirdiği ve güç hattının burulma titreşimi.

## CAD ve montaj

- Gövdenin duvarları en az kütle için boyutlandırılır.
- Parçalar ve montaj CATIA V5'te kurulur. CATIA yoksa onları kuran betikler yazılır.
- Teknik resimler, parça listesi ve montaj sırası hazırlanır.
- Modeller STEP, IGES, STL ve DXF dosyası olarak yazılır.
- Pervane palının etrafındaki akışı Ansys Fluent'te çözen hazır bir klasör yazılır.

## Üretim ve bakım

Üretim rotası, ısıl işlem, imalat uygunluğu, muayene planı, maliyet, çubuk kesim planı, üretim föyü ve bakım planı vardır.

## Raporlar

Rapor HTML ve PDF olarak, bütün sonuçlar tek bir Excel dosyası olarak kaydedilir. Uygulama tasarımı yeniden hesaplayan bir MATLAB betiği de yazar. **Üretim paketi oluştur** sayfası bütün bu dosyaları tek klasörde toplar.

## Sözlük ve kılavuz

Sözlük <!-- sayi:glossary -->1.330<!-- /sayi --> terimi, kısaltmayı ve sembolü açıklar. Kullanım kılavuzu <!-- sayi:chapters -->91<!-- /sayi --> bölümdür ve her sayfayı tek tek anlatır. PDF dosyaları indirme sayfasındadır.
