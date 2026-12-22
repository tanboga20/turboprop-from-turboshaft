# {{tool calc.shafthub}}

## Ne işe yarar

Dişliyi, kavramayı ya da flanşı mile bağlayan parçanın torku taşıyıp taşımadığını hesaplar. Üç bağlantı türünden birini
seçersiniz:

- **kamalı mil:** mil ile göbeğin çevresindeki çok sayıda diş yükü paylaşır,
- **kama:** mil ile göbek arasındaki yuvaya oturan tek bir çelik parça yükü taşır,
- **pres geçme:** göbek mile sıkı geçer, torku yüzeydeki sürtünme taşır.

## Ne zaman kullanılır

- Milin çapı {{tool calc.shaft}} aracında belli olduktan sonra. Bağlantı milden uzun ya da kalın çıkarsa mile geri
  dönülür.
- Üç türü aynı tork için karşılaştırmak ve hangisinin sığdığını görmek için.
- Rulman gibi tork taşımayan bir sıkı geçme için değil; onun için {{tool calc.fits}} aracını kullanın.

## Girdiler

{{inputs calc.shafthub}}

Yalnız seçtiğiniz türün bölümünü doldurun; ötekiler hesaba girmez.

### Tasarımdan gelen değerler

Listede tasarımın millerinin tork verdiği yerler vardır: motor kaplini, güneş dişli, taşıyıcının göbeği ve milin üstündeki
çark. Tork, milin limit yükteki torkudur. Boy, iki parçanın birbirine değdiği boydur. Milin çapı, deliği ve çeliğinin akma sınırı
da tasarımdan gelir.

Tasarım kamalı milin modülünü seçmez. Uygulama en az 25 diş veren, en çok 2 mm olan modülü varsayar ve mile sığan en çok dişi
alır. Çark mile düz bir oturakla oturur ve bu geçme tork taşımaz. Bu yüzden çark için iki seçenek gelir: kama ve kamalı mil. İkisini karşılaştırın.

### Hangi tork girilmeli

Bağlantı en büyük torku bir kez bile kaçırmamalıdır. {{ui shafthub_in_T_Nm}} alanına sürekli torku değil, kısa süreli en
büyük torku yazın.

### Türü seçmek

| Tür | İyi yanı | Dikkat edilecek yanı |
| --- | --- | --- |
| Kamalı mil | En çok torku en kısa boyda taşır, sökülür, eksenel kaymaya izin verir | Pahalıdır; yağsız kalırsa yanakları aşınır |
| Kama | Basit ve ucuzdur | Yuvası mili zayıflatır; bir yanda durduğu için hızlı milde dengesizlik yapar |
| Pres geçme | Mili zayıflatan yuvası yoktur, dişliyi iyi merkezler | Sökmesi zordur; taşıdığı tork toleransla çok değişir |

Uçak dişli kutularında güneş ve pervane bağlantıları bu yüzden çoğunlukla kamalı mildir. Kamalı mil, güneşin planetler
arasında kendi yerini bulmasına da izin verir.

### İzinli yüzey basıncı

{{ui shafthub_in_pall_MPa}} girdisinin varsayılanı, hafif darbeli tek yönlü tork ve çelik göbek içindir. Darbe
sertleştikçe ya da tork yön değiştirdikçe değeri azaltın; girdinin kaynak metni dört durumun değerlerini verir. Sonucu en
çok bu seçim değiştirir.

## Adım adım

1. {{ui shafthub_in_joint}} listesinden türü seçin ve torku girin.
2. Kamalı milde modülü ve diş sayısını milin çapından seçin: dış dişin baş çapı
   $D_{ee} = m (z_{s} + 1)$ kadardır. Mil deliği varsa {{ui shafthub_in_dis_mm}} alanına girin.
3. Kamada yalnız mil çapını ve boyu girin; kesit ölçüleri standart tablodan gelir.
4. Pres geçmede geçme çapını, göbeğin dış çapını, boyu ve iki tolerans sınıfını girin.
5. {{ui page_compute}} düğmesine basın.
6. Ana sonuç en küçük orandır; yanında hangi kontrolün sınırladığı yazar.

{{shot calc_shafthub_page}}

## Sonucu okumak

{{results calc.shafthub}}

### Kamalı mil

Çoğu zaman ilk sınır yanak basıncıdır. Boyla ters orantılıdır, ama boyu mil çapının çok üstüne çıkarmak
gerçekte işe yaramaz: yük girişteki dişlerde toplanır. Yetmiyorsa çapı, yani diş sayısını artırın; yük kolu da büyüdüğü
için bu daha etkilidir.

### Kama

A biçimi kamanın yuvarlak uçları yük taşımaz, bu yüzden taşıyan boy kama boyundan kısadır. Göbekteki yuva mildekinden
sığ olduğundan basınç göbekte daha büyüktür. Oran 1'in çok altındaysa kamayı uzatmak yerine türü değiştirin.

### Pres geçme

Aynı iki tolerans sınıfıyla yapılan parçalardan kimi sıkı, kimi gevşek çıkar. Araç iki uca ayrı ayrı bakar:

- en gevşek çift torku taşımalıdır, kayma kontrolü ona göre yapılır,
- en sıkı çift göbeği çatlatmamalıdır, gerilme kontrolleri ona göre yapılır.

Takma sıcaklığı, göbeğin mile kolayca geçmesi için gereken ısıtmadır. Sementasyonlu bir dişliyi temperleme sıcaklığına
yaklaştırmayın, sertliği düşer; sıcaklık yüksek çıkarsa mili soğutmayı düşünün.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui shafthub_check_spline_pressure}} | Boyu uyarıdaki değere, sonra diş sayısını artırın |
| {{ui shafthub_check_spline_shaft_shear}} | Diş sayısını artırın ya da mil deliğini küçültün |
| {{ui shafthub_check_key_hub}} | Kamalı mile geçin ya da ikinci bir kama koyun |
| {{ui shafthub_check_press_slip}} | Daha sıkı bir mil sınıfı seçin, boyu artırın |
| {{ui shafthub_check_press_hub_stress}} | Göbeğin dış çapını büyütün ya da sıkılığı azaltın |

### Formüller

{{panel calc.shafthub formulas}}

## Örnek

Örnek dişli kutusunun ara mili {{value spline.in.T_Nm}} tepe torku iletmelidir. Milin çapı {{tool calc.shaft}} bölümünde
belli oldu. Aynı torku üç bağlantıyla deneyelim.

### Kama

{{given key}}

{{results calc.shafthub key headline}}

{{results calc.shafthub key warnings}}

Göbekteki basınç {{value key.check.key_hub}}, izinli değer {{value key.limit.key_hub}}. Yeterli kama boyu mil çapının üç
katından uzun olurdu. Kama bu iş için uygun değildir.

### Pres geçme

{{given press}}

{{results calc.shafthub press headline}}

{{results calc.shafthub press warnings}}

En gevşek çift yalnız {{value press.check.press_slip}} taşır, en sıkı çift ise {{value press.row.T_max}}. Aynı resimden çıkan
iki dişli arasındaki fark bu kadardır. Göbeği takmak için onu {{value press.row.T_joint}} sıcaklığa
ısıtmak gerekir; olağan bir sementasyon çeliği bunda sertliğini yitirir.

### Kamalı mil

{{given spline}}

{{results calc.shafthub spline headline}}

{{results calc.shafthub spline checks}}

Dişlerin baş çapı {{value spline.row.D_ee}} olur ve mil çapıyla aynıdır. Yanak basıncı
{{value spline.check.spline_pressure}} ile sınırın altındadır. En kısa boyda en büyük payı kamalı mil verdiği için bu
mile o seçilir.

## Sınırlar ve sık sorunlar

{{coverage calc.shafthub}}

{{panel calc.shafthub scope}}

### Sık sorulanlar

- **Güvenlik payı 0 çıktı, ne demek?** En gevşek pres geçme boşlukludur, sürtünme hiç kurulmaz. Daha sıkı bir mil sınıfı
  seçin.
- **Sertleştirilmiş kamalı mil için izinli basınç daha yüksek değil mi?** Olabilir. Kaynağını bildiğiniz bir değeri girin
  ve kaynağı raporunuza yazın.
- **Pres geçme hızlı dönerse?** Göbek merkezkaçla genişler ve basınç düşer. Araç duran geçmeyi hesaplar; hızlı bir
  milde bu payı ayrıca ayırın.
