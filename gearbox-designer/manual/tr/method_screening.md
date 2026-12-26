# Dişli düzenleri

Dişli düzeni, gücün motordan pervaneye hangi dişli kademelerinden geçtiğini anlatır. Uygulama beş düzen bilir. Bu bölüm önce kademe türlerini, sonra beş düzeni anlatır. En sonda uygulamanın uymayan düzenleri nasıl ayırdığını bulursun.

## Kademe türleri

**Paralel kademe.** İki paralel milin üstünde birer dişli vardır. Küçüğüne pinyon, büyüğüne çark denir. Pinyon çarkı döndürür. Devir düşer, tork büyür. Kademenin oranı, çarkın diş sayısının pinyonunkine bölümüdür. İki dişli birbirini ters yönde döndürür. Miller yan yana durur. Çıkış ekseni bu yüzden giriş ekseninden kaçıktır.

Paralel kademenin dişleri düz ya da helisel olabilir. Düz dişler mile paraleldir. Helisel dişler mile göre eğiktir ve yükü birbirine daha yumuşak aktarır. Ama mili ekseni boyunca iten bir kuvvet de verir.

**Planet kademesi.** Ortada güneş dişli, çevresinde planet dişliler, en dışta halka vardır. Halka, dişleri içeride olan dişlidir. Planetler, planet taşıyıcıya bağlı pimlerin üstünde döner. Uygulamanın bütün planet kademelerinde halka gövdeye sabittir. Güç güneşten girer ve taşıyıcıdan çıkar. Yük planetlere bölünür. Bu kademe bu yüzden aynı torku taşıyan bir paralel kademeden küçüktür. Giriş ile çıkış aynı eksendedir ve aynı yönde döner. Kademenin oranı güneşin ve halkanın diş sayısından bulunur:

$i = 1 + z_{r}/z_{s}$

{{shot method_screening_view}}

## Beş düzen

| Düzen | Kademeler | Pervane ekseni | Pervanenin dönüşü | Oran aralığı |
| --- | --- | --- | --- | --: |
| M0 | bir paralel kademe (helisel) | kaçık | motorun tersi | {{value study.arch.screen.i_lo,M0}} – {{value study.arch.screen.i_hi,M0}} |
| M1 | bir paralel kademe (helisel ya da düz) ve bir planet kademesi | kaçık | motorun tersi | {{value study.arch.screen.i_lo,M1}} – {{value study.arch.screen.i_hi,M1}} |
| M2 | iki planet kademesi | motorla aynı | motorla aynı | {{value study.arch.screen.i_lo,M2}} – {{value study.arch.screen.i_hi,M2}} |
| M3 | iki yollu iki paralel kademe (düz) | kaçık | motorla aynı | {{value study.arch.screen.i_lo,M3}} – {{value study.arch.screen.i_hi,M3}} |
| M4 | bir planet kademesi | motorla aynı | motorla aynı | {{value study.arch.screen.i_lo,M4}} – {{value study.arch.screen.i_hi,M4}} |

### M0: tek kaçık helisel kademe

Motor çıkış mili pinyonu döndürür. Pinyon da pervane milindeki çarkı döndürür. En az parçası olan düzen budur. Tek kademe olduğu için oranı küçüktür. Çıkış mili zaten yavaş dönen motorlara uyar. Bu motorların kendi içinde bir redüksiyon vardır. Bu düzenin oran aralığı uygulamanın varsayımıdır.

### M1: kaçık birinci kademe ve planet kademesi

Birinci kademe devri düşürür ve pervane eksenini motorun ekseninden uzaklaştırır. Tork burada büyür. İkinci kademe büyüyen torku birkaç planete bölerek taşır. T700 örneği bu düzendedir. T56-A-1 motorunun dişli kutusu da böyledir. Onun birinci kademesi düz dişlidir (SAE 550075, PDF s. 2).

### M2: eş eksenli iki planet kademesi

İki planet kademesi arka arkaya durur. Birinci kademenin taşıyıcısı ikincinin güneşini döndürür. Motor, dişli kutusu ve pervane aynı eksendedir. İki kademenin oranı çarpılır, toplam oran bu yüzden çok büyük olabilir. PT6A motorunun dişli kutusu böyledir (SAE 710433). Bu düzende en zor yer birinci kademenin planet rulmanlarıdır, çünkü o kademe motorun devrinde çalışır: {{ref method_bearings}}.

### M3: iki yollu kaçık bileşik dişli

Giriş pinyonu, iki yanındaki iki ara mili birden döndürür. İki ara milin pinyonları pervane milindeki aynı büyük çarkı döndürür. Tork iki yola bölünür ve her yol yarısını taşır. CT7 turboprop motorunun dişli kutusu iki yolludur (CT7-5A/7/7E: ASME 84-GT-257, PDF s. 6).

Uygulama torkun iki yola eşit bölündüğünü varsayar. Bunun için giriş pinyonu bir rulmanla sabitlenmemelidir. İki ara milin arasında kendi yerini bulabilmelidir (US 4,312,244). Her ara mil aynı anda iki dişliyle kavrar. Eksen kaçıklığı bu yüzden serbestçe seçilemez. Uygulama dört kavramanın birlikte oturduğu en küçük kaçıklığı arar.

### M4: eş eksenli tek planet kademesi

Motor çıkış mili güneşi, taşıyıcı da pervane milini döndürür. Bu düzen kısa ve hafiftir. Ama oranı, tek bir planet kademesinin verebileceği kadardır.

## Uymayan düzenler nasıl ayrılır?

Uygulama bir düzeni yalnız üç koşulun üçünü de sağlıyorsa hesaplar:

1. **Eksen.** {{param axis_layout}} girdisi düzeninkiyle aynı ya da {{ui choice_axis_layout_any}} olmalıdır.
2. **Dönüş yönü.** {{param prop_rotation}} girdisi düzeninkiyle aynı ya da {{ui choice_prop_rotation_any}} olmalıdır. Her dış kavrama dönüş yönünü çevirir. Halkası sabit bir planet kademesi çevirmez (Lynwander, Gear Drive Systems, bölüm 9).
3. **Oran.** Hedef oran düzenin oran aralığında olmalıdır.

Bir kademenin oran aralığı iki sınırdan gelir. Birincisi uygulamanın aradığı diş sayılarıdır. Bu sayılar sınırlı olduğu için bir kademe her oranı veremez. İkincisi o kademe türü için yayımlanmış oran sınırıdır. Kademenin oranı ikisinin de içinde kalmalıdır. Düzenin oran aralığı, kademelerin sınırlarının çarpımıdır:

{{formula study.arch.screen 2}}

{{formula study.arch.screen 3}}

| Kademe türü | Yayımlanmış oran sınırı | Kaynak |
| --- | --: | --- |
| Paralel, helisel | 1 – 10 | NASA RP-1152, Tablo 1, PDF s. 9 |
| Paralel, düz | 1 – 5 | NASA RP-1152, Tablo 1, PDF s. 9 |
| Planet (halka sabit, çıkış taşıyıcıdan) | 2 – 10 | Lynwander, Gear Drive Systems, bölüm 9 |

Planet kademesi için kaynaklar aynı sınırı vermez. Dudley 3 – 9 yazar (4. baskı, Şekil 9.33). NASA RP-1152 4 – 10 yazar (Tablo 20, PDF s. 59). Uygulama en geniş aralığı kullanır, çünkü uçan bir dişli kutusunda daha küçük bir oran vardır. PT6A'nın ikinci kademesinin oranı 2,83'tür (SAE 710433, Tablo 2, PDF s. 5).

## Bütün düzenler ya da tek düzen

{{param architecture}} girdisinde {{ui choice_architecture_auto}} seçiliyse uygulama uyan bütün düzenleri hesaplar ve karşılaştırır. Tek bir düzen seçersen yalnız onu hesaplar. O düzen de üç koşulu sağlamalıdır.

{{tool design.arch}} sayfası her düzenin durumunu yazar:

| Durum | Anlamı |
| --- | --- |
| {{ui arch_status_ranked}} | Bu düzende aramanın koşullarını sağlayan bir tasarım vardır. Kütlesine göre sıralanmıştır. |
| {{ui arch_status_failed}} | Düzen motora uyar, ama hiçbir diş sayısı seçeneği bütün koşulları sağlamadı. Yanındaki neden, seçeneklerin hangi koşulda elendiğini sayılarıyla yazar. |
| {{ui arch_status_screened}} | Üç koşuldan en az biri sağlanmadı. Ya da sen başka bir düzen seçtin. |
| {{ui arch_status_not_run}} | Hesap bu düzene gelmeden beklenmeyen bir hatayla durdu. |

{{shot method_screening_arch}}

Hiçbir düzen uymuyorsa önce eksen ve dönüş yönü için {{ui choice_axis_layout_any}} seç. Oran bütün aralıkların dışındaysa pervanenin ya da motor çıkışının devrini değiştir.
