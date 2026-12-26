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

Düz dişlinin hız sınırı helisel dişlininkinden daha düşüktür. T56-A-1 örneğinin birinci kademesi düz dişlidir. Bu yüzden dişlerinin hızı sınıra T700 örneğindekinden daha yakındır.

## Seçim kuralı

Hedef en küçük kütledir. Mil ve rulman koşullarını sağlayan tasarımlardan bulunan en hafifi seçilir. Diğer koşullara kontroller sonradan bakar. Başka bir tercih yoktur. Planet sayısının ya da aralarında asal diş sayılarının önceliği de yoktur.

Uygulama en hafif tasarımı arama tahminiyle şöyle bulur:

1. Her diş sayısı seçeneğinin en az ne kadar geleceğini hesaplar.
2. Bu değeri en küçük olan seçenekten başlar. O seçeneğin modüllerini ve diş genişliklerini dener: {{ref method_gears}}.
3. Kalan seçeneklerin en az değeri, bulduğu tasarımın kütlesini geçince durur.

Kalan seçeneklerin hepsi tahmine göre daha ağırdır. Bu yüzden uygulama daha hafif bir tasarımı kaçırmaz.

Tahmine göre en hafif birkaç tasarımın çizilen parçalarını tartar. Bu tasarımlar $W$ kümesidir. Aralarında parçaları en hafif olan tasarım seçilir:

{{formula study.select 3}}

T700 örneğinde uygulama {{value study.select.n_w}} tasarım tartar. Seçilen tasarımın çizilen parçaları {{value study.select.m_drawn}} gelir. Arama tahmini {{value study.select.m_total}} idi. Tahminin nasıl bulunduğu için bak: {{ref method_mass}}.

Uygulama aynı kuralı her planet sayısı için ayrıca uygular. Böylece bir planet fazla ya da eksik olunca kütlenin ne kadar değiştiğini görürsün:

| Planet sayısı | Uygun tasarım sayısı | Seçilen tasarımın kütlesi |
| --- | --: | --: |
| 3 | {{value study.select.n_designs,N=3}} | {{value study.select.m_drawn,N=3}} |
| 4 | {{value study.select.n_designs,N=4}} | {{value study.select.m_drawn,N=4}} |
| 5 | {{value study.select.n_designs,N=5}} | {{value study.select.m_drawn,N=5}} |

## Genişlik oranını kendin verirsen

{{param face_width_ratio}} girdisine bir değer yazarsan arama kısalır. Uygulama her kademede koşulları sağlayan en küçük modülü alır. Seçim kuralı aynı kalır. T700 örneğinde oranı {{value fixed.in.face_width_ratio}} yaparsan seçilen tasarım {{value fixed.select.m_drawn}} gelir.

> Not: M2 ve M3 düzenlerinde iki kademenin seçenekleri çok sayıda çift verir. Uygulama burada da önce her çiftin en az ne kadar geleceğini bulur. Bu değer bile çok ağırsa çifti hesaplamaz. Böyle bir çift zaten seçilemez, bu yüzden sonuç değişmez. {{tool design.trace}} sayfası kaç çiftin hesaplanmadığını yazar.

## Düzenler nasıl sıralanır?

Bütün düzenler hesaplanırken her düzen kendi seçilen tasarımıyla sıralamaya girer. Kütleler burada da çizilen parçalarındır. Düzenler hafiften ağıra dizilir:

{{formula ct7.arch.select 1}}

{{formula ct7.arch.select 2}}

{{formula ct7.arch.select 3}}

CT7-9 örneğinde iki düzen tasarım verir:

| Düzen | Sıra | Hesaplanan kütle |
| --- | --: | --: |
| M1 | {{value ct7.arch.select.rank,M1}} | {{value ct7.arch.select.m_total,M1}} |
| M3 | {{value ct7.arch.select.rank,M3}} | {{value ct7.arch.select.m_total,M3}} |

Gerçek CT7-9 dişli kutusu M3 düzenindedir. Kütle farkı tek başına bir düzeni seçtirmez. Gerçek bir dişli kutusunda üretim, bakım, güvenilirlik ve motorun uçaktaki yeri de önemlidir. Uygulama bunları hesaba katmaz.

## Sonucu nasıl kullanmalısın?

- Birinci sıradaki tasarımı bir başlangıç noktası say. İkinci düzenin kütlesi yakınsa onu da incele.
- Girdileri biraz değiştir ve seçimin değişip değişmediğine bak. Değişiyorsa o girdinin değerini doğru bilmen önemlidir. {{tool design.sensitivity}} sayfası bunu senin yerine dener.
- Yanında {{ui arch_label_experimental}} yazan bir düzenin sonucuna daha az güven, çünkü onu doğrulayan bir gerçek örnek yoktur: {{ref method_validation}}.
