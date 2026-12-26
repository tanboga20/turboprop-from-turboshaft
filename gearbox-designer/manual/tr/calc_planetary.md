# {{tool calc.planetary}}

## Ne işe yarar

Bu sayfa bir planet kademesini bütün olarak hesaplar. Kademede bir güneş, planetler, bir halka ve bir taşıyıcı vardır. Güneş giriştir, taşıyıcı çıkıştır. Halka gövdeye bağlıdır ve dönmez. Sayfa şu soruları sırayla yanıtlar:

- Bu diş sayılarıyla bir kademe kurulabilir mi? Planetler birbirine değmeden yerleşir mi?
- Kademenin çevrim oranı kaçtır? Taşıyıcı ve planetler hangi devirde döner?
- Güneş–planet ve planet–halka kavramaları torku taşır mı?
- Planetin içindeki makaralı rulman yeterince uzun yaşar mı?

## Ne zaman kullanılır

- Bir planet kademesinin diş sayılarını elle seçerken kullan. Bir oranı veren pek çok diş sayısı vardır, ama yalnız bir kısmı takılabilir. Uygulama bunu dayanım hesabından önce söyler.
- Tasarımın planet kademesini değiştirip sonucu görmek için kullan. Planet sayısını, modülü ya da diş genişliğini değiştirebilirsin. Değerleri {{ui page_from_design}} düğmesi getirir.
- Planet rulmanının mı, dişlerin mi sınırı belirlediğini görmek için kullan.

Planetler kaymalı yatakla taşınacaksa yatağı {{tool calc.plainbearing}} sayfasında hesapla. Profil kaydırmalı bir kavrama için {{tool calc.gearpair}} sayfasına geç.

## Girdiler

{{inputs calc.planetary}}

### Diş sayıları nasıl seçilir?

1. Çevrim oranını seç: $i = 1 + z_{r}/z_{s}$. Güneş küçüldükçe oran büyür. Ama az dişli bir güneş alttan kesilir ve üzerindeki temas gerilmesi yükselir.
2. Planetin diş sayısını güneş ve halka belirler: $z_{p} = (z_{r} - z_{s})/2$. Bu sayı tam sayı olmalıdır.
3. Montaj koşuluna bak. $(z_{s} + z_{r})/N$ tam sayı değilse eşit aralıklı planetler yerine takılamaz.
4. Planet sayısını artırırken komşu planetlerin diş uçlarına bak. Aralarında taşıyıcının direği için de yer kalmalıdır.

### Sonucu en çok değiştirenler

- {{ui planetary_in_Np}}: Kuvvet planetlere bölünür. Dört ya da daha çok planette yük eşit dağılmaz. $K_{\gamma}$ alanını boş bırakırsan uygulama, tasarım hesabının tablosundaki değeri alır.
- {{ui planetary_in_m_mm}}: Diş sayıları aynı kalırsa bütün çaplar modülle birlikte büyür. Dişler en çok böyle güçlenir, kütle de en çok böyle artar.
- {{ui planetary_in_ns_rpm}}: Taşıyıcı hızlandıkça planetlerin merkezkaç kuvveti artar. Bu kuvveti planet rulmanı taşır. Kuvvet devrin karesiyle büyür.
- {{ui planetary_in_mission}}: Dişlerin ve planet rulmanının yorulması bütün görev profili boyunca toplanır. Kalkış kısa sürse de büyük torku yüzünden ömrün büyük bölümünü tüketebilir. Kutu bütün ömrünü tam torkta geçiriyorsa {{ui planetary_in_ZNT}} ve {{ui planetary_in_YNT}} alanlarına 0,85 yaz.

### Tasarımdan gelen değerler

Tasarımın her planet kademesi listede bir satırdır. Dişler, yükler, görev profili, planet rulmanının oranları ve istenen sınırlar birlikte gelir.

> Not: Tasarımdan alınan bir kademede bazı sonuçlar {{tool design.trace}} sayfasındakinden biraz farklıdır. Tasarım halkayı tam diş boyuyla hesaplar. Tam boy bir diş planetin dibine değer, bu yüzden bu sayfa halkanın dişlerini gereken kadar kısaltır. Planet–halka kavramasının emniyet katsayıları böyle değişir.

## Adım adım

1. Diş sayılarını ve planet sayısını gir. {{ui planetary_in_dar_mm}} alanını boş bırak. Uygulama halkanın dişlerini planetin dibine değmeyecek kadar kısaltır.
2. Güneşin torkunu ve devrini gir. Önünde paralel bir kademe varsa o kademedeki çarkın torkunu ve devrini yaz.
3. {{ui page_compute}} düğmesine bas.
4. Yerleşim çizimine bak. Dolu çizgiler taksimat daireleridir, kesikli çizgiler diş uçlarıdır. İşaretli ölçü iki komşu planetin arasındaki boşluktur.
5. Kontrollerin başındaki montaj koşuluna, ortak eksene ve komşu planetlere bak. Bunlar uygun değilse dayanım sonuçlarına geçme.
6. İki kavramanın emniyet katsayılarını karşılaştır. Önce küçük olanı düzelt.
7. {{ui planetary_chk_L10_mis}} ve {{ui planetary_chk_s0}} kontrollerine bak.

{{shot calc_planetary_page}}

## Sonucu okumak

{{results calc.planetary}}

### Sınırı hangi kavrama belirler?

Güneşin her dişi bir turda planet sayısı kadar yüklenir. Güneş küçük olduğu için en yüksek temas gerilmesi de oradadır. Halkanın içbükey dişleri planetin dişini sarar. Planet–halka kavramasında temas gerilmesi bu yüzden çok daha düşüktür. Halka bu nedenle daha ucuz bir çelikten yapılabilir. Varsayılan dayanım sınırları da böyle seçilmiştir.

Diş dibinde en zor durumdaki dişli planettir. Planetin dişini bir turda önce güneş, sonra halka zorlar. İki kuvvet dişi ters yönlere eğer. {{ui planetary_in_YMp}} katsayısı bu yüzden 1'den küçüktür.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui planetary_chk_assembly}} | Planet sayısını uyarıdaki değer yap. Ya da güneşin ve halkanın diş sayılarını değiştir. |
| {{ui planetary_chk_coaxial}} | Halkanın diş sayısını uyarıdaki değer yap. |
| {{ui planetary_chk_neighbour}} | Planet sayısını azalt. Ya da güneşi büyüt ve planeti küçült, çevrim oranı o zaman düşer. |
| Güneş–planet kavramasında çukurlaşma emniyeti | Modülü ya da diş genişliğini artır. Emniyet katsayısı modülle doğru orantılı büyür, genişliğin ise kareköküyle. |
| {{ui planetary_chk_rim}} | Planetin jantını kalınlaştır. Planet rulmanı o zaman küçülür. |
| {{ui planetary_chk_L10_mis}} | Yükü dişler belirliyorsa diş genişliğini artır. Merkezkaç kuvveti belirliyorsa planeti hafiflet. Uyarı hangisi olduğunu söyler. |
| {{ui planetary_chk_mesh_sweep}} | Az dişli olanın diş sayısını artır. Halkanın diş ucu çapını elle girdiysen alanı boşalt. |

> Dikkat: Diş genişliğini artırmak rulmanın ömrünü her zaman uzatmaz. Geniş planet ağırdır ve merkezkaç kuvveti de büyür. Hızlı dönen bir taşıyıcıda ömür bir genişlikten sonra yeniden kısalır.

### Formüller

{{panel calc.planetary formulas}}

## Örnek

Bu kademe, örnek dişli kutusunun ikinci kademesidir. {{tool calc.gearpair}} bölümündeki çarkın torkunu pervaneye götürür. Güneşin torku {{value first.in.Ts_Nm}}, devri {{value first.in.ns_rpm}}. Diş sayıları {{value first.in.zs}}, {{value first.in.zp}} ve {{value first.in.zr}}. Bunlar sayfanın varsayılan değerleridir.

{{given first}}

{{results calc.planetary first headline}}

Bu kademe kurulabilir ve çevrim oranı {{value first.row.i}} çıkar. Taşıyıcının devri {{value first.row.n_c}} olur, bu bir pervane için uygundur. Dayanım ise yetmez. Güneş–planet kavramasının çukurlaşma emniyet katsayısı {{value first.check.S_H_sp}} çıkar ve sınırın altında kalır. Planetin diş dibi emniyet katsayısı sınırı ancak aşar: {{value first.check.S_F2_sp}}.

{{results calc.planetary first warnings}}

Çukurlaşma emniyeti diş genişliğinin kareköküyle büyür. Yalnız genişliği artırırsan genişlik yaklaşık 1,7 katına çıkmalıdır. Modülü ve genişliği birlikte biraz artırmak daha iyidir.

{{given stage2}}

{{results calc.planetary stage2 headline}}

Çukurlaşma emniyet katsayısı şimdi {{value stage2.check.S_H_sp}} ve bütün kontroller uygundur. Sonraki bölümler şu değerleri kullanır:

- bir planetin teğetsel kuvveti {{value stage2.row.F_t}},
- planet rulmanının yükü {{value stage2.row.P100}}: dişlerden {{value stage2.row.F_gear}}, ona dik yönde merkezkaçtan {{value stage2.row.F_c}} gelir,
- planetin taşıyıcıya göre devri {{value stage2.row.n_p_rel}}.

Planet rulmanının ömrü {{value stage2.check.L10_mis}} çıkar. Bu, istenen ömrün çok üstündedir. Bu kademenin sınırını rulman değil, dişler belirler.

{{drawing calc.planetary stage2 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.planetary}}

{{panel calc.planetary scope}}

### Sık sorulanlar

- **Tasarımdan aldığım kademede rulmanın ömrü neden {{tool design.trace}} sayfasındakinden biraz farklı?** Tasarım hesabı her rulmanda aynı geometri katsayısını kullanır. Bu sayfa katsayıyı makaraların ölçüsünden hesaplar. Sayfadaki bir not iki ömrü yan yana yazar.
- **Halka döner ve taşıyıcı sabit kalırsa ne yaparım?** Bu sayfa yalnız sabit halkayı hesaplar. Taşıyıcısı sabit bir kademede güneş–planet ve planet–halka kavramalarını {{tool calc.gearpair}} sayfasında ayrı ayrı hesapla.
- **Altı planet girince dayanım neden değerlendirilmiyor?** {{ui planetary_in_Kgam}} alanı boştur ve tasarım hesabının tablosunda altı planet yoktur. Kaynağını bildiğin bir değer gir.
