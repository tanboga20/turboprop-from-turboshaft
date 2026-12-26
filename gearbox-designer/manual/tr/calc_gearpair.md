# {{tool calc.gearpair}}

## Ne işe yarar

Bu sayfa birlikte çalışan iki silindirik dişliyi hesaplar. Çift iki dış dişliden ya da bir pinyon ile bir halkadan oluşur. Halka, dişleri içe bakan dişlidir. Sayfa iki ayrı soruyu yanıtlar:

- **Geometri:** Bu iki dişli üretilebilir, takılabilir ve kesintisiz kavrar mı? Bunu alttan kesilme, girişim, diş ucu kalınlığı, kavrama oranı ve diş boşluğu kontrolleri söyler.
- **Dayanım:** Diş yanağı çukurlaşmaya, diş dibi kırılmaya karşı yeterli mi? Emniyet katsayıları sürekli tork ve kısa süreli tork için ayrı ayrı hesaplanır. Kısa süreli tork, anma torkunu aşan ve yalnız kısa bir süre izin verilen torktur.

Sonuç tablosunda üç diş kuvveti vardır: $F_{t}$, $F_{r}$ ve $F_{a}$. Mil ve rulman hesapları bu kuvvetlerle başlar. Bir dişli kutusunu elle hesaplayacaksan bu yüzden önce bu sayfayı aç.

## Ne zaman kullanılır

- Tasarımın bir kavramasını tek başına incelemek için kullan. {{ui page_from_design}} düğmesi tasarımdaki her kavramayı kendi değerleriyle getirir.
- Tasarımın denemediği bir seçeneği görmek için kullan. Profil kaydırma, kısaltılmış diş ucu, önceden belli bir eksen aralığı ve diş kalınlığı sapmaları böyle seçeneklerdir.
- Bir planet kademesinin profil kaydırmalı kavramasını hesaplamak için kullan. Kaydırmasız kademenin bütünü {{tool calc.planetary}} sayfasındadır.

Bu sayfada yaptığın değişiklik tasarıma yazılmaz. Tasarım kendi dişlerini kendi arar. Burada bulduğun çifti raporunda ayrı bir hesap olarak ver.

## Girdiler

{{inputs calc.gearpair}}

### Sonucu en çok değiştirenler

| Girdi | Neyi değiştirir |
| --- | --- |
| {{ui gearpair_in_T1_Nm}} | Tork iki katına çıkarsa diş dibi emniyet katsayısı yarıya iner. Çukurlaşma emniyet katsayısı daha az düşer, çünkü torkun kareköküyle ters orantılıdır. |
| {{ui gearpair_in_mn_mm}} | Diş sayıları aynı kalırsa çap da büyür. Çukurlaşma emniyet katsayısı modülle, diş dibi emniyet katsayısı yaklaşık modülün karesiyle artar. |
| {{ui gearpair_in_b_mm}} | Çukurlaşma emniyet katsayısı yaklaşık genişliğin kareköküyle artar. Diş dibi emniyet katsayısı yaklaşık genişlikle doğru orantılıdır. |
| {{ui gearpair_in_sHlim1_MPa}}, {{ui gearpair_in_sFlim1_MPa}} | Emniyet katsayılarıyla doğru orantılıdır. Çeliği ve ısıl işlemi temsil eder. |
| {{ui gearpair_in_x1}} | Artı bir değer dişin dibini kalınlaştırır, ucunu inceltir. Böylece alttan kesilmeyi önler. |

### Yük katsayıları ne anlama gelir?

Uygulama bu katsayıları bu sayfada hesaplamaz, değerlerini sen girersin. Dişe gelen gerçek kuvvet, torkun yarıçapa bölünmesiyle bulunan kuvvetten büyüktür. Her katsayı bunun bir nedenini anlatır:

- $K_{A}$: motorun ve pervanenin torku dalgalıdır.
- $K_{v}$: dişler çalışırken titreşir. Hız arttıkça ve diş doğruluğu düştükçe büyür.
- $K_{H\beta}$: yük diş genişliği boyunca eşit dağılmaz, çünkü mil eğilir ve eksenler tam paralel değildir. Diş genişledikçe büyür.
- $K_{H\alpha}$: aynı anda birkaç diş yük taşır, ama yük aralarında eşit bölünmez.
- $K_{\gamma}$: planetler yükü eşit paylaşmaz. Paralel bir kademede 1 kalır.
- $K_{st}$: kısa süreli torkun sürekli torka oranıdır. Yalnız kısa süreli torktaki emniyet katsayılarını değiştirir.

> Dikkat: Diş genişliğini artırdığında uygulama $K_{H\beta}$ değerini kendiliğinden büyütmez. Genişlik pinyonun çapına yaklaşıyorsa bu katsayıyı yeniden seç. Yoksa kazanç olduğundan büyük görünür.

### Eksen aralığı ve profil kaydırma

{{ui gearpair_in_aw_mm}} alanını boş bırakırsan uygulama onu kaydırmalardan bulur. Bir değer girersen kaydırmalar olduğu gibi kalır. Sonuç tablosu o zaman bu aralığın gerektirdiği kaydırma toplamını gösterir.

Dişlileri ölçüsü belli bir gövdeye sığdırmak için şu yolu izle: Önce eksen aralığını gir. Tablodaki kaydırma toplamını oku. Bu toplamı iki dişliye bölüştür ve daha çoğunu dişi az olana ver.

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesinin yanındaki listede tasarımın bütün kavramaları vardır. Bir planet kademesi iki kavrama verir. Diş sayıları, modül, genişlik, pinyonun torku ve devri, katsayılar ve sınırlar tasarımdan gelir. Kaydırmalar 0 olur, çünkü tasarım profil kaydırma kullanmaz.

{{ui gearpair_in_root_method}} listesi de tasarımın sade yöntemine döner. Bu yöntem kaydırmayı hesaba katmaz. Bir kaydırma denemeden önce B yöntemini seç.

Tasarımın planet–halka kavramasında girişim kontrolü {{ui page_state_finding}} çıkar. Girişim, bir dişlinin diş ucunun karşı dişin evolvent olmayan dibine değmesidir. Tasarım halkayı tam diş boyuyla hesaplar. Halkanın diş ucu bu yüzden planetin dibine biraz girer. Bu durumda dayanım değerlendirilmez. Uyarının verdiği çapı {{ui gearpair_in_da2_mm}} alanına yaz ve yeniden hesapla.

## Adım adım

1. {{ui gearpair_in_pair_type}} listesinden çifti seç. İç çiftte çark, halkadır. Diş sayısını artı işaretiyle gir.
2. Diş sayılarını, modülü, helis açısını ve genişliği gir. Kremayer değerlerine dokunma, onlar standart kesiciyi anlatır.
3. Pinyonun sürekli torkunu ve devrini gir. Kısa süreli tork için ayrı bir hesap yapma, onu $K_{st}$ temsil eder.
4. Malzemeyi ve istenen sınırları kontrol et. {{ui gearpair_in_root_method}} listesinde B yöntemi kalsın. Sade yöntem yalnız {{tool design.trace}} sayfasıyla karşılaştırma yaparken gerekir.
5. {{ui page_compute}} düğmesine bas. Sağda ana sonuç, altı emniyet katsayısının çizimi ve tablolar görünür.
6. Önce geometri kontrollerine, sonra dayanıma bak. Geometrisi bozuk bir çiftin dayanımı hesaplanmaz.
7. Bir uyarı varsa ona tıkla. Sayfa, değiştirmen gereken alanı gösterir.
8. $F_{t}$, $F_{r}$ ve $F_{a}$ değerlerini mil ve rulman hesabı için al.

{{shot calc_gearpair_page}}

## Sonucu okumak

{{results calc.gearpair}}

### Dayanım payı

Ana sonuç dayanım payıdır. Her emniyet katsayısı, istenen en küçük değere bölünür. Dayanım payı bunların en küçüğüdür. 1'in altı yetersizdir.

Bu payın yükte ne anlama geldiği, onu belirleyen emniyet katsayısına bağlıdır. Temas gerilmesi yükün kareköküyle büyür. Bu yüzden çukurlaşmada 1,1 pay, torkun yaklaşık 1,2 katına çıkabileceğini gösterir. Diş dibi gerilmesi yükle doğru orantılıdır. Orada 1,1 pay, torkta da 1,1 kattır.

Sementasyonlu hızlı dişlilerde sınırı çoğu zaman çukurlaşma belirler. Diş dibi emniyet katsayısı çok büyük, çukurlaşma emniyet katsayısı sınırdaysa modülü küçültebilirsin. Eksen aralığını aynı tut ve diş sayısını artır. Diş dibindeki fazlalık azalır, kavrama sessizleşir. Çukurlaşma emniyet katsayısı hemen hemen aynı kalır.

### Bir kontrol uygun değilse

| Kontrol | Ne olur? | Ne yapmalı? |
| --- | --- | --- |
| {{ui gearpair_chk_S_H}} | Diş yanağından zamanla parçalar kopar. | Genişliği ya da pinyonun çapını artır. Uyarı gereken genişliği yazar. |
| {{ui gearpair_chk_S_F1}} | Diş dibinden kırılabilir. | Modülü artır. Eksen aralığı değişmesin istiyorsan diş sayısını azalt. |
| {{ui gearpair_chk_undercut1}} | Kesici diş dibinden malzeme alır, diş zayıflar. | Kaydırmayı uyarıdaki değere kadar artır ya da diş ekle. |
| {{ui gearpair_chk_mesh_start1}} | Karşı dişin ucu diş dibine sürter. | Kaydırmayı artır ya da karşı dişlinin diş ucu çapını küçült. |
| {{ui gearpair_chk_tip_thick1}} | İnce uç ısıl işlemde baştan sona sertleşir ve kırılabilir. | Kaydırmayı azalt ya da diş ucu çapını küçült. |
| {{ui gearpair_chk_eps_alpha}} | Bir diş ayrıldığında sonraki diş henüz kavramaya girmemiş olur. | Kaydırma toplamını azalt ya da diş sayısını artır. |
| {{ui gearpair_chk_v}} | Hız, bu sınırın alındığı deneyimin dışına çıkar. | Devri ya da pinyonun çapını azalt. |

Diş ucu ince ama sivri değilse dayanım yine hesaplanır. Dört durumda dayanım hesaplanmaz: kavrama oranı 1'in altındaysa, diş sivriyse, girişim varsa ya da diş boşluğu yoksa. Standart bu çiftleri kapsamaz. Bu durumda tablodaki gerilmeleri kullanma.

### Formüller

{{panel calc.gearpair formulas}}

## Örnek

Hesap bölümlerinin örnekleri aynı küçük dişli kutusunu izler. Türbin milinden gelen güç önce helisel bir çiftten geçer. Sonra bir planet kademesinden geçip pervaneye gider. Bir bölümün sonucu, sonraki bölümün girdisi olur.

Birinci kademenin pinyonu {{value stage1.in.T1_Nm}} tork taşır ve {{value stage1.in.n1_rpm}} devirle döner. Diş sayıları {{value stage1.in.z1}} ve {{value stage1.in.z2}}, modül {{value stage1.in.mn_mm}} olsun. Soru şudur: Diş ne kadar geniş olmalı? Dar bir dişle başlayalım. Diğer girdiler sayfanın varsayılan değerleridir.

{{given narrow}}

{{results calc.gearpair narrow headline}}

Çukurlaşma emniyet katsayısı {{value narrow.check.S_H}} çıkar, oysa en az {{value narrow.limit.S_H}} olmalıdır. Diş dibi emniyet katsayısı ise {{value narrow.check.S_F1}} ile sınırın çok üstündedir. Bu çiftte sınırı diş dibi değil, diş yanağı belirler.

{{results calc.gearpair narrow warnings}}

Uyarı gereken genişliği söyler. Onu yukarı yuvarlayıp yeniden hesaplayalım.

{{given stage1}}

{{results calc.gearpair stage1 headline}}

Çukurlaşma emniyet katsayısı {{value stage1.check.S_H}} olur ve bütün kontroller uygundur. Pinyonun torku aynı kaldığı için diş kuvvetleri değişmez:

- teğetsel kuvvet {{value stage1.row.Ft}},
- radyal kuvvet {{value stage1.row.Fr}},
- eksenel kuvvet {{value stage1.row.Fa}}.

Çarkın {{value stage1.in.z2}} dişi vardır. Ara mil bu yüzden daha yavaş döner ve torku diş sayılarının oranı kadar büyür. Planet kademesinin güneşi bu tork ve devirle başlar. Örnek {{tool calc.planetary}} sayfasında sürer.

## Sınırlar ve sık sorunlar

{{coverage calc.gearpair}}

{{panel calc.gearpair scope}}

### Sık sorulanlar

- **Tasarımdan aldığım kavramada diş dibi emniyet katsayısı neden farklı?** Düğme sade yöntemi seçer, böylece sonuç {{tool design.trace}} sayfasındaki değerle aynı çıkar. {{ui gearpair_in_root_method}} listesinden B yöntemini seçersen standardın ayrıntılı değerini görürsün.
- **Kaydırma girince diş dibi emniyet katsayısı neden değerlendirilmiyor?** Sade yöntem seçilidir ve kaydırmayı hesaba katmaz. B yöntemini seç.
- **Diş boşluğu satırları neden yok?** Boşluk, iki dişlinin de diş kalınlığı sapması girilince hesaplanır. Toleransların boşluğu ne kadar değiştirdiğini {{tool calc.stack}} sayfasında görebilirsin.
- **Ömrü nereye giriyorum?** Ömür, $Z_{NT}$ ve $Y_{NT}$ katsayılarının içindedir. Bu sayfa bu katsayıları yük sayısından bulmaz. Farklı bir ömür için değerlerini ISO 6336'dan okuyup gir. Tasarımdan alınan bir çift, görev profiliyle
  bulunan katsayılarını da getirir.
