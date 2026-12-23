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
- **Düzeni sabit hesap.** Yalnız gerçek düzen hesaplanır. Kademe oranları yayımlanandan en çok yüzde 10 farklı olmalıdır. Planet ve güç yolu sayıları ise birebir aynı olmalıdır.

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

| Büyüklük | Yayımlanan | Uygulama |
| --- | --: | --: |
| Birinci kademenin oranı | 3,125 | {{value t56.select.u_1}} |
| İkinci kademenin oranı | 4,0 | {{value t56.select.i_2}} |
| Planet sayısı | 5 | {{value t56.select.N}} |

Bu sonucun iki zayıf yanı vardır. Serbest hesapta yalnız {{value t56.arch.select.n_ranked}} düzen tasarım verdi. İlk iki sıraya girmek bu yüzden bir şey göstermez. Planet sayısı da T56'nın kendi belgesinden değil, bir patentten gelir.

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

## Bu sonuçlar ne söyler?

- **Kademe oranları ve planet sayısı** bir gerçek dişli kutusuyla tuttu (M1). PT6A'da da tuttu, ama yalnız gevşetilmiş bir sınırla (M2).
- **Kütle** hiçbir örnekte doğrulanmadı. Bu üç dişli kutusunun kendi kütlesi için yayımlanmış bir değer bulunamadı. T56-A-1 örneğinde hesaplanan kütle, aynı aileden bir dişli kutusunun yayımlanan kütlesinden büyüktür.
- **Emniyet katsayıları ve ömürler** doğrulanmadı. Karşılaştırmada bu değerler için bir satır yoktur.
- **Yüksek devirli planet kademelerinde** uygulama gerçek motorlardan daha temkinlidir.

Bu yüzden {{ui arch_label_validated}} yazısı “sonuç doğrudur” demek değildir. “Bu düzenin kademe oranları ve planet sayısı bir gerçek örnekle karşılaştırıldı ve tuttu” demektir.

## Hesabın kendisi nasıl kontrol edilir?

Doğrulama, sonucun gerçeğe uyup uymadığına bakar. Hesabın hatasız yapılıp yapılmadığı ise ayrı bir sorudur. Bunun için T700 örneği uygulamanın her sürümünde yeniden hesaplanır ve bilinen sonuçlarıyla karşılaştırılır. Diş sayısı seçeneklerinin sayısı {{value study.teeth.rules.n_gap}}, uygun tasarımların sayısı {{value study.designs}} ve kütle {{value study.mass}} çıkmalıdır.

> Not: Sayfadaki karşılaştırmalar kayıtlı sonuçlardır. Kendi tasarımın onlarla karşılaştırılmaz.
