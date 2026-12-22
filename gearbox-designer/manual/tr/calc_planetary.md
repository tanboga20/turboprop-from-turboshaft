# {{tool calc.planetary}}

## Ne işe yarar

Güneş, planetler, halka ve taşıyıcıdan oluşan bir kademeyi bütün olarak hesaplar. Güneş giriştir, halka gövdeye bağlıdır,
taşıyıcı çıkıştır. Araç şu sorulara sırayla yanıt verir:

- Bu diş sayıları bir kademe kurar mı, planetler birbirine değmeden yerleşir mi?
- Kademenin oranı kaçtır, taşıyıcı ve planetler hangi hızla döner?
- Güneş–planet ve planet–halka kavramaları torku taşır mı?
- Planetin içindeki makaralı rulman yeterince uzun yaşar mı?

## Ne zaman kullanılır

- Bir planet kademesinin diş sayılarını elle seçerken. Bir oranı veren pek çok takımdan yalnız bir kısmı monte edilebilir;
  araç bunu hesaptan önce söyler.
- Tasarımın planet kademesini açıp planet sayısı, modül ya da genişlik değişince ne olduğuna bakmak için. Değerleri
  {{ui page_from_design}} düğmesi getirir.
- Planet yatağının mı, dişlerin mi sınırda olduğunu görmek için.

Planetleri kaymalı yatakla taşımak istiyorsanız yatağı {{tool calc.plainbearing}} aracında hesaplayın. Profil kaydırmalı bir
kavrama için {{tool calc.gearpair}} aracına geçin.

## Girdiler

{{inputs calc.planetary}}

### Diş sayıları nasıl seçilir

1. Oranı seçin: $i = 1 + z_{r}/z_{s}$. Güneşi küçük tutmak oranı büyütür; ama güneşte çok az diş alttan kesilmeye ve yüksek
   temas gerilmesine yol açar.
2. Planetin diş sayısını oran belirler, siz seçemezsiniz: $z_{p} = (z_{r} - z_{s})/2$ tam sayı olmalıdır.
3. Montajı denetleyin: $(z_{s} + z_{r})/N$ tam sayı değilse eşit aralıklı planetler dişlere aynı anda oturmaz.
4. Planet sayısını artırırken komşu planetlerin uçlarına bakın. Arada bir taşıyıcı direği için de yer kalmalıdır.

### Sonucu en çok değiştirenler

- {{ui planetary_in_Np}}: kuvvet planetlere bölünür. Dört ve beş planette yük eşit dağılmaz; $K_{\gamma}$ alanını boş
  bırakırsanız araç tasarımın tablosundaki büyütmeyi uygular.
- {{ui planetary_in_m_mm}}: diş sayıları aynı kalırsa bütün çaplar onunla büyür. Dişleri en çok bu güçlendirir, kütleyi de
  en çok bu artırır.
- {{ui planetary_in_ns_rpm}}: taşıyıcı hızlandıkça planetler dışarı savrulur ve bu kuvvet planet rulmanına biner. Kuvvet
  hızın karesiyle büyür.
- {{ui planetary_in_mission}}: rulman ömrü bütün görev üzerinden toplanır. Kalkış torku kısa sürse de ömrün büyük bölümünü
  tüketebilir.

### Tasarımdan gelen değerler

Tasarımın her planet kademesi listede bir seçenektir. Dişler, yükler, görev tayfı, planet rulmanının oranları ve
gereksinimler birlikte gelir.

> Not: Tasarımdan alınan bir kademe {{ui planetary_chk_ring_root_form}} kontrolünde bulgu verir ve planet–halka
> dayanımı değerlendirilmez. Nedeni şudur: tasarım halkayı tam diş başıyla keser ve bu dişin ucu planetin dibine biraz girer.
> {{ui planetary_in_dar_mm}} alanını boşaltıp yeniden hesaplayın; araç ucu gereken kadar kısaltır.

## Adım adım

1. Diş sayılarını ve planet sayısını girin. {{ui planetary_in_dar_mm}} alanını boş bırakın; araç halkanın dişini planetin
   dibine değmeyecek kadar kısaltır.
2. Güneşin torkunu ve devrini girin. Önünde paralel bir kademe varsa bunlar o kademenin çarkının tork ve devridir.
3. {{ui page_compute}} düğmesine basın.
4. Yerleşim çizimine bakın: dolu çizgiler taksimat daireleri, kesikli çizgiler diş uçlarıdır. İşaretli açıklık iki komşu
   planetin arasıdır.
5. Listenin başındaki montaj koşulu, eş eksenlilik ve komşu açıklığı kontrolleri geçmeden dayanım sayılarına bakmayın.
6. İki kavramanın güvenliklerini karşılaştırın; hangisi küçükse değişikliği ona göre yapın.
7. {{ui planetary_chk_L10_mis}} ile {{ui planetary_chk_s0}} kontrollerine bakın.

{{shot calc_planetary_page}}

## Sonucu okumak

{{results calc.planetary}}

### Hangi kavrama sınırlar

Güneş her turda planet sayısı kadar yüklenir ve küçük olduğu için temas gerilmesi orada en yüksektir. Halkanın içbükey
yüzü planeti sarar, bu yüzden planet–halka kavramasında temas gerilmesi çok daha düşüktür. Halka bu nedenle daha ucuz
bir çelikten yapılabilir; varsayılan dayanım sınırları bunu gösterir.

Eğilmede en zor durumdaki dişli planettir. Dişi bir turda önce güneşten, sonra halkadan, iki ayrı yönden yüklenir.
{{ui planetary_in_YMp}} bu yüzden 1'in altındadır.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui planetary_chk_assembly}} | Planet sayısını uyarıdaki değere getirin ya da güneşle halkanın dişlerini değiştirin |
| {{ui planetary_chk_coaxial}} | Halkayı uyarıdaki diş sayısına getirin |
| {{ui planetary_chk_neighbour}} | Planet sayısını azaltın; ya da güneşi büyütüp planeti küçültün, oran düşer |
| Güneş–planet çukurlaşması | Modülü ya da genişliği artırın; genişlik karekökle, modül doğru orantıyla etki eder |
| {{ui planetary_chk_rim}} | Planetin çemberini kalınlaştırın; rulman küçülür |
| {{ui planetary_chk_L10_mis}} | Yükü dişliler belirliyorsa genişliği artırın, merkezkaç belirliyorsa planeti hafifletin. Uyarı hangisi olduğunu söyler |
| {{ui planetary_chk_mesh_sweep}} | Az dişli olanın diş sayısını artırın; halkanın uç çapını elle girdiyseniz alanı boşaltın |

> Dikkat: Genişliği artırmak rulmanı her zaman kurtarmaz. Planet genişledikçe ağırlaşır, merkezkaç kuvveti de onunla
> büyür. Hızlı dönen bir taşıyıcıda rulman ömrü bir genişlikten sonra yeniden kısalır.

### Formüller

{{panel calc.planetary formulas}}

## Örnek

Örnek dişli kutusunun ikinci kademesi, {{tool calc.gearpair}} bölümündeki çarktan gelen torku pervaneye götürür. Güneşe
{{value first.in.Ts_Nm}} tork ve {{value first.in.ns_rpm}} devir gelir. Diş sayıları {{value first.in.zs}},
{{value first.in.zp}} ve {{value first.in.zr}}; bunlar sayfanın varsayılan dişleridir.

{{given first}}

{{results calc.planetary first headline}}

Kademe kurulabilir ve oranı {{value first.row.i}} olur: taşıyıcı {{value first.row.n_c}} hızla döner, bir pervane için uygun
bir devirdir. Dayanım ise yetmez. Güneş–planet kavramasının çukurlaşma güvenliği {{value first.check.S_H_sp}} çıkar;
planetin eğilme güvenliği de {{value first.check.S_F2_sp}} ile sınırın biraz altındadır.

{{results calc.planetary first warnings}}

Yalnız genişliği artırarak çukurlaşma güvenliğini sınıra getirmek için dişi yaklaşık iki katına genişletmek gerekirdi, çünkü
genişlik karekökle etki eder. Modülü ve genişliği birlikte, azar azar artırmak daha iyidir.

{{given stage2}}

{{results calc.planetary stage2 headline}}

Şimdi çukurlaşma güvenliği {{value stage2.check.S_H_sp}} ve bütün kontroller geçer. Sonraki bölümlerde şu değerler
gerekecek:

- planet başına teğetsel kuvvet {{value stage2.row.F_t}},
- planet yatağına gelen yük {{value stage2.row.P100}}: dişlilerden {{value stage2.row.F_gear}}, ona dik yönde merkezkaçtan
  {{value stage2.row.F_c}} gelir,
- planetin taşıyıcıya göre devri {{value stage2.row.n_p_rel}}.

Planet rulmanının görev ömrü {{value stage2.check.L10_mis}}, istenen ömrün çok üstündedir. Bu kademeyi rulman değil dişler
sınırlar.

{{drawing calc.planetary stage2 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.planetary}}

{{panel calc.planetary scope}}

### Sık sorulanlar

- **Tasarımdan aldığım kademede rulman ömrü neden hesap izindekinden biraz farklı?** Tasarım rulman katsayısını sabit alır,
  bu araç onu rulmanın kendi ölçülerinden hesaplar. Sayfadaki bir not iki değerin oranını yazar.
- **Halka döndürülüp taşıyıcı sabitlenirse?** Araç yalnız sabit halkayı hesaplar. Sabit taşıyıcılı bir dizide güneş–planet
  ve planet–halka kavramalarını {{tool calc.gearpair}} aracında ayrı ayrı hesaplayın.
- **Altı planet girince dayanım neden hesaplanmıyor?** {{ui planetary_in_Kgam}} alanı boştur ve tasarımın tablosu altı
  planeti kapsamaz. Kaynağını bildiğiniz bir değer girin.
