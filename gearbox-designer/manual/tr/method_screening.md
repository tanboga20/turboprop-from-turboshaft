# Mimariler ve eleme

Mimari, gücün motordan pervaneye hangi dişli kademelerinden geçtiğini anlatır. Uygulama beş mimari bilir. Bu bölüm önce kademe türlerini, sonra bu beş mimariyi ve uygun olmayanların nasıl elendiğini açıklar.

## Kademe türleri

**Paralel kademe.** İki paralel milin üstünde birer dişli vardır. Küçüğüne pinyon, büyüğüne çark denir. Pinyon çarkı döndürür: devir düşer, tork büyür. Kademenin oranı, çarkın diş sayısının pinyonunkine bölümüdür. İki dişli birbirini ters yönde döndürür. Miller yan yana durduğundan çıkış ekseni giriş ekseninden kaçıktır.

Paralel kademenin dişleri düz ya da helisel olabilir. Düz dişler mile paraleldir. Helisel dişler mile göre eğiktir: yük dişten dişe daha yumuşak geçer, buna karşılık mili eksen yönünde iten bir kuvvet doğar.

**Planet kademesi.** Ortada güneş dişlisi, çevresinde planet dişliler, en dışta içten dişli çember vardır. Planetlerin döndüğü pimler planet taşıyıcıya bağlıdır. Uygulamanın bütün planet kademelerinde çember gövdeye sabittir, güç güneşten girer ve taşıyıcıdan çıkar. Yük planetlere bölündüğü için kademe, aynı torku taşıyan bir paralel kademeden daha küçüktür. Giriş ile çıkış aynı eksendedir ve aynı yönde döner. Kademenin oranı güneşin ve çemberin diş sayısından çıkar:

$i = 1 + z_{r}/z_{s}$

> Not: Çembere hesap araçlarında halka denir. İkisi aynı parçadır.

{{shot method_screening_view}}

## Beş mimari

| Mimari | Kademeler | Pervane ekseni | Pervanenin dönüşü | Oran penceresi |
| --- | --- | --- | --- | --: |
| M0 | bir paralel kademe (helisel) | kaçık | motor çıkış miline ters | {{value study.arch.screen.i_lo,M0}} – {{value study.arch.screen.i_hi,M0}} |
| M1 | bir paralel kademe (helisel ya da düz) ve bir planet kademesi | kaçık | motor çıkış miline ters | {{value study.arch.screen.i_lo,M1}} – {{value study.arch.screen.i_hi,M1}} |
| M2 | iki planet kademesi | eş eksenli | motor çıkış miliyle aynı | {{value study.arch.screen.i_lo,M2}} – {{value study.arch.screen.i_hi,M2}} |
| M3 | iki güç yollu iki paralel kademe (düz) | kaçık | motor çıkış miliyle aynı | {{value study.arch.screen.i_lo,M3}} – {{value study.arch.screen.i_hi,M3}} |
| M4 | bir planet kademesi | eş eksenli | motor çıkış miliyle aynı | {{value study.arch.screen.i_lo,M4}} – {{value study.arch.screen.i_hi,M4}} |

### M0: tek kaçık helisel kademe

Motor çıkış mili pinyonu, pinyon da pervane milindeki çarkı döndürür. En az parçalı kutudur. Tek kademe olduğu için oranı küçüktür; çıkış mili zaten yavaş dönen, yani kendi içinde bir redüksiyonu olan motorlara uyar. Oran penceresi uygulamanın varsayımıdır.

### M1: kaçık birinci kademe ve planet kademesi

Birinci kademe devri düşürür ve pervane eksenini motorun ekseninden uzaklaştırır. İkinci kademe, büyüyen torku birkaç planete bölerek taşır. T700 çalışmasının mimarisi budur. T56-A-1 motorunun dişli kutusu da böyledir: düz dişli bir birinci kademe ve bir planet kademesi (SAE 550075, PDF s. 2).

### M2: eş eksenli iki planet kademesi

İki planet kademesi arka arkaya durur: birincinin taşıyıcısı ikincinin güneşini döndürür. Motor, kutu ve pervane tek eksendedir. İki oran çarpıldığından toplam oran çok büyük olabilir. PT6A motorunun dişli kutusu böyledir (SAE 710433). Bu mimarinin zor yeri birinci kademenin planet yataklarıdır, çünkü o kademe motorun devrinde çalışır: {{ref method_bearings}}.

### M3: iki güç yollu kaçık bileşik dişli

Giriş pinyonu, iki yanındaki iki ara mili birden döndürür. İki ara milin pinyonları pervane milindeki aynı büyük çarkı döndürür. Tork iki yola bölünür, her yol yarısını taşır. CT7 turboprop motorunun dişli kutusu iki yolludur (CT7-5A/7/7E kutusu: ASME 84-GT-257, PDF s. 6).

Uygulama torkun iki yola eşit bölündüğünü varsayar. Bunun için giriş pinyonunun yatakta sabitlenmeyip iki ara mil arasında serbestçe yer bulması gerekir (US 4,312,244). İki ara mil aynı anda iki dişliyle kavradığından eksen kaçıklığı da serbestçe seçilemez: uygulama, dört kavramanın birlikte oturduğu en küçük kaçıklığı arar.

### M4: eş eksenli tek planet kademesi

Motor çıkış mili güneşi, taşıyıcı pervane milini döndürür. Kısa ve hafif bir kutudur, ama tek planet kademesinin verebileceği oranla sınırlıdır.

## Eleme kuralları

Bir mimarinin aranması için üç koşulun üçünü de sağlaması gerekir:

1. **Eksen.** {{param axis_layout}} girdisi mimarininkiyle aynı ya da {{ui choice_axis_layout_any}} olmalıdır.
2. **Dönüş yönü.** {{param prop_rotation}} girdisi mimarininkiyle aynı ya da {{ui choice_prop_rotation_any}} olmalıdır. Her dış kavrama yönü çevirir, çemberi sabit bir planet kademesi çevirmez (Lynwander, Gear Drive Systems, bölüm 9).
3. **Oran.** Hedef oran mimarinin oran penceresinde olmalıdır.

Oran penceresinin iki kaynağı vardır. Biri arama aralıklarıdır: diş sayıları belirli sınırlar içinde arandığından bir kademe her oranı veremez. Öbürü, o kademe türü için yayımlanmış oran sınırıdır. Kademenin oranı ikisinin de içinde kalır, mimarinin penceresi kademelerin uçlarının çarpımıdır:

{{formula study.arch.screen 2}}

{{formula study.arch.screen 3}}

| Kademe türü | Yayımlanmış oran sınırı | Kaynak |
| --- | --: | --- |
| Paralel, helisel | 1 – 10 | NASA RP-1152, Tablo 1, PDF s. 9 |
| Paralel, düz | 1 – 5 | NASA RP-1152, Tablo 1, PDF s. 9 |
| Planet (çember sabit, taşıyıcı çıkış) | 2 – 10 | Lynwander, Gear Drive Systems, bölüm 9 |

Planet kademesi için kaynaklar aynı sayıyı vermez: Dudley 3 – 9 (4. baskı, Şekil 9.33), NASA RP-1152 4 – 10 (Tablo 20, PDF s. 59) yazar. Uygulama geniş aralığı alır, çünkü uçan bir kutuda daha küçük bir oran vardır: PT6A'nın ikinci kademesinin oranı 2,83'tür (SAE 710433, Tablo 2, PDF s. 5).

## Otomatik ve zorlanmış koşu

{{param architecture}} girdisi {{ui choice_architecture_auto}} iken elemeden geçen bütün mimariler aranır ve sonuçları karşılaştırılır. Tek bir mimari seçilirse yalnız o aranır; buna zorlanmış koşu denir. Zorlanan mimari de üç koşulu sağlamak zorundadır.

{{tool design.arch}} aracında her mimarinin durumu yazar:

| Durum | Anlamı |
| --- | --- |
| {{ui arch_status_ranked}} | Aramasından geçerli bir tasarım çıktı ve kütlesine göre sıraya girdi. |
| {{ui arch_status_failed}} | Elemeden geçti, ama hiçbir diş sayısı takımı geçerli bir tasarım vermedi. Gerekçede, takımların hangi koşulda kaldığı sayılarıyla yazar. |
| {{ui arch_status_screened}} | Üç koşuldan en az birini sağlamadı ya da zorlanmış koşuda istenmedi. |
| {{ui arch_status_not_run}} | Hesap, bu mimariye gelmeden beklenmeyen bir hatayla durdu. |

{{shot method_screening_arch}}

Hiçbir mimari elemeden geçmezse önce eksen ve dönüş yönü girdilerini gevşetin. Oran bütün pencerelerin dışındaysa pervane devri ya da motor çıkış devri değişmelidir.
