# Düzeni seçmek

Bu aşamada uygulama tasarımı bulur, sen de onu değerlendirirsin. En önemli kararın düzendir. Düzen, dişlilerin ve millerin kutu içindeki yerleşimidir. Sonraki bütün parçalar ona bağlıdır.

## Beş düzen

Dişli kutusu bir ya da iki kademeden oluşur. Kademe, devri bir kez düşüren dişli grubudur. İki türü vardır:

- **Kaçık kademe:** Küçük bir dişli büyük bir dişliyi çevirir. İki mil yan yanadır, bu yüzden pervane motor ekseninden kayar.
- **Planet kademesi:** Ortadaki güneş dişlisi, çevresindeki planetleri çevirir. Planetler dıştaki halka dişlinin içinde yuvarlanır. Yük birkaç planete bölünür, bu yüzden kademe küçük ve hafif olur.

| Düzen | Pervane ekseni | Kısaca |
| --- | --- | --- |
| {{ui arch_M0_name}} | Kaçık | En az parça. Tek kademe büyük bir oranı veremez. |
| {{ui arch_M1_name}} | Kaçık | İlk kademe ekseni kaydırır, ikincisi torku büyütür. |
| {{ui arch_M2_name}} | Eş eksenli | Büyük oran verir ve motorla aynı hizada kalır. Parça sayısı fazladır. |
| {{ui arch_M3_name}} | Kaçık | Yük iki yola bölünür. Planet taşıyıcısı yoktur. |
| {{ui arch_M4_name}} | Eş eksenli | Tek kademeli olduğu için kısadır. Oranı sınırlıdır. |

M0–M4 kodları bu uygulamanındır, başka kaynaklarda bulunmaz. Düzenlerin kendisi ise bilinir. Kaynaklarda onları şu adlarla ara:

- **M0:** tek kademeli paralel mil (single-stage parallel shaft)
- **M1:** paralel kademe ve ardından planet kademesi (parallel stage and planetary stage)
- **M2:** iki kademeli planet (two-stage planetary, epicyclic)
- **M3:** torku iki ara mile bölen düzen (split torque, split path)
- **M4:** tek kademeli planet (single-stage planetary)

## Hangi sayfalar?

| Sayfa | Hangi soruya yanıt verir? |
| --- | --- |
| {{tool design.result}} | Ne çıktı ve nelere dikkat etmeliyim? |
| {{tool design.arch}} | Neden bu düzen, neden diğerleri değil? |
| {{tool design.view}} | Neye benziyor ve nasıl dönüyor? |
| {{tool design.trace}} | Bu sayı nereden geldi? |
| {{tool design.validation}} | Uygulama gerçek dişli kutularında ne kadar yanıldı? |
| {{tool design.sensitivity}} | Hangi girdi sonucu en çok etkiliyor? |
| {{tool design.goals}} | En hafif kutu yerine daha verimlisini ya da daha uzun ömürlüsünü mü istiyorum? |
| {{tool design.audit}} | Tasarım havacılıkta aranan koşulların hangilerini geçiyor? |
| {{tool design.compare}} | İki hesap neden farklı çıktı? |
| {{tool design.history}} | Daha önce ne denedim? |
| {{tool design.agb}} | Aksesuarları çeviren kutu nasıl olmalı? |

## Hangi sırayla?

### 1. Önce hesapla, sonra ele

Pervanenin yeri belli değilse {{param architecture}} alanını {{ui choice_architecture_auto}} olarak bırak. Uygulama önce motora uymayan düzenleri çıkarır. Sonra kalan her düzenin en hafif tasarımını bulur.

### 2. Düzenleri karşılaştır

{{shot flow_architecture_table}}

{{tool design.arch}} sayfasında her satır bir düzendir. Şu sütunlara bak:

- {{ui ui_arch_col_mass}}: Bu, düzenin çizilen parçalarının toplam kütlesidir. En hafif düzen ilk sırada durur.
- {{ui ui_arch_col_eta}}: Yüksek verim daha az yakıt ve daha az ısı demektir. Bu sütun sıralamayı etkilemez, onu sen değerlendirirsin.
- {{ui ui_arch_col_label}}: Doğrulanmış bir düzende kademe oranları gerçek bir dişli kutusuyla tutmuştur. Kütle, ömür ve emniyet doğrulanmamıştır. Deneysel bir düzende böyle bir karşılaştırma yoktur ya da tutmamıştır. O sonuca daha temkinli bak.

### 3. Uyarıları tek tek kapat

{{tool design.result}} sayfasındaki her uyarı için üç yoldan birini seç:

1. Uyarıdaki girdiyi düzelt ve yeniden hesapla.
2. İlgili hesap sayfasında o noktayı ayrıntılı incele.
3. Neden kabul ettiğini not al. Rapora bu gerekçeyi yazman gerekecek.

### 4. En etkili girdiyi bul

{{tool design.sensitivity}} sayfası seçtiğin girdileri tek tek değiştirir. Çubuğu en uzun olan girdi sonucu en çok değiştirir. O girdinin değerinden emin olmalısın. Çubuğu kısa bir girdide küçük bir yanlış önemli değildir.

### 5. Başka bir hedefi dene

Uygulama en hafif tasarımı seçer. Senin için verim, ömür, boyut ya da maliyet daha önemliyse {{tool design.goals}} sayfasını aç. Sayfa birkaç tasarım bulur. Her birinin en hafif tasarıma göre ne kazandırdığını ve ne kaybettirdiğini yazar.

### 6. Aksesuar kutusunu hesapla

Dişli kutusu aksesuar çeviriyorsa {{tool design.agb}} sayfasında ikinci kutuyu hesapla. Bu kutu gücünü ana kutudan alır. Sayfa, bu ek yükün ana kutuyu nasıl etkilediğini de yazar. Kutu pervaneyi öne iterse pervane mili ince kalabilir. O zaman {{ui agbpage_again}} düğmesine bas. Uygulama ana kutuyu ikinci kutunun yerini sayarak yeniden hesaplar.

## Vereceğin kararlar

| Karar | Neye bakarsın? | Nasıl düşünmelisin? |
| --- | --- | --- |
| Düzen | Uçaktaki yer, kütle, verim | Fark küçükse az parçalı olanı seç. |
| Planet sayısı | {{ui ui_table_title}} tablosu | Daha çok planet yükü böler, ama parça sayısını artırır. |
| Planet yatağı | Rulman ömrü yetiyor mu? | Rulman sığmıyorsa kaymalı yatağı dene. Onun aşınması hesaplanmaz. |
| Dayanım payı | {{ui design_result_warnings}} bölümü | Pay sınıra çok yakınsa sınırları yükselt. |

Kaymalı yatakta parçaları ince bir yağ filmi ayırır. Makara ya da bilye yoktur.

## Hiç tasarım çıkmazsa

Bazı girdilerle hiçbir düzen bütün kontrolleri geçemez. Uygulama o zaman bir sonuç uydurmaz ve nedenini yazar. Sırasıyla şunları dene:

1. Düzeni ve pervane ekseninin yerini serbest bırak.
2. {{param planet_counts}} alanına 3, 4 ve 5 yaz.
3. Pervane devrini izin verilen aralıkta yükselt. Böylece oran küçülür.
4. Daha dayanıklı bir dişli çeliği seç.

Emniyet sınırlarını düşürmek en son yoldur. O sınırların bir nedeni vardır.

## Devam etmeden önce

- Seçilen düzen uçağa uymalıdır.
- Uyarıların her biri için bir yanıtın olmalıdır.
- {{tool design.audit}} sayfasında hangi koşulların uygun olmadığını görmüş olmalısın.
- Kütleyi ve ömrü en çok hangi girdinin değiştirdiğini bilmelisin.
- Sonuç güncel olmalıdır. Kartta {{ui ui_badge_stale}} yazıyorsa yeniden hesapla.

## Sonraki aşamaya ne geçer?

Seçilen tasarımın diş sayıları, ölçüleri, torkları ve yükleri bütün diğer sayfalara hazır gider. Onları elle taşıman gerekmez. {{ref flow_calculations}} bölümü bu tasarımı parça parça nasıl inceleyeceğini anlatır.
