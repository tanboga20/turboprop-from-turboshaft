# {{tool calc.bearing}}

## Ne işe yarar

Bu sayfa bir milin rulmanı için iki iş yapar. {{ui choice_brg_mode_select}} seçiliyken katalogdaki bütün rulmanları dener ve uygun olanların en hafifini bulur. Hiçbiri devre ya da yüke yetmezse sipariş üzerine yapılan havacılık rulmanlarına bakar. {{ui choice_brg_mode_check}} seçiliyken elindeki bir rulmanın ömrünü ve statik emniyetini hesaplar.

Bir rulman üç nedenle yetersiz kalabilir. Uygulama üçünü ayrı ayrı kontrol eder:

- **Yorulma:** Bileziklerin ve bilyaların yüzeyi milyonlarca dönüşten sonra pul pul dökülür. Bunun ölçüsü rulmanın ömrüdür.
- **Ezilme:** Kısa süren büyük bir yük bilyaların yolunda kalıcı iz bırakır. Bunun ölçüsü statik emniyet katsayısıdır.
- **Devir:** Rulman ısınır, kafesi ve yağı bu devre yetişemez. Standart rulmanda sınır devre, havacılık rulmanında DN değerine bakılır. DN değeri, delik çapı ile devrin çarpımıdır.

## Ne zaman kullanılır

- Milin çapı ve rulmanlara gelen yükler belli olunca kullan. Yükler {{tool calc.gearpair}} sayfasındaki diş kuvvetlerinden ve milin yerleşiminden bulunur.
- Tasarımın ana rulmanları için gerçek bir rulman ararken kullan. Tasarım hesabı bir rulman adı vermez, yalnız gereken yük sayısını verir.
- Milin çapına karar vermeden önce kullan. Uygulama o çapta uygun bir rulman olup olmadığını hemen gösterir.

Planetin içindeki rulman bu sayfada değildir. Onu {{tool calc.planetary}} sayfası hesaplar.

## Girdiler

{{inputs calc.bearing}}

Uygulama rulmanı katalogdan seçerken yük sayıları, dış çap ve sınır devir de katalogdan gelir. Bu alanları yalnız kendi rulmanını kontrol ederken doldurursun.

### Hangi türü seçmeli?

| Tür | Ne taşır? | Dişli kutusundaki yeri |
| --- | --- | --- |
| {{ui choice_brg_type_deep_groove}} | Radyal yükü ve biraz eksenel yükü taşır. | Az yüklü millerde ve aksesuar millerinde kullanılır. |
| {{ui choice_brg_type_cyl_roller}} | Yalnız radyal yük taşır. Aynı ölçüdeki bilyalı rulmandan daha çok taşır. | Dişli ve pervane millerinin iki ucunda kullanılır. |
| {{ui choice_brg_type_angular_40}} | Tek yönde büyük bir eksenel yük taşır. | Genellikle çift olarak kullanılır. |
| {{ui choice_brg_type_four_point}} | İki yönde eksenel yük taşır. | Helisel dişlinin ya da pervanenin eksenel kuvvetini alır. |

Helisel dişli taşıyan bir milde sık kullanılan düzen iki silindirik makaralı ve bir dört noktalı rulmandır. Makaralı rulmanlar radyal yükü taşır. Dört noktalı rulman yalnız eksenel yükü taşır. Bunun için yuvasında çepeçevre 1 mm boşluk bırakılır (SKF 1-2 mm önerir). Uygulamanın tasarladığı miller de bu düzendedir.

Yükün yönü seçtiğin türe uymuyorsa uygulama o türden rulman seçmez. Hangi türün uyduğunu yazar. Silindirik makaralı rulman eksenel yük taşımaz. Dört noktalı rulmanda eksenel yük, radyal yükün en az 1,27 katı olmalıdır.

### Yükler nereden bulunur?

Dişli iki rulmanın tam ortasındaysa her rulman yükün yarısını taşır. Buradaki yük, teğetsel ve radyal kuvvetin bileşkesidir. Dişli bir rulmana yakınsa o rulman daha çok yük taşır. Payı, dişlinin diğer rulmana uzaklığının rulmanlar arası mesafeye oranıdır. Eksenel kuvvet de mili eğer ve makaralı rulmanların yükünü biraz değiştirir. Ön hesapta bu etki çoğu zaman ihmal edilir.

{{ui bearing_in_load_spectrum}} tablosuna görevin bölümlerini yaz. Tek bir yük varsa tek satır yeter, süre payı o zaman yüzde yüzdür. Statik yükler ayrıdır. En zorlu andaki yükü {{ui bearing_in_Fr0_N}} ve {{ui bearing_in_Fa0_N}} alanlarına gir.

### Tasarımdan gelen değerler

Listede tasarımın ana rulmanları vardır. Bir rulman seçince milin çapı, yükler, devir, gereken ömür ve sınırlar dolar. Tasarım hesabı her rulman için yalnız gereken yük sayısını bulur. O yere uyan gerçek rulmanı burada ararsın. Tasarım, rulman için ne kadar yer olduğunu bildirmez. {{ui bearing_in_Dmax_mm}} ve {{ui bearing_in_Bmax_mm}} alanlarını sen doldur.

## Adım adım

1. {{ui bearing_in_brg_mode}} listesinden katalog seçimini, {{ui bearing_in_brg_type}} listesinden rulmanın türünü seç.
2. Milin çapını {{ui bearing_in_d_mm}} alanına, devri {{ui bearing_in_n_rpm}} alanına gir. Yükleri tabloya yaz.
3. Gereken ömrü ve en küçük statik emniyeti kontrol et. Yer darsa en büyük dış çapı ve genişliği de gir.
4. {{ui page_compute}} düğmesine bas. Ana sonuçta rulmanın adı ve ömrü yazar. Sipariş gerekiyorsa uyarı, üreticiden ne isteyeceğini söyler.
5. Çizimde rulmanları karşılaştır. Yatay eksen kütleyi, düşey eksen ömrü gösterir.
6. Sonuç tablosunun altında denenen rulmanlar sıralanır. Uymayan her rulmanın yanında nedeni yazar. En hafif rulman bir sınıra çok yakınsa sonrakine de bak.
7. Rulmanı seçince milin ve yuvanın toleransı için {{tool calc.fits}} sayfasına geç.

{{shot calc_bearing_page}}

## Sonucu okumak

{{results calc.bearing}}

### Hangi rulman gerekir?

Katalogdaki sınır devir, olağan yağlamayla çalışan standart rulman içindir. Havacılık rulmanında yağ bir memeden püskürtülür ve kafes metalden işlenir. Böyle bir rulmanın sınırını DN değeri belirler. Kafes ne kadar sağlamsa bu sınır o kadar yüksektir. Üç sonuç olabilir:

- **Standart rulman uyar.** Devir, rulmanın sınır devrinin altındadır. Ana sonuç katalogdaki en hafif uygun rulmandır.
- **Havacılık rulmanı sipariş edilir.** Standart rulmanlar devre ya da yüke yetmez, ama DN değeri bir kafesin sınırının altındadır. Uyarı kafesi de yazar. Makaralı rulmanda ana sonuç, üreticinin havacılık kılavuzundaki bir rulmandır. Sonuç çoğu zaman {{ui page_state_not_evaluated}} olur, çünkü bu rulmanın ömrünü üretici onaylamalıdır. Uyarı, üreticiye vereceğin değerleri sıralar. Kılavuzda olmayan bir ölçüyü de üreticiye sorarsın. Giriş milinin dört noktalı rulmanında durum budur.
- **Hiçbir rulman uymaz.** DN değeri en sağlam kafesin ya da tasarımın sınırını aşar. Ya da yük çok büyüktür. Ya da seçtiğin tür bu yönde yük taşımaz. Uyarı hangi değeri değiştireceğini söyler.

Üretici, havacılık rulmanlarının kütlesini ve yorulma yük sınırını $C_{u}$ yayımlamaz. Uygulama bu yüzden kütleyi vermez ve ömrü kaba bir $C_{u}$ tahminiyle hesaplar. Bu tahminle ömür yetmezse rulmanı seçmez. Ömür yeterse rulmanı önerir, ama uygun saymaz. Ömür $C_{u}$ sıfır alınınca da yeterse sonuç kesindir. Kendi rulmanını kontrol ederken yorulma yük sınırını boş bırakırsan aynı kural geçerlidir.

### Temel ömür ve düzeltilmiş ömür

Temel ömür $L_{10h}$, aynı rulmanlardan yüzde doksanının yorulmadan ulaştığı süredir. Yalnız yüke bağlıdır. Düzeltilmiş ömür $L_{nm}$ yağ filminin kalınlığını ve yağın temizliğini de hesaba katar. İkisini karşılaştır:

- Düzeltilmiş ömür daha kısaysa yağ filmi ince ya da yağ kirlidir. Daha büyük bir rulman aramadan önce {{ui bearing_in_Top_C}} ve {{ui bearing_in_cleanliness}} girdilerine bak.
- Düzeltilmiş ömür çok daha uzunsa yük, yorulma yük sınırına yakındır ya da onun altındadır. Yüz binlerce saatlik bir sonuç bir süre sözü değildir. Yalnız bu rulmanın yorulmayla bozulmayacağını söyler. Onu aşınma, kir ya da kayma bozar.

Viskozite oranı $\kappa$, yağ filminin metal yüzeyleri ne kadar ayırdığını gösterir. 1'in altında yüzeyler yer yer birbirine değer. 1'in üstünde film yüzeyleri daha iyi ayırır.

### Rulmanın çeliği

Yorulma çatlağı çoğunlukla çeliğin içindeki yabancı taneciklerde başlar. Vakumda eritilen çelikte bu tanecikler azdır. Böyle bir çelik seçersen ömür $a_S$ katsayısıyla uzar. Yayımlanan katsayı CEVM çeliğinde 6, VIM-VAR M50 çeliğinde 12'dir (NASA TM-87014).

- Yük sayısı $C$ bugün bu kazancın bir kısmını zaten içerir. Uygulama o kısmı böler. CEVM için makaralı rulmanda 4,4, bilyalıda 2,7 kalır.
- Yağ temiz ve filmi kalınsa ISO 281 de ömrü uzatır, çünkü o da temiz çeliği sayar. Uygulama iki kazancı çarpmaz, büyük olanı alır. Kötü yağ ömrü yine kısaltır.
- Çelik yalnız yorulma ömrünü değiştirir. Statik emniyet, devir sınırı, boşluk ve milin gerilmeleri aynı kalır. Ömür yetince boyutu bunlar belirler.

Gereken ömrü de aynı temelde düşün. Dişli kutuları için alışılmış 8.000 saat bir katalog ömrüdür (NASA CR-135192). Daha iyi bir çelik seçince bu isteği karşılamak kolaylaşır. İsteği yükseltip yükseltmeyeceğine sen karar verirsin. Bu yüzden katalog çeliği seçili gelir. T56 bunun dışındadır, onun rulmanlarının çeliği yayımlanmıştır.

### Ömür neye bağlıdır?

Yük yüzde on artarsa bilyalı rulmanın temel ömrü yaklaşık yüzde yirmi beş kısalır. Makaralı rulmanda bu kısalma yaklaşık yüzde yirmi yedidir. Devir iki katına çıkarsa saat olarak ömür yarıya iner. Ömür az bir farkla yetmiyorsa aynı deliğin bir üst serisi çoğu zaman yeter.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui bearing_chk_life}} | Daha ağır bir seri ya da daha büyük delikli bir rulman seç. Yağın sıcaklığına ve temizliğine de bak. |
| {{ui bearing_chk_static}} | Statik yük sayısı daha büyük bir rulman seç. En zorlu andaki yükün doğru olup olmadığına da bak. |
| {{ui bearing_chk_speed}} | Bu rulman bu devre uygun değildir. Üreticiden havacılık sürümünü iste ya da devri azalt. |
| {{ui bearing_chk_speed_cage}} | Milin devrini ya da çapını azalt. Bu devirde hiçbir kafes dayanmaz. |
| {{ui bearing_chk_DN}} | Milin çapını ya da devrini azalt. |
| {{ui bearing_chk_axial}} | Eksenel yükü bir bilyalı rulmana ver. |
| {{ui bearing_axial_least}} | Radyal yükü ayrı bir makaralı rulmana ver. |
| {{ui bearing_axial_most}} | Daha büyük bir rulman ya da dört noktalı bir rulman seç. |

### Formüller

{{panel calc.bearing formulas}}

## Örnek

Örnek dişli kutusunun ara mili, ilk kademenin çarkını ve ikinci kademenin güneşini taşır. Çark iki makaralı rulmanın ortasındadır. {{tool calc.gearpair}} bölümündeki teğetsel ve radyal kuvvetin bileşkesini al. Bir rulman bunun yarısını taşır. En zorlu andaki yük, dişlideki kısa süreli tork katsayısıyla bulunur. Milin çapını {{tool calc.shaft}} bölümü belirler. Burada o çapı kullanıyoruz: {{value roller.in.d_mm}}.

{{given roller}}

{{results calc.bearing roller headline}}

{{results calc.bearing roller checks}}

Düzeltilmiş ömür {{value roller.check.life}}, temel ömür ise {{value roller.row.L10h}} çıkar. Yük, yorulma yük sınırına göre küçüktür. Düzeltilmiş ömür bu yüzden daha uzundur. Viskozite oranı {{value roller.row.kappa}} bulunur, film yüzeyleri tam ayırmaz. Yağ ısınırsa film incelir ve ömür kısalır.

### Eksenel yük

Aynı milde helisel dişlinin eksenel kuvvetini dört noktalı bir rulman taşır. Bu rulmanın yuvasında radyal yönde boşluk vardır. Rulman bu yüzden radyal yük almaz. Gömlekteki bir pim bileziğin dönmesini önler.

{{given ball}}

{{results calc.bearing ball headline}}

Ömür çok uzundur. Burada seçimi yük değil, milin çapı belirler.

### Hızlı mil

Giriş mili aynı radyal yükü taşır, ama {{value fast.in.n_rpm}} ile döner. Daha ince bir mil deneyelim.

{{given fast}}

{{results calc.bearing fast headline}}

{{results calc.bearing fast warnings}}

Turboprop dişli kutularının giriş millerinde bu sonuç beklenir. Standart rulman bu devir için yapılmamıştır. DN değeri {{value fast.check.DN}} ise pirinç kafesli bir havacılık rulmanının sınırının altındadır. Uygulama bu yüzden havacılık kılavuzundan bu yüke en yakın rulmanı seçer.

Bu rulmanın temel ömrü istenenin biraz altındadır. Yağ filmini de sayan kaba tahmin ise istenenin çok üstündedir. Sonuç bu yüzden {{ui page_state_not_evaluated}} olur ve ömrü üretici onaylar. Raporuna katalogdan uymayan bir rulman yazma. Rulmanın adını, kafesini ve DN değerini ver. Gereken yük sayılarını da yaz ve rulmanı üreticiden iste:

- dinamik yük sayısı en az {{value fast.row.C_req}},
- statik yük sayısı en az {{value fast.row.C0_req}}.

## Sınırlar ve sık sorunlar

{{coverage calc.bearing}}

{{panel calc.bearing scope}}

### Sık sorulanlar

- **Aradığım çap katalogda yoksa ne yaparım?** Uygulama yalnız girdiğin delik çapındaki rulmanlara bakar. Uyarı, katalogdaki en küçük ve en büyük deliği ve en yakın uygun çapı yazar. Mili o çapa getir.
- **Az yüklü bir makaralı rulmanın ömrü çok uzun çıkıyor, bir sorun olabilir mi?** Evet, olabilir. Yük çok küçükse makaralar yuvarlanmak yerine kayar ve yüzeyi bozar. Uygulama bunu kontrol etmez. Üreticinin en küçük yük bağıntısına bak.
- **Ömür neden değerlendirilmedi?** Viskozite oranı 0,1'in altındadır ve standart orada bir katsayı vermez. Yağın sıcaklığını düşür ya da daha kalın bir yağ gir.
