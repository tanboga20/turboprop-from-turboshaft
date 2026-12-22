# {{tool calc.fits}}

## Ne işe yarar

İç içe geçen iki parçanın toleranslarından, aralarında kalacak en küçük ve en büyük boşluğu ya da sıkılığı hesaplar.
Tolerans harflerini (H7, g6, k5 gibi) mikrometreye çevirir, sonra parçaların çalışma sıcaklığını hesaba katar.

Rulman için ayrı bir kipi vardır: rulman bileziğinin kendi tolerans bandını bilir, geçmenin yüke göre doğru olup olmadığını
söyler ve üreticilerin önerdiği sınıfı yazar.

## Ne zaman kullanılır

- {{tool calc.bearing}} aracında rulman seçildikten sonra, milin ve gövde yuvasının toleransını belirlerken.
- Çizime bir geçme yazmadan önce, iki uçta ne olacağını görmek için.
- Alüminyum ya da magnezyum gövdede, ısınınca geçmenin gevşeyip gevşemediğini görmek için.

Tork taşıyacak bir sıkı geçme için {{tool calc.shafthub}} aracını kullanın: orada basınç, gerilme ve iletilen tork da
hesaplanır.

## Girdiler

{{inputs calc.fits}}

### Harfler ne söyler

Büyük harf deliği, küçük harf mili anlatır. Harf, tolerans bandının anma çapına göre yerini, sayı ise bandın genişliğini
verir; küçük sayı dar bant ve pahalı işleme demektir. H harfi tam anma çapından başlar ve yukarı gider. Bu yüzden H
delikte geçmenin türünü yalnız milin harfi belirler: g gibi harfler boşluk, k, m ve n kararsız bir bölge, p ve sonrası
sıkılık verir.

### Yük hangi bileziğe göre döner

Rulmanda doğru geçmeyi bu soru belirler. Yönü sabit bir yük altında dönen bir milde, iç bileziğin her noktası sırayla yükün
altından geçer: iç bilezik dönen yük alır ve sıkı oturmalıdır. Dış bilezikte yük hep aynı noktadadır: orada küçük bir
boşluk zarar vermez, üstelik ısınan milin eksenel uzamasına izin verir.

Planette durum tersidir: planet döner, yük taşıyıcıya göre sabittir. Bu yüzden orada dış bilezik dönen yük alır.

### Sıcaklık

Gerçek çalışma sıcaklıklarını girin. Yalnız iki parçanın farklı genleşmesi geçmeyi değiştirir. Aynı malzemeden, aynı
sıcaklıkta iki parçada geçme değişmez.

### Tasarımdan gelen değerler

Listede her ana rulmanın mildeki iç bileziği vardır; mil sınıfı, üreticilerin önerdiği sınıfla dolu gelir. Makaralı planet
kademesinde planet deliği de bir denemedir: tasarımda orada ayrı bir dış bilezik yoktur. Gövde yuvası gelmez, çünkü tasarım
gövdeyi içermez. Dış bilezik için türü, çapı ve gövdenin sıcaklığını siz girin.

## Adım adım

1. {{ui fits_in_fits_mode}} listesinden türü seçin: iki sınıf, iç bilezik ya da dış bilezik.
2. Çapı ve tolerans sınıflarını seçin.
3. İki sınıfta, çalışırken istediğiniz geçme türünü seçin. Rulmanda yükün bileziğe göre dönüp dönmediğini, rulman tipini ve
   yük oranını girin.
4. İki parçanın sıcaklığını ve genleşme katsayısını girin.
5. {{ui page_compute}} düğmesine basın.
6. Çizimde iki tolerans bandına ve sağlarındaki geçmeye bakın. Sıcaklık geçmeyi değiştiriyorsa 20 °C'deki ile çalışmadaki
   geçme yan yana durur.
7. Rulmanda uyarılar tablosuna da bakın: seçtiğiniz sınıf üreticilerin önerisinden farklıysa bir bilgi satırı önerilen
   sınıfı yazar.

{{shot calc_fits_page}}

## Sonucu okumak

{{results calc.fits}}

### İşaret

Boşluk artı, sıkılık eksidir. Ana sonuç en gevşek çifttir, yani en büyük delik ile en küçük mil. Artıysa üretilen bazı
çiftler boşluklu demektir; eksiyse bütün çiftler sıkıdır. En sıkı çift de önemlidir: montaj kuvvetini ve bileziğin
genleşmesini o belirler.

### Rulmanda ne aranır

- Dönen yük alan bileziğin ortalaması sıkı olmalıdır. Gevşek bilezik yükün altında yuvasında yavaşça yürür, mili aşındırır
  ve talaş üretir.
- Duran yük alan bileziğin boşluğu sınırlı kalmalıdır. Çok gevşek bilezik eğik oturur ve titrer.
- Sıkılığı gereğinden çok artırmayın: iç bilezik genişler, rulmanın iç boşluğu kapanır ve rulman ısınır.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui fits_check_fit_kind}} | Uyarıdaki sapma değerine uyan bir mil sınıfı seçin |
| {{ui fits_check_ring_tight}} | Sayfanın önerdiği daha sıkı sınıfı seçin |
| {{ui fits_check_ring_play}} | Daha sıkı bir yuva sınıfı seçin; hafif alaşım gövdede yuvaya çelik burç koyun |

### Formüller

{{panel calc.fits formulas}}

## Örnek

{{tool calc.bearing}} bölümünde seçilen makaralı rulmanı yerine oturtalım. Yük oranı, rulmana gelen yükün katalogdaki
dinamik yük sayısına bölümüdür: {{value inner.in.PC}}.

### İç bilezik milde

Mil döner, dişli kuvvetinin yönü sabittir. İç bilezik dönen yük alır.

{{given inner}}

{{results calc.fits inner headline}}

{{results calc.fits inner checks}}

En gevşek çiftte bile sıkılık vardır. Aynı mil, H7 delikli bir dişliye takılsaydı {{value inner.row.PHmin}} ile
{{value inner.row.PHmax}} arasında otururdu, yani bazı dişliler gevşek kalırdı. Rulman deliğinin bandı aşağıya gittiği
için aynı mil rulmanda her zaman sıkıdır.

### Dış bilezik alüminyum gövdede

Dış bilezik duran yük alır. Gövde alüminyumdur ve çalışırken ısınır; bilezik çeliktir.

{{given housing}}

{{results calc.fits housing headline}}

{{results calc.fits housing warnings}}

{{drawing calc.fits housing 1}}

{{value inner.in.T_hole_C}} sıcaklıkta en gevşek çiftin boşluğu {{value housing.row.P20max}} iken ısınınca
{{value housing.row.Pmax}} olur. Alüminyum
çelikten çok genleşir ve boşluğu {{value housing.row.dP}} büyütür. Uyarı daha sıkı bir sınıf önerir; ama o kadar sıkı bir
yuvaya soğukta rulman takmak zorlaşır.

### Çelik burçlu yuva

Uçak dişli kutularında alışılmış çözüm, hafif alaşım gövdeye takılan çelik bir burçtur. Yuva artık çeliktir: dıştaki parçanın
genleşme katsayısını {{value sleeve.in.alpha_hole}} yapalım, öteki girdiler aynı kalsın.

{{results calc.fits sleeve headline}}

Geçme sıcaklıkla değişmez ve boşluk sınırın çok altında kalır. Burcun gövdeye kendi sıkı geçmesi ayrıca hesaplanmalıdır.

## Sınırlar ve sık sorunlar

{{coverage calc.fits}}

{{panel calc.fits scope}}

### Sık sorulanlar

- **k5 mil sıkı geçme midir?** H7 delikte kararsızdır, rulmanda sıkıdır. Tek başına mil sınıfı geçmeyi söylemez.
- **Yük oranını bilmiyorum.** Alanı boş bırakın; araç olağan yük satırını kullanır. Rulman seçildiyse yükü katalogdaki
  dinamik yük sayısına bölün.
- **Seçtiğim sınıf bu çapta tanımlı değil.** ISO 286 her harfi her çapta vermez. Uyarıyı izleyip komşu bir sınıf seçin.
