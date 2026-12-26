# {{tool calc.plainbearing}}

## Ne işe yarar

Bu sayfa bir milin yağ dolu bir yatakta metale değmeden dönüp dönemeyeceğini hesaplar. Kaymalı yatakta yükü bilyalar değil, ince bir yağ filmi taşır. Dönen yüzey yağı dar aralığa sürükler ve film böyle oluşur. Film yeterince kalınsa yatak neredeyse hiç aşınmaz. İncelirse yüzeyler birbirine sürter.

Uygulama yükten, devirden, boşluktan ve yağdan dört sonuç bulur:

- filmin en ince yerindeki kalınlığı,
- yatağın sıcaklığı,
- sürtünmeyle kaybolan güç,
- gereken yağ debisi.

## Ne zaman kullanılır

- Planet için makaralı rulman yetmiyorsa ya da daha küçük bir planet istiyorsan kullan.
- Tasarımın kaymalı planet yatağını tek başına incelemek için kullan. {{ui page_from_design}} düğmesi yatağın ölçülerini, yükünü ve yağını getirir. Tasarımda makaralı rulman varsa aynı düğme bir deneme hazırlar.
- Yağ sisteminin debisine karar vermeden önce kullan. Kaymalı yatak, rulmandan çok daha fazla yağ ister.

Bu sayfa sürekli çalışmayı hesaplar. Kalkışta ve duruşta film henüz oluşmamıştır ve yüzeyler aşınır. Bu aşınmayı yatağın malzemesi belirler, onu üreticinin deneyimiyle değerlendir.

## Girdiler

{{inputs calc.plainbearing}}

### Göreli boşluk

Yatağın deliği milden biraz büyüktür. Göreli boşluk $\psi$, bu çap farkının mil çapına oranıdır ve binde olarak yazılır. En önemli seçim budur:

- Küçük boşluk filmi kalınlaştırır, ama yataktan az yağ geçer ve yatak ısınır. Isınan yağ incelir.
- Büyük boşluk yatağı serin tutar. Ama yük altındaki mil yatağa yaklaşır ve film incelir.

Girdiğin değer 20 °C içindir. Bronz yatak çelik milden daha çok genleşir, boşluk bu yüzden çalışırken büyür. Sonuç tablosunda çalışma sıcaklığındaki göreli boşluğu görürsün.

### Üç devir

Filmi, milin ve yatağın yük yönüne göre dönmesi oluşturur. Uygulama bu yüzden üç devir ister:

| Yatak | {{ui plainbearing_in_nJ_rpm}} | {{ui plainbearing_in_nB_rpm}} | {{ui plainbearing_in_nF_rpm}} |
| --- | --- | --- | --- |
| Mil döner, yatak gövdede durur, yükün yönü değişmez. | milin devri | 0 | 0 |
| Planet, duran bir pimin üstünde döner. | 0 | planetin taşıyıcıya göre devri | 0 |

Planet satırında taşıyıcının üstünden bakılır. Oradan bakınca pim durur, yükün yönü değişmez ve planet döner.

### Isıyı ne taşır?

Dişli kutusunda ısıyı basınçla verilen yağ taşır. {{ui choice_pb_feed_force_feed}} seçeneğini kullan. Yağın giriş sıcaklığını, besleme basıncını ve yağ deliğinin çapını gir. {{ui choice_pb_feed_convection}} seçeneği, yağı kendi içinde kalan yavaş yataklar içindir. O seçenek gövdenin yüzeyini ister.

### Tasarımdan gelen değerler

Tasarımın her planet kademesi listede bir yataktır. Tasarımın planet yatağı kaymalıysa ölçüler, boşluk, yağ ve yük tasarımdan gelir. Makaralıysa gelen değerler yalnız bir denemedir. O zaman çap olarak pim çapı, genişlik olarak makara boyu gelir. Boşluk ve yağ sayfadaki gibi kalır.

## Adım adım

1. Çapı, genişliği ve göreli boşluğu gir. Planet yatağında genişlik, dişin genişliğinden büyük olamaz.
2. Yükü ve üç devri gir.
3. Yağın giriş sıcaklığını gir. Viskozite tablosu yatağın içindeki sıcaklığı da kapsamalıdır. Bu sıcaklık giriş sıcaklığından biraz yüksektir.
4. {{ui page_compute}} düğmesine bas.
5. Çizimde basıncın en yüksek yerine ve filmin en ince yerine bak. En ince yer yükün tam altında değildir. Dönüş yönünde biraz ileridedir.
6. Film kalınlığını, ortalama basıncı ve sıcaklığı birlikte değerlendir. Birini düzeltmek diğerini bozabilir.

{{shot calc_plainbearing_page}}

## Sonucu okumak

{{results calc.plainbearing}}

### Film ne kadar kalın olmalı?

Sınır yalnız birkaç mikrometredir. Bu kalınlık yüzeyin pürüzlerini, küçük eksen kaçıklıklarını ve yağdaki parçacıkları karşılar. Milin merkezden kayması $\varepsilon$ ile gösterilir. 0 iken mil yatağın ortasındadır, 1 iken yatağa değer. 1'e yaklaşınca küçük bir yük artışı bile filmi bitirebilir.

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui plainbearing_check_hmin}} | Genişliği ya da çapı artır. Ya da yağı daha serin ver. Uyarı, boşluğu hangi yöne değiştireceğini de söyler. |
| {{ui plainbearing_check_pbar}} | Genişliği ya da çapı artır. Ya da basınç sınırı daha yüksek bir malzeme seç. |
| {{ui plainbearing_check_temperature}} | Besleme basıncını ya da boşluğu artır. Ya da yağın giriş sıcaklığını düşür. |
| {{ui plainbearing_check_laminar}} | Boşluğu ya da devri azalt. Türbülanslı akışta bu yöntem geçerli değildir. |

> Dikkat: Genişliği çaptan çok büyütmek her zaman işe yaramaz. Uzun bir yatakta mil eğilir ve yük yatağın ucunda toplanır. Uygulama bunu hesaplamaz. Planet yataklarında genişlik genellikle çaptan küçüktür.

### Formüller

{{panel calc.plainbearing formulas}}

## Örnek

Örnek dişli kutusunun ikinci kademesinde planetler makaralı rulmanla döner. Aynı planeti kaymalı yatakla deneyelim. Yük ve devir {{tool calc.planetary}} bölümündeki sonuçlardır. İlk denemede çap, makaralı rulmanın pim çapına yakındır. Genişlik de makaraların boyuna yakındır.

{{given trial}}

{{results calc.plainbearing trial headline}}

Filmin en ince yeri {{value trial.check.hmin}}, sınır ise {{value trial.limit.hmin}}. Milin merkezden kayması {{value trial.row.eps}} çıkar, yani pim yatağa çok yakındır. Basınç ve sıcaklık sınırlarının altında kalır.

{{results calc.plainbearing trial warnings}}

Uyarı iki yol gösterir. İkisini birlikte deneyelim: boşluğu küçültelim ve yatağı dişin genişliğine kadar uzatalım. Çapı da biraz büyütelim.

{{given wider}}

{{results calc.plainbearing wider headline}}

{{results calc.plainbearing wider checks}}

Şimdi bütün kontroller uygundur. Ama kayıp büyüktür. Bir yatak sürtünmeyle {{value wider.row.Pf}} kaybeder ve {{value wider.row.Q}} yağ ister. Üç planette bu, üç katına çıkar. Aynı kademenin üç makaralı rulmanı belirgin biçimde daha az kaybeder. O kayıp {{tool calc.efficiency}} bölümündeki örnektedir. Kaymalı yatak ucuz ve uzun ömürlü olabilir, ama daha büyük bir yağ sistemi ister.

{{drawing calc.plainbearing wider 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.plainbearing}}

{{panel calc.plainbearing scope}}

### Sık sorulanlar

- **Boşluğu artırdım, film neden kalınlaşmadı?** Bu, yüke bağlıdır. Ağır yükte küçük boşluk iyidir. Hafif yükte biraz daha büyük boşluk iyi olabilir. Uyarı senin değerlerin için doğru yönü söyler.
- **Bütün devirleri girdim, uygulama neden film oluşmuyor diyor?** Üç devrin etkisi birbirini götürüyordur. Yükün yönü milin yarı hızıyla dönerse de film basınç kuramaz.
- **Rulmandaki ömrün burada karşılığı var mı?** Hayır, yağ filmiyle çalışan bir yatağın hesaplanan bir ömrü yoktur. Film korunduğu sürece yüzeyler aşınmaz. Ömrü, kalkışların sayısı ve yağın temizliği belirler.
