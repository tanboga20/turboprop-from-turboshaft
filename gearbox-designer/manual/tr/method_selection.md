# Tasarımın seçimi

Arama çoğu zaman binlerce uygun tasarım bulur. Bu bölüm uygulamanın bunlardan birini nasıl seçtiğini anlatır. Uyan birden çok dişli düzeni varsa onları nasıl sıraladığını da burada bulursun.

Buradaki kural en hafif tasarımı arar. Başka bir hedefin varsa {{tool design.goals}} sayfasını kullan.

## Hangi tasarım uygundur?

Uygun bir tasarım şu koşulların hepsini sağlar:

- Diş sayıları kurallara uyar.
- Dişlilerin çukurlaşma ve diş dibi emniyet katsayıları yeter. Kısa süreli torkta da yeter.
- Makaralı planet rulmanının ömrü ve statik emniyet katsayısı yeter. Kaymalı yatakta film kalınlığı, basınç ve sıcaklık uygundur.
- Miller yorulmaya ve limit yüke dayanır.
- Millerin kritik devri çalışma devrinden yeterince büyüktür.
- Ana rulmanların DN değeri sınırın altındadır.
- Her dişli miline sığar.

Bir tasarım tek bir koşulu bile sağlamazsa elenir. Sınırı çok az aşması da sonucu değiştirmez.

## Seçimden önceki iki sınır

Uygun tasarımlar iki sınırdan daha geçer:

1. **Çevre hızı.** Dişlerinin çevre hızı bir kademede bile sınırı aşan tasarım elenir.
2. **Eksen kaçıklığı.** {{param offset_min_mm}} girdisine bir değer yazdıysan pervane eksenini daha az kaydıran tasarım elenir.

T700 örneğinde çevre hızı sınırı hiçbir tasarımı elemez. T56-A-1 örneğinde ise {{value t56.select.n_plv}} tasarımı eler. Çünkü bu motorun birinci kademesi düz dişlidir ve düz dişlinin sınırı daha düşüktür.

## Seçim kuralı

Hedef en küçük kütledir. Ama kütle modeli kabadır. Birkaç yüz gramlık bir fark bu yüzden gerçek bir üstünlük değildir. Uygulama, en hafif tasarıma yeterince yakın olan bütün tasarımları eşit hafif sayar:

{{formula study.select 6}}

{{formula study.select 7}}

$\Delta{m}$ eşit sayılan en büyük kütle farkıdır. Uygulama eşit hafif sayılan tasarımlara sırayla şöyle bakar:

1. Diş sayıları bütün planet kavramalarında aralarında asal olan tasarım öne geçer.
2. Burada eşitlik varsa oranı hedefe daha yakın olan öne geçer.
3. Yine eşitlik varsa daha hafif olan seçilir.

T700 örneğinde en hafif tasarım {{value study.select.m_min}} gelir. Seçilen tasarım {{value study.select.m_total}} gelir, yani biraz daha ağırdır. Ama fark, eşit sayılan {{value study.select.Δm}} sınırının içindedir. Bu tasarım öne geçer, çünkü iki planet kavramasında da diş sayıları aralarında asaldır.

Uygulama aynı kuralı her planet sayısı için ayrıca uygular. Böylece bir planet fazla ya da eksik olunca kütlenin ne kadar değiştiğini görürsün:

| Planet sayısı | Uygun tasarım sayısı | Seçilen tasarımın kütlesi |
| --- | --: | --: |
| 3 | {{value study.select.n_designs,N=3}} | {{value study.select.m_total,N=3}} |
| 4 | {{value study.select.n_designs,N=4}} | {{value study.select.m_total,N=4}} |
| 5 | {{value study.select.n_designs,N=5}} | {{value study.select.m_total,N=5}} |

> Not: M2 ve M3 düzenlerinde iki kademenin seçenekleri çok sayıda çift verir. Uygulama önce her çiftin en az ne kadar geleceğini bulur. Bu değer bile çok ağırsa çifti hesaplamaz. Böyle bir çift zaten seçilemez, bu yüzden sonuç değişmez. {{tool design.trace}} sayfası kaç çiftin hesaplanmadığını yazar.

## Düzenler nasıl sıralanır?

Bütün düzenler hesaplanırken her düzen kendi seçilen tasarımıyla sıralamaya girer. Kural aynıdır. En hafifine yakın olanlar eşit sayılır. Onların sırasını önce aralarında asal diş sayıları, sonra oran farkı, sonra kütle belirler. Diğerleri hafiften ağıra dizilir:

{{formula ct7.arch.select 1}}

{{formula ct7.arch.select 2}}

{{formula ct7.arch.select 3}}

CT7-9 örneğinde iki düzen tasarım verir:

| Düzen | Sıra | Hesaplanan kütle |
| --- | --: | --: |
| M1 | {{value ct7.arch.select.rank,M1}} | {{value ct7.arch.select.m_total,M1}} |
| M3 | {{value ct7.arch.select.rank,M3}} | {{value ct7.arch.select.m_total,M3}} |

Gerçek CT7-9 dişli kutusu ise M3 düzenindedir. Bunun nedeni, uygulamanın burada yalnız kütleye bakmasıdır. Gerçek bir dişli kutusunun düzeni seçilirken başka şeyler de önemlidir. Üretim, bakım, güvenilirlik ve motorun uçaktaki yeri bunlardandır.

## Sonucu nasıl kullanmalısın?

- Birinci sıradaki tasarımı bir başlangıç noktası say. İkinci düzenin kütlesi yakınsa onu da incele.
- Girdileri biraz değiştir ve seçimin değişip değişmediğine bak. Değişiyorsa o girdinin değerini doğru bilmen önemlidir. {{tool design.sensitivity}} sayfası bunu senin yerine dener.
- Yanında {{ui arch_label_experimental}} yazan bir düzenin sonucuna daha az güven, çünkü onu doğrulayan bir gerçek örnek yoktur: {{ref method_validation}}.
