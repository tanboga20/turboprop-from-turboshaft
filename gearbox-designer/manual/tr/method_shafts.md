# Miller ve kritik devir

Miller torku taşır, dişli kuvvetleriyle eğilir ve döner. Uygulama her mil için üç şey hesaplar:

- mili eğen momenti
- bu yükü taşıyan en küçük çapı
- milin titreşmeye başlayacağı devri

## Millerin yükleri

Bir dişli çiftinde kuvvetin üç bileşeni vardır. Teğetsel kuvvet torku iletir. Radyal kuvvet iki dişliyi birbirinden iter. Helisel dişte bir de mil ekseni boyunca iten eksenel kuvvet vardır. Bu kuvvetler mili iki rulmanın arasında eğer. Uygulama dişliyi iki rulmanın tam ortasında sayar. Giriş milinin eğilme momenti şöyledir:

{{formula study.layout.shafts 1}}

Planet kademesinin güneşi eğilmez. Çevresindeki planetlerin kuvvetleri birbirini dengeler ve güneş yalnız tork taşır.

Pervane mili farklıdır. Pervane, dış rulmanın önünde milin ucunda durur. Mili üç yolla eğer:

- **Ağırlığı** mili aşağı çeker. Uçak manevra yaparken bu yük birkaç katına çıkar.
- **1P momenti** hava pervaneye eğik gelince doğar. Aşağı inen pal, yukarı çıkan paldan daha çok çeker. Bu fark mili eğer.
- **Jiroskopik moment** uçak burnunu yukarı aşağı ya da sağa sola çevirirken doğar. Dönen pervane, ekseninin yön değiştirmesine karşı koyar.

Yorulma hesabı sürekli yükleri, limit yük hesabı en büyük yükleri kullanır:

{{formula study.layout.shafts 4}}

{{formula study.layout.shafts 5}}

## Mil çapı

Milin içi boştur. Uygulama küçük bir dış çapla başlar ve çapı adım adım büyütür. Üç koşulu da sağlayan ilk çapı alır:

| Koşul | Neyi kontrol eder? | Neden gerekir? |
| --- | --- | --- |
| Yorulma, $n_{f}$ | Mil sürekli yük altında sınırsız süre dayanır mı? | Dönen milin yüzeyi her turda bir çekilir, bir basılır. Duran bir yükü rahat taşıyan mil bu tekrarla kırılabilir. |
| Akma, $n_{y}$ | Mil limit yükte kalıcı olarak eğrilir mi? | Mil, uçuşta gördüğü en büyük yükten sonra düz kalmalıdır. |
| Kopma, $n_{u}$ | Mil limit yükün belirli bir katında kırılır mı? | Limit yük aşılsa bile mil kopmamalıdır. |

Yorulmada iki gerilme birlikte etki eder. Eğilme gerilmesi her turda yön değiştirir ($\sigma_{a}$). Tork ve eksenel kuvvetin gerilmesi sabittir ($\sigma_{m}$). Goodman doğrusu ikisini tek bir emniyet katsayısında birleştirir (Budynas ve Nisbett, Shigley's Mechanical Engineering Design, 11. baskı, bölüm 6):

{{formula study.layout.shafts 6}}

$S_{ut}$ çeliğin çekme dayanımıdır. $S_{e}$ yorulma sınırıdır. Uygulama yorulma sınırını milin yüzeyine, çapına ve istenen güvenilirliğe göre küçültür. Mil omuzunda ve kama kanalında gerilme artar. Uygulama bunun için her kesitte aynı çentik katsayısını kullanır.

Limit yükte iki koşul vardır:

{{formula study.layout.shafts 7}}

{{formula study.layout.shafts 8}}

T700 örneğinde millerin dış çapları şöyledir:

| Mil | Dış çap |
| --- | --: |
| Giriş mili | {{value study.layout.shafts.d_o,in}} |
| Ara mil | {{value study.layout.shafts.d_o,mid}} |
| Pervane mili | {{value study.layout.shafts.d_o,prop}} |

Üç milde de çapı yorulma belirler. Pervane milinin yorulma emniyet katsayısı {{value study.layout.shafts.n_f,prop}} çıkar. İstenen en küçük değer {{value study.layout.shafts.n_f,min}}.

## Dişli miline sığar mı?

Küçük bir pinyonun diş dibi çapı, milinin çapına yaklaşabilir. Uygulama bunu her düzende kontrol eder:

- **Diş dibi çapı milden küçüktür.** Dişli ne mile geçer ne de milin üstüne açılabilir. Bu tasarım uygun değildir.
- **Dişin altında kalan malzeme incedir.** Dişli ayrı bir parça olamaz, milin üstüne açılır. Mil ile pinyon tek parça olur. Tasarım uygundur. {{tool design.trace}} sayfası hangi dişli olduğunu yazar.

İnceliğin ölçüsü ISO 6336-3:2019'dan gelir. Diş dibinin altındaki malzeme en az 1,2 diş yüksekliği kalın olmalıdır (denklem 68).

## Kritik devir

Her milin bir doğal frekansı vardır. Bu frekans milin kütlesine ve ne kadar zor eğildiğine bağlıdır. Milin devri ona eşit olursa küçük bir dengesizlik bile büyük bir titreşim doğurur. Bu devre kritik devir denir.

Uygulama dişli taşıyan bir mili iki rulmana oturan bir kiriş sayar. Kirişin ortasında bir disk vardır. Diskin ve milin kendi kütlesinin frekanslarını ayrı ayrı bulur, sonra birleştirir (Dunkerley):

{{formula study.layout.critical 1}}

{{formula study.layout.critical 2}}

{{formula study.layout.critical 3}}

Pervane mili ise pervanenin kütlesini ucunda taşır:

{{formula study.layout.critical 4}}

Kritik devir, çalışma devrinden yeterince büyük olmalıdır:

{{formula study.layout.critical 5}}

T700 örneğinde pervane milinin kritik devri {{value study.layout.critical.n_crit,prop}} çıkar. Gereken en küçük değer {{value study.layout.critical.n_lim,prop}}.

> Dikkat: Bu hesapta rulmanlar ve gövde hiç esnemez. Gerçek kritik devir bu yüzden daha düşüktür. Pervane milinde aradaki fark küçükse bu sonuca güvenme.

Pervane yalnız yana gidip gelmez, aynı anda yalpalar da. Mil o zaman dönerken küçük bir daire üzerinde de dolanır. Buna yörünge dönmesi (whirl) denir. Mille aynı yönde ya da ters yönde olabilir. {{tool design.audit}} sayfası iki kritik devri de pervanenin kütlesinden ve atalet momentinden hesaplar:

- **Mille aynı yönde yörünge dönmesi (forward whirl).** Dengesizlik onu her zaman doğurur. Kritik devri, çalışma devrinden aynı ölçüde uzak olmalıdır.
- **Ters yönde yörünge dönmesi (backward whirl).** Kritik devri çok daha düşüktür ve çalışma devirlerinin arasına düşebilir. Dengesizlik onu yalnız rulman yatakları bir yönde öbüründen daha rijitse doğurur. Sayfa bu yüzden bu değeri gösterir ama yargılamaz.

Bu iki devrin hesabı makaralı rulmanların esnemesini de katar (ISO 16281:2025). Gövdenin esnemesini katmaz. ANSYS’te beş motor çözüldü. Gövde esneyince aynı yöndeki kritik devrin 1971 yılının PT6A motorunda %29’u, M601E’de %63’ü kaldı. Diğer üçü bu ikisinin arasındadır. Tam denetim bu yüzden hesabı bir kez de yumuşak bir gövdeyle yapar. Bu gövde her rulmanda 20 kN/mm sertliktedir. Bu değer uygulamanın bir varsayımıdır ve beş motorun en yumuşağından gelir. Yumuşak gövdede istenen uzaklık sağlanmıyorsa sayfa sonucu kesin saymaz. O zaman {{tool cad.ansys}} sayfasının yazdığı `4_PERVANE.bat` dosyasını çalıştır.

## Bu adımda neye bakılmaz?

Bu adım çapları yalnız dayanıma göre bulur. Dayanıklı bir mil yine de çok eğilebilir. O zaman üstündeki dişliler tam kavramaz. Uygulama bu yüzden seçilen tasarımda çok eğilen mili sonradan kalınlaştırır. Bu da yetmezse {{tool design.result}} sayfası uyarı verir. Bu uyarıyı görürsen {{tool calc.shaft}} sayfasını aç ve mili tasarımdan al. Orada sehimi, mil eğimini ve kritik devri kendi ölçülerinle hesaplarsın.

Milin göbeğe nasıl bağlanacağını {{tool calc.shafthub}} sayfasında hesaplarsın. Bütün aktarma hattının burulma titreşimi {{tool advanced.torsion}} sayfasındadır.
