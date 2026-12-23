# Diş sayılarının aranması

Bir dişli kutusunun oranı diş sayılarından gelir. Diş sayısı ise her zaman tam sayıdır. Bu yüzden doğru diş sayılarını tek bir formül vermez. Uygulama belirli aralıklardaki bütün diş sayılarını tek tek dener ve kurallara uymayanları eler. Kalanları sonraki adımlarda boyutlandırır.

## Diş sayısı seçeneği nedir?

Bir seçenek, dişli kutusundaki bütün dişlilerin diş sayılarıdır. M1 düzeninde bir seçenek beş sayıdan oluşur:

- birinci kademenin pinyonu $z_{1}$
- birinci kademenin çarkı $z_{2}$
- güneş dişli $z_{s}$
- planet dişli $z_{p}$
- planet sayısı $N$

Halkanın diş sayısı seçilmez. Güneş, planet ve halka birbirine oturacaksa bu sayı diğer ikisinden çıkar:

{{formula study.teeth.rules 2}}

M1'in toplam oranı iki kademenin oranlarının çarpımıdır:

{{formula study.teeth.rules 3}}

## Kurallar

### Oran

Seçeneğin oranı hedef orana yakın olmalıdır. Aradaki fark, verdiğin toleransı geçemez:

{{formula study.teeth.rules 4}}

### Aralarında asal diş sayıları

İki dişlinin diş sayılarının 1'den başka ortak böleni yoksa bu sayılar aralarında asaldır. O zaman her pinyon dişi zamanla karşı dişlinin bütün dişleriyle karşılaşır. Bir dişteki küçük bir hata hep aynı dişleri aşındırmaz. Aşınma bütün dişlere yayılır:

{{formula study.teeth.rules 5}}

Örneğin 20 ve 60 dişli bir çiftte her pinyon dişi hep aynı üç dişle karşılaşır. 20 yerine 19 diş alırsan bütün dişlerle karşılaşır.

Bu koşul bazı kavramalarda kural, bazılarında tercihtir. Kural olduğu yerde ortak böleni olan seçenek elenir. Tercih olduğu yerde seçenek kalır, ama sıralamada geride kalabilir: {{ref method_selection}}.

| Düzen | Aralarında asal diş sayıları |
| --- | --- |
| M0 | Tercihtir. Tek kademede hedef oran tam sayıysa böyle bir seçenek bulunmaz. |
| M1 | Birinci kademede kural, planet kademesinde tercihtir. |
| M2 | İki planet kademesinde de tercihtir. |
| M3 | İki kademede de kuraldır. |
| M4 | Tercihtir. |

### Montaj

Planetler çevreye eşit aralıkla dizilir. Her planetin dişleri hem güneşin hem halkanın dişlerinin arasına oturmalıdır. Bunun için güneş ile halkanın diş sayılarının toplamı planet sayısına tam bölünmelidir (Lynwander, Gear Drive Systems, bölüm 9):

{{formula study.teeth.rules 6}}

### Komşu planetler arasındaki boşluk

Planet sayısı arttıkça planetler birbirine yaklaşır. İki komşu planetin diş uçları birbirine değmemelidir. Aralarında en az $c_{min}$ modül boşluk kalır (Dudley's Handbook of Practical Gear Design and Manufacture, bölüm 22, denklem 22.4):

{{formula study.teeth.rules 7}}

Bu adımda modül henüz belli değildir. Bu yüzden kural boşluğu modülün katı olarak ölçer. Modül seçilirken boşluk bir kez de milimetre olarak kontrol edilir. Çünkü planetlerin arasına taşıyıcının direkleri de sığmalıdır.

## Kurallardan sonra kaç seçenek kalır?

Uygulama kuralları sırayla uygular. {{tool design.trace}} sayfasının diş sayısı adımı her kuraldan sonra kalan seçenekleri sayar. T700 örneğinde sayılar şöyledir:

| Uygulanan kural | Kalan seçenek |
| --- | --: |
| Aranan bütün seçenekler | {{value study.teeth.rules.n_space}} |
| Oran | {{value study.teeth.rules.n_ratio}} |
| Birinci kademede aralarında asal diş sayıları | {{value study.teeth.rules.n_hunt_1}} |
| Montaj | {{value study.teeth.rules.n_assembly}} |
| Komşu planetler arasındaki boşluk | {{value study.teeth.rules.n_gap}} |

En çok seçeneği oran kuralı eler. Hiç seçenek kalmazsa önce buraya bak. Pervane devrini biraz değiştir, çünkü hedef oran ve ona uyan diş sayıları da onunla değişir.

M2 ve M3 düzenlerinde aynı türden iki kademe vardır. Arama bu yüzden iki adımda yapılır. Uygulama önce her kademenin kendi kurallarına uyan seçenekleri bulur. Sonra bunları ikişer ikişer eşler ve toplam oranı hedefe uyan çiftleri tutar.

## Hangi diş sayıları denenir?

Diş sayısı aralığının alt ucunu dişin biçimi, üst ucunu dişlinin büyüklüğü belirler. Diş çok azsa kesici, dişin dibinden de malzeme alır. Diş orada zayıflar. Buna alttan kesilme denir. Kavrama açısı 20° olan düz bir dişlide sınır 17 diş dolayındadır. Bu sınır profil kaydırması yoksa geçerlidir (Dudley's Handbook, 4. baskı, bölüm 9.1.2):

$z_{min} = \frac{2}{\sin^{2}\alpha_{n} }$

Uygulama tasarımda profil kaydırması yapmaz. M1'in planet aralığı bu sınırın biraz altından başlar. Bu yüzden aranan seçenekler arasında alttan kesilmiş planetler de olabilir. Seçilen tasarımda böyle bir dişli varsa {{tool design.trace}} sayfasındaki varsayımlar bunu yazar. Profil kaydırması olan bir çifti {{tool calc.gearpair}} sayfasında hesaplayabilirsin.

Her düzenin aralıklarını aynı sayfada, diş sayısı adımının girdi tablosunda bulursun. Planet sayısı da aranır. {{param planet_counts}} girdisine yazdığın her sayı ayrı ayrı denenir. En az 3, en çok 5 planet yazabilirsin. Yükün planetlere nasıl dağıldığını veren tablo bu sayıları kapsar (AGMA 6123-C16, Tablo 7).
