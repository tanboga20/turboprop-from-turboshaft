# Gerçek dişli kutularıyla karşılaştırma

Bir hesap hatasız yapılmış olabilir ama gerçeği yine de yanlış anlatabilir. Uygulama bu yüzden verileri yayımlanmış gerçek dişli kutularıyla karşılaştırıldı. Bu bölüm karşılaştırmanın nasıl yapıldığını, nerede tuttuğunu ve nerede tutmadığını anlatır. Bütün satırlar {{tool design.validation}} sayfasındadır.

## Karşılaştırılan dişli kutuları

| Örnek | Gerçek düzen | Yayımlanan veri |
| --- | --- | --- |
| T56-A-1 | M1 | İki kademenin oranı ve dişlilerin düz olduğu (SAE 550075, PDF s. 2). Planet sayısı aynı aileden T56/501 kutusunundur (NASA TM-87014, PDF s. 19). |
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
| M2 | {{ui arch_label_experimental}} | uygun (PT6A), ama düzeni doğrulamaz | uygun değil (PT6A) |
| M3 | {{ui arch_label_experimental}} | uygun (CT7-9) | uygun değil (CT7-9) |
| M4 | {{ui arch_label_experimental}} | örnek yok | örnek yok |

{{shot method_validation_rows}}

### T56-A-1 tuttu

| Büyüklük | Yayımlanan | Uygulama (M1) |
| --- | --: | --: |
| Planet sayısı | 5 | {{value t56real.select.N}} |
| Birinci kademenin oranı | 3,125 | {{value t56real.select.u_1}} |
| İkinci kademenin oranı | 4,0 | {{value t56real.select.i_2}} |
| Pervane milinin dış çapı | 125 mm | {{value t56real.layout.shafts.d_o,prop}} |
| Kütle | 254,9 kg | {{value t56real.mass}} |
| Kütle, gerçek T56'nın mil düzeniyle | 254,9 kg | {{value t56real.real_shafts.mass}} |

Yayımlanan mil çapı ve kütle T56-A-1'in kendisinin değildir. İkisi de aynı ailenin başka dişli kutularından gelir. Çap T56/501'indir (NASA TM-87014, PDF s. 19 ve 21). Kütle T56-A-14'ündür (NASA CR-168115, PDF s. 105). Bu satırlar yalnız bilgi verir, düzenin yazısını belirlemez.

M1 düzeninde uygulama gerçek kutunun planet sayısını kendisi buldu. Sayıyı vermek bu yüzden sonucu değiştirmez.

Bu sonucun üç zayıf yanı vardır:

- Serbest hesapta {{value t56.arch.select.n_ranked}} düzen tasarım verdi. Gerçek düzen {{value t56.arch.select.rank,M1}}. sırada çıktı. Bu tek başına zayıf bir kanıttır.
- Birinci sıra bir rulmana bağlıdır. Arama M2 düzeninde daha hafif bir tasarım buldu, ama bu tasarım ısındığında dayanmıyor. Planet rulmanının ömrü o zaman {{value t56.reached.M2}} oluyor. İstenen ömür {{value t56.asked.M2}}. Daha uzun ömürlü bir rulmanla M2 birinci çıkabilirdi.
- Gerçek planet sayısı aynı aileden T56/501 kutusunun tablosundan gelir (NASA TM-87014, PDF s. 19). O kutunun ikinci kademe oranı 4,33'tür, T56-A-1'inki 4,0'dır.

### Gerçek T56'nın milleri başka yataklanır

Gerçek T56'nın pervane mili uygulamanınkinden başka türlü yataklanır (NASA TM-87014, PDF s. 21, Şekil 1). Üç fark vardır:

- Gerçek kutuda pervane mili ile planet taşıyıcı tek parçadır. Uygulama ikisini bir kaplinle bağlar.
- Gerçek kutuda milin arka yatağı planetlerin arkasındadır. Uygulama onu da öndeki buruna koyar.
- Gerçek kutunun burnu bu yüzden kısadır. İçinde yan yana iki rulman durur.

Uygulama kendi kutusunu bir de bu düzenle tartar. Dişliler, mil çapları ve öndeki rulmanlar aynı kalır:

| Değişen | Kütle |
| --- | --: |
| Burun {{value t56real.real_shafts.cut}} kısalır | {{value t56real.real_shafts.nose}} az |
| Kaplin ve çevresindeki gövde kalkar | {{value t56real.real_shafts.coupling}} az |
| Planetlerin arkasına yatak yeri gelir | {{value t56real.real_shafts.rear}} fazla |

Uygulamada iki yatağın arası {{value t56real.real_shafts.span_app}} olur. Gerçek düzende {{value t56real.real_shafts.span}} olurdu. Aralık büyüyünce yatakların yükü azalır.

Bu düzen yalnız karşılaştırma içindir. Uygulama onu tasarımda kullanmaz. Milin doğal frekansı da bu aralıkla hesaplanmadı.

Karşılaştırma bu düzenle de tam değildir. Yayımlanan kütle T56-A-14'ündür. O kutunun oranı 13,54'tür, T56-A-1'inki 12,5'tir. Pervaneye verdiği tork da daha büyüktür: 22,3 kNm yerine 34,9 kNm. Tork için bakılırsa uygulamanın kutusu, tablodaki farktan da ağırdır. Yayımlanan kütlenin hangi parçaları kapsadığı da belirtilmemiştir.

### CT7-9'da kütle üst sınırın altında kaldı

Serbest hesapta gerçek düzen {{value ct7.arch.select.rank,M3}}. sırada çıkar. Düzeni sabit hesap ise uygun çıkamaz, çünkü karşılaştırılacak bir kademe oranı yayımlanmamıştır.

Bulunan M3 tasarımının hesaplanan kütlesi {{value ct7.arch.select.m_total,M3}} olur. Gerçek dişli kutusu en çok 170,5 kg gelir. Bu değerin içinde aksesuar bağlantıları ve ön taşıyıcı yapı da vardır (EASA TCDS IM.E.010, sayı 10, s. 10). Bu değer yalnız bir üst sınırdır. Hesaplanan kütlenin onun altında kalması kütleyi doğrulamaz.

### PT6A'da planet sayıları tuttu, kademe oranları tutmadı

PT6A'nın gerçek dişli kutusunda aynı eksende iki planet kademesi vardır. Uygulama da bu düzeni birinci sıraya koyar. Planet sayıları aynıdır (3 ve 5). Toplam oran da hemen hemen aynıdır.

Kademe oranları ise yayımlanandan yüzde 11 ve yüzde 12 farklıdır. Kabul sınırı yüzde 10'dur. Uygulama toplam oranı iki kademeye en hafif tasarımı verecek biçimde böler. Bunun için geniş dişler seçer. Gerçek dişli kutusunun dişleri daha dardır: birinci kademede 29,7 mm, ikinci kademede 22,6 mm (SAE 710433, Tablo 2, PDF s. 5).

Oranlar tutsaydı da bu örnek düzeni doğrulamazdı. Çünkü örnekte bir sınır gevşetilmiştir. Yağın kaymalı planet yatağından çıkış sıcaklığı için {{value pt6a.in.T_oil_out_C}} alınmıştır. Varsayılan sınır 100 °C'dir (ISO 7902-3:2026, Tablo 4). Bu sınırla birinci kademenin hiçbir yatağı bütün kontrollerden uygun çıkmaz.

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

## ANSYS ile karşılaştırma

Uygulama gövdeyi kendi sonlu elemanlar çözücüsüyle hesaplar. Aynı gövdeler ANSYS 2023 R1 ile de çözüldü. ANSYS, sanayide yaygın bir sonlu elemanlar programıdır. Karşılaştırma iki ayrı soruya cevap verir: Çözücü doğru hesaplıyor mu? Hesaplanan model, çizilen gövdeye benziyor mu?

### Çözücü doğru hesaplıyor mu?

Sonlu elemanlar yöntemi gövdeyi küçük parçalara böler. Bu bölünmüş hâle ağ denir. İki program aynı ağı, aynı malzemeyi ve aynı limit yükü aldı. Doğru çalışıyorlarsa aynı sonucu vermeleri gerekir.

{{ansys same}}

Yer değiştirme, kuvvet, enerji ve eğim iki programda aynı çıktı. Kalan farkların mühendislikte hiçbir önemi yoktur.

Yalnız her motorun son satırında görünür bir fark vardır. Ağın bir noktasında birkaç eleman birleşir. Her eleman o nokta için biraz başka bir gerilme verir. İki program bu değerlerin ortalamasını başka yollarla alır. Burada uygulamanın bulduğu gerilme biraz daha büyüktür.

### Model çizilen gövdeye benziyor mu?

Uygulamanın modeli gövdenin sade hâlidir. Cıvata delikleri gibi ayrıntılar modelde yoktur. Bu yüzden M601E'nin ve T700'ün gövdesi CATIA'da çizildi ve ANSYS'te aynı yüklerle çözüldü.

{{ansys housing}}

Gövdede en çok kaburgalar zorlanır. Kaburganın ucunda keskin bir köşe vardır. Ağ inceldikçe oradaki gerilme durmadan büyür, yani belli bir değeri yoktur. Bu yüzden iki modelde de gerilme köşeden aynı uzaklıkta okundu. Bu uzaklık kaburganın kendi kalınlığıyla ölçülür.

{{ansys stress}}

Tablodaki “ters moment”, pervane momentinin öbür yöne döndürüldüğü yük durumudur. Çizilen gövdenin kaburgası iki satırda uygulamanınkinden biraz daha çok zorlandı. Uygulama bu yüzden kaburgada bulduğu gerilmeyi büyütür. Bu büyütme en büyük farkı örter.

Ön duvarda, kaburgalardan uzakta, uygulama gerilmeyi az bulur. Çizilen gövdenin oradaki gerilmesi de izin verilenin yarısından azdır.

Gövde yük altında şekil değiştirince rulman yuvaları biraz eğilir. Eğim, dişlerin birbirine düzgün oturmasını zorlaştırır.

{{ansys tilt}}

En büyük eğimler pervane milinin yuvalarındadır. Uygulama bu eğimleri biraz büyük bulur, yani güvenli tarafta kalır. Halka dişlinin yuvasında ve M601E'nin ara milinin orta yuvasında ise eğimi az bulur. Bu yuvaların eğimi pervane milininkinden çok daha küçüktür.

M601E'nin eğimleri ters momentle, T700'ünkiler momentin öbür yönüyle hesaplandı. T700'ün eğimleri ve ön duvarının gerilmesi önceki bir ağdan gelir. O ağda kaburgaların ucu biraz farklıydı.

### Neler karşılaştırılmadı?

- Yalnız iki motorun gövdesi çizilip çözüldü. Öbür motorlarda fark başka olabilir.
- T700'ün yalnız ön gövdesi çözüldü. Orta ve arka gövdesi karşılaştırılmadı.
- T700'ün çizilen gövdesinde köşeler yuvarlatılmamıştı.
- Dişlerin ve planet taşıyıcının sonlu elemanlar hesabı ANSYS ile karşılaştırılmadı.
- Bu bir deney değildir. İki program aynı yanlış varsayımı paylaşabilir. Gerçek bir gövdede ölçülmüş gerilme bulunamadı.

Uygulamanın CATIA'da çizdirdiği dişli kutusunun tamamı da ANSYS'te açılabilir. Bunun nasıl yapıldığını {{ref cad_export}} anlatır.

{{ansys assembly}}

## Bu sonuçlar ne söyler?

- **Kademe oranları** bir gerçek dişli kutusuyla tuttu (M1). PT6A'da kademe oranları tutmadı, yalnız planet sayıları tuttu (M2).
- **Planet sayısı** iki örnekte de tuttu. Uygulama PT6A'da 3 ve 5, T56-A-1'de 5 planeti kendisi buldu. CT7-9'un düzeninde (M3) planet yoktur.
- **Kütle** hiçbir örnekte doğrulanmadı. Bu üç dişli kutusunun kendi kütlesi için yayımlanmış bir değer bulunamadı. T56-A-1 örneğinde hesaplanan kütle, aynı aileden bir dişli kutusunun yayımlanan kütlesinden büyüktür.
- **Emniyet katsayıları ve ömürler** doğrulanmadı. Karşılaştırmada bu değerler için bir satır yoktur.
- **Dişli sıcaklıkları** doğrulanmadı. Uygulama bunları fazla sıcak bulur. Yenme kararı bu yüzden biraz sert olabilir.
- **Yüksek devirli planet kademelerinde** uygulama gerçek motorlardan daha temkinlidir.

Bu yüzden {{ui arch_label_validated}} yazısı “sonuç doğrudur” demek değildir. “Gerçek planet sayısı verilince bu düzenin kademe oranları bir gerçek örnekle tuttu” demektir.

## Hesabın kendisi nasıl kontrol edilir?

Doğrulama, sonucun gerçeğe uyup uymadığına bakar. Hesabın hatasız yapılıp yapılmadığı ise ayrı bir sorudur. Bunun için T700 örneği uygulamanın her sürümünde yeniden hesaplanır ve bilinen sonuçlarıyla karşılaştırılır. Bu hesapta diş genişliği oranı {{value fixed.in.face_width_ratio}} olarak verilir. Diş sayısı seçeneklerinin sayısı {{value fixed.teeth.rules.n_gap}}, uygun tasarımların sayısı {{value fixed.designs}} ve kütle {{value fixed.mass}} çıkmalıdır. Uygulama oranı kendisi arayınca daha hafif bir tasarım bulur: {{value study.mass}}.

İki diş hesabı sayfanın altında ayrıca kontrol edilir:

- **Mikro çukurlaşma** yayımlanmış iki örnekle karşılaştırılır. Hızlı dişlide sonuç aynıdır. Yavaş deney dişlisinde uygulama, filmi yayındakinden kalın bulur. Bu fark güvenli tarafta değildir.
- **Sert tabakanın altından kırılma** için yayımlanmış, sayıları tam bir örnek bulunamadı. Uygulama bu yüzden gerilmeleri ikinci bir yoldan da hesaplar ve iki sonucu yan yana yazar.

> Not: Dişli kutularının karşılaştırmaları kayıtlı sonuçlardır. Sıcaklıklar ve diş hesapları sayfa açılırken yeniden hesaplanır. Kendi tasarımın onlarla karşılaştırılmaz.
