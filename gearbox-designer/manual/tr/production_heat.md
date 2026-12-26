# {{tool production.heat}}

## Ne işe yarar

Bir dişin yüzeyi sert, içi tok olmalıdır. Sert yüzey aşınmaz, tok iç kısım kırılmaz. Bunu parçayı fırında özel bir gazla ısıtmak sağlar ve buna ısıl işlem denir.

Bu sayfa sert tabakanın ne kadar derin olması gerektiğini hesaplar. Bu kalınlığa sertleşme derinliği denir. Uygulama iki yöntemi karşılaştırır:

- **Sementasyon:** Yüzeye karbon verilir ve parça hızla soğutulur. Tabaka kalın olur ama diş biraz çarpılır ve sonra taşlanır.
- **Nitrürleme:** Yüzeye daha düşük sıcaklıkta azot verilir. Tabaka ince kalır ama diş biçimini korur.

## Ne zaman kullanılır

Dişlinin modülü ve temas basıncı belli olunca kullan. Teknik resme derinlik yazmadan önce de bu hesabı yap. Atölyenin önerdiği bir derinliği kontrol etmek için de uygundur.

## Girdiler

{{inputs production.heat}}

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesi tasarımdaki her diş çiftinin iki dişlisini de listeler. Temas basıncı olarak sürekli tork ile sınır torkun büyüğü gelir. Tasarımın yoksa bu değerleri {{tool calc.gearpair}} sayfasından alıp kendin yaz.

### Derinlik alanlarını boş bırakmak

{{ui heat_in_dlo_mm}} ve {{ui heat_in_dhi_mm}} alanlarını boş bırakırsan uygulama uygun değerleri seçer. Elinde bir teknik resim varsa oradaki iki sınırı yaz. Uygulama o zaman resmi kontrol eder.

## Adım adım

1. {{ui page_from_design}} düğmesine bas ve bir dişli seç. Ya da değerleri kendin yaz.
2. {{ui heat_in_process}} listesinden (1) yöntemi seç.
3. {{ui page_compute}} düğmesine (2) bas.
4. Ana sonucu (3) ve altındaki özet cümleyi oku.
5. Teknik resme taşlamadan sonraki derinliği yaz.
6. Atölyeye fırından çıkan derinliği ver. Taşlama tabakayı incelttiği için bu değer daha büyüktür.

{{shot production_heat_page}}

## Sonucu okumak

{{results production.heat}}

### Derinliği ne belirler?

Çelik en çok yüzeyde değil, yüzeyin biraz altında zorlanır. Sert tabaka bu yerden daha derine inmelidir. {{ui heat_in_k_need}} bunun için kullanılır.

Tabaka çok kalın da olamaz. Diş ucu incedir ve iki yandan sertleşir. İki tabaka ortada birleşirse uç cam gibi kırılgan olur.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui heat_check_depth_low}} | Derinliğin alt sınırını büyüt ya da alanı boş bırak. |
| {{ui heat_check_depth_high}} | Derinliğin üst sınırını küçült ya da alanı boş bırak. |
| {{ui heat_check_depth_load}} | Sementasyonu seç ya da daha büyük bir dişliyle temas basıncını azalt. |
| {{ui heat_check_tip_through}} | Diş ucunu kalınlaştır. Bunun için diş ucu çapını ya da profil kaydırmayı azalt. |
| {{ui heat_check_surface_hardness}} | Daha düşük bir menevişleme sıcaklığı seç. Menevişleme, sertleşen çeliği tokluk için yeniden biraz ısıtmaktır. |
| {{ui heat_check_core_hardness}} | {{tool production.materials}} sayfasında daha alaşımlı bir çelik ara. |

### Formüller

{{panel production.heat formulas}}

## Örnek

Bir dişlinin teknik resminde sertleşme derinliği yazıyor. Bu derinlik dişin yüküne yeter mi?

{{given drawing}}

{{results production.heat drawing headline}}

{{results production.heat drawing checks}}

Yük en az {{value drawing.row.need}} derinlik ister. Resimdeki alt sınır bundan küçükse sert tabakanın altındaki yumuşak çelik ezilir. Yüzeyden parçalar kopmaya başlar.

Şimdi iki derinlik alanını boş bırakalım ve seçimi uygulamaya verelim.

{{given open}}

{{results production.heat open headline}}

{{results production.heat open rows}}

Uygulama teknik resim için {{value open.row.depth_lo}} ile {{value open.row.depth_hi}} arasını önerir. Fırından çıkan tabaka ise {{value open.row.before_lo}} ile {{value open.row.before_hi}} arasında olmalıdır. Aradaki fark taşlamada gider.

## Sınırlar ve sık sorunlar

{{coverage production.heat}}

{{panel production.heat scope}}

### Sık sorulanlar

- **Hangi yöntemi seçmeliyim?** Yük büyükse sementasyonu seç. Parça ince duvarlıysa ya da taşlanamıyorsa nitrürlemeyi dene, çünkü parça daha az çarpılır.
- **Fırın süresi atölyeninkiyle aynı değil, neden?** Hesap yalnız karbonun çeliğe yayıldığı süreyi verir. Atölye son değeri bir deneme parçasıyla bulur.
- **Tabakanın derinliği nereye kadar ölçülür?** Sementasyonda sertliğin 550 HV’ye düştüğü yere kadar ölçülür. Nitrürlemede sertliğin içtekinden 50 HV yüksek olduğu yere kadar ölçülür.
- **Bu sayfadaki derinlik üretim planına geçer mi?** Geçmez. Plan kendi derinliğini parçanın malzemesinden ve ölçülerinden bulur. İki değeri karşılaştır ve farkın nedenine bak.
