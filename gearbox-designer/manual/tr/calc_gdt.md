# {{tool calc.gdt}}

## Ne işe yarar

Bu sayfa, teknik resimdeki geometrik tolerans çerçevesini kurmana ve okumana yardım eder. Üç iş yapar:

- Seçtiğin tolerans türünün ne istediğini, nasıl ölçüldüğünü ve neyle karıştırıldığını anlatır.
- Çerçevenin kurallara uyup uymadığını kontrol eder. Datum gerekiyor mu? Ø yazılabilir mi? Malzeme koşulu olabilir mi?
- Ölçülen bir parçanın toleransın içinde kalıp kalmadığını söyler. Malzeme koşulu varsa bonus toleransı da ekler.

Boyut toleransı bir deliğin ne kadar geniş olabileceğini sınırlar. Geometrik tolerans ise deliğin yerini, dikliğini ya da yuvarlaklığını sınırlar. Çapı doğru olan bir delik yanlış yerde olabilir.

## Ne zaman kullanılır

- Mil, dişli, taşıyıcı ve gövde resimlerine geometrik tolerans yazarken kullan.
- Ölçme raporundaki bir sapmanın uygun olup olmadığına bakarken kullan.
- Bir tolerans türünü öğrenmek için kullan. Uygulama on dört türün hepsini açıklar.

Bu sayfa bir tolerans değeri önermez. Değer, parçanın işinden gelir. Rulman üreticisinin oturak için istediği değer bir örnektir. Cıvatanın deliğe girebilmesi başka bir örnektir. {{tool calc.stack}} sayfasındaki zincir de bir sınır verebilir.

## Girdiler

{{inputs calc.gdt}}

### Tasarımdan gelen değerler

Listede, tasarımın parçalarının teknik resimlerindeki toleranslar vardır. Her satır parçayı, yüzeyi ve tolerans türünü söyler. Tolerans değeri, bölgenin biçimi, malzeme koşulu ve datumlar resimden gelir. Yüzeyin bir geçme sınıfı varsa boyutun iki sınırı da gelir. Ölçülen değerler boş kalır, çünkü onları parçada sen ölçersin.

### Dört soru

Çerçeveyi şu sırayla kur:

1. **Neyi sınırlıyorum?** Yüzeyin biçimini, yönünü, yerini ya da dönerken oynamasını sınırlayabilirsin. Tolerans türü buna göre seçilir.
2. **Neye göre?** Biçim toleransı datum almaz. Yön, yer ve salgı toleransları bir datum ister. Dönen bir parçada datum çoğu zaman iki rulman oturağının ortak eksenidir.
3. **Bölge nasıl?** Bir eksen her yöne eşit kaçabiliyorsa Ø yazılır. Bir yüzeyin bölgesi iki sınırın arasıdır.
4. **Boyut değişince tolerans da değişebilir mi?** Bir cıvatanın geçtiği deliklerde değişebilir. Bunu Ⓜ işareti söyler. Merkezleyen bir yüzeyde ve rulman oturağında değişemez.

### Dişli kutusunda sık kullanılanlar

| Yer | Tolerans türü | Neden? |
| --- | --- | --- |
| Rulman oturağı | Silindiriklik ve A-B eksenine göre salgı | İnce bilezik oturağın biçimini alır. |
| Mil omuzu | Eksene göre eksenel salgı | Rulman eğik oturmamalıdır. |
| Dişlinin alın yüzü | Deliğe göre diklik | Yük diş genişliğine eşit dağılmalıdır. |
| Taşıyıcının pim delikleri | Ana eksene göre konum | Planetler yükü eşit paylaşmalıdır. |
| Gövdedeki iki rulman yuvası | Paralellik ve konum | Eksenler paralel, eksen aralığı doğru olmalıdır. |
| Flanşın cıvata delikleri | Ⓜ ile konum | Bütün cıvatalar deliklere girmelidir. |

Bu tablo uygulamanın önerisidir. Bir standardın şartı değildir.

## Adım adım

1. {{ui gdt_in_characteristic}} listesinden türü seç ve {{ui page_compute}} düğmesine bas. {{ui gdt_fig_frame}} çizimindeki açıklamayı oku.
2. Tolerans değerini, bölgenin biçimini, malzeme koşulunu ve datumları gir.
3. Yeniden hesapla. Çerçeve bir kurala uymuyorsa uyarı hangi alanın neden yanlış olduğunu söyler.
4. {{ui gdt_in_feature}} listesinden delik, mil ya da yüzey seç. Sonra boyutun iki sınırını gir.
5. Ölçülen boyutu gir. Konum toleransında x ve y yönündeki kaçıklığı gir. Diğer türlerde ölçme cihazının verdiği sapmayı gir.
6. Yeniden hesapla. İkinci çizimde ölçülen merkezin bölgenin içinde olup olmadığına bak.

{{shot calc_gdt_page}}

## Sonucu okumak

{{results calc.gdt}}

### Konum sapması neden kaçıklığın iki katı?

Konum toleransı bir çaptır. Merkez, olması gereken yerden en çok bu çapın yarısı kadar uzaklaşabilir. Uygulama ölçülen sapmayı bu yüzden merkezin kaçıklığının iki katı olarak yazar. Ölçme raporu bazen kaçıklığı, bazen iki katını verir. Karşılaştırmadan önce hangisi olduğuna bak.

### Bonus tolerans

Ⓜ yazılan bir delikte tolerans, delik en küçük boyutundayken geçerlidir. Delik büyüdükçe cıvataya yer açılır. Konum toleransı da aynı miktarda büyür. Bu artışa bonus denir. Uygulama bonusu ölçülen boyuttan bulur.

Sanal boyut, delik en küçükken ve en çok kaçmışken geriye kalan boş çaptır. Bu çapta bir mastar deliğe giriyorsa deliğin konumu uygundur. Delikleri tek tek ölçmek gerekmez.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui gdt_check_size}} | Önce boyutu düzelt. Küçük bir delik ya da kalın bir mil yeniden işlenebilir. Büyük bir delik ya da ince bir mil işlenerek düzelmez. |
| {{ui gdt_check_deviation}} | Kaçıklığı azalt. Delik bir cıvata içinse Ⓜ yazılıp yazılamayacağına bak. |

### Formüller

{{panel calc.gdt formulas}}

## Örnek

{{tool calc.bolt}} bölümündeki halka flanşı gövdeye {{ui choice_thread_M10}} cıvatalarla bağlanır. Flanştaki deliğin çapı en az {{value mmc.in.gdt_dmin_mm}} olur. Cıvata bu delikten boşlukla geçer. Bu boşluğu flanştaki delik ile gövdedeki vida dişi eşit paylaşsın. Her birine {{value mmc.in.gdt_t_mm}} çapında bir konum bölgesi düşer. A datumu flanşın yüzü, B datumu merkezleme çapıdır.

Bir deliği ölçtük ve çapı {{value rfs.in.gdt_d_mm}} çıktı. Merkezi x yönünde {{value rfs.in.gdt_dx_mm}}, y yönünde {{value rfs.in.gdt_dy_mm}} kaçmıştır. Önce malzeme koşulu yazmayalım.

{{given rfs}}

{{results calc.gdt rfs headline}}

{{results calc.gdt rfs warnings}}

Bu parça uygun değildir. Oysa delik en küçük boyutundan geniştir ve cıvata yine de girer. Şimdi çerçeveye Ⓜ yazalım ve aynı deliği yeniden hesaplayalım.

{{results calc.gdt mmc headline}}

{{results calc.gdt mmc rows}}

Bonus {{value mmc.row.bonus}} olur. İzin verilen sapma {{value mmc.row.allowed}} değerine çıkar ve parça uygun olur. Sanal boyut {{value mmc.row.virtual}} çıkar. En kötü delikte bile cıvataya bu kadar yer kalır. Bu işaret iyi bir parçanın atılmasını önler.

{{drawing calc.gdt mmc 2}}

### Rulman oturağı

{{tool calc.fits}} bölümündeki mil oturağına dairesel salgı yazalım. Datum iki rulmanın ortak eksenidir. Burada Ⓜ yazılmaz, çünkü oturak rulmanı merkezler. Oturağın çapı değişse de eksen kaçmamalıdır.

{{given seat}}

{{results calc.gdt seat headline}}

{{drawing calc.gdt seat 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.gdt}}

{{panel calc.gdt scope}}

### Sık sorulanlar

- **Aynı resmi ASME'ye göre okuyan biri farklı anlar mı?** Evet. En önemli fark, biçimin boyut sınırlarının içinde kalıp kalmayacağıdır. Antete hangi standardın geçerli olduğunu yaz.
- **Eş eksenlilik mi, salgı mı yazmalıyım?** Dönen bir parçada çoğu zaman salgı yazılır. Salgı hem ekseni hem yüzeyi sınırlar ve kolay ölçülür.
- **Dişlere geometrik tolerans yazılır mı?** Hayır. Dişleri doğruluk sınıfı sınırlar. Geometrik tolerans delik, alın yüzü ve diş ucu silindiri içindir.
