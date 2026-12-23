# Gerçek dişli kutularıyla karşılaştırma

Bir hesap hatasız yapılmış olabilir ama gerçeği yine de yanlış anlatabilir. Uygulama bu yüzden verileri yayımlanmış gerçek dişli kutularıyla karşılaştırıldı. Bu bölüm karşılaştırmanın nasıl yapıldığını, nerede tuttuğunu ve nerede tutmadığını anlatır. Bütün satırlar {{tool design.validation}} sayfasındadır.

## Karşılaştırılan dişli kutuları

| Örnek | Gerçek düzen | Yayımlanan veri |
| --- | --- | --- |
| T56-A-1 | M1 | İki kademenin oranı ve dişlilerin düz olduğu (SAE 550075, PDF s. 2). Planet sayısı bir patentten alındı (US 2,936,655, PDF s. 3–4). Patent T56'nın adını vermez. |
| CT7-9B/-9C | M3 | Toplam oran (EASA TCDS IM.E.010, PDF s. 15), güç yolu sayısı (ASME 84-GT-257, PDF s. 6) ve kütlenin üst sınırı. Kademe oranları yayımlanmamıştır. |
| PT6A (1971) | M2 | İki kademenin diş sayıları, planet sayıları, modülleri, kavrama açıları ve diş genişlikleri (SAE 710433, Tablo 2, PDF s. 5). |

M0 ve M4 düzenleri için verisi yayımlanmış bir turboprop dişli kutusu bulunamadı. M4'ün tek kademesi, PT6 turboşaftının birinci kademesiyle ayrıca kontrol edildi. Bu yalnız bir kademenin karşılaştırmasıdır ve bir düzeni doğrulamaz.

## İki hesap

Her örnek iki kez hesaplanır:

- **Serbest hesap.** Düzen, pervane ekseni ve dönüş yönü serbest bırakılır. Gerçek düzen ilk iki sırada çıkarsa sonuç uygundur.
- **Düzeni sabit hesap.** Hesaba gerçek düzen ve gerçek kutunun planet sayısı verilir. Kademe oranları yayımlanandan en çok yüzde 10 farklı olmalıdır. Güç yolu sayısı ise birebir aynı olmalıdır.

Uygulama planet sayısını kendisi de seçebilir. O zaman en hafif tasarımı alır. Bu seçim gerçek kutudan farklıysa sonucu ikinci bir satırda durur. Bu satır düzenin yazısını değiştirmez.

“Yüzde 10” ve “ilk iki sıra” koşulları uygulamanın kendi kurallarıdır, bir belgeden gelmez.

Bir düzen en az bir gerçek örnekte iki hesaptan da uygun çıkarsa {{ui arch_label_validated}} yazısını alır. Çıkmayan ya da örneği olmayan düzenin yanında {{ui arch_label_experimental}} yazar. Bir sınırı varsayılandan gevşek alan örnek hiçbir düzeni doğrulamaz.

{{shot method_validation_page}}

## Sonuçlar

| Düzen | Yazı | Serbest hesap | Düzeni sabit hesap |
| --- | --- | --- | --- |
| M0 | {{ui arch_label_experimental}} | örnek yok | örnek yok |
| M1 | {{ui arch_label_validated}} | uygun (T56-A-1) | uygun (T56-A-1) |
| M2 | {{ui arch_label_experimental}} | uygun (PT6A), ama düzeni doğrulamaz | uygun (PT6A), ama düzeni doğrulamaz |
| M3 | {{ui arch_label_experimental}} | uygun (CT7-9) | uygun değil (CT7-9) |
| M4 | {{ui arch_label_experimental}} | örnek yok | örnek yok |

{{shot method_validation_rows}}

### T56-A-1 tuttu

| Büyüklük | Yayımlanan | Planet sayısı verilince | Uygulamanın kendi seçimi |
| --- | --: | --: | --: |
| Planet sayısı | 5 | {{value t56real.select.N}} (verildi) | {{value t56.select.N}} |
| Birinci kademenin oranı | 3,125 | {{value t56real.select.u_1}} | {{value t56.select.u_1}} |
| İkinci kademenin oranı | 4,0 | {{value t56real.select.i_2}} | {{value t56.select.i_2}} |
| Pervane milinin dış çapı | 125 mm | {{value t56real.layout.shafts.d_o,prop}} | {{value t56.layout.shafts.d_o,prop}} |
| Kütle | 254,9 kg | {{value t56real.mass}} | {{value t56.mass}} |

Yayımlanan mil çapı ve kütle T56-A-1'in kendisinin değildir. İkisi de aynı ailenin başka dişli kutularından gelir. Çap T56/501'indir (NASA TM-87014, PDF s. 19 ve 21). Kütle T56-A-14'ündür (NASA CR-168115, PDF s. 105). Bu iki satır yalnız bilgi verir, düzenin yazısını belirlemez.

Uygulama en hafif tasarımı arar ve 4 planet seçer. Gerçek kutunun planet sayısı verilince oranlar yayımlanana çok yaklaşır, ama tasarım ağırlaşır.

Bu sonucun üç zayıf yanı vardır:

- Serbest hesapta yalnız {{value t56.arch.select.n_ranked}} düzen tasarım verdi. İlk iki sıraya girmek bu yüzden bir şey göstermez.
- Gerçek planet sayısını uygulama bulmadı, biz verdik.
- Bu sayı T56'nın kendi belgesinden değil, bir patentten gelir.

### CT7-9'da kütle üst sınırın altında kaldı

Serbest hesapta gerçek düzen {{value ct7.arch.select.rank,M3}}. sırada çıkar. Düzeni sabit hesap ise uygun çıkamaz, çünkü karşılaştırılacak bir kademe oranı yayımlanmamıştır.

Bulunan M3 tasarımının hesaplanan kütlesi {{value ct7.arch.select.m_total,M3}} olur. Gerçek dişli kutusu en çok 170,5 kg gelir. Bu değerin içinde aksesuar bağlantıları ve ön taşıyıcı yapı da vardır (EASA TCDS IM.E.010, sayı 10, s. 10). Bu değer yalnız bir üst sınırdır. Hesaplanan kütlenin onun altında kalması kütleyi doğrulamaz.

### PT6A'da oranlar tuttu, ama bir varsayımla

PT6A'nın gerçek dişli kutusunda aynı eksende iki planet kademesi vardır. Uygulama da bu düzeni birinci sıraya koyar. Kademe oranlarının yayımlanandan farkı yüzde 7'nin altındadır. Planet sayıları aynıdır (3 ve 5).

Bu sonuç yine de düzeni doğrulamaz. Çünkü örnekte bir sınır gevşetilmiştir. Yağın kaymalı planet yatağından çıkış sıcaklığı için {{value pt6a.in.T_oil_out_C}} alınmıştır. Varsayılan sınır 100 °C'dir (ISO 7902-3:2026, Tablo 4). Bu sınırla birinci kademenin hiçbir yatağı bütün kontrollerden uygun çıkmaz.

Yeni sınır motorun verisi değildir, bir varsayımdır. Uçak yataklarının daha sıcak çalışmasına dayanır. NASA'nın bir planet yatağı deneyinde yağ yaklaşık 120 °C'de girdi. Yatakta en çok 30 °C ısındı (NTRS 20010033258, PDF s. 6). Ama tasarım çıksın diye gevşetilen bir sınırla doğrulama yapılmaz. İzin verilen basınç {{value pt6a.in.p_plain_MPa}} olarak kalmıştır.

Uygulama tasarımda profil kaydırma kullanmaz ve kavrama açısını 20° alır. PT6A'da bu açı birinci kademede 22,5°, ikinci kademede 25° olur (SAE 710433, Tablo 2, PDF s. 5).

### PT6 turboşaftının birinci kademesi tutmadı

M4'ün kademesi makaralı planet rulmanıyla kontrol edilir. Orana uyan diş sayısı seçeneklerinin hiçbiri uygun bir tasarım vermez. Çünkü planet rulmanının ömrü istenen ömürden çok kısadır.

### Sıcaklıklarda planet rulmanı tuttu, dişliler tutmadı

Sıcaklık hesabı, UH-60A helikopterinin ana dişli kutusunda ölçülen değerlerle karşılaştırıldı (NASA TP-2911). Uygulama en çok 15 K farka izin verir. Bu sınır uygulamanın kendi kuralıdır.

Tam torkta planet rulmanı 6 K soğuk çıktı, yani tuttu. Güneş dişli 16 K, halka dişli 24 K sıcak çıktı, yani ikisi tutmadı. Ayrıntısı {{tool calc.thermal}} bölümündedir.

### Dişlerde yenme hesabı sekiz dişlinin hepsinde tuttu

Yenme, yağ filmi yırtılınca dişlerin bir an birbirine kaynamasıdır. Uygulama aynı hesabı, sonu yayımlanmış sekiz dişliyle yaptı. Biri deneyde yenmeye uğradı. Yedisi saatlerce sağlam çalıştı.

- Yenmeye uğrayan dişli, yağın ortalama yenme sıcaklığının üstünde çıktı.
- Sağlam kalan yedi dişli bu sıcaklığın altında çıktı.

Eski yöntemin endeksi aynı dişlilerin yarısında yanlış cevap verir. Uygulama bu yüzden kararı ona bırakmaz. Dişlilerin listesi ve kaynakları {{tool design.validation}} sayfasındadır.

Bu sınamanın zayıf yanı, yenmeye uğrayan yalnız bir dişli olmasıdır. Dişlilerin çoğu da aynı boydaki küçük deney dişlileridir.

## Bu sonuçlar ne söyler?

- **Kademe oranları** bir gerçek dişli kutusuyla tuttu (M1). Bunun için planet sayısı hesaba verildi. PT6A'da da tuttu, ama yalnız gevşetilmiş bir sınırla (M2).
- **Planet sayısı** her zaman tutmaz. Uygulama PT6A'da gerçek sayıları kendisi buldu (3 ve 5). T56-A-1'de ise 5 yerine 4 planet seçti, çünkü böyle daha hafif olur.
- **Kütle** hiçbir örnekte doğrulanmadı. Bu üç dişli kutusunun kendi kütlesi için yayımlanmış bir değer bulunamadı. T56-A-1 örneğinde hesaplanan kütle, aynı aileden bir dişli kutusunun yayımlanan kütlesinden büyüktür.
- **Emniyet katsayıları ve ömürler** doğrulanmadı. Karşılaştırmada bu değerler için bir satır yoktur.
- **Dişli sıcaklıkları** doğrulanmadı. Uygulama bunları fazla sıcak bulur. Yenme kararı bu yüzden biraz sert olabilir.
- **Yüksek devirli planet kademelerinde** uygulama gerçek motorlardan daha temkinlidir.

Bu yüzden {{ui arch_label_validated}} yazısı “sonuç doğrudur” demek değildir. “Gerçek planet sayısı verilince bu düzenin kademe oranları bir gerçek örnekle tuttu” demektir.

## Hesabın kendisi nasıl kontrol edilir?

Doğrulama, sonucun gerçeğe uyup uymadığına bakar. Hesabın hatasız yapılıp yapılmadığı ise ayrı bir sorudur. Bunun için T700 örneği uygulamanın her sürümünde yeniden hesaplanır ve bilinen sonuçlarıyla karşılaştırılır. Diş sayısı seçeneklerinin sayısı {{value study.teeth.rules.n_gap}}, uygun tasarımların sayısı {{value study.designs}} ve kütle {{value study.mass}} çıkmalıdır.

İki diş hesabı sayfanın altında ayrıca kontrol edilir:

- **Mikro çukurlaşma** yayımlanmış iki örnekle karşılaştırılır. Hızlı dişlide sonuç aynıdır. Yavaş deney dişlisinde uygulama, filmi yayındakinden kalın bulur. Bu fark güvenli tarafta değildir.
- **Sert tabakanın altından kırılma** için yayımlanmış, sayıları tam bir örnek bulunamadı. Uygulama bu yüzden gerilmeleri ikinci bir yoldan da hesaplar ve iki sonucu yan yana yazar.

> Not: Dişli kutularının karşılaştırmaları kayıtlı sonuçlardır. Sıcaklıklar ve diş hesapları sayfa açılırken yeniden hesaplanır. Kendi tasarımın onlarla karşılaştırılmaz.
