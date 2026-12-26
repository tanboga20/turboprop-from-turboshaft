# {{tool calc.fits}}

## Ne işe yarar

Bu sayfa, bir mil ile bir delik bir araya gelince ne olacağını hesaplar. Aralarında boşluk mu kalır, yoksa mil sıkı mı oturur? Uygulama H7, g6 ya da k5 gibi tolerans sınıflarını mikrometreye çevirir. Sonra parçaların çalışma sıcaklığını hesaba katar.

Rulman için ayrı bir seçenek vardır. Uygulama rulman bileziklerinin kendi tolerans aralığını bilir. Geçmenin yüke uygun olup olmadığını söyler ve üreticilerin önerdiği sınıfı yazar.

## Ne zaman kullanılır

- {{tool calc.bearing}} sayfasında rulmanı seçtikten sonra kullan. Milin ve gövdedeki yuvanın toleransını burada seçersin.
- Resme bir geçme yazmadan önce kullan. En gevşek ve en sıkı çiftte ne olacağını görürsün.
- Alüminyum ya da magnezyum gövdede kullan. Geçmenin ısınınca gevşeyip gevşemediğini görürsün.

Tork taşıyacak bir sıkı geçme için {{tool calc.shafthub}} sayfasını kullan. O sayfa basıncı, gerilmeyi ve taşınan torku da hesaplar.

## Girdiler

{{inputs calc.fits}}

### Harfler ne söyler?

Büyük harf deliği, küçük harf mili anlatır. Harf, tolerans aralığının anma çapına göre yerini verir. Sayı aralığın genişliğini verir. Küçük sayı dar aralık ve pahalı işleme demektir.

H harfi tam anma çapından başlar ve yukarı gider. H delikte geçmenin türünü bu yüzden yalnız milin harfi belirler. Harf g ise geçme boşlukludur. Harf k, m ya da n ise ara geçme olur. Ara geçmede bazı çiftler boşluklu, bazıları sıkıdır. Harf p ya da daha sonraki bir harfse geçme sıkıdır.

### Yük bileziğin çevresini dolaşıyor mu?

Rulmanda doğru geçmeyi bu soru belirler. Mil dönerken yükün yönü değişmiyorsa iç bileziğin her noktası sırayla yükün altından geçer. İç bilezik o zaman dönen yük alır ve sıkı oturmalıdır. Dış bilezikte ise yük hep aynı noktadadır. Orada küçük bir boşluk zarar vermez. Bu boşluk, ısınan milin eksen boyunca uzamasına da izin verir.

Planette durum tersidir. Planet döner, yük ise taşıyıcıya göre hep aynı yöndedir. Orada dönen yükü bu yüzden dış bilezik alır.

### Sıcaklık

Gerçek çalışma sıcaklıklarını gir. Geçme yalnız iki parça farklı genleşirse değişir. Malzemeleri ve sıcaklıkları aynıysa geçme değişmez.

### Tasarımdan gelen değerler

Listede her ana rulmanın mildeki iç bileziği vardır. Mil sınıfı, üreticilerin önerdiği sınıfla dolu gelir. Planetleri makaralı rulmanla dönen bir kademede planet deliği de listededir. Bu satır yalnız bir denemedir, çünkü tasarımda orada ayrı bir dış bilezik yoktur. Gövdedeki yuvalar listede yoktur. Dış bilezik için türü, çapı ve gövdenin sıcaklığını sen gir.

## Adım adım

1. {{ui fits_in_fits_mode}} listesinden türü seç: iki sınıf, iç bilezik ya da dış bilezik.
2. Çapı ve tolerans sınıflarını seç.
3. İki sınıf seçtiysen çalışırken istediğin geçme türünü de seç. Rulman seçtiysen bileziğin gördüğü yükü, rulman tipini ve yük oranını gir.
4. İki parçanın sıcaklığını ve ısıl genleşme katsayısını gir.
5. {{ui page_compute}} düğmesine bas.
6. Çizimde iki tolerans aralığına ve sağlarındaki geçmeye bak. Sıcaklık geçmeyi değiştiriyorsa iki geçme yan yana durur. Biri 20 °C içindir, diğeri çalışma sıcaklığı içindir.
7. Rulmanda uyarılara da bak. Seçtiğin sınıf üreticilerin önerisinden farklıysa uygulama önerilen sınıfı yazar.

{{shot calc_fits_page}}

## Sonucu okumak

{{results calc.fits}}

### Artı ve eksi

Artı değer boşluk, eksi değer sıkılık demektir. Ana sonuç en gevşek çiftin boşluğudur. En gevşek çift, en geniş delik ile en ince mildir. Bu değer artıysa üretilen bazı çiftler boşlukludur. Eksiyse bütün çiftler sıkıdır. En sıkı çift de önemlidir. Montaj kuvvetini ve bileziğin ne kadar genişlediğini o belirler.

### Rulmanda nelere bakmalısın?

- Dönen yük alan bilezik ortalama bir çiftte sıkı oturmalıdır. Gevşek bir bilezik yerinde yavaşça döner ve oturduğu yüzeyi aşındırır.
- Duran yük alan bileziğin boşluğu sınırı aşmamalıdır. Çok gevşek bir bilezik eğik oturur ve titrer.
- Gereğinden sıkı bir geçme seçme. İç bilezik genişler, rulmanın iç boşluğu biter ve rulman ısınır.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui fits_check_fit_kind}} | Uyarıdaki sapmaya uyan bir mil sınıfı seç. |
| {{ui fits_check_ring_tight}} | Sayfanın önerdiği daha sıkı sınıfı seç. |
| {{ui fits_check_ring_play}} | Daha sıkı bir yuva sınıfı seç. Hafif alaşım gövdede yuvaya çelik gömlek koy. |

### Formüller

{{panel calc.fits formulas}}

## Örnek

{{tool calc.bearing}} bölümünde seçilen makaralı rulmanın geçmelerini seçelim. Yük oranı, rulmanın yükünün katalogdaki dinamik yük sayısına bölümüdür. Bu örnekte {{value inner.in.PC}} olur.

### İç bilezik milde

Mil döner, dişli kuvvetinin yönü değişmez. İç bilezik dönen yük alır.

{{given inner}}

{{results calc.fits inner headline}}

{{results calc.fits inner checks}}

En gevşek çift bile sıkıdır. Aynı mili H7 delikli bir dişliye taksaydık boşluk {{value inner.row.PHmin}} ile {{value inner.row.PHmax}} arasında olurdu. Yani bazı dişliler gevşek kalırdı. Rulmanın deliği ise anma çapından küçük yapılır. Aynı mil bu yüzden rulmanda her zaman sıkıdır.

### Dış bilezik alüminyum gövdede

Dış bilezik duran yük alır. Gövde alüminyumdur ve çalışırken ısınır. Bilezik çeliktir.

{{given housing}}

{{results calc.fits housing headline}}

{{results calc.fits housing warnings}}

{{drawing calc.fits housing 1}}

En gevşek çiftin boşluğu {{value inner.in.T_hole_C}} sıcaklıkta {{value housing.row.P20max}} kadardır. Isınınca {{value housing.row.Pmax}} olur. Alüminyum çelikten çok genleşir ve boşluğu {{value housing.row.dP}} büyütür. Uyarı daha sıkı bir sınıf önerir. Ama rulmanı o kadar sıkı bir yuvaya soğukta takmak zordur.

### Çelik gömlekli yuva

Uçak dişli kutularında hafif alaşım gövdeye çoğu zaman bir çelik gömlek takılır. Yuva artık çeliktir. Dıştaki parçanın genleşme katsayısını {{value sleeve.in.alpha_hole}} yapalım, diğer girdiler aynı kalsın.

{{results calc.fits sleeve headline}}

Geçme sıcaklıkla değişmez. Boşluk da sınırın çok altında kalır. Gömleğin gövdedeki sıkı geçmesini ayrıca hesapla.

## Sınırlar ve sık sorunlar

{{coverage calc.fits}}

{{panel calc.fits scope}}

### Sık sorulanlar

- **k5 mil sıkı geçme midir?** Bu, deliğe bağlıdır. H7 bir delikte ara geçme verir, rulmanda sıkı oturur. Yalnız mil sınıfına bakarak geçmeyi söyleyemezsin.
- **Yük oranını bilmiyorum, ne yapmalıyım?** Alanı boş bırak. Uygulama olağan yükün satırını kullanır. Rulmanı seçtiysen yükü katalogdaki dinamik yük sayısına böl.
- **Seçtiğim sınıf neden bu çapta tanımlı değil?** ISO 286 her harfi her çap için vermez. Uyarıya bak ve yakın bir sınıf seç.
