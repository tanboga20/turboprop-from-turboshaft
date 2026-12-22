# {{tool calc.plainbearing}}

## Ne işe yarar

Bir milin, yağla dolu bir burcun içinde metal metale değmeden dönüp dönemeyeceğini hesaplar. Kaymalı yatakta yükü
yuvarlanan eleman değil, dönmenin sürüklediği yağ filmi taşır. Film yeterince kalınsa yatak neredeyse aşınmaz; incelirse
yüzeyler birbirine sürter.

Araç yükten, devirden, açıklıktan ve yağdan en küçük film kalınlığını, yatağın sıcaklığını, sürtünme gücünü ve gereken yağ
debisini bulur.

## Ne zaman kullanılır

- Planet yatağı makaralı rulmanla çözülemiyorsa ya da daha küçük bir planet istiyorsanız.
- Tasarımın kaymalı planet yatağını tek başına incelemek için: {{ui page_from_design}} yatağın ölçülerini, yükünü ve yağını
  getirir. Tasarım makaralıysa aynı düğme bir deneme kurar.
- Yağ sisteminin debisini belirlemeden önce: kaymalı yatak rulmandan çok daha fazla yağ ister.

Bu araç sürekli çalışmayı hesaplar. Kalkış ve duruşta film henüz kurulmamıştır; o anlardaki aşınma için burcun malzemesi ve
üretici deneyimi belirleyicidir.

## Girdiler

{{inputs calc.plainbearing}}

### Göreli açıklık

Göreli açıklık $\psi$, burç ile milin çap farkının çapa oranıdır ve bindeyle yazılır. En önemli seçim odur:

- Küçük açıklık filmi kalınlaştırır, ama az yağ geçirir ve yatak ısınır. Isınan yağ incelir.
- Büyük açıklık yatağı serin tutar, ama yük altındaki mil dibe yaklaşır ve film incelir.

Girdiğiniz değer 20 °C içindir. Bronz burç çelik milden çok genleştiği için çalışırken açıklık büyür; sonuçtaki etkin
göreli açıklık bunu gösterir.

### Üç devir

Filmi taşıyan şey, milin ve burcun yük yönüne göre dönüşüdür. Araç bu yüzden üç devir ister:

| Yatak | {{ui plainbearing_in_nJ_rpm}} | {{ui plainbearing_in_nB_rpm}} | {{ui plainbearing_in_nF_rpm}} |
| --- | --- | --- | --- |
| Gövdede duran burç, dönen mil, sabit yük | milin devri | 0 | 0 |
| Duran planet pimi üstünde dönen planet | 0 | planetin taşıyıcıya göre devri | 0 |

Planet satırında gözlemci taşıyıcının üstündedir: pim durur, yük yönü sabittir, planet döner.

### Isının atılması

Dişli kutusunda ısıyı basınçla verilen yağ taşır: {{ui choice_pb_feed_force_feed}} seçeneğini kullanın ve giriş
sıcaklığını, besleme basıncını, delik çapını girin. {{ui choice_pb_feed_convection}} seçeneği, yağı kendi içinde kalan
yavaş yataklar içindir ve gövdenin yüzeyini ister.

### Tasarımdan gelen değerler

Tasarımın her planet kademesi bir yatak verir. Tasarımın planet yatağı kaymalıysa ölçüler, açıklık, yağ ve yük gelir. Makaralıysa
gelen bir denemedir: çap yerine pim çapı, genişlik yerine makara boyu konur, açıklık ve yağ sayfada kalır.

## Adım adım

1. Çapı, genişliği ve göreli açıklığı girin. Planet yatağında genişlik dişin genişliğini geçmez.
2. Yükü ve üç devri girin.
3. Yağın giriş sıcaklığını girin. Viskozite tablosu yatağın içindeki sıcaklığı, yani girişten biraz yukarısını
   kapsamalıdır.
4. {{ui page_compute}} düğmesine basın.
5. Çizimde basınç tepesine ve filmin en ince yerine bakın: en ince yer yükün tam altında değil, dönüş yönünde biraz
   ilerisindedir.
6. Film kalınlığı, ortalama basınç ve sıcaklık kontrollerini birlikte değerlendirin; birini düzeltmek ötekini bozabilir.

{{shot calc_plainbearing_page}}

## Sonucu okumak

{{results calc.plainbearing}}

### Film kalınlığı ve dış merkezlilik

Sınır birkaç mikrometredir. Bu, yüzey pürüzlülüğünün, küçük eksen kaçıklığının ve yağdaki parçacıkların filmin içinde
kalması için gereken paydır. Göreli dış merkezlilik 0 iken mil burcun ortasındadır, 1 iken dibe değer. 1'e yaklaştıkça
filmin payı erir ve küçük bir yük artışı onu tüketir.

### Bulgu çıkarsa

| Kontrol | Ne yapılır |
| --- | --- |
| {{ui plainbearing_check_hmin}} | Genişliği ya da çapı artırın; uyarı açıklığı hangi yöne değiştireceğinizi yazar; daha serin yağ verin |
| {{ui plainbearing_check_pbar}} | Genişliği ya da çapı artırın; basınç sınırı yüksek bir malzeme seçin |
| {{ui plainbearing_check_temperature}} | Besleme basıncını artırın, giriş sıcaklığını düşürün, açıklığı büyütün |
| {{ui plainbearing_check_laminar}} | Açıklığı ya da devri azaltın; akış türbülanslıysa bu yöntem geçerli değildir |

> Dikkat: Genişliği çapa göre büyütmek her zaman kazandırmaz. Uzun bir yatakta mil eğilince yük uçta toplanır ve araç
> bunu görmez. Planet yataklarında genişlik genellikle çaptan küçük kalır.

### Formüller

{{panel calc.plainbearing formulas}}

## Örnek

Örnek dişli kutusunun ikinci kademesinde planetler makaralı rulmanla döner. Aynı planeti kaymalı yatakla deneyelim. Yük ve
devir, {{tool calc.planetary}} bölümündeki sonuçlardır; ilk denemede çap ve genişlik makaralı rulmanın pim çapına ve makara
boyuna yakındır.

{{given trial}}

{{results calc.plainbearing trial headline}}

Film {{value trial.check.hmin}} kalınlığındadır, sınır ise {{value trial.limit.hmin}}. Göreli dış merkezlilik
{{value trial.row.eps}}: pim burcun dibine çok yakındır. Basınç ve sıcaklık sınırın altında kalır.

{{results calc.plainbearing trial warnings}}

Uyarı iki yol gösterir. İkisini birlikte uygulayalım: açıklığı küçültelim, yatağı dişin genişliğine kadar uzatalım. Çapı da
biraz büyütelim.

{{given wider}}

{{results calc.plainbearing wider headline}}

{{results calc.plainbearing wider checks}}

Yatak bütün kontrolleri geçer. Bedeli kayıptadır: tek yatak {{value wider.row.Pf}} sürtünme gücü harcar ve
{{value wider.row.Q}} yağ ister. Üç planette bu üç katıdır. Aynı kademenin üç makaralı rulmanının toplam kaybı
{{tool calc.efficiency}} bölümündeki örnektedir ve belirgin biçimde daha azdır. Kaymalı yatak ucuz ve uzun ömürlü
olabilir, ama yağ sistemi ona göre büyür.

{{drawing calc.plainbearing wider 1}}

## Sınırlar ve sık sorunlar

{{coverage calc.plainbearing}}

{{panel calc.plainbearing scope}}

### Sık sorulanlar

- **Açıklığı artırınca film neden kalınlaşmadı?** Bu, yüke bağlıdır. Ağır yükte küçük açıklık, hafif yükte biraz daha
  büyük açıklık iyidir. Uyarı, girdiğiniz durum için doğru yönü yazar.
- **Bütün devirleri girdim, araç film yok diyor.** Üç devir birbirini götürmüştür. Yük milin yarı hızında dönüyorsa da film
  basınç kuramaz.
- **Makaralı rulmandaki ömrün karşılığı nedir?** Hidrodinamik yatağın hesaplanan bir ömrü yoktur. Film korunduğu sürece
  aşınma olmaz; ömrü kalkış sayısı ve yağın temizliği belirler.
