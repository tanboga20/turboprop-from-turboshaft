# {{tool calc.bolt}}

## Ne işe yarar

Bir cıvatanın hangi torkla sıkılacağını ve sıkılan bağlantının yük altında dayanıp dayanmayacağını hesaplar.

Cıvata, parçaları birbirine bastıran bir yaydır. Sıkarken uzar ve parçaları $F_{M}$ ön yüküyle sıkıştırır. Bağlantıyı bu
sıkıştırma çalıştırır: dış yük onu açamadığı ve kaydıramadığı sürece cıvata yükün yalnız küçük bir payını görür. Bu
yüzden cıvata hesabı, dış yükten önce ön yükün hesabıdır.

## Ne zaman kullanılır

- Gövde kapağı, rulman kapağı ve halka dişli flanşı gibi yerlerde diş boyunu, sınıfını ve cıvata sayısını seçerken.
- Montaj resmine sıkma torku yazmadan önce.
- Pervane flanşında momentin sürtünmeyle geçip geçmediğine ilk bakış için.

## Girdiler

{{inputs calc.bolt}}

### Tasarımdan gelen değerler

Listede iki flanş vardır, ikisi de limit yüktedir.

- **Gövdenin birleşme flanşı.** Cıvatanın boyu, sayısı ve yeri tasarımın parça planından gelir. Yük, bu flanşın önündeki bütün
  rulmanların ve halka dişlinin gövdeye verdiği kuvvettir. Gövdenin motor tarafından tutulduğu varsayılır.
- **Pervane flanşı.** Tork, itki ve moment tasarımdan gelir. Tasarımda bu flanşın cıvataları yoktur. Boyları, sayıları ve
  daireleri varsayımdır, kendi değerlerinizi girin.

Dayanım sınıfı, sürtünme ve sıkma katsayısı tasarımdan gelmez. İki flanşta da torku yalnız sürtünme taşır: merkezleme pimleri
hesaba katılmaz. Sayfa bu yüzden çok cıvata isteyebilir. Pimler ya da flanş dişleri torkun bir bölümünü alırsa daha azı yeter.

### Sürtünme neden bu kadar önemli

Anahtara verdiğiniz torkun büyük bölümü sürtünmeye gider; yalnız küçük bir bölümü cıvatayı gerer. Aynı torkla sıkılan iki
cıvatadan yağlı olanı çok daha fazla gerilir. {{ui bolt_in_friction_class}} listesinde montajdaki gerçek duruma uyan
sınıfı seçin ve resme torkla birlikte yüzey ve yağ durumunu da yazın.

### Sıkma katsayısı

{{ui bolt_in_alphaA}}, en çok gerilen cıvatanın en az gerilene oranıdır ve sıkma yöntemini anlatır. Araç cıvatadaki
kuvveti en büyük ön yükten, bağlantıda kalan sıkma kuvvetini en küçük ön yükten hesaplar. İyi bir yöntem katsayıyı küçültür, aynı
cıvatadan daha çok yararlanırsınız.

### Yük oranı

{{ui bolt_in_Phi}}, dış yükün cıvataya geçen payıdır. Kalın ve rijit parçalarda küçük, ince ya da contalı bağlantıda
büyüktür. Araç onu hesaplamaz. Emin değilseniz birkaç değer deneyin ve sonucun değişip değişmediğine bakın.

## Adım adım

1. Dişi, dayanım sınıfını ve sürtünme sınıfını seçin.
2. {{ui bolt_in_bolt_mode}} listesinden yüklemeyi seçin. Parçaları ayırmaya çalışan bir kuvvet varsa eksenel yük, iki
   flanşı birbirine göre döndürmeye çalışan bir moment varsa flanş uygundur.
3. Eksenel yükü cıvata başına, flanş momentini bütün flanş için girin. Flanşta cıvata sayısını ve daire çapını da
   girin.
4. {{ui page_compute}} düğmesine basın.
5. Ana sonuç sıkma torkudur. Kontroller geçmeden bu torku resme yazmayın.
6. Bir bulgu varsa uyarı, gereken cıvata sayısını ya da çapı yazar.

{{shot calc_bolt_page}}

## Sonucu okumak

{{results calc.bolt}}

### Ana sonuç yeşil değilse

Sıkma torku her zaman hesaplanır, çünkü yalnız cıvataya bağlıdır. Rengi kontroller belirler. Kırmızı bir sıkma torku,
cıvatanın bu torkla sıkılabileceğini ama bağlantının yükü taşımadığını söyler.

### Kontroller

| Kontrol | Bağlantıda ne olur | Ne yapılır |
| --- | --- | --- |
| {{ui bolt_check_bolt_load}} | Dış yükün cıvataya geçen payı onu akmaya götürür | Daha büyük diş ya da sınıf; yük oranını yeniden düşünün |
| {{ui bolt_check_separation}} | Parçalar ayrılır, cıvata bütün yükü görür ve yorulur | Ön yükü ya da cıvata sayısını artırın |
| {{ui bolt_check_slip}} | Flanş kayar, cıvatalar kesilir | Cıvata sayısını, daire çapını ya da dişi artırın |

Flanşta cıvata dairesini büyütmek iki yönden kazandırır: aynı kuvvet daha uzun bir kolla çalışır ve daireye daha çok
cıvata sığar. Pim ya da kamalı
geçme de momenti sürtünmeye bırakmadan taşıyabilir; araç bunları hesaba katmaz.

### Formüller

{{panel calc.bolt formulas}}

## Örnek

Örnek dişli kutusunun halka dişlisi gövdeye bir flanşla bağlanır. Halka dönmez, ama güneşin ve taşıyıcının torkları
arasındaki farkı gövdeye aktarır. Bu tepki torku, tepe değeriyle {{value bolts24.in.Tf_Nm}} olur. Cıvata dairesi halkanın
dışından geçer ve {{value bolts24.in.Dt_mm}} çapındadır. Halka düz dişli olduğu için eksenel yük yoktur.

{{given bolts24}}

{{results calc.bolt bolts24 headline}}

{{results calc.bolt bolts24 checks}}

Sıkma torku bulunur ama flanş kayar: bir cıvatada kalan sıkma kuvveti {{value bolts24.check.slip}}, gereken
{{value bolts24.limit.slip}}.

{{results calc.bolt bolts24 warnings}}

Uyarı gereken en az cıvata sayısını yazar. Dağılım düzgün olsun diye dördün katını seçelim: {{value bolts28.in.nb}} cıvata.

{{results calc.bolt bolts28 checks}}

Bağlantı bu sayıyla kaymaz. Resme yazılacak değer {{value bolts28.headline}} sıkma torkudur; yanına
sürtünme sınıfı ve sıkma yöntemi de yazılmalıdır.

{{drawing calc.bolt bolts28 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.bolt}}

{{panel calc.bolt scope}}

### Sık sorulanlar

- **Yağlayıp aynı torkla sıkarsam ne olur?** Ön yük artar, cıvata akabilir. Yağlanacaksa sürtünme sınıfını değiştirip
  torku yeniden hesaplayın; tork azalır.
- **Sınıfı yükseltince neden daha çok tork istiyor?** Sıkma, akma sınırının belli bir oranına kadar yapılır. Akma sınırı
  yükselince ön yük ve tork da yükselir; bağlantı daha sıkı olur.
- **Hafif alaşım gövdeye vidalıyorum.** Araç dişin sıyrılmasını denetlemez. Alüminyum ve magnezyumda vidalama boyunu
  üretici tablolarından ayrıca denetleyin.
