# {{tool calc.thermal}}

## Ne işe yarar

Bu sayfa iki soruyu yanıtlar. Dişli kutusunun hangi parçası ne kadar ısınır? Bu sıcaklık parçalara ne yapar?

Isınan parça büyür. Çelik ile alüminyum aynı sıcaklıkta farklı büyür. Soğukta yeterli olan bir boşluk bu yüzden sıcakta bitebilir. Soğukta sıkı olan bir bilezik de sıcakta gevşeyebilir.

Bir parçadan diğerine ne kadar ısı geçtiği tam bilinmez. Uygulama bu yüzden tek bir sıcaklık vermez. Her sonucun en küçük ve en büyük değerini de gösterir.

## Ne zaman kullanılır

- {{tool calc.efficiency}} sayfası kayıpları, {{tool calc.lube}} sayfası yağ debisini verdikten sonra kullan.
- Rulmanın boşluk sınıfını ve bileziklerin geçmesini seçerken kullan.
- Alüminyum yuvaya çelik gömlek gerekip gerekmediğini anlamak için kullan.
- Soğuk bir gecenin ardından kalkışı incelemek için kullan.

Bu sayfa gövdenin içindeki sıcaklık farkını hesaplamaz. Onun için {{tool advanced.housingtherm}} sayfasını kullan.

## Girdiler

{{inputs calc.thermal}}

### Altı tablo

Tablolar dişli kutusunu anlatır. {{ui page_from_design}} düğmesi hepsini tasarımdan doldurur.

| Tablo | İçinde ne var? |
| --- | --- |
| {{ui thermal_in_nodes}} | Sıcaklığı bulunacak yerler, orada oluşan ısı ve yerin kesitteki konumu vardır. |
| {{ui thermal_in_links}} | Isının bir yerden diğerine geçtiği yollar vardır. |
| {{ui thermal_in_oilways}} | Yağın sırayla geçtiği yerler ve debisi vardır. |
| {{ui thermal_in_pairs}} | Birbirini döndüren dişliler ve diş boşluğunun toleransları vardır. |
| {{ui thermal_in_bearings}} | Rulmanların ölçüleri ve bileziklerin geçmeleri vardır. |
| {{ui thermal_in_shafts}} | Uzayan miller ve onları tutan rulmanlar vardır. |

### Boşluk sınıfı

Bir rulmanın içinde montajdan önce biraz boşluk vardır. Standart sınıf CN'dir. C3 ve C4 sınıflarında boşluk daha büyüktür. İç bilezik mile sıkı geçince bu boşluk küçülür. Mil ısınınca biraz daha küçülür.

### Çelik gömlek

Alüminyum yuva ısınınca rulmanın dış bileziğinden çok büyür. Bilezik o zaman gevşer. Yuvaya takılan çelik gömlek ise bilezik kadar büyür. Gömlek kullanmıyorsan {{ui thermal_in_liner_mm}} alanına 0 yaz.

## Adım adım

1. {{ui page_from_design}} düğmesine bas. Tablolar tasarımın ölçüleri ve ısılarıyla dolar.
2. Giren yağın sıcaklığını ve gecenin sıcaklığını gir.
3. {{ui page_compute}} düğmesine bas. Ana sonuç, sınırına en yakın boşluğu gösterir.
4. Birinci çizimde en koyu yerlere bak. Bunlar en sıcak yerlerdir.
5. İkinci çizimde her çubuğun sağ ucunu sınır çizgisiyle karşılaştır. Uç sınırı geçiyorsa sonuç kesin değildir.
6. Son çizimde soğuk kalkışı izle. Boşluk çoğu zaman parçalar ısınırken en küçüktür, sürekli çalışmada değil.
7. Uyarıların önerdiği değişikliği yap ve yeniden hesapla.

## Sonucu okumak

{{results calc.thermal headline}}

{{results calc.thermal checks}}

### “Kesin değil” ne demek?

Uygulama her kontrolü iki kez yapar. Birincisinde orta katsayıları kullanır. İkincisinde bütün belirsiz katsayıları o kontrol için en kötü yöne koyar.

| Orta katsayılarla | En kötü katsayılarla | Kontrolün sonucu |
| --- | --- | --- |
| Uygun | Uygun | Kontrol uygundur. |
| Uygun | Uygun değil | Uyarı “kesin değil” der ve denemede ölçmen gereken yeri söyler. |
| Uygun değil | Uygun değil | Uyarı ne yapman gerektiğini söyler. |

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui thermal_check_play}} | Boşluk sınıfı daha büyük bir rulman seç. |
| {{ui thermal_check_inner_fit}} | Mil için daha sıkı bir tolerans sınıfı seç. |
| {{ui thermal_check_outer_fit}} | Yuvaya çelik gömlek koy. Bileziği bir pimle tut. |
| {{ui thermal_check_bearing_temp}} | Giren yağı soğut ya da debiyi artır. |
| {{ui thermal_check_scuffing}} | Giren yağı soğut. Yetmezse diş ucunu incelt ya da diş yanağını parlat. |

### Planet rulmanı

Bu yöntem bir helikopterin ana dişli kutusunda ölçülen sıcaklıklarla karşılaştırıldı. Hesap, planet rulmanını ölçülenden biraz soğuk buldu. Kontrol bu yüzden farkı sonuca ekler. Sayfa bunu da yazar.

### Formüller

{{panel calc.thermal formulas}}

## Örnek

Örnek dişli kutusunun bir dişli çifti ve iki mili vardır. Yağ kutuya {{value default.in.Tin_C}} sıcaklıkta girer.

{{drawing calc.thermal default 2}}

Bütün kontroller uygundur. Ana sonuç {{value default.headline}} olur.

### Sıcak yağ

Şimdi küçük bir soğutucu seçelim. Yağ artık {{value hotoil.in.Tin_C}} sıcaklıkta girsin.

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

- **Boşluk neden soğukta da küçülüyor?** Alüminyum gövde soğuyunca çelikten çok küçülür. O zaman dış bileziği sıkar.
- **Kalkış gücünde parçalar neden bu kadar sıcak?** Uygulama kalkış gücünü parçalar tam ısınana kadar sürdürür. Gerçek kalkış daha kısadır.
- **Rulmanın üreticisi başka bir boşluk veriyorsa ne yapmalıyım?** Değerleri {{ui thermal_in_bearings}} tablosunun boşluk sütunlarına yaz. Uygulama o satırda boşluk sınıfını artık kullanmaz.
