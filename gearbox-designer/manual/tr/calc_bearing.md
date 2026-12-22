# {{tool calc.bearing}}

## Ne işe yarar

Bir mil yatağı için iki iş yapar. Seçici kipinde katalogdaki bütün rulmanları dener ve koşulları sağlayanların en hafifini
bulur. Hiçbiri milin devrine yetmiyorsa sipariş üzerine yapılan havacılık rulmanlarına bakar. Kontrol kipinde elinizdeki bir
rulmanın ömrünü ve güvenliğini hesaplar.

Rulman üç ayrı nedenle yetersiz kalabilir ve araç üçünü ayrı ayrı kontrol eder:

- **yorulma:** bilezikler ve yuvarlanma elemanları milyonlarca yuvarlanmadan sonra pullanır; ölçüsü ömürdür,
- **ezilme:** kısa süreli büyük bir yük yuvarlanma yolunda iz bırakır; ölçüsü statik güvenliktir,
- **devir:** rulman ısınır, kafes ve yağlama yetişemez; ölçüsü standart rulmanda sınır devir, havacılık rulmanında DN
  değeridir.

## Ne zaman kullanılır

- Milin çapı ve rulman yükleri belli olunca. Yükler {{tool calc.gearpair}} aracındaki diş kuvvetlerinden ve milin
  yerleşiminden gelir.
- Tasarımın ana rulmanları için gerçek bir katalog rulmanı ararken. Tasarım rulmanı ad olarak seçmez, yalnız taşıması
  gereken yük sayısını verir.
- Mil çapını kesinleştirmeden önce: seçici, o çapta uygun rulman olup olmadığını hemen gösterir.

Planetin içindeki rulman bu aracın konusu değildir; onu {{tool calc.planetary}} hesaplar.

## Girdiler

{{inputs calc.bearing}}

Seçici kipinde yük sayılarını, dış çapı ve sınır devri siz girmezsiniz, katalogdan gelir. O alanlar yalnız kontrol kipinde
kullanılır.

### Hangi türü seçmeli

| Tür | Ne taşır | Dişli kutusundaki yeri |
| --- | --- | --- |
| {{ui choice_brg_type_deep_groove}} | Radyal yük ve biraz eksenel yük | Hafif yüklü miller, aksesuar milleri |
| {{ui choice_brg_type_cyl_roller}} | Yalnız radyal yük, aynı ölçüde bilyalıdan çok | Dişli ve pervane millerinin iki ucu |
| {{ui choice_brg_type_angular_40}} | Tek yönde büyük eksenel yük | Genellikle çift olarak |
| {{ui choice_brg_type_four_point}} | İki yönde eksenel yük | Helisel dişlinin ya da pervanenin eksenel kuvveti |

Helisel dişli taşıyan bir milde alışılmış düzen, iki silindirik makaralı rulman ile bir dört noktalı rulmandır. Makaralılar
radyal yükü, dört noktalı yalnız eksenel yükü alır. Uygulamanın tasarımı da bu düzeni kullanır.

### Yükleri nereden bulmalı

Dişli iki rulmanın tam ortasındaysa her rulman, teğetsel ve radyal kuvvetin bileşkesinin yarısını taşır. Dişli bir uca
yakınsa yakın rulman daha çok yüklenir: yükü öteki rulmana uzaklığın açıklığa oranı kadardır. Eksenel kuvvet ayrıca
mili eğmeye çalışır ve makaralıların yükünü biraz değiştirir; ön hesapta bu çoğu zaman bırakılır.

{{ui bearing_in_load_spectrum}} tablosuna görevin adımlarını yazın. Tek bir yük varsa tek satır yeter ve süre payı yüzde
yüzdür. Statik yükler ayrıdır: görevde çok kısa süren en büyük yükü {{ui bearing_in_Fr0_N}} ve
{{ui bearing_in_Fa0_N}} alanlarına girin.

### Tasarımdan gelen değerler

Listede tasarımın ana rulmanları vardır; seçici kipinde gelirler. Mil çapı, görevin yükleri, devir, gereken ömür ve sınırlar
dolu olur. Tasarım her rulman için yalnız gereken yük sayısını bulur; o yeri dolduracak gerçek rulmanı burada ararsınız.
Yerin ne kadar dar olduğunu tasarım söylemez: {{ui bearing_in_Dmax_mm}} ve {{ui bearing_in_Bmax_mm}} alanlarını siz
girersiniz.

## Adım adım

1. {{ui bearing_in_brg_mode}} listesinden seçiciyi, {{ui bearing_in_brg_type}} listesinden türü seçin.
2. {{ui bearing_in_d_mm}} alanına mil çapını, tabloya yükleri, {{ui bearing_in_n_rpm}} alanına devri girin.
3. Gereken ömrü ve en küçük statik güvenliği denetleyin. Yer darsa en büyük dış çapı ve genişliği de girin.
4. {{ui page_compute}} düğmesine basın. Ana sonuç rulmanın adıdır. Sipariş gerekiyorsa uyarı, üreticiye ne yazacağınızı söyler.
5. Çizimde adayları karşılaştırın: yatay eksen kütle, düşey eksen ömürdür.
6. Sonuç tablosunun altındaki adayların her birinde neden uygun olmadığı yazar. En hafif rulman bir sınıra çok yakınsa
   sıradakine bakın.
7. Rulman seçildikten sonra milin ve yuvanın toleransı için {{tool calc.fits}} aracına geçin.

{{shot calc_bearing_page}}

## Sonucu okumak

{{results calc.bearing}}

### Standart rulman, sipariş ya da hiçbiri

Bir rulmanın kataloğundaki sınır devir, olağan yağlamayla çalışan standart rulman içindir. Yağı memeyle püskürtülen, kafesi
işlenmiş bir havacılık rulmanında sınırı DN değeri verir: delik çapı ile devrin çarpımı. Kafes ne kadar sağlamsa bu sınır o
kadar yüksektir. Sayfa bu yüzden üç sonuçtan birini verir:

- **Standart rulman uyar.** Devir, rulmanın sınır devrinin altındadır. Ana sonuç katalogdaki en hafif uygun rulmandır.
- **Havacılık rulmanı sipariş edilir.** Devir standart rulmanlar için yüksektir, DN değeri ise bir kafesin sınırının
  altındadır. Sayfa kafesi ve yağlamayı da yazar. Makaralı rulmanlarda ana sonuç, üreticinin havacılık kılavuzundaki bir
  rulmandır. Kılavuzda karşılığı olmayan bir ölçü için sonuç “Değerlendirilemedi” olur ve uyarı, üreticiye soracağınız
  değerleri verir. Giriş milinin dört noktalı bilyalı rulmanında durum budur.
- **Hiçbiri uymaz.** DN değeri en iyi kafesin sınırını da aşar ya da yük çok büyüktür. Uyarı neyi değiştireceğinizi yazar.

Havacılık rulmanlarının kütlesi ve yorulma yük sınırı yayımlanmamıştır. Bu yüzden onlarda temel ömür kontrol edilir, kütleleri
de sonuçlarda bilinmiyor diye görünür.

### Temel ömür ve değiştirilmiş ömür

Temel ömür $L_{10h}$, aynı rulmanlardan yüzde doksanının ulaştığı süredir ve yalnız yüke bakar. Değiştirilmiş ömür
$L_{nm}$ yağın kalınlığını ve temizliğini de hesaba katar. İkisi arasındaki fark bir uyarıdır:

- $L_{nm}$ temel ömürden küçükse yağ ince ya da kirlidir. Daha büyük bir rulman aramadan önce {{ui bearing_in_Top_C}} ile
  {{ui bearing_in_cleanliness}} girdilerine bakın.
- $L_{nm}$ temel ömrün pek çok katıysa yük, yorulma sınırının altına yaklaşmıştır. Yüz binlerce saatlik bir sonuç gerçek
  bir süre sözü değildir; o rulmanın yorulmayla bitmeyeceğini söyler. Onu aşınma, kirlilik ya da kayma bitirir.

Viskozite oranı $\kappa$ yağ filminin yuvarlanma yüzeylerini ne kadar ayırdığını gösterir. 1'in altında yüzeyler yer yer
değer, 1'in üstünde film ayırır.

### Ömür neye duyarlıdır

Yük yüzde on artınca bilyalı rulmanın temel ömrü yaklaşık yüzde yirmi beş, makaralınınki yüzde yirmi yedi kısalır. Ömür
saat olarak devirle ters orantılıdır. Ömür az farkla yetmiyorsa bir üst seri çoğu zaman fazlasıyla yeter.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui bearing_chk_life}} | Bir üst seri ya da daha büyük delik seçin; yağ koşullarını denetleyin |
| {{ui bearing_chk_static}} | C0 değeri daha büyük bir rulman seçin; tepe yükü gerçekten bu kadar mı, denetleyin |
| {{ui bearing_chk_speed_cage}} | Milin devrini ya da çapını azaltın; bu devirde hiçbir kafes dayanmaz |
| {{ui bearing_chk_DN}} | Mil çapını ya da devri azaltın |
| {{ui bearing_chk_axial}} | Eksenel yükü bilyalı bir rulmana verin |

### Formüller

{{panel calc.bearing formulas}}

## Örnek

Örnek dişli kutusunun ara mili, ilk kademenin çarkını ve ikinci kademenin güneşini taşır. Çark iki makaralı rulmanın
ortasındadır. {{tool calc.gearpair}} bölümündeki teğetsel ve radyal kuvvetin bileşkesinin yarısı bir rulmana düşer. Kısa
süreli tepe yük, dişlinin statik denetimindeki aynı katsayıyla bulunur. Mil çapını {{tool calc.shaft}} bölümü
belirleyecek; burada onun sonucunu, {{value roller.in.d_mm}} çapı kullanıyoruz.

{{given roller}}

{{results calc.bearing roller headline}}

{{results calc.bearing roller checks}}

Değiştirilmiş ömür {{value roller.check.life}}, temel ömür ise {{value roller.row.L10h}}. Yük yorulma sınırına göre küçük
olduğundan değiştirilmiş ömür daha uzun çıkar. Viskozite oranı {{value roller.row.kappa}}: film yüzeyleri tam ayırmaz,
yağ sıcaklığını yükseltmek ömrü kısaltır.

### Eksenel yük

Aynı mil, helisel dişlinin eksenel kuvvetini bir dört noktalı rulmana verir. Bu rulmanın yuvası radyal yönde boşlukludur,
radyal yük almaz.

{{given ball}}

{{results calc.bearing ball headline}}

Ömür çok uzundur. Burada seçimi yük değil, mil çapı belirler.

### Hızlı mil

Giriş mili aynı radyal yükü taşır ama {{value fast.in.n_rpm}} devirle döner. Daha ince bir mil deneyelim.

{{given fast}}

{{results calc.bearing fast headline}}

{{results calc.bearing fast warnings}}

Bu, turboprop dişli kutularının giriş millerinde beklenen durumdur. Standart katalog rulmanı bu devir için yapılmamıştır.
DN değeri ise {{value fast.check.DN}}, yani pirinç kafesli bir havacılık rulmanının sınırının altındadır. Sayfa bu yüzden
havacılık kılavuzundan bu yüke en yakın rulmanı seçer. Temel ömrü istenenin biraz altındadır, yağın etkisiyle yapılan kaba
tahmin ise çok üstünde. Sonuç bu yüzden “Değerlendirilemedi” olur ve ömrü üretici onaylar. Raporunuza katalogdan zorla bir rulman yazmayın: rulmanın adını,
kafesini, gereken yük sayılarını ({{value fast.row.C_req}} dinamik, {{value fast.row.C0_req}} statik) ve DN değerini verin,
rulmanı üreticiden isteyin.

## Sınırlar ve sık sorunlar

{{coverage calc.bearing}}

{{panel calc.bearing scope}}

### Sık sorulanlar

- **Katalogda aradığım çap yok.** Seçici, türün verilen delik çapındaki satırlarına bakar. Uyarı katalogdaki çap aralığını
  ve en yakın uygun çapı yazar; mili o çapa getirin.
- **Hafif yüklü makaralı rulman ömür kontrolünü kolayca geçiyor, sorun var mı?** Olabilir. Çok hafif yükte makaralar
  yuvarlanmak yerine kayar ve yüzeyi bozar. Araç bunu denetlemez, üreticinin en küçük yük bağıntısına bakın.
- **Ömür neden değerlendirilmedi?** Viskozite oranı 0,1'in altındadır ve standart orada bir katsayı vermez. Yağı serinletin
  ya da daha kalın bir yağ girin.
