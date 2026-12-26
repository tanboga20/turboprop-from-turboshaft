# {{tool design.arch}}

## Ne işe yarar

Bir turboprop dişli kutusu beş farklı düzende kurulabilir. Bu sayfa beşini de tek bir tabloda gösterir. Motora uyanları hafiften ağıra sıralar, uymayanların nedenini yazar.

Böylece “neden bu düzen?” sorusunun yanıtı elinde olur. Seçilmeyen düzenlerin ne kadar geride kaldığını da görürsün.

## Ne zaman kullanılır

- Pervanenin yeri ve dönüş yönü henüz kesin değilse kullan. Düzen seçimi en çok o zaman açıktır.
- Seçilen düzen beklediğin değilse kullan.
- Hiç tasarım bulunamadıysa kullan. Her düzenin nerede takıldığını buradan okursun.

Düzenlerin nasıl çalıştığını {{ref method_screening}} bölümü, sıralama kuralını {{ref method_selection}} bölümü anlatır.

## Girdiler

Bu sayfada değer girmezsin. Tabloyu {{tool design.engine}} sayfasındaki üç girdi belirler:

- **{{param architecture}}.** {{ui choice_architecture_auto}} seçiliyse uyan bütün düzenler hesaplanır. Tek bir düzen seçtiysen ötekiler elenir.
- **{{param axis_layout}}.** Pervane mili motorla aynı eksende mi, kaçık mı? Motorun uçaktaki yerleşimi belirler.
- **{{param prop_rotation}}.** Pervane motorla aynı yönde mi, ters yönde mi döner? Pervane seçilmişse onun belgesinde yazar.

## Adım adım

1. İlk hesabında bu üç girdiyi serbest bırak. Tabloda karşılaştıracak satır ancak o zaman olur.
2. Hesapla ve bu sayfayı aç. {{ui ui_arch_col_status}} sütununda {{ui arch_status_ranked}} yazan satırları bul.
3. {{ui ui_arch_col_dm}} sütununu oku. Bu, en hafif tasarıma göre fazladan kaç kilogram taşıyacağındır.
4. Farkı küçük olan satırlarda {{ui ui_arch_col_eta}} ve {{ui ui_arch_col_label}} sütunlarını karşılaştır.
5. Bir satıra tıkla. O düzenin durumu ve nedeni tablonun altında tam olarak yazar.
6. Kararını verince {{param architecture}} alanında o düzeni seç ve yeniden hesapla. Bundan sonraki hesaplar daha kısa sürer.

{{shot design_arch_page}}

## Sonucu okumak

Tablonun sütunları şunları anlatır:

| Sütun | Neye yarar? |
| --- | --- |
| {{ui ui_arch_col_code}} ve {{ui ui_arch_col_name}} | Düzenin kısa ve uzun adı. |
| {{ui ui_arch_col_axis}} ve {{ui ui_arch_col_rotation}} | Uçağa uyup uymadığını gösterir. |
| {{ui ui_arch_col_status}} | Tasarım bulunup bulunmadığını yazar. |
| {{ui ui_arch_col_rank}} | Seçim kuralına göre yeri. Birinci sıradaki düzen seçilir. |
| {{ui ui_arch_col_mass}} | O düzendeki tasarımın, çalışırken ulaştığı sıcaklıklarla hesaplanan kütlesi. |
| {{ui ui_arch_col_reason}} | Uymama ya da tasarım bulunamama nedeni. |

**Kütleler birbirine yakınsa** ilk sıraya hemen güvenme. Kütle hesabı bir ön tasarım için yapılır ve yaklaşıktır. Uygulama belli bir farkın altındaki tasarımları eşit hafif sayar ve bu farkı sayfada yazar. Böyle bir durumda parça sayısı, verim ve uçaktaki yer daha doğru bir karar verdirir.

**{{ui near_title}}** tablosu bu kararı kolaylaştırır. En hafif tasarımdan en çok %3 ağır olan tasarımlar yan yana durur, düzenleri aynı ya da farklı olabilir. Tabloya uygulamanın aramada çizip tarttığı ve ısındığında da bütün koşulları sağlayan tasarımlar girer. Kaç tasarımın hangi koşulu sağlamadığı tablonun altında yazar. Her satırda tasarımın kütlesi, verimi, en kısa rulman ömrü, parça sayısı ve yük payı yazar. Kütle hesabının kendisi %3 kadar kesin değildir, bu yüzden aralarındaki kütle farkına bakıp seçim yapma. Satırdaki {{ui near_choose}} düğmesi o tasarımı hesaplar ve bütün sayfalarda gösterir.

**{{ui arch_status_failed}}** yazan bir düzen motora uyar, ama bir koşulu sağlayamaz. Nedeninde adı geçen koşul çoğu zaman bir girdiye bağlıdır. O girdiyi değiştirebiliyorsan düzeni yeniden dene.

Bazı düzenlere bu yazı ancak hesabın sonunda gelir. Arama o düzende bir tasarım bulur, ama tasarım ısınınca dayanmaz. Örneğin bir rulmanın ömrü o zaman kısa kalabilir. Neden sütunu o tasarımın kütlesini ve neye dayanmadığını yazar.

**{{ui arch_status_screened}}** yazan bir düzende böyle bir umut yoktur. Oranı, ekseni ya da dönüş yönü tutmaz.

**{{ui ui_arch_col_label}}** sütununda {{ui arch_label_experimental}} yazan bir düzeni seçersen sonucunu başka bir yolla da kontrol et. Yazının anlamı {{tool design.validation}} sayfasındadır.

## Örnek

CT7-9 örneğini üç girdisi de serbestken hesaplayalım. Uygulama {{value ct7.arch.select.n_ranked}} düzende tasarım bulur. Bu motorun gerçek dişli kutusu M3 düzenindedir ve tabloda {{value ct7.arch.select.rank,M3}}. sıradadır.

M1 düzeni {{value ct7.arch.select.m_total,M1}}, M3 düzeni {{value ct7.arch.select.m_total,M3}} çıkar. Bir üretici kütleden başka şeylere de bakar. Bakım kolaylığı, eldeki deneyim ve kaportanın içindeki yer bunlardandır. Tablo sana seçenekleri verir, kararı sen verirsin.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Yalnız bir satırda kütle var | Tek bir düzen seçilidir ya da ötekiler motora uymaz. | {{param architecture}} alanını {{ui choice_architecture_auto}} yap. |
| Bütün satırlar elenmiş | Eksen ve dönüş yönü birlikte hiçbir düzene uymaz ya da oran çok büyüktür. | Eksen için {{ui choice_axis_layout_any}} seç ve devirleri kontrol et. |
| {{ui arch_status_not_run}} | Hesap beklenmeyen bir hatayla durdu. | Yeniden hesapla. |
| Tablo boş | Henüz bir hesap yoktur. | {{tool design.engine}} sayfasında hesapla. |

- Uygulama bu beş düzenin dışına çıkmaz. Pervaneleri iki yöne dönen kutular ve üç kademeli kutular listede yoktur.
- Bir hedefle arama yaptıysan öteki düzenlerin satırları ayrıca aranmamış olabilir. Karşılaştırmayı {{tool design.goals}} sayfasında yap.
