# {{tool calc.gearpair}}

## Ne işe yarar

Birlikte çalışan iki silindirik dişliyi hesaplar: iki dış dişliyi ya da bir pinyon ile iç dişli halkayı. İki ayrı soruya
yanıt verir:

- **Geometri:** Bu iki dişli kesilebilir, takılabilir ve kesintisiz kavrar mı? Alttan kesilme, girişim, uç kalınlığı,
  kavrama oranı ve diş boşluğu kontrolleri bunu söyler.
- **Dayanım:** Diş yanağı çukurlaşmaya, diş dibi kırılmaya karşı yeterli mi? Güvenlikler sürekli yük için ve kısa süreli
  tepe yük için ayrı ayrı hesaplanır.

Sonuç tablosundaki üç diş kuvveti ($F_{t}$, $F_{r}$, $F_{a}$) mil ve rulman hesaplarının girdisidir. Bu yüzden elle
yapılan bir dişli kutusu hesabı bu araçla başlar.

## Ne zaman kullanılır

- Tasarımın bir kavramasını tek başına incelemek için: {{ui page_from_design}} düğmesi tasarımdaki her kavramayı kendi
  değerleriyle getirir.
- Tasarımın denemediği bir seçeneği görmek için: profil kaydırma, kısaltılmış uç çapı, önceden belli bir merkez mesafesi,
  diş kalınlığı sapmaları.
- Bir planet kademesinin kaydırmalı kavramasını hesaplamak için. Kaydırmasız kademenin bütünü {{tool calc.planetary}}
  aracındadır.

Bu sayfadaki bir değişiklik tasarıma yazılmaz. Tasarım dişlerini kendi arar; burada bulduğunuz çifti raporunuzda ayrı bir
hesap olarak verin.

## Girdiler

{{inputs calc.gearpair}}

### Sonucu en çok değiştirenler

| Girdi | Neyi değiştirir |
| --- | --- |
| {{ui gearpair_in_T1_Nm}} | Çukurlaşma güvenliği torkun kareköküyle, eğilme güvenliği torkun kendisiyle ters orantılıdır |
| {{ui gearpair_in_mn_mm}} | Diş sayıları aynı kalırsa çap da büyür: çukurlaşma güvenliği modülle, eğilme güvenliği yaklaşık modülün karesiyle artar |
| {{ui gearpair_in_b_mm}} | Çukurlaşma güvenliği yaklaşık genişliğin kareköküyle, eğilme güvenliği yaklaşık genişlikle artar |
| {{ui gearpair_in_sHlim1_MPa}}, {{ui gearpair_in_sFlim1_MPa}} | Güvenliklerle doğru orantılıdır; çeliği ve ısıl işlemi temsil eder |
| {{ui gearpair_in_x1}} | Pozitif değer dişin dibini kalınlaştırır, ucunu inceltir; alttan kesilmeyi önler |

### Yük katsayıları ne anlama gelir

Araç bu katsayıları hesaplamaz, sizden ister. Her biri gerçek yükün, tork bölü yarıçapla bulunan kuvvetten neden büyük
olduğunu anlatır:

- $K_{A}$: motorun ve pervanenin torku dalgalıdır.
- $K_{v}$: dişler çalışırken titreşir. Hız arttıkça ve diş doğruluğu düştükçe büyür.
- $K_{H\beta}$: yük diş genişliğine eşit dağılmaz, çünkü mil eğilir ve eksenler tam paralel değildir. Diş genişledikçe
  büyür.
- $K_{\gamma}$: planetler yükü eşit paylaşmaz. Paralel bir kademede 1 kalır.
- $K_{st}$: kısa süreli en büyük torkun sürekli torka oranıdır, yalnız statik güvenliklere girer.

> Dikkat: Diş genişliğini artırdığınızda araç $K_{H\beta}$ değerini kendiliğinden büyütmez. Genişlik pinyonun çapına
> yaklaşıyorsa bu katsayıyı yeniden düşünün, yoksa kazanç olduğundan büyük görünür.

### Merkez mesafesi ve profil kaydırma

{{ui gearpair_in_aw_mm}} boşsa araç onu kaydırmalardan bulur. Bir değer girerseniz kaydırmalar olduğu gibi kalır ve sonuç
tablosu bu mesafenin gerektirdiği kaydırma toplamını gösterir. Belli bir gövdeye dişli sığdırmak için önce mesafeyi girin,
tablodaki toplamı okuyun, sonra bu toplamı iki dişliye bölüştürün. Az dişli olana daha çoğunu verin.

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesinin yanındaki listede tasarımın bütün kavramaları vardır; bir planet kademesi iki kavrama
verir. Dişler, modül, genişlik, pinyonun torku ve devri, katsayılar ve sınırlar tasarımdan gelir. Kaydırmalar 0 olur, çünkü
tasarım kaydırma kullanmaz. {{ui gearpair_in_root_method}} listesi de tasarımın yaklaşımına döner: bir kaydırma denemeden
önce B yöntemini seçin.

Tasarımın planet–halka kavraması girişim bulgusuyla gelir, çünkü tasarım halkayı tam diş başıyla keser ve ucu planetin dibine
biraz girer. Uyarının verdiği uç çapını {{ui gearpair_in_da2_mm}} alanına yazıp yeniden hesaplayın.

## Adım adım

1. {{ui gearpair_in_pair_type}} listesinden çifti seçin. İç çiftte dişli 2 halkadır; diş sayısı pozitif yazılır.
2. Diş sayılarını, modülü, helis açısını ve genişliği girin. Kremayer değerlerine dokunmayın: standart takımı anlatırlar.
3. Pinyonun sürekli torkunu ve devrini girin. Tepe tork için ayrı bir hesap yapmayın, $K_{st}$ onu temsil eder.
4. Malzemeyi ve ölçütleri denetleyin. {{ui gearpair_in_root_method}} listesinde B yöntemi kalsın; tasarımın yaklaşımı
   yalnız hesap iziyle karşılaştırma yaparken gerekir.
5. {{ui page_compute}} düğmesine basın. Sağda ana sonuç, altı güvenliğin çizimi ve tablolar görünür.
6. Önce geometri kontrollerine, sonra dayanıma bakın: geometrisi bozuk bir çiftin güvenliği değerlendirilmez.
7. Bir uyarı varsa üzerine tıklayın. Sayfa değiştirilecek alanı gösterir.
8. $F_{t}$, $F_{r}$ ve $F_{a}$ değerlerini mil ve rulman hesabı için alın.

{{shot calc_gearpair_page}}

## Sonucu okumak

{{results calc.gearpair}}

### Ana sonuç

Ana sonuç altı güvenliğin en küçüğüdür; her güvenlik kendi alt sınırına bölünmüştür. 1 tam sınırda demektir.

Payın yükteki karşılığı güvenliğin türüne bağlıdır. Temas gerilmesi yükün kareköküyle büyür, bu yüzden çukurlaşma
güvenliğinde 1,1 pay, torkun yaklaşık 1,2 katına kadar artabileceğini gösterir. Eğilme gerilmesi yükle doğru orantılıdır:
orada 1,1 pay, torkta da 1,1 kattır.

Sementasyonlu hızlı dişlilerde sınırı çoğu zaman çukurlaşma belirler. Eğilme güvenliği çok büyük, çukurlaşma güvenliği
sınırdaysa aynı merkez mesafesinde daha küçük modül ve daha çok diş kullanılabilir: eğilmedeki fazlalık harcanır, kavrama
sessizleşir, çukurlaşma güvenliği hemen hemen aynı kalır.

### Bulgu çıkarsa

| Kontrol | Ne olur | Ne yapılır |
| --- | --- | --- |
| {{ui gearpair_chk_S_H}} | Diş yanağından zamanla parçacıklar kopar | Genişliği ya da pinyonun çapını artırın; uyarı gereken genişliği yazar |
| {{ui gearpair_chk_S_F1}} | Diş dibinden kırılır | Modülü artırın; aynı merkez mesafesinde diş sayısını azaltın |
| {{ui gearpair_chk_undercut1}} | Takım diş dibini oyar, diş zayıflar | Kaydırmayı uyarıdaki değere artırın ya da diş ekleyin |
| {{ui gearpair_chk_mesh_start1}} | Karşı dişin ucu diş dibine sürter | Kaydırmayı artırın ya da karşı dişlinin uç çapını küçültün |
| {{ui gearpair_chk_tip_thick1}} | İnce uç ısıl işlemde baştan sona sertleşir ve kırılır | Kaydırmayı azaltın ya da uç çapını küçültün |
| {{ui gearpair_chk_eps_alpha}} | Bir diş bırakmadan öteki kavramaz | Kaydırma toplamını azaltın, diş sayısını artırın |
| {{ui gearpair_chk_v}} | Hız, sınırın alındığı deneyimin dışındadır | Devri ya da pinyonun çapını azaltın |

Uç kalınlığı bir bulgudur ama dayanım yine hesaplanır. Kavrama oranı 1'in altındaysa, diş sivriyse, girişim varsa ya da
dişler boşluksuzsa dayanım hesaplanmaz, çünkü standart bu çiftleri kapsamaz. Bu durumda tablodaki gerilmeleri kullanmayın.

### Formüller

{{panel calc.gearpair formulas}}

## Örnek

Hesap bölümlerinin örnekleri aynı küçük dişli kutusunu izler. Türbin milinden gelen güç önce helisel bir çiftten, sonra bir
planet kademesinden geçip pervaneye gider. Bir bölümün sonucu sonrakinin girdisi olur.

İlk kademenin pinyonu {{value stage1.in.T1_Nm}} tork taşır ve {{value stage1.in.n1_rpm}} devirle döner. Diş sayıları
{{value stage1.in.z1}} ve {{value stage1.in.z2}}, modül {{value stage1.in.mn_mm}} olsun. Soru şudur: ne kadar geniş bir diş
yeter? Dar bir dişle başlayalım. Girdilerin geri kalanı sayfanın varsayılan değerleridir.

{{given narrow}}

{{results calc.gearpair narrow headline}}

Çukurlaşma güvenliği {{value narrow.check.S_H}} çıkar, oysa en az {{value narrow.limit.S_H}} gerekir. Eğilme güvenliği ise
{{value narrow.check.S_F1}} ile sınırın çok üstündedir. Bu dişi kırılma değil, temas sınırlar.

{{results calc.gearpair narrow warnings}}

Uyarı gereken genişliği söyler. Onu yukarı yuvarlayıp yeniden hesaplayalım.

{{given stage1}}

{{results calc.gearpair stage1 headline}}

Çukurlaşma güvenliği {{value stage1.check.S_H}} olur ve bütün kontroller geçer. Pinyonda tork aynı kaldığı için diş
kuvvetleri değişmez:

- teğetsel kuvvet {{value stage1.row.Ft}},
- radyal kuvvet {{value stage1.row.Fr}},
- eksenel kuvvet {{value stage1.row.Fa}}.

Çark {{value stage1.in.z2}} dişli olduğundan ara mil daha yavaş döner ve torku diş sayılarının oranı kadar büyür. Planet
kademesinin güneşi bu tork ve devirle başlar: örnek {{tool calc.planetary}} aracında sürer.

## Sınırlar ve sık sorunlar

{{coverage calc.gearpair}}

{{panel calc.gearpair scope}}

### Sık sorulanlar

- **Tasarımdan aldığım kavramada eğilme güvenliği neden varsayılan yöntemdekinden farklı?** Tasarımdan alınca diş dibi
  tasarımın yaklaşımıyla hesaplanır, böylece hesap izindeki değer çıkar. {{ui gearpair_in_root_method}} listesinden B
  yöntemini seçerseniz standardın ayrıntılı değerini görürsünüz.
- **Kaydırma girince diş dibi güvenlikleri neden değerlendirilmiyor?** Tasarımın yaklaşımı seçilidir ve kaydırmayı bilmez.
  B yöntemini seçin.
- **Diş boşluğu satırları neden yok?** Boşluk, iki dişlinin de diş kalınlığı sapması girilince hesaplanır. Toleransların
  boşluğu ne kadar oynattığını görmek için {{tool calc.stack}} aracını kullanın.
- **Ömrü nereye giriyorum?** Ömür, $Z_{NT}$ ve $Y_{NT}$ katsayılarının içindedir. Araç bu katsayıları yük sayısından
  bulmaz; farklı bir ömür için değerlerini ISO 6336'dan kendiniz okuyup girin.
