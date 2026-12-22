# {{tool calc.gdt}}

## Ne işe yarar

Çizimdeki geometrik tolerans çerçevesini kurmanıza ve okumanıza yardım eder. Üç iş yapar:

- seçtiğiniz karakteristiğin ne istediğini, nasıl ölçüldüğünü ve neyle karıştırıldığını anlatır,
- çerçevenin kurala uyup uymadığını denetler: datum gerekli mi, Ø yazılabilir mi, malzeme koşulu olur mu,
- ölçülen bir parçanın toleransın içinde kalıp kalmadığını söyler, malzeme koşulu varsa bonus toleransı da ekler.

Boyut toleransı bir deliğin ne kadar geniş olduğunu sınırlar. Geometrik tolerans ise nerede durduğunu, ne kadar dik ya da
yuvarlak olduğunu sınırlar. Çapı doğru bir delik yanlış yerde olabilir.

## Ne zaman kullanılır

- Mil, dişli, taşıyıcı ve gövde çizimlerine geometrik tolerans yazarken.
- Ölçme raporundaki bir sapmayı değerlendirirken.
- Bir çerçeveyi öğrenmek için: on dört karakteristiğin açıklaması uygulamadadır.

Araç tolerans değeri önermez. Değer işlevden gelir: rulman üreticisinin oturak için istediği, cıvatanın deliğine
girebilmesi ya da {{tool calc.stack}} aracındaki zincirin kaldırabildiği kadar.

## Girdiler

{{inputs calc.gdt}}

### Tasarımdan gelen değerler

Listede tasarımın parçalarının teknik resmindeki toleranslar vardır. Her biri parçayı, yüzeyi ve karakteristiği söyler. Tolerans
değeri, bölgenin biçimi, malzeme koşulu ve datumlar resim kurallarından gelir. Yüzeyin bir geçme sınıfı varsa boyutun iki sınırı da
gelir. Ölçülen değerler boş kalır, çünkü onları parçada siz ölçersiniz.

### Dört soru

Çerçeveyi şu sırayla kurun:

1. **Neyi sınırlıyorum?** Yüzeyin biçimini mi, yönünü mü, yerini mi, dönerken oynamasını mı? Yanıt karakteristiği verir.
2. **Neye göre?** Biçim toleransı kendi kendine yeter, datum almaz. Yön, yer ve salgı toleransları bir datum ister; dönen
   bir parçada datum çoğu zaman iki rulman oturağının ortak eksenidir.
3. **Bölge nasıl?** Bir eksen her yöne eşit kaçabiliyorsa Ø yazılır. Bir yüzeyin bölgesi iki sınırın arasıdır.
4. **Boyut değişince tolerans da değişebilir mi?** Yalnız montajı güvenceye alan deliklerde evet; Ⓜ bunu söyler.
   Merkezleme ya da rulman oturağında hayır.

### Dişli kutusunda sık kullanılanlar

| Yer | Karakteristik | Neden |
| --- | --- | --- |
| Rulman oturağı | Silindiriklik ve A-B eksenine göre salgı | İnce bilezik oturağın biçimini alır |
| Mil omuzu | Eksene göre eksenel salgı | Rulman eğik oturmasın |
| Dişlinin alın yüzü | Deliğe göre diklik | Diş genişliği boyunca yük eşit dağılsın |
| Taşıyıcının pim delikleri | Ana eksene göre konum | Planetler yükü eşit paylaşsın |
| Gövdedeki iki yatak yuvası | Paralellik ve konum | Eksenler paralel, merkez mesafesi doğru olsun |
| Flanşın cıvata delikleri | Ⓜ ile konum | Bütün cıvatalar girsin |

Bu eşleme uygulamanın önerisidir, bir standardın şartı değildir.

## Adım adım

1. {{ui gdt_in_characteristic}} listesinden karakteristiği seçin ve {{ui page_compute}} düğmesine basın. {{ui gdt_fig_frame}}
   çizimindeki açıklamayı okuyun.
2. Tolerans değerini, bölgenin biçimini, malzeme koşulunu ve datumları girin.
3. Yeniden hesaplayın. Çerçeve kurala uymuyorsa uyarı hangi alanın neden yanlış olduğunu yazar.
4. {{ui gdt_in_feature}} listesinden delik, mil ya da yüzey seçin ve boyutun iki sınırını girin.
5. Ölçülen boyutu girin. Konumda x ve y yönündeki kaçıklığı, ötekilerde cihazın verdiği sapmayı girin.
6. Hesaplayın ve ikinci çizimde ölçülen merkezin bölgenin içinde olup olmadığına bakın.

{{shot calc_gdt_page}}

## Sonucu okumak

{{results calc.gdt}}

### Konumda iki kat

Konum toleransı bir çaptır. Merkez, kuramsal yerinden en çok bu çapın yarısı kadar uzaklaşabilir. Bu yüzden ölçülen sapma,
merkezin kaçıklığının iki katı olarak yazılır. Ölçme raporunda hangisinin verildiğine bakmadan karşılaştırma yapmayın.

### Bonus tolerans

Ⓜ ile yazılan bir delikte tolerans, delik en küçük boyutundayken geçerlidir. Delik büyüdükçe cıvataya yer açılır ve konum
toleransı aynı miktarda büyür. Araç bonusu ölçülen boyuttan bulur.

Sanal boyut, delik en küçükken ve en çok kaçmışken geriye kalan serbest açıklıktır. Bu çapta yapılmış bir mastar deliğe
giriyorsa parça uygundur; tek tek ölçmeye gerek kalmaz.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui gdt_check_size}} | Önce boyutu düzeltin. Küçük delik ve büyük mil işlenerek kurtarılır, tersi kurtarılmaz |
| {{ui gdt_check_deviation}} | Kaçıklığı azaltın; delik için Ⓜ yazılıp yazılamayacağını düşünün |

### Formüller

{{panel calc.gdt formulas}}

## Örnek

{{tool calc.bolt}} bölümündeki halka flanşı gövdeye {{ui choice_thread_M10}} cıvatalarla bağlanır. Flanştaki geçiş deliği
en az {{value mmc.in.gdt_dmin_mm}} çapındadır. Cıvata ile delik arasındaki boşluğu, flanştaki delik ile gövdedeki vida
dişi eşit paylaşsın: her birine {{value mmc.in.gdt_t_mm}} çapında bir konum bölgesi düşer. A datumu flanşın yüzü, B datumu
merkezleme çapıdır.

Ölçülen bir delik {{value rfs.in.gdt_d_mm}} çıkmış, merkezi x ve y yönünde {{value rfs.in.gdt_dx_mm}} ve
{{value rfs.in.gdt_dy_mm}} kaçmıştır. Önce malzeme koşulu yazılmamış olsun.

{{given rfs}}

{{results calc.gdt rfs headline}}

{{results calc.gdt rfs warnings}}

Parça ayrılır. Oysa delik en küçük boyutundan büyüktür ve cıvata yine de girecektir. Aynı deliği, çerçeveye Ⓜ yazılmış olarak yeniden
değerlendirelim.

{{results calc.gdt mmc headline}}

{{results calc.gdt mmc rows}}

Bonus {{value mmc.row.bonus}} olur, izin verilen sapma {{value mmc.row.allowed}} değerine çıkar ve parça geçer. Sanal boyut
{{value mmc.row.virtual}}: en kötü delikte bile cıvataya bu kadar yer kalır. Tek bir işaret, işlevi bozmadan bir parçayı
kurtarmıştır.

{{drawing calc.gdt mmc 2}}

### Rulman oturağı

{{tool calc.fits}} bölümündeki mil oturağına iki rulmanın ortak eksenine göre dairesel salgı yazalım. Burada Ⓜ yazılmaz:
oturak merkezleme yapar, büyük ya da küçük olması eksenin kaçmasını haklı kılmaz.

{{given seat}}

{{results calc.gdt seat headline}}

{{drawing calc.gdt seat 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.gdt}}

{{panel calc.gdt scope}}

### Sık sorulanlar

- **Aynı çizimi ASME'ye göre okuyan biri farklı anlar mı?** Evet. En önemli fark, biçimin boyut sınırlarının içinde kalıp
  kalmayacağıdır. Antete hangi standardın geçerli olduğunu yazın.
- **Eş eksenlilik mi, salgı mı yazmalıyım?** Dönen bir parçada çoğu zaman salgı yazılır: hem ekseni hem yüzeyi görür ve
  ölçmesi kolaydır.
- **Dişlere geometrik tolerans yazılır mı?** Hayır. Dişler doğruluk sınıfıyla sınırlanır; geometrik tolerans delik, alın
  yüzü ve diş üstü silindiri içindir.
