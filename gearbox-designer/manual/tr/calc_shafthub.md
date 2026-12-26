# {{tool calc.shafthub}}

## Ne işe yarar

Bir dişli, kavrama ya da flanş torku mile bir bağlantıyla verir. Bu sayfa o bağlantının torku taşıyıp taşımadığını hesaplar. Üç bağlantı türü vardır:

- **Kamalı mil:** Milin ve göbeğin çevresinde çok sayıda diş vardır. Bu dişler yükü paylaşır.
- **Kama:** Mil ile göbek arasındaki yuvaya bir çelik çubuk konur. Yükü bu tek parça taşır.
- **Sıkı geçme:** Mil, göbeğin deliğinden biraz kalındır. Torku yüzeydeki sürtünme taşır.

## Ne zaman kullanılır

- Milin çapı {{tool calc.shaft}} sayfasında belli olunca kullan. Bağlantı mile sığmıyorsa milin çapını yeniden seç.
- Üç türü aynı tork için karşılaştırmak ve hangisinin sığdığını görmek için kullan.
- Tork taşımayan bir sıkı geçme için kullanma. Bir rulmanın geçmesini {{tool calc.fits}} sayfasında hesapla.

## Girdiler

{{inputs calc.shafthub}}

Yalnız seçtiğin türün bölümünü doldur. Diğer bölümler hesaba girmez.

### Tasarımdan gelen değerler

Liste, tasarımda millerin tork verdiği yerleri gösterir. Bunlar motor kaplini, güneş, taşıyıcının göbeği ve milin üstündeki çarktır. Tork, milin limit yükteki torkudur. Boy, iki parçanın birbirine değdiği boydur. Milin çapı, deliği ve çeliğinin akma sınırı da tasarımdan gelir.

Tasarım kamalı milin modülünü seçmez. Uygulama en az 25 diş veren, en çok 2 mm olan modülü varsayar. Mile sığan en çok dişi alır. Çark ise mile düz oturur ve bu geçme tork taşımaz. Çark bu yüzden listede iki kez vardır: kamayla ve kamalı mille. İkisini karşılaştır.

### Hangi torku girmeli?

Bağlantı en büyük torkta bir kez bile kaymamalıdır. {{ui shafthub_in_T_Nm}} alanına sürekli torku değil, kısa süreli en büyük torku yaz.

### Hangi türü seçmeli?

| Tür | İyi yanı | Zayıf yanı |
| --- | --- | --- |
| Kamalı mil | En büyük torku en kısa boyda taşır. Sökülebilir ve eksen boyunca kayabilir. | Pahalıdır. Yağsız kalırsa diş yanakları aşınır. |
| Kama | Basit ve ucuzdur. | Yuvası mili zayıflatır. Tek yanda durduğu için hızlı bir milde dengeyi bozar. |
| Sıkı geçme | Mili zayıflatan bir yuvası yoktur. Dişliyi mile iyi ortalar. | Sökmesi zordur. Taşıdığı tork toleranslarla çok değişir. |

Uçak dişli kutularında güneş ve pervane bu yüzden çoğunlukla kamalı mille bağlanır. Kamalı mil, güneşin planetlerin arasında kendi yerini bulmasına da izin verir.

### İzin verilen yüzey basıncı

{{ui shafthub_in_pall_MPa}} girdisinin varsayılan değeri çelik bir göbek içindir. Tork tek yönlüdür ve hafif darbelidir. Darbe sertse ya da torkun yönü değişiyorsa daha küçük bir değer gir. Girdinin “?” düğmesi dört durumun değerlerini verir. Sonucu en çok bu seçim değiştirir.

## Adım adım

1. {{ui shafthub_in_joint}} listesinden türü seç ve torku gir.
2. Kamalı milde modülü ve diş sayısını milin çapına göre seç. Mildeki dişlerin diş ucu çapı $D_{ee} = m (z_{s} + 1)$ olur. Mil delikliyse {{ui shafthub_in_dis_mm}} alanını da doldur.
3. Kamada yalnız milin çapını ve kamanın boyunu gir. Kamanın kesiti standardın tablosundan gelir.
4. Sıkı geçmede geçme çapını, göbeğin dış çapını, boyu ve iki tolerans sınıfını gir.
5. {{ui page_compute}} düğmesine bas.
6. Ana sonuca bak. Dayanım payı en küçük orandır, sınırı hangi kontrolün belirlediği de yanında yazar.

{{shot calc_shafthub_page}}

## Sonucu okumak

{{results calc.shafthub}}

### Kamalı mil

Sınırı çoğu zaman diş yanaklarındaki basınç belirler. Boy iki katına çıkarsa basınç yarıya iner. Ama boyu milin çapından çok büyük yapmak gerçekte işe yaramaz. Yük o zaman torkun girdiği uçta toplanır. Basınç yine büyükse çapı ve diş sayısını artır. Kuvvetin kolu da uzadığı için bu daha etkilidir.

### Kama

A biçimindeki kamanın uçları yuvarlaktır ve yük taşımaz. Taşıyan boy bu yüzden kamanın boyundan kısadır. Göbekteki yuva mildekinden sığdır. Basınç bu yüzden göbekte daha büyüktür. Dayanım payı 1'in çok altındaysa kamayı uzatma, başka bir tür seç.

### Sıkı geçme

Aynı iki tolerans sınıfıyla yapılan parçaların kimi sıkı, kimi gevşek oturur. Uygulama iki uca ayrı ayrı bakar:

- En gevşek çift torku kaymadan taşımalıdır. Kayma kontrolü bu çifti kullanır.
- En sıkı çift göbeği akıtmamalıdır. Gerilme kontrolleri bu çifti kullanır.

Göbeği mile kolayca takmak için ısıtman gerekir. Sonuç tablosu gereken sıcaklığı verir. Sementasyonlu bir dişliyi temperleme sıcaklığına yaklaştırma, çünkü sertliği düşer. Sıcaklık yüksekse mili soğutmayı düşün.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui shafthub_check_spline_pressure}} | Boyu uyarıdaki değere kadar artır. Yetmezse diş sayısını artır. |
| {{ui shafthub_check_spline_shaft_shear}} | Diş sayısını artır ya da milin deliğini küçült. |
| {{ui shafthub_check_key_hub}} | Kamalı mil seç ya da ikinci bir kama koy. |
| {{ui shafthub_check_press_slip}} | Mil için daha sıkı bir tolerans sınıfı seç ya da boyu artır. |
| {{ui shafthub_check_press_hub_stress}} | Göbeğin dış çapını artır ya da daha az sıkı bir geçme seç. |

### Formüller

{{panel calc.shafthub formulas}}

## Örnek

Örnek dişli kutusunun ara mili en çok {{value spline.in.T_Nm}} tork iletmelidir. Milin çapı {{tool calc.shaft}} bölümünde belli oldu. Aynı torku üç bağlantıyla deneyelim.

### Kama

{{given key}}

{{results calc.shafthub key headline}}

{{results calc.shafthub key warnings}}

Göbekteki basınç {{value key.check.key_hub}}, izin verilen değer ise {{value key.limit.key_hub}}. Yeten bir kama, milin çapının üç katından daha uzun olurdu. Kama bu iş için uygun değildir.

### Sıkı geçme

{{given press}}

{{results calc.shafthub press headline}}

{{results calc.shafthub press warnings}}

En gevşek çift yalnız {{value press.check.press_slip}} taşır, en sıkı çift ise {{value press.row.T_max}} taşır. Aynı resimden yapılan iki dişli birbirinden bu kadar farklı olabilir. Göbeği takmak için {{value press.row.T_joint}} sıcaklığa ısıtmak gerekir. Sık kullanılan bir sementasyon çeliği bu sıcaklıkta sertliğini kaybeder.

### Kamalı mil

{{given spline}}

{{results calc.shafthub spline headline}}

{{results calc.shafthub spline checks}}

Dişlerin diş ucu çapı {{value spline.row.D_ee}} çıkar ve milin çapıyla aynıdır. Diş yanaklarındaki basınç {{value spline.check.spline_pressure}} olur ve sınırın altında kalır. Kamalı mil en kısa boyda en büyük dayanım payını verir. Bu mil için onu seçeriz.

## Sınırlar ve sık sorunlar

{{coverage calc.shafthub}}

{{panel calc.shafthub scope}}

### Sık sorulanlar

- **Dayanım payı 0 çıktı, bu ne demek?** En gevşek sıkı geçmede mil ile delik arasında boşluk kalır. Yüzeyler birbirine basmaz ve sürtünme oluşmaz. Mil için daha sıkı bir tolerans sınıfı seç.
- **Sertleştirilmiş bir kamalı mil daha yüksek bir basınca dayanmaz mı?** Dayanabilir. Kaynağını bildiğin bir değer gir ve kaynağı raporuna yaz.
- **Sıkı geçme hızlı dönerse ne olur?** Göbek merkezkaç kuvvetiyle genişler ve basınç düşer. Uygulama yalnız duran bir geçmeyi hesaplar. Hızlı bir milde bunun için fazladan pay bırak.
