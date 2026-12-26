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

Tasarımda sınıfı uygulama seçer. Makaralı rulmanlarda C5'e kadar çıkar. C5 de yetmezse rulmanı sipariş üzerine özel boşlukla ister. Bunu parça listesinde rulmanın yanına yazar, örneğin "iç boşluk 105–130 µm (sipariş üzerine özel boşluk)". Böyle bir rulman stokta bulunmaz. Fiyatını ve teslim süresini üreticiye baştan sor.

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

Araç her kontrolü iki kez yapar. Birincisi orta katsayılarladır. İkincisinde bütün belirsiz katsayılar o kontrol için en kötü
yöne konur. Hepsinin aynı anda en kötü yönde olması çok zordur. Bu yüzden ikinci sonuç bir sınırdır, beklenen değer değildir.

Sayfa sıcaklıklarda bu sınırın yanına bir değer daha yazar: 100 hesabın 95'i bu değerin altında kalır. Araç bunun için hesabı
1.000 kez yineler ve her seferinde katsayıları kendi aralıklarından rastgele seçer. Gerçekte ne bekleyebileceğini bu değer daha
iyi anlatır. Kontrolün sonucu yine en kötü katsayılara göre verilir. Aynı girdiler her zaman aynı değeri verir.

| Orta katsayılarla | En kötü katsayılarla | Kontrolün sonucu |
| --- | --- | --- |
| Uygun | Uygun | Kontrol uygundur. |
| Uygun | Uygun değil | Uyarı “kesin değil” der ve denemede ölçmen gereken yeri söyler. |
| Uygun değil | Uygun değil | Uyarı ne yapman gerektiğini söyler. |

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui thermal_check_play}} | Boşluk sınıfı daha büyük bir rulman seç |
| {{ui thermal_check_inner_fit}} | Mil için daha sıkı bir tolerans sınıfı seç |
| {{ui thermal_check_outer_fit}} | Yuvaya çelik gömlek koy, bileziği bir pimle tut |
| {{ui thermal_check_bearing_temp}} | Giren yağı soğut ya da debiyi artır |
| {{ui thermal_check_scuffing}} | Giren yağı soğut, diş yüzeyini parlat. Yetmezse: daha küçük modül, daha geniş dişli |

### Ölçümle karşılaştırma

Bu yöntem UH-60A helikopterinin ana dişli kutusunda ölçülen sıcaklıklarla karşılaştırıldı (NASA TP-2911). Uygulama en çok
15 K farka izin verir. Tam torktaki sonuç şudur:

| Parça | Hesap ile ölçüm arasındaki fark | 15 K sınırı |
| --- | --: | --- |
| Güneş dişli | 16 K sıcak | dışında |
| Halka dişli | 24 K sıcak | dışında |
| Planet rulmanı | 6 K soğuk | içinde |

Yani **dişli sıcaklıkları bu yöntemle doğrulanmış değildir**. Bir neden, gerçek halkanın ısısının bir bölümünü gövdeye
vermesidir. Rapor bu yolun ölçülerini yazmaz, bu yüzden karşılaştırma onu içermez. Diğer neden, savrulan yağın dişleri ne kadar
soğuttuğunun ölçülmemiş olmasıdır.

Fazla sıcak dişli bazı kararları sertleştirir: yenme, çelik sıcaklığı, dış bileziklerin gevşekliği, güneş ile planet arasındaki
boşluk. Bazılarını ise yumuşatır. Planet ile halka arasındaki boşluk ve planet rulmanının boşluğu olduğundan geniş görünür. En
kötü hesap bu yüzden halka dişliyi ve planeti tam torkta 9 K daha soğuk alır. Mil rulmanlarının boşluğu ve iç bileziklerin
sıkılığı da biraz iyi görünür, ama fark birkaç mikrometredir. Orada karar en kötü katsayılarla verilir. Hangi sonucun nasıl
etkilendiği {{tool design.validation}} sayfasında tek tek yazar.

Planet rulmanı ölçülenden soğuk çıktığı için kontrol bu farkı sonuca ekler. Sayfa her sıcaklığın, boşluğun ve sıkılığın yanında
en düşük ve en yüksek değerini de yazar.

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

Her yer yağla birlikte ısınır. Uyarı, yağın kaç derece daha soğuk girmesi gerektiğini söyler.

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
