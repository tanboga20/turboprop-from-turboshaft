# {{tool calc.thermal}}

## Ne işe yarar

İki soruyu yanıtlar. Dişli kutusunun hangi parçası ne kadar ısınır? Bu sıcaklık parçalara ne yapar?

Isınan parça büyür. Çelik ile alüminyum aynı sıcaklıkta farklı büyür. Bu yüzden soğukta uygun olan bir boşluk sıcakta
bitebilir, soğukta sıkı olan bir bilezik sıcakta gevşeyebilir.

Isı geçişi tam bilinmez. Araç bu yüzden tek bir sıcaklık vermez, her sonucun en düşük ve en yüksek değerini de gösterir.

## Ne zaman kullanılır

- {{tool calc.efficiency}} kayıpları, {{tool calc.lube}} yağ debisini verdikten sonra.
- Rulmanın boşluk sınıfını ve bileziklerin geçmesini seçerken.
- Alüminyum yuvaya çelik gömlek gerekip gerekmediğini anlamak için.
- Soğuk bir gecenin ardından kalkışı incelemek için.

Gövdenin içindeki sıcaklık farkını bu araç hesaplamaz. Onun için {{tool advanced.housingtherm}} sayfasını kullan.

## Girdiler

{{inputs calc.thermal}}

### Altı tablo

Tablolar dişli kutusunu anlatır. {{ui page_from_design}} düğmesi hepsini tasarımdan doldurur.

| Tablo | Ne yazar |
| --- | --- |
| {{ui thermal_in_nodes}} | Sıcaklığı bulunacak her yer, orada doğan ısı ve kesitteki yeri |
| {{ui thermal_in_links}} | Isının bir yerden ötekine geçtiği yollar |
| {{ui thermal_in_oilways}} | Yağın sırayla geçtiği yerler ve debisi |
| {{ui thermal_in_pairs}} | Birbirini döndüren dişliler ve diş boşluğunun toleransları |
| {{ui thermal_in_bearings}} | Rulmanların ölçüleri, iç bileziklerin devri ve bileziklerin geçmeleri |
| {{ui thermal_in_shafts}} | Uzayan miller ve onları tutan rulmanlar |

### Boşluk sınıfı

Bir rulman montajdan önce boşlukludur. Standart sınıf CN’dir. C3 ve C4 daha büyük boşlukludur. İç bilezik mile sıkı geçince
ve mil ısınınca bu boşluk küçülür.

### Çelik gömlek

Alüminyum yuva ısınınca rulmanın dış bileziğinden çok büyür ve bilezik gevşer. Yuvaya takılan çelik gömlek bilezik kadar
büyür. Gömleği kullanmıyorsan {{ui thermal_in_liner_mm}} alanına 0 yaz.

## Adım adım

1. {{ui page_from_design}} düğmesine bas. Tablolar tasarımın ölçüleri ve ısılarıyla dolar.
2. Giren yağın sıcaklığını ve gecenin sıcaklığını gir.
3. {{ui page_compute}} düğmesine bas. Ana sonuç, sınırına en yakın boşluğu gösterir.
4. Birinci çizimde en koyu yerlere bak. Bunlar en sıcak yerlerdir.
5. İkinci çizimde her çubuğun sağ ucunu sınır çizgisiyle karşılaştır. Uç sınırı geçiyorsa sonuç kesin değildir.
6. Son çizimde soğuk kalkışı izle. Boşluk çoğu zaman sürekli çalışmada değil, ısınırken en küçüktür.
7. Uyarıların önerdiği değişikliği yap ve yeniden hesapla.

## Sonucu okumak

{{results calc.thermal headline}}

{{results calc.thermal checks}}

### “Kesin değil” ne demek

Araç her kontrolü iki kez yapar. Birincisi orta katsayılarladır. İkincisinde bütün belirsiz katsayılar o kontrol için en kötü
yöne konur. Hepsinin aynı anda en kötü yönde olması çok zordur. Bu yüzden ikinci sonuç bir sınırdır, beklenen değer değildir.

| Orta katsayılarla | En kötü katsayılarla | Kontrol |
| --- | --- | --- |
| Uygun | Uygun | Geçer |
| Uygun | Uygun değil | Bulgu verir ve ölçülecek yeri söyler |
| Uygun değil | Uygun değil | Bulgu verir ve ne yapman gerektiğini söyler |

### Bulgu çıkarsa

| Kontrol | Ne yapmalı |
| --- | --- |
| {{ui thermal_check_play}} | Boşluk sınıfı daha büyük bir rulman seç |
| {{ui thermal_check_inner_fit}} | Mil için daha sıkı bir tolerans sınıfı seç |
| {{ui thermal_check_outer_fit}} | Yuvaya çelik gömlek koy, bileziği bir pimle tut |
| {{ui thermal_check_bearing_temp}} | Giren yağı soğut ya da debiyi artır |
| {{ui thermal_check_scuffing}} | Giren yağı soğut, diş yüzeyini parlat |

### Ölçümle karşılaştırma

Bu yöntem UH-60A helikopterinin ana dişli kutusunda ölçülen sıcaklıklarla karşılaştırıldı (NASA TP-2911). Uygulama en çok
15 K farka izin verir. Tam torktaki sonuç şudur:

| Parça | Hesap ile ölçüm arasındaki fark | 15 K sınırı |
| --- | --: | --- |
| Güneş dişli | 16 K sıcak | dışında |
| Halka dişli | 21 K sıcak | dışında |
| Planet rulmanı | 6 K soğuk | içinde |

Yani **dişli sıcaklıkları bu yöntemle doğrulanmış değildir**. Bir neden, gerçek halkanın ısısının bir bölümünü gövdeye
vermesidir. Rapor bu yolun ölçülerini yazmaz, bu yüzden karşılaştırma onu içermez. Öbür neden, savrulan yağın dişleri ne kadar
soğuttuğunun ölçülmemiş olmasıdır.

Fazla sıcak dişli kararların çoğunu sertleştirir: yenme, çelik sıcaklığı, güneş ile planet arasındaki boşluk. Üç sonucu ise
yumuşatır. Planet ile halka arasındaki boşluk ve planet rulmanının boşluğu olduğundan geniş görünür. En kötü hesap bu yüzden
halka dişliyi ve planeti tam torkta 8 K daha soğuk alır. İç bilezikler de mile olduğundan sıkı oturur görünür. Orada karar en kötü
katsayılarla verilir. Hangi sonucun nasıl etkilendiği {{tool design.validation}} sayfasında tek tek yazar.

Planet rulmanı ölçülenden soğuk çıktığı için kontrol bu farkı sonuca ekler. Sayfa her sıcaklığın, boşluğun ve sıkılığın yanında
en düşük ve en yüksek değerini de yazar.

### Formüller

{{panel calc.thermal formulas}}

## Örnek

Örnek dişli kutusunun bir dişli çifti ve iki mili vardır. Yağ {{value default.in.Tin_C}} sıcaklıkta girer.

{{drawing calc.thermal default 2}}

Bütün kontroller geçer. Ana sonuç {{value default.headline}}.

### Sıcak yağ

Küçük bir soğutucu seçelim. Yağ artık {{value hotoil.in.Tin_C}} sıcaklıkta girsin.

{{given hotoil}}

{{results calc.thermal hotoil warnings}}

Her yer yağla birlikte ısınır. Uyarı, yağın en çok ne kadar sıcak girebileceğini söyler.

### Gömleksiz yuva

Çelik gömleği ve bileziği tutan pimi çıkaralım.

{{given noliner}}

{{results calc.thermal noliner warnings}}

Alüminyum yuva dış bilezikten çok büyür. Bilezik yuvada dönebilir ve yuvayı aşındırır.

## Sınırlar ve sık sorunlar

{{coverage calc.thermal}}

{{panel calc.thermal scope}}

### Sık sorulanlar

- **Boşluk neden soğukta da küçülüyor?** Alüminyum gövde soğuyunca çelikten çok küçülür ve dış bileziği sıkar.
- **Kalkış gücü neden bu kadar sıcak?** Araç gücü parçalar tam ısınana kadar tutar. Gerçek kalkış daha kısadır.
- **Bir rulmanın üreticisi başka boşluk veriyorsa ne yapmalı?** Değerleri {{ui thermal_in_bearings}} tablosunun boşluk sütunlarına
  yaz. O satırda sınıf artık kullanılmaz.
