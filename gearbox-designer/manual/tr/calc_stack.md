# {{tool calc.stack}}

## Ne işe yarar

Hiçbir parça tam ölçüsünde yapılamaz. Parçalar yan yana dizilince toleransları birikir. Bu sayfa, sonunda kalan boşluğun ne kadar değişebileceğini hesaplar. Boşluk kapanırsa dişler sıkışır. Fazla açılırsa mil eksen boyunca oynar.

Sayfada dört ölçü zinciri vardır:

- **Diş boşluğu:** Diş kalınlığından, eksen aralığından, salgıdan ve sıcaklıktan bulunur.
- **Eksenel boşluk:** Gövdenin, ara parçaların ve rulmanların genişliğinden bulunur.
- **Ayar pulu:** İstenen boşluk için hangi kalınlıkta pullar gerektiğini söyler.
- **Kendi zincirin:** Kendi parçalarını bir tabloya yazarsın.

## Ne zaman kullanılır

- Dişlilerin ve gövdenin toleranslarını yazmadan önce kullan. Parçaların bu toleranslarla da çalışıp çalışmadığını görürsün.
- Bir toleransı gevşetip maliyeti azaltmak istediğinde kullan. Pay çizimi, hangi toleransın sonucu az etkilediğini gösterir.
- Dişli kutusunun soğukta sıkışıp sıkışmayacağına bakmak için kullan.

## Girdiler

{{inputs calc.stack}}

Uygulama yalnız seçtiğin zincirin bölümünü kullanır. Sayfadaki tolerans değerleri birer varsayımdır. Kendi dişli doğruluk sınıfının ve işleme yönteminin değerlerini gir.

### Kendi zincirini kurmak

1. Önce sonucu çiz. Sonuç, iki yüzey arasındaki boşluk ya da mesafedir.
2. Bir yüzeyden başla ve parçadan parçaya geçerek diğer yüzeye var. Geçtiğin her ölçü bir satırdır.
3. Ölçü büyüyünce sonuç da büyüyorsa katsayısına 1 yaz. Sonuç küçülüyorsa −1 yaz. Zincire eğik duran bir ölçünün katsayısı 1'den küçüktür.
4. Üst ve alt sapmaları işaretleriyle yaz.

### Hangi karar yöntemi?

| Yöntem | Neyi varsayar? | Ne zaman seçilir? |
| --- | --- | --- |
| {{ui choice_stack_criterion_worst}} | Bütün ölçüler aynı anda en kötü sınırındadır. | Sonuç güvenliği etkiliyorsa ya da zincirde az parça varsa bunu seç. |
| {{ui choice_stack_criterion_rss}} | Ölçüler birbirinden bağımsızdır ve sapmaları kısmen dengelenir. | Zincirde çok parça varsa ve parçalar seri üretiliyorsa bunu seç. |

Uygulama ayrıca rastgele denemeler yapar. Bu yönteme Monte Carlo denir. Uygulama ölçüleri binlerce kez rastgele seçer. Sonra kaç denemenin istenen aralığın dışında kaldığını sayar.

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesi her kavramanın diş boşluğu zincirini getirir. Diş sayıları, modül ve açılar tasarımdan gelir. Diş kalınlığı, eksen aralığı ve salgı toleransları uygulamanın varsayımıdır. Listedeki yazı bunu da söyler. Planet kademesinde eksen aralığını gövde değil, taşıyıcı belirler. Bu yüzden ısıl genleşme katsayısı çeliğinkidir.

## Adım adım

1. {{ui stack_in_stack_template}} listesinden zinciri seç.
2. İstediğin en küçük ve en büyük sonucu gir. Diş boşluğunda en küçük değer, yağ filmine ve ısınmaya kalan yerdir.
3. Zincirin ölçülerini ve toleranslarını gir. Tasarımın bir kavramasını {{ui page_from_design}} düğmesi getirir.
4. Gövdenin ve dişlilerin sıcaklığını gir. Çalışma sıcaklığını ve en soğuk kalkışı ayrı ayrı dene.
5. {{ui page_compute}} düğmesine bas.
6. Birinci çizimde sonuçların istenen aralığa göre nerede durduğuna bak. İkinci çizimde payı en büyük olan ölçüyü bul.

{{shot calc_stack_page}}

## Sonucu okumak

{{results calc.stack}}

### Sonuç aralığın dışındaysa

Bunun iki ayrı nedeni olabilir:

- **Sonuçlar dar bir yerde toplanıyor, ama yer yanlış.** Anma ölçüsünü değiştir. Diş boşluğu azsa dişi biraz incelt. Eksenel boşluk azsa ara parçayı kısalt. Toleransı daraltmak burada işe yaramaz.
- **Sonuçlar istenen aralıktan daha geniş yayılıyor.** Bir toleransı daralt ya da montajda pulla ayar yap. Payı en büyük olan ölçüyle başla. Payı küçük bir toleransı daraltmak yalnız maliyeti artırır.

Uyarı hangi durumda olduğunu söyler ve değiştireceğin girdiyi yazar.

### Diş boşluğu ne kadar olmalı?

Diş boşluğu hiçbir sıcaklıkta sıfırın altına inmemelidir. Yoksa dişler iki yanaktan birden değer, yağ filmi kalmaz ve yük hızla büyür. Çok büyük bir boşluk ise tork yön değiştirince dişlerin vurmasına yol açar. Bu yüzden iki sınırı da gir.

### Formüller

{{panel calc.stack formulas}}

## Örnek

{{tool calc.gearpair}} bölümündeki çiftin diş boşluğuna bakalım. Yağ filmi için en az {{value bench.in.lo_mm}} boşluk kalmalıdır. Gövde alüminyum, dişliler çeliktir. Diş kalınlığı ve salgı toleransları sayfanın varsayılan değerleridir.

### Ölçme odasında

{{given bench}}

{{results calc.stack bench headline}}

{{results calc.stack bench checks}}

{{value bench.in.TH_C}} sıcaklıkta en kötü durumda bile istenen boşluk vardır. Sonucu en çok çarkın diş kalınlığı oynatır, payı {{value bench.row.share_Esn2}} kadardır. Eksen aralığının payı ise {{value bench.row.share_a}} olur. Boşluğun daha az değişmesini istersen gövdeyi değil, çarkı daha hassas yaptır.

### Çalışırken

Gövde {{value warm.in.TH_C}}, dişliler {{value warm.in.TG_C}} sıcaklıkta olsun.

{{results calc.stack warm headline}}

Dişliler gövdeden sıcaktır, yine de boşluk {{value warm.row.thermal}} artar. Alüminyum çelikten çok genleşir ve eksenleri birbirinden uzaklaştırır.

### Soğuk sabah

Uçak geceyi dışarıda geçirmiş ve dişli kutusu {{value cold.in.TH_C}} sıcaklığa inmiş olsun.

{{results calc.stack cold headline}}

{{results calc.stack cold warnings}}

Alüminyum gövde çelik dişlilerden çok kısalır ve eksenler yaklaşır. Boşluk {{value cold.row.thermal}} değişir. En kötü durumda artık istenen boşluk kalmaz. Uyarı bu yüzden çarkın dişini inceltmeyi önerir. Önerilen değeri yuvarlayalım. Üst sapma {{value bench.in.Esns2_um}} yerine {{value thinner.in.Esns2_um}} olsun.

{{results calc.stack thinner checks}}

Kontroller artık uygundur. Diş biraz incelir, bunun dayanıma etkisi küçüktür. Hafif alaşım gövdeli bir dişli kutusunda en küçük boşluk çoğu zaman sıcakta değil, soğuk kalkışta ortaya çıkar.

{{drawing calc.stack cold 1}}

### Ayar pulu

{{tool calc.shaft}} bölümündeki ara milin iki rulmanı arasındaki eksenel boşluğu pulla ayarlayalım. Uzunluklar o milin rulmanlar arası mesafesine ve rulmanın genişliğine uyar.

{{given shim}}

{{results calc.stack shim headline}}

En ince pul {{value shim.row.shim_min}}, en kalın pul {{value shim.row.shim_max}} olmalıdır. Montajı yapan kişi boşluğu ölçer ve uygun pulu seçer. Pul kullanmasaydık bütün uzunluk toleranslarını çok daraltmamız gerekirdi.

## Sınırlar ve sık sorunlar

{{coverage calc.stack}}

{{panel calc.stack scope}}

### Sık sorulanlar

- **RSS sonucuna güvenebilir miyim?** Ölçüler birbirinden bağımsızsa güvenebilirsin. Aynı tezgâhta aynı ayarla yapılan iki parçada sapmalar aynı yöne gider. Sonuç o zaman en kötü duruma daha yakın olur.
- **Rastgele denemeler neden her hesapta aynı sonucu veriyor?** Rastgele sayılar hep aynı başlangıçtan üretilir. Böylece raporundaki sayıyı yeniden bulabilirsin.
- **Konum ve diklik toleranslarını nasıl eklerim?** Kendi zincirinde onlara ayrı bir satır aç. Etkisini katsayıyla anlat.
