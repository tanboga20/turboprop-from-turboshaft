# Diş sayısı araması

Bir dişli kutusunun oranı diş sayılarından gelir ve diş sayıları tam sayıdır. Uygulama bu yüzden bir formül çözmez: belirli aralıklardaki bütün diş sayılarını tek tek dener, kurallara uymayanları atar. Geriye kalanların her biri bir **takım**dır ve sonraki adımlarda boyutlandırılır.

## Takım nedir

Bir takım, kutudaki bütün dişlilerin diş sayılarıdır. M1'de bir takım beş sayıdan oluşur: birinci kademenin pinyonu $z_{1}$ ve çarkı $z_{2}$, güneş $z_{s}$, planet $z_{p}$ ve planet sayısı $N$. Çemberin diş sayısı seçilmez. Güneş, planet ve çember aynı eksene oturacaksa kendiliğinden belli olur:

{{formula study.teeth.rules 2}}

M1'in toplam oranı iki kademenin oranlarının çarpımıdır:

{{formula study.teeth.rules 3}}

## Kurallar

### Oran penceresi

Takımın oranı, hedef orana verilen tolerans içinde olmalıdır:

{{formula study.teeth.rules 4}}

### Hunting diş

İki dişlinin diş sayılarının ortak böleni yoksa her pinyon dişi zamanla karşı dişlinin bütün dişleriyle karşılaşır. Buna hunting diş denir. Böyle bir çiftte küçük bir diş hatası hep aynı dişleri aşındırmaz, aşınma bütün dişlere yayılır:

{{formula study.teeth.rules 5}}

Örneğin 20 ve 60 dişli bir çiftte her pinyon dişi hep aynı üç dişle karşılaşır. 20 yerine 19 diş alınırsa bütün dişlerle karşılaşır.

Hunting diş bazı kavramalarda kural, bazılarında tercihtir. Kural olduğu yerde ortak bölenli takım atılır. Tercih olduğu yerde takım kalır, ama seçimde geride kalabilir: {{ref method_selection}}.

| Mimari | Hunting diş |
| --- | --- |
| M0 | Tercih. Tek kademeli bir kutuda hedef oran tam sayıysa hunting takım bulunmaz. |
| M1 | Birinci kademede kural, planet kademesinde tercih. |
| M2 | İki planet kademesinde de tercih. |
| M3 | İki kademede de kural. |
| M4 | Tercih. |

### Montaj

Planetler çevreye eşit aralıkla dizilecekse her birinin dişleri hem güneşin hem çemberin dişlerinin arasına oturmalıdır. Bu, ancak güneş ile çemberin diş sayılarının toplamı planet sayısına tam bölünürse olur (Lynwander, Gear Drive Systems, bölüm 9):

{{formula study.teeth.rules 6}}

### Komşu planetler arasındaki boşluk

Planet sayısı arttıkça planetler birbirine yaklaşır. İki komşu planetin dişlerinin uçları arasında en az $c_{min}$ modül boşluk kalmalıdır (Dudley's Handbook of Practical Gear Design and Manufacture, bölüm 22, denklem 22.4):

{{formula study.teeth.rules 7}}

Modül henüz bilinmediği için bu kural boşluğu modülün katı olarak ölçer. Milimetre olarak ikinci bir boşluk kuralı da vardır; o, modül seçilirken denetlenir, çünkü planetlerin arasına taşıyıcının direkleri de sığmalıdır.

## Süzgeçlerin sonucu

Kurallar sırayla uygulanır. {{tool design.trace}} aracındaki diş sayısı adımı her kuraldan sonra kaç takım kaldığını yazar. T700 çalışmasında sayılar şöyledir:

| Süzgeç | Kalan takım |
| --- | --: |
| Aranan bütün takımlar | {{value study.teeth.rules.n_space}} |
| Oran penceresi | {{value study.teeth.rules.n_ratio}} |
| Birinci kademede hunting diş | {{value study.teeth.rules.n_hunt_1}} |
| Montaj | {{value study.teeth.rules.n_assembly}} |
| Komşu planet boşluğu | {{value study.teeth.rules.n_gap}} |

En çok takımı oran penceresi atar. Hiç takım kalmazsa ilk bakılacak yer burasıdır: pervane devrini biraz değiştirmek hedef oranı, dolayısıyla uygun takımları değiştirir.

İki kademeli M2 ve M3'te arama iki adımda yapılır. Önce bir kademenin kurallarına uyan takımlar bulunur. Sonra toplam oranı hedefe uyan takımlar ikişer ikişer eşlenir; uygulama bunlara takım çifti der.

## Arama aralıkları

Diş sayısı aralıklarının alt ucu diş biçiminden, üst ucu ölçüden gelir. Çok az dişli bir dişlide kesici takım diş dibini oyar ve diş zayıflar; buna alttan kesilme denir. Profil kaydırması olmayan düz bir dişlide sınır, 20° kavrama açısında 17 diş dolayındadır (Dudley's Handbook, 4. baskı, bölüm 9.1.2):

$z_{min} = \frac{2}{\sin^{2}\alpha_{n} }$

Uygulama profil kaydırması yapmaz. M1'in planet aralığı bu sınırın biraz altından başlar, bu yüzden aramada alttan kesik planetler de bulunabilir. Seçilen tasarımda böyle bir dişli varsa hesap izinin varsayımları bunu söyler. Profil kaydırmalı bir çifti {{tool calc.gearpair}} aracında inceleyebilirsiniz.

Her mimarinin aralıkları hesap izinin diş sayısı adımında, girdi tablosunda yazar. Planet sayısı da bir arama değişkenidir: {{param planet_counts}} girdisinde verdiğiniz her sayı ayrı ayrı denenir. En az 3, en çok 5 planet aranabilir, çünkü yükün planetlere nasıl dağıldığını veren tablo bu sayıları kapsar (AGMA 6123-C16, Tablo 7).
