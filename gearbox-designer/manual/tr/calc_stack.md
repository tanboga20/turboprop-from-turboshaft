# {{tool calc.stack}}

## Ne işe yarar

Birkaç parçanın toleransları üst üste binince sonuç ölçüsünün ne kadar oynayacağını hesaplar. Tek tek küçük görünen
sapmalar bir zincirde toplanır; sonunda dişler sıkışabilir ya da mil eksenel olarak boşta kalabilir.

Araçta dört zincir vardır:

- **diş boşluğu:** diş kalınlığı, eksen aralığı, salgı ve sıcaklıktan,
- **eksenel boşluk:** gövde, ara parçalar ve rulman genişliklerinden,
- **ayar pulu:** istenen boşluğu vermek için kaç kalınlıkta pul bulundurulacağı,
- **kendi zinciriniz:** kendi parçalarınızla doldurduğunuz bir tablo.

## Ne zaman kullanılır

- Dişlilerin ve gövdenin toleranslarını yazmadan önce: toleransların işlevi koruyup korumadığını görmek için.
- Bir toleransı gevşetip ucuzlatmak istediğinizde. Pay çizimi hangisinin sonucu etkilemediğini gösterir.
- Dişli kutusunun soğukta sıkışıp sıkışmayacağını denetlemek için.

## Girdiler

{{inputs calc.stack}}

Yalnız seçtiğiniz zincirin bölümü kullanılır. Tolerans değerleri varsayımdır, tasarımdan da gelmez. Kendi dişli doğruluk
sınıfınızın ve işleme yönteminizin değerlerini girin.

### Kendi zincirinizi kurmak

1. Sonucu çizin: iki yüzey arasındaki boşluk ya da mesafe.
2. Bir yüzeyden başlayıp parçadan parçaya atlayarak öteki yüzeye varın. Geçtiğiniz her ölçü bir satırdır.
3. Ölçü büyüyünce sonuç büyüyorsa katsayısı 1, küçülüyorsa −1 olur. Zincire eğik duran bir ölçünün katsayısı 1'den
   küçüktür.
4. Üst ve alt sapmaları işaretleriyle yazın.

### Hangi ölçüt

| Ölçüt | Ne varsayar | Ne zaman |
| --- | --- | --- |
| {{ui choice_stack_criterion_worst}} | Bütün parçalar aynı anda en kötü uçtadır | Sonuç güvenliği ilgilendiriyorsa, az sayıda parçada |
| {{ui choice_stack_criterion_rss}} | Sapmalar bağımsızdır ve birbirini kısmen götürür | Çok parçalı, seri üretilen zincirlerde |

Monte Carlo ikisinin arasında bir denetimdir. Rastgele binlerce takım kurar ve kaçının istenen aralığın dışında kaldığını
sayar.

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesi her kavramanın diş boşluğu zincirini getirir. Dişler, modül ve açılar tasarımındır. Diş kalınlığı,
eksen aralığı ve salgı toleransları ise uygulamanın varsayımıdır; listedeki adlar da bunu söyler. Planet kademesinde eksen
aralığını gövde değil taşıyıcı tutar, bu yüzden genleşme katsayısı çeliğinkidir.

## Adım adım

1. {{ui stack_in_stack_template}} listesinden zinciri seçin.
2. İstenen en küçük ve en büyük sonucu girin. Diş boşluğunda en küçük değer, yağ filmine ve ısınmaya kalan yerdir.
3. Zincirin ölçülerini ve toleranslarını girin. Tasarımın bir kavramasını {{ui page_from_design}} düğmesi getirir.
4. Gövdenin ve dişlilerin sıcaklığını girin. Çalışma sıcaklığını ve en soğuk çalıştırmayı ayrı ayrı deneyin.
5. {{ui page_compute}} düğmesine basın.
6. Birinci çizimde yayılmanın istenen aralığa göre yerine, ikinci çizimde en büyük paya bakın.

{{shot calc_stack_page}}

## Sonucu okumak

{{results calc.stack}}

### Yer mi yanlış, genişlik mi

Aralığın dışına çıkan bir sonucun iki ayrı nedeni olabilir:

- **Yayılma dar, ama yeri yanlış:** anma değerini kaydırın. Diş boşluğu azsa dişi biraz inceltin, eksenel boşluk azsa ara
  parçayı kısaltın. Toleransı daraltmak burada işe yaramaz.
- **Yayılma aralıktan geniş:** bir toleransı daraltın ya da montajda ayar yapın. Payı en büyük olandan başlayın; payı
  küçük bir toleransı daraltmak yalnız maliyeti artırır.

Uyarı hangi durumda olduğunuzu ayırır ve değiştirilecek girdiyi yazar.

### Diş boşluğu ne kadar olmalı

Sıfırın altı hiçbir sıcaklıkta kabul edilmez: dişler iki yanaktan birden değer, yağ filmi kalmaz ve yük hızla büyür. Çok
boşluk ise tork yön değiştirdiğinde darbe yapar. İki sınırı da girin.

### Formüller

{{panel calc.stack formulas}}

## Örnek

{{tool calc.gearpair}} bölümündeki çiftin diş boşluğuna bakalım. Yağ filmi için en az {{value bench.in.lo_mm}} boşluk kalsın
istiyoruz. Gövde alüminyum, dişliler çeliktir. Diş kalınlığı ve salgı toleransları sayfanın varsayılan değerleridir.

### Ölçme odasında

{{given bench}}

{{results calc.stack bench headline}}

{{results calc.stack bench checks}}

{{value bench.in.TH_C}} sıcaklıkta en kötü çiftte bile istenen boşluk vardır. Yayılmada en büyük pay {{value bench.row.share_Esn2}} ile çarkın diş
kalınlığınındır; eksen aralığının payı ise {{value bench.row.share_a}}. Boşluğu daha dar tutmak isteyen biri gövdeyi değil,
çarkı daha hassas yaptırmalıdır.

### Çalışırken

Gövde {{value warm.in.TH_C}}, dişliler {{value warm.in.TG_C}} sıcaklıkta olsun.

{{results calc.stack warm headline}}

Dişliler gövdeden sıcaktır, yine de boşluk {{value warm.row.thermal}} artar. Alüminyum daha çok genleşir ve eksenleri
birbirinden uzaklaştırır.

### Soğuk sabah

Kutu, gece boyunca dışarıda kalmış bir uçakta {{value cold.in.TH_C}} sıcaklığa inmiş olsun.

{{results calc.stack cold headline}}

{{results calc.stack cold warnings}}

Alüminyum gövde çelik dişlilerden çok kısalır, eksenler yaklaşır ve boşluk {{value cold.row.thermal}} değişir. En kötü çift
artık istenen boşluğu vermez. Uyarı, yerin yanlış olduğunu görür ve çarkın dişini inceltmeyi önerir. Değeri yuvarlayıp
üst sapmayı {{value bench.in.Esns2_um}} yerine {{value thinner.in.Esns2_um}} yapalım.

{{results calc.stack thinner checks}}

Koşul sağlanır. Diş biraz incelir; bu incelmenin dayanıma etkisi küçüktür. Hafif alaşım gövdeli bir dişli kutusunda en az
boşluğu çoğu zaman sıcak çalışma değil, soğuk çalıştırma belirler.

{{drawing calc.stack cold 1}}

### Ayar pulu

{{tool calc.shaft}} bölümündeki ara milin iki rulmanı arasındaki eksenel boşluğu pulla ayarlayalım. Uzunluklar o milin
rulman aralığına ve rulmanın genişliğine uyar.

{{given shim}}

{{results calc.stack shim headline}}

En ince pul {{value shim.row.shim_min}}, en kalın pul {{value shim.row.shim_max}} olmalıdır. Montajcı boşluğu ölçer ve
eldeki takımdan uygun pulu seçer. Bu takım olmasaydı bütün uzunluk toleranslarını çok daraltmak gerekirdi.

## Sınırlar ve sık sorunlar

{{coverage calc.stack}}

{{panel calc.stack scope}}

### Sık sorulanlar

- **RSS güvenli mi?** Yalnız ölçüler birbirinden bağımsızsa. Aynı tezgâhta, aynı ayarla çıkan iki parça aynı yöne kayar; o
  zaman en kötü duruma daha yakın sonuç beklenir.
- **Monte Carlo sonucu her basışta neden aynı?** Rastgele sayılar sabit bir başlangıçtan üretilir. Böylece raporunuzdaki
  sayı yeniden elde edilebilir.
- **Konum ve diklik toleranslarını nasıl katarım?** Kendi zincirinizde ayrı bir satır olarak, etkisini anlatan
  katsayıyla.
