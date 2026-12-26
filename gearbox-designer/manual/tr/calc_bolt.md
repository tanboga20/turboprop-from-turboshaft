# {{tool calc.bolt}}

## Ne işe yarar

Bu sayfa bir cıvatanın hangi torkla sıkılacağını hesaplar. Sonra sıkılan bağlantının yük altında dayanıp dayanmadığını kontrol eder.

Cıvata, parçaları birbirine bastıran bir yay gibidir. Sıkılınca uzar ve parçaları $F_{M}$ kuvvetiyle bastırır. Bu kuvvete ön yük denir. Dış yük parçaları ayıramıyor ve kaydıramıyorsa cıvataya onun yalnız küçük bir payı gelir. Cıvata hesabı bu yüzden önce ön yükü bulur.

## Ne zaman kullanılır

- Bir kapak ya da flanş için cıvatanın büyüklüğünü, dayanım sınıfını ve sayısını seçerken kullan. Gövde kapağı, rulman kapağı ve halkanın flanşı böyle yerlerdir.
- Montaj resmine sıkma torkunu yazmadan önce kullan.
- Bir flanşta torku sürtünmenin taşıyıp taşımadığına ilk kez bakarken kullan.

## Girdiler

{{inputs calc.bolt}}

### Tasarımdan gelen değerler

Listede iki flanş vardır. İkisinin yükü de limit yüktür.

- **Gövdenin birleşme flanşı:** Cıvataların büyüklüğü, dayanım sınıfı, sayısı ve yeri tasarımdan gelir. Yük, flanşın önündeki bütün rulmanların ve halkanın gövdeye verdiği kuvvettir. Gövdeyi motor tarafının tuttuğu varsayılır. Torku yalnız sürtünme taşır, merkezleme pimleri hesaba katılmaz. Sayfa bu yüzden çok cıvata isteyebilir. Pimler torkun bir bölümünü alırsa daha azı yeter.
- **Pervane flanşı:** İtki, eğilme momenti ve cıvatalar tasarımdan gelir. Pervanenin yayımlanmış bir flanşı varsa onun cıvataları kullanılır. Yoksa cıvataları uygulama seçer. Listedeki yazı hangisi olduğunu söyler. Burada torku pimler taşır, cıvatalar yalnız itkiyi ve momenti taşır. Yayımlanmış cıvata inç ölçüsündeyse sayfa ondan bir küçük metrik cıvatayı alır. Yayımlanmış bir flanşın cıvata sınıfı bilinmez. Kendi cıvatanın dayanım sınıfını sen seç.

Sürtünme sınıfı ve sıkma katsayısı tasarımdan gelmez. İkisini montaja göre sen seç.

### Sürtünme neden bu kadar önemli?

Anahtarla verdiğin torkun büyük bölümü sürtünmeyi yenmeye gider. Yalnız küçük bir bölümü cıvatayı gerer. İki cıvatayı aynı torkla sıkarsan yağlı olan çok daha fazla gerilir. {{ui bolt_in_friction_class}} listesinden montajdaki gerçek duruma uyan sınıfı seç. Resme torkla birlikte yüzeyin ve yağın durumunu da yaz.

### Sıkma katsayısı

{{ui bolt_in_alphaA}} sıkma yöntemini anlatır. En çok gerilen cıvatadaki ön yükün, en az gerilendekine oranıdır. Uygulama cıvatadaki kuvveti en büyük ön yükle hesaplar. Parçaları bastıran kuvveti ise en küçük ön yükle hesaplar. İyi bir sıkma yöntemi bu katsayıyı küçültür. Aynı cıvata o zaman daha çok yük taşır.

### Yük oranı

{{ui bolt_in_Phi}} dış yükün cıvataya geçen payıdır. Kalın ve sert parçalarda küçüktür. İnce parçalarda ve contalı bağlantılarda büyüktür. Uygulama bu oranı hesaplamaz. Emin değilsen birkaç değer dene ve sonucun değişip değişmediğine bak.

## Adım adım

1. Cıvatanın büyüklüğünü, dayanım sınıfını ve sürtünme sınıfını seç.
2. {{ui bolt_in_bolt_mode}} listesinden yükleme türünü seç. Kuvvet parçaları ayırmaya çalışıyorsa eksenel yükü seç. Moment iki flanşı birbirine göre döndürmeye çalışıyorsa flanşı seç.
3. Eksenel yükü tek bir cıvata için gir. Flanşta ise bütün flanşın torkunu, cıvata sayısını ve cıvata dairesinin çapını gir.
4. {{ui page_compute}} düğmesine bas.
5. Ana sonuç sıkma torkudur. Bütün kontroller uygun olmadan bu torku resme yazma.
6. Bir kontrol uygun değilse uyarıyı oku. Uyarı gereken cıvata sayısını ya da en büyük yükü verir.

{{shot calc_bolt_page}}

## Sonucu okumak

{{results calc.bolt}}

### Sıkma torku kırmızıysa

Sıkma torku yalnız cıvataya bağlıdır, uygulama onu bu yüzden her zaman hesaplar. Rengini kontroller belirler. Kırmızı bir tork, cıvatanın bu torkla sıkılabileceğini söyler. Ama bağlantı yükü taşımaz.

### Bir kontrol uygun değilse

| Kontrol | Ne olur? | Ne yapmalı? |
| --- | --- | --- |
| {{ui bolt_check_bolt_load}} | Dış yükün cıvataya geçen payı onu akıtabilir. | Daha büyük bir cıvata ya da daha yüksek bir dayanım sınıfı seç. Yük oranının doğru olup olmadığına da bak. |
| {{ui bolt_check_separation}} | Parçalar ayrılır. Cıvata bütün yükü taşır ve yorulur. | Ön yükü ya da cıvata sayısını artır. |
| {{ui bolt_check_slip}} | Flanş kayar ve cıvatalar kesilir. | Cıvata sayısını, cıvata dairesinin çapını ya da cıvatanın büyüklüğünü artır. |

Cıvata dairesini büyütmek iki yönden yarar sağlar. Aynı kuvvetin kolu uzar ve daireye daha çok cıvata sığar. Pimler ya da kamalı mil de torku taşıyabilir. Uygulama flanş hesabında bunları saymaz.

### Formüller

{{panel calc.bolt formulas}}

## Örnek

Örnek dişli kutusunun halkası gövdeye bir flanşla bağlanır. Halka dönmez, ama güneşin ve taşıyıcının torkları arasındaki farkı gövdeye verir. Bu tork en çok {{value bolts24.in.Tf_Nm}} olur. Cıvatalar halkanın dışındadır, cıvata dairesinin çapı {{value bolts24.in.Dt_mm}} olsun. Halkanın dişleri düz olduğu için eksenel yük yoktur.

{{given bolts24}}

{{results calc.bolt bolts24 headline}}

{{results calc.bolt bolts24 checks}}

Uygulama sıkma torkunu bulur, ama flanş kayar. Bir cıvatada kalan sıkma kuvveti {{value bolts24.check.slip}} çıkar, gereken ise {{value bolts24.limit.slip}} olur.

{{results calc.bolt bolts24 warnings}}

Uyarı gereken en az cıvata sayısını yazar. Cıvatalar daireye eşit dağılsın diye dördün katını seçelim: {{value bolts28.in.nb}} cıvata.

{{results calc.bolt bolts28 checks}}

Flanş artık kaymaz. Resme yazacağın sıkma torku {{value bolts28.headline}} olur. Yanına sürtünme sınıfını ve sıkma yöntemini de yaz.

{{drawing calc.bolt bolts28 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.bolt}}

{{panel calc.bolt scope}}

### Sık sorulanlar

- **Cıvatayı yağlayıp aynı torkla sıkarsam ne olur?** Ön yük artar ve cıvata akabilir. Yağlayacaksan sürtünme sınıfını değiştir ve torku yeniden hesapla. Gereken tork o zaman azalır.
- **Dayanım sınıfını yükselttim, neden daha büyük bir tork gerekiyor?** Cıvata akma sınırının belli bir payına kadar sıkılır. Akma sınırı yükselince ön yük ve tork da yükselir. Bağlantı da daha sıkı olur.
- **Cıvatayı hafif alaşım bir gövdeye vidalıyorum, neye bakmalıyım?** Uygulama vida dişinin sıyrılıp sıyrılmadığını kontrol etmez. Alüminyum ve magnezyumda vidalama boyunu üreticinin tablosundan ayrıca kontrol et.
