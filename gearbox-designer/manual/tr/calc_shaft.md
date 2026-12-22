# {{tool calc.shaft}}

## Ne işe yarar

Bir milin tek bir kesitini ve o milin bütün olarak davranışını denetler. Beş soruya yanıt verir:

- Mil dönerken sürekli değişen eğilme gerilmesi onu yorulmayla kırar mı?
- En büyük yükte kalıcı olarak eğilir ya da kırılır mı?
- Çalışma devri, milin titreşerek eğilmeye başladığı kritik hızdan yeterince uzak mı?
- Dişlinin altında mil, kavramayı bozacak kadar sehim yapar mı?
- Rulman yerlerinde eğim ne kadar?

## Ne zaman kullanılır

- Dişli kuvvetleri belli olduktan sonra, rulmanı ve bağlantıları seçmeden önce. Mil çapı ikisini de belirler.
- Tasarımın bir milini açıp delik çapını, malzemeyi ya da rulman aralığını değiştirmek için.
- Kademeli bir milin en tehlikeli kesitini bulmak için: her kesiti ayrı ayrı girin ve en küçük güvenliği alın.

## Girdiler

{{inputs calc.shaft}}

### Kesitin yüklerini bulmak

Dayanım için gereken moment ve kuvvetleri siz verirsiniz; araç onları mil şemasından çıkarmaz. İki rulmanın ortasında tek
dişli taşıyan bir milde ortadaki kesit için:

- burulma momenti, milin ilettiği torktur,
- eğilme momenti $M = F \cdot L/4$ ile bulunur; $F$ teğetsel ve radyal kuvvetin bileşkesi, $L$ rulman aralığıdır,
- eksenel kuvvet, helisel dişlinin eksenel kuvvetidir.

Sarkık pervanede eğilme momenti, pervanenin ağırlığı ile jiroskopik momentten gelir ve en büyük değeri dış rulmandadır.
Sınır yük alanlarına kısa süreli en büyük değerleri yazın.

### Değişken ve sabit gerilme

Dişli kuvvetinin yönü uzayda sabittir, mil ise döner. Kesitteki bir lif bir turda önce çekilir, sonra basılır. Bu yüzden
eğilme tam değişken gerilmedir ve yorulmayı asıl o yapar. Tork sabit kaldığı için burulma ortalama gerilmeye girer.

### Çentik katsayıları

Kanal, omuz, kamalı mil ve pres geçme gerilmeyi yerel olarak büyütür. {{ui shaft_in_Kf}} ve {{ui shaft_in_Kfs}} bunu
temsil eder; varsayılanlar tasarımın değerleridir ve belli bir kavis yarıçapı için hesaplanmamıştır. Düz bir kesitte
ikisini de 1 yapın. Dar kavisli bir omuzda ise bir çentik çizelgesinden okuduğunuz değeri girin.

### Tasarımdan gelen değerler

Listede tasarımın milleri vardır. Kesitin momentleri ve kuvvetleri, çaplar, rulman aralığı ve malzeme hesap izinden gelir; bu
yüzden sonuç izdeki sayıları verir. Hem dişli hem pervane ya da iki dişli taşıyan bir milde gelen disk kütlesi bir parçanın
kütlesi değildir: iki kütlenin yerini tutan eşdeğer bir değerdir.

## Adım adım

1. {{ui shaft_in_shaft_model}} listesinden modeli seçin: iki rulman arasında dişli ya da sarkık pervane.
2. Çapları ve rulman aralığını girin. Tehlikeli kesit rulman oturağıysa oradaki çapı kullanın.
3. {{ui shaft_in_md_kg}} alanına dişlinin ya da pervanenin kütlesini girin; yalnız kritik hızı etkiler.
4. {{ui shaft_in_Fr_N}} alanına dişliyi iten bileşke kuvveti girin; yalnız sehimi ve eğimi etkiler.
5. Kesitin sürekli yüklerini ve sınır yüklerini girin.
6. {{ui page_compute}} düğmesine basın ve çizimde sehim eğrisine bakın.
7. Dayanım geçtikten sonra sehim ile kritik hıza bakın.

{{shot calc_shaft_page}}

## Sonucu okumak

{{results calc.shaft}}

### Ana sonuç

Ana sonuç üç dayanım güvenliğinin, kendi alt sınırına göre en küçüğüdür. Sehim ve kritik hız bu sayının içinde değildir.
Ana sonuç büyükken bir bulgu görünüyorsa kontrol tablosuna bakın.

### Çap ne kadar etkilidir

Gerilme çapın küpüyle, sehim dördüncü kuvvetiyle azalır. Çapı onda bir büyütmek gerilmeyi yaklaşık dörtte bir, sehimi
yaklaşık üçte bir düşürür. Delik ise ucuz bir hafifletmedir: çapın yarısı kadar bir delik kütlenin dörtte birini alır,
eğilme dayanımını yalnız yaklaşık yüzde altı azaltır.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui shaft_check_n_f}} | Çapı artırın ya da çentiği yumuşatın. Uyarı yaklaşık yeten çapı yazar |
| {{ui shaft_check_n_y}} | Çapı ya da akma dayanımını artırın |
| {{ui shaft_check_critical}} | Rulmanları yaklaştırın, çapı artırın ya da asılı kütleyi azaltın |
| {{ui shaft_check_deflection}} | Rulmanları yaklaştırın; aralığın yarıya inmesi sehimi sekizde bire düşürür |

### Formüller

{{panel calc.shaft formulas}}

## Örnek

Örnek dişli kutusunun ara milini boyutlandıralım. Mil, ilk kademenin çarkını iki rulmanın ortasında taşır ve gücü ikinci
kademenin güneşine iletir. Torku {{value thin.in.T_Nm}}, devri {{value thin.in.n_rpm}}. Enine yük, çarktaki teğetsel ve
radyal kuvvetin bileşkesidir. Eğilme momenti yukarıdaki bağıntıyla {{value thin.in.Malt_Nm}} bulunur. Sınır yükler, tepe
torkunun oranıyla büyütülmüştür. İçinden yağ geçsin diye mil deliktir.

{{given thin}}

{{results calc.shaft thin headline}}

{{results calc.shaft thin warnings}}

Statik güvenlikler yeterlidir ({{value thin.check.n_y}} ve {{value thin.check.n_u}}), yorulma güvenliği ise
{{value thin.check.n_f}} ile sınırın altındadır. Kısa bir aşırı yük bu mili eğmez, ama milyonlarca tur onu kırar. Dönen
millerde sıradan olan budur.

Uyarının verdiği çap dayanıma yeter. Yine de daha büyüğünü seçiyoruz: milin ucuna güneşi bağlayan kamalı mil açılacak ve
rulman oturağının çapı katalogda bulunmalı. Dış çapı {{value seat50.in.do_mm}} yapalım, öteki girdiler aynı kalsın.

{{results calc.shaft seat50 headline}}

{{results calc.shaft seat50 checks}}

Yorulma güvenliği {{value seat50.check.n_f}} olur. Dişlinin altındaki sehim {{value seat50.check.deflection}}, sınır
{{value seat50.limit.deflection}}. Kritik hız çalışma devrinin çok üstündedir; kısa ve kalın miller için bu olağandır.

{{drawing calc.shaft seat50 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.shaft}}

{{panel calc.shaft scope}}

### Sık sorulanlar

- **Mil dayanıyor ama sehim bulgusu var, önemli mi?** Evet. Eğilen mil dişleri açılı kavratır, yük dişin bir ucunda
  toplanır. Dişli hesabındaki yüz yük katsayısı bunun için vardır.
- **İki dişli taşıyan mili nasıl girerim?** Dayanım için her kesitin toplam momentini elle bulup girin. Sehim tek bir
  yükle hesaplanır; büyük kuvveti girin ve sonucu ön değer sayın.
- **Pervane milinde kritik hız çok yüksek çıktı, güvenebilir miyim?** Model rulmanları ve gövdeyi rijit sayar. Gerçek
  kritik hız daha düşüktür; büyük bir pay görmek iyidir ama onu kanıt saymayın.
