# {{tool design.result}}

## Ne işe yarar

Hesap bitince ilk bakacağın sayfa budur. Seçilen tasarımı özetler: hangi düzen, kaç diş, hangi modül, ne kadar kütle. Altında uygulamanın seni uyardığı noktalar ve hesaplamadığı konular durur.

Bir tasarım bulunamadıysa da buraya bakarsın. Sayfa o zaman nedeni ve hangi girdiyi ne kadar değiştirmen gerektiğini yazar.

## Ne zaman kullanılır

- Her hesaptan sonra kullan. Kütleyi tek başına okuyup geçme, uyarıları da oku.
- Tasarım bulunamadıysa kullan.
- Birine tasarımı iki dakikada anlatman gerektiğinde kullan.

## Girdiler

Bu sayfada değer girmezsin. Ama buradaki düğmeler seni doğru sayfaya götürür:

| Düğme | Nereye götürür? |
| --- | --- |
| {{ui goalpage_open_goals}} | Kütle dışında bir hedefle bulunan tasarımlara. |
| {{ui goalpage_open_audit}} | Bütün koşulların listesine. |
| {{ui comparepage_line_button}} | Bir önceki hesapla farkın nedenine. |
| Bir uyarının kendisi | {{tool design.engine}} sayfasındaki ilgili alana. |

## Adım adım

1. En üstte tasarımın hangi hedefle arandığına ve kontrolün durumuna bak. {{ui auditpage_state_none}} yazıyorsa yalnız dişler, miller ve rulmanlar boyutlandırılmıştır.
2. Karttan düzeni, diş sayılarını ve kütleyi oku. Düzenin yanında {{ui arch_label_experimental}} yazıyorsa o düzen gerçek bir dişli kutusuyla doğrulanmamıştır. Ayrıntısı {{tool design.validation}} sayfasındadır.
3. Kartın üstünde bir önceki hesaba göre kütle farkı yazar. Farkı beklemiyorsan yanındaki {{ui comparepage_line_button}} düğmesine bas.
4. Tablodan öteki seçeneklere bak. Yeşil satır, seçilen tasarımdır.
5. {{ui design_result_warnings}} başlığına in ve her kartı oku. Karta tıklarsan ilgili alan açılır.
6. {{ui design_result_coverage}} başlığının altındaki tabloyu oku. Hesaplanmayan konuları not et, çünkü onları başka bir yolla kontrol edeceksin.

{{shot design_result_page}}

## Sonucu okumak

**Kart.** Köşesinde sonucun güncel olup olmadığı yazar. {{ui ui_badge_stale}} yazıyorsa hesaptan sonra bir girdi değişmiştir ve sayılar artık girdilerine ait değildir.

**Kütle.** Ön tasarımın kütlesi yaklaşıktır. İki tasarımı karşılaştırmak için güvenilirdir, bir uçağın ağırlık listesi için tek başına yetmez. Nasıl hesaplandığını {{ref method_mass}} bölümü anlatır.

**Tablo.** Planetli bir düzende her satır bir planet sayısıdır. Uygulama her sayı için en iyi tasarımı ayrı bulur. Az planet az parça demektir. Çok planet yükü böler ama yan yana sığmayabilir. Bir satırda tasarım yoksa nedeni satırın sonunda yazar.

| Sütun | Ne yazar? |
| --- | --- |
| {{ui ui_col_group}} | Satırın planet sayısı. |
| {{ui ui_col_teeth}} | Her dişlinin kaç dişi olduğu. |
| {{ui ui_col_modules}} | Dişlerin büyüklüğü, her kademe için ayrı. |
| {{ui ui_col_i}} | Motor devrinin pervane devrine oranı. |
| {{ui ui_col_mass}} | O satırdaki en iyi tasarımın kütlesi. |
| {{ui ui_col_state}} | Seçilen satır ya da öteki satırların elenme nedeni. |

**Uyarılar.** Uyarıların iki türü vardır. Bazıları bir varsayımın ya da eksik bir verinin sonucu etkilediğini söyler. Bazıları ise çözmen gereken bir tasarım riskini gösterir. Örneğin yükü taşıyan bir katalog rulmanı yoksa o rulmanı bulman ya da yaptırman gerekir. Varsayımlar ve eksik veriler için üç yanıtın vardır:

- Eksik değeri bulup girersin.
- İlgili hesap sayfasında konuyu ayrıntılı incelersin.
- Neden kabul ettiğini raporuna yazarsın.

### Tasarım bulunamadıysa

Kart kırmızı olur ve nedeni yazar. Altında ne yapman gerektiği durur: girdinin şimdiki değeri ve olması gereken değeri. Şu sırayı izle:

1. Önerilen değişikliklerden gerçeğe en uygun olanı seç. Motorun gücünü ya da devrini tasarım çıksın diye değiştirme, onlar motorun verisidir.
2. {{param architecture}} alanında tek bir düzen seçiliyse onu serbest bırak.
3. Yeniden hesapla ve nedenin değişip değişmediğine bak. Neden başka bir koşula geçtiyse ilerliyorsundur.

## Örnek

T700 örneğinde uygulama {{value study.designs}} uygun tasarım bulur ve {{value study.mass}} kütleli olanı seçer. Birinci kademesinin modülü {{value study.stage1.m_n}}, ikinci kademesininki {{value study.stage2.m}} olur.

İkinci kademenin dişleri daha büyük bir yük taşır, çünkü birinci kademe torku büyütür. Uygulama yükü planetlere bölerek dişleri küçük tutar. Tablodaki satırları karşılaştırınca planet sayısının kütleyi nasıl değiştirdiğini görürsün.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Kartta {{ui ui_badge_stale}} yazıyor | Hesaptan sonra bir girdi değişti. | Yeniden hesapla. |
| {{ui ui_card_start_title}} | Girdilerde eksik ya da çelişen bir değer vardır. | Kartta adı geçen alanları düzelt. |
| {{ui ui_card_error_title}} | Uygulamada bir hata oluştu. Girdilerin yanlış değildir. | Yeniden hesapla. Sürerse {{ref app_messages}} bölümündeki yolu izle. |
| Tabloda tek satır var | Seçilen düzende planet kademesi yoktur. | Düzenleri {{tool design.arch}} sayfasında karşılaştır. |

- Bu sayfadaki tasarım bir ön tasarımdır. {{tool design.audit}} sayfasındaki kontrol bitmeden ona son sonuç gözüyle bakma.
- Her sayının formülünü {{tool design.trace}} sayfasında bulursun.
