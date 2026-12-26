# {{tool calc.noise}}

## Ne işe yarar

Bu sayfa dişlilerin ne kadar ses çıkaracağını tahmin eder. İki sonuç verir.

- **Gürültü göstergesi:** İki tasarımı karşılaştırmaya yarar. Göstergesi küçük olan tasarımın daha sessiz olması beklenir.
- **Ses gücü aralığı:** Dişli kutusunun çevresine yaydığı sesin toplamıdır. Tek sayı değil, bir alt uç ve bir üst uç verilir.

Dişliler neden ses çıkarır? Dişler yük altında biraz eğilir. Çark bu yüzden tam düzgün dönmez, her dişte bir kez hafifçe geri kalır. Buna iletim hatası denir. Bu küçük titreşim millerden ve rulmanlardan gövdeye geçer. Gövde titreşir ve havaya ses yayar.

## Ne zaman kullanılır

- İki tasarımdan hangisinin daha sessiz olacağını merak ettiğinde kullan.
- Diş ucu inceltmesinin hangi torka uyacağını seçerken kullan.
- Bir ses gücü sınırın varsa, ona ne kadar yakın olduğunu görmek için kullan.

Bu sayfa kabindeki sesi hesaplamaz. O ses uçağın gövdesine, yalıtımına ve motor bağlantısına da bağlıdır.

Millerin çalışma devrinde sallanıp sallanmadığını da göstermez. Kritik devir {{tool calc.shaft}} sayfasındadır. Pervanenin, millerin ve motorun birlikte titreşimini {{tool advanced.torsion}} sayfası inceler.

## Girdiler

{{inputs calc.noise}}

### Diş ucu inceltmesi

Eğilen bir diş, sıradaki diş çiftinin birbirine erken çarpmasına yol açar. Diş ucundan birkaç mikrometre alınırsa bu çarpma önlenir. Dişler her torkta farklı eğilir. İnceltme bu yüzden yalnız bir torka tam uyar.

| Seçenek | Ne zaman uygundur? |
| --- | --- |
| {{ui choice_nz_relief_max}} | En büyük torkta çarpma istemiyorsan seç. Dişler seyirde daha az eğilir ve inceltme orada biraz fazla kalır. |
| {{ui choice_nz_relief_cruise}} | Seyrin sessiz olmasını istiyorsan seç. En büyük torkta inceltme biraz az kalır. |
| {{ui choice_nz_relief_none}} | İnceltmenin ne kazandırdığını görmek için seç. |
| {{ui choice_nz_relief_own}} | Dişlinin inceltmesini biliyorsan seç. Miktarı {{ui noise_in_nz_Ca_um}} alanına yaz. |

### Kavramalar tablosu

Her satır birbirini döndüren bir dişli çiftidir. {{ui page_from_design}} düğmesi bütün satırları doldurur. Bir satırın adedini 0 yaparsan o çift hesaba katılmaz.

Planet kademesinde güneş ile halka ayrı satırlardadır. Bu satırlarda planetin devri taşıyıcıya göre yazılır. {{ui noise_col_z_c}} sütunu yalnız bu satırlarda doludur. Uygulama ondan planetlerin fazını bulur. Planetler dişlere aynı anda girmezse sesleri birbirini kısmen söndürür.

## Adım adım

1. {{ui page_from_design}} düğmesine bas. Uygulama gücü, seyirdeki torku ve bütün kavramaları getirir.
2. {{ui noise_in_nz_relief}} listesinden inceltmenin uyacağı torku seç.
3. {{ui page_compute}} düğmesine bas. Ana sonuç seyirdeki göstergedir.
4. Sonuç tablosunda adı “Fark” ile başlayan satırlara bak. Her satır yalnız bir değişikliğin göstergeyi ne kadar oynatacağını söyler.
5. En büyük eksi değeri veren değişikliği tasarımında dene. Sonra bu sayfaya dön ve yeniden hesapla.

{{shot calc_noise_page}}

### İki tasarımı karşılaştırmak

1. Birinci tasarımla hesapla ve göstergeyi bir yere yaz.
2. İkinci tasarımı aç ve bu sayfada {{ui page_from_design}} düğmesine bas.
3. Yazdığın göstergeyi {{ui noise_in_nz_ref_dB}} alanına gir.
4. {{ui page_compute}} düğmesine bas. Özet, hangi tasarımın daha sessiz olmasının beklendiğini söyler.

Küçük farklar bir şey söylemez. Uygulama hangi farkları eşit saydığını dördüncü çizimde gösterir.

## Sonucu okumak

{{results calc.noise headline}}

{{results calc.noise checks}}

### Desibel ne demek?

Desibel sesi bir karşılaştırma değerine göre ölçer. 10 dB az olan bir ses kulağa yaklaşık yarı yüksek gelir (UFC 3-450-01, Tablo A-3).

Göstergenin sıfırı, NASA'nın 1 numaralı deney dişlisidir. Artı bir değer o dişliden daha çok titreşim demektir. Gösterge bir ses düzeyi değildir. Bir sesölçerin gösterdiği sayıyla karşılaştırma.

### Çizimler

| Çizim | Ne gösterir? |
| --- | --- |
| {{ui noise_fig_ways_title}} | Yayımlanmış her yöntemin verdiği ses gücü vardır. Alanı bu dişli kutusuna uymayan yöntem aralığa katılmaz. |
| {{ui noise_fig_error_title}} | En çok ses çıkaran çiftin bir diş boyunca geri kalmasıdır. Eğri ne kadar düzse çift o kadar sessizdir. |
| {{ui noise_fig_torque_title}} | Göstergenin torkla nasıl değiştiğidir. Eğrinin en alçak yerinde dişler en sessizdir. |
| {{ui noise_fig_nasa_title}} | Göstergenin altı deney dişlisinin ölçümüyle karşılaştırmasıdır. |

### Bir kontrol uygun değilse

| Kontrol | Ne yapmalı? |
| --- | --- |
| {{ui noise_check_eps}} | Çiftin diş sayılarını artır ya da helis açısını azalt. |
| {{ui noise_check_contact}} | İnceltmeyi seyir torkuna uydur. Kendi miktarını girdiysen onu azalt. |
| {{ui noise_check_level}} | Göstergesi daha düşük bir tasarım seç. Gövde yapılınca sesi ölç. |

Son kontrol yalnız {{ui noise_in_nz_limit_dB}} alanı doluysa görünür.

### Formüller

{{panel calc.noise formulas}}

## Örnek

T700 örneğinin azami sürekli gücü {{value default.in.nz_P_kW}} olsun. Dişli kutusunun bir dişli çifti ve bir planet kademesi vardır. İnceltme en büyük torka uyar.

Seyirdeki gösterge {{value default.headline}} olur. Ses gücü {{value default.row.L_lo}} ile {{value default.row.L_hi}} arasında tahmin edilir. Aralık geniştir, çünkü yöntemler birbirinden farklı değerler verir.

{{drawing calc.noise default 1}}

### İnceltmeyi seyre uydurmak

Şimdi inceltmeyi seyir torkuna uyduralım.

{{given cruise}}

{{drawing calc.noise cruise 3}}

Seyirdeki gösterge {{value cruise.headline}} olur, yani belirgin biçimde düşer. En büyük torktaki gösterge ise {{value default.row.I_mc}} yerine {{value cruise.row.I_mc}} olur. Bu fark önemsizdir.

### İnceltme olmasa

{{given norelief}}

Seyirdeki gösterge bu kez {{value norelief.headline}} olur. Bu değer ilk hesaptakinden biraz küçüktür, ama uygulama ikisini eşit sayar. En büyük torka uyan inceltme bu örnekte seyri sessizleştirmez.

## Sınırlar ve sık sorunlar

{{coverage calc.noise}}

{{panel calc.noise scope}}

### Sık sorulanlar

- **Neden tek bir ses gücü verilmiyor?** Sesi gövdenin titreşimi belirler. Ön tasarımda gövdenin son biçimi bilinmez.
- **Uçaktaki en gürültülü parça dişli kutusu mu?** Bu sayfa bunu söyleyemez. Pervanenin ve motorun sesini hesaplamaz.
- **Uygulama bir kavramayı neden toplamdan çıkardı?** O kavrama helikopter yönteminin sınandığı alanın dışındadır. Gösterge onu yine de sayar.
- **Sesi azaltmanın en kolay yolu nedir?** Önce “Fark” satırlarına bak. Devri azaltmak ya da dişleri daha helisel yapmak bütün tasarımı değiştirir. İnceltme yalnız dişlinin taşlanmasını değiştirir.
