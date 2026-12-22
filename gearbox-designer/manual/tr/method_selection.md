# Tasarımın seçimi

Arama çoğu zaman binlerce geçerli tasarım bırakır. Bu bölüm aralarından birinin nasıl seçildiğini ve birden çok mimari varsa nasıl sıralandığını anlatır.

## Geçerli tasarım

Bir tasarım şu koşulların hepsini sağlarsa geçerlidir:

- diş sayısı kuralları,
- dişlilerin temas ve diş dibi emniyeti, kısa süreli torkta da,
- planet yatağının ömrü ve statik emniyeti ya da yağ filmi, basıncı ve sıcaklığı,
- millerin yorulma ve sınır yük emniyeti,
- millerin kritik hızı,
- ana rulmanların DN sınırı,
- her dişlinin miline sığması.

Bir koşulu sağlamayan tasarım atılır. Sınırı az farkla aşmak ile çok farkla aşmak arasında ayrım yapılmaz.

## Seçim sınırları

Geçerli tasarımlara iki sınır daha uygulanır:

1. **Çevre hızı.** Her kademede dişlerin çevre hızı sınırını aşan tasarımlar çıkarılır.
2. **Eksen kaçıklığı.** {{param offset_min_mm}} girdisi verildiyse, pervane eksenini daha az kaydıran tasarımlar çıkarılır.

T700 çalışmasında çevre hızı sınırı hiçbir tasarımı çıkarmaz. T56-A-1 örneğinde ise {{value t56.select.n_plv}} tasarımı çıkarır: bu motorun birinci kademesi düz dişlidir ve düz dişlinin sınırı daha düşüktür.

## Seçim kuralı

Amaç en düşük kütledir. Ama kütle modeli kabadır, birkaç yüz gramlık bir fark gerçek bir üstünlük değildir. Bu yüzden en hafif tasarıma yeterince yakın olan bütün tasarımlar eşit hafif sayılır:

{{formula study.select 6}}

{{formula study.select 7}}

$\Delta{m}$ bandın genişliğidir. Bandın içindekiler arasında sırayla şunlara bakılır:

1. Hunting dişin tercih olduğu bütün kavramalarda hunting diş bulunan öne geçer.
2. Bunda eşitlerse oranı hedefe daha yakın olan öne geçer.
3. Bunda da eşitlerse daha hafif olan seçilir.

T700 çalışmasında en hafif tasarım {{value study.select.m_min}} gelir. Seçilen tasarım {{value study.select.m_total}} ile ondan biraz ağırdır, ama {{value study.select.Δm}} genişliğindeki bandın içindedir. Onu öne geçiren, iki planet kavramasında da hunting diş olmasıdır.

Aynı kural her planet sayısı için ayrıca uygulanır. Böylece planet sayısını değiştirmenin kaç kilograma mal olduğu görülür:

| Planet sayısı | Geçerli tasarım | Seçilen tasarımın kütlesi |
| --- | --: | --: |
| 3 | {{value study.select.n_designs,N=3}} | {{value study.select.m_total,N=3}} |
| 4 | {{value study.select.n_designs,N=4}} | {{value study.select.m_total,N=4}} |
| 5 | {{value study.select.n_designs,N=5}} | {{value study.select.m_total,N=5}} |

> Not: M2 ve M3'te takım çiftleri çok fazladır. Uygulama her çiftin kütlesine önce bir alt sınır koyar ve bu sınırı bandın üstünde kalan çiftleri hesaplamaz. Atlanan bir çift seçilemeyeceği için sonuç değişmez. Hesap izi kaç çiftin atlandığını yazar.

## Mimarilerin sıralanması

Otomatik koşuda her mimari kendi seçtiği tasarımıyla yarışır. Kural aynıdır: en hafifine yakın olanlar eşit sayılır, aralarında önce hunting diş, sonra oran hatası, sonra kütle belirler. Ötekiler kütlelerine göre dizilir:

{{formula ct7.arch.select 1}}

{{formula ct7.arch.select 2}}

{{formula ct7.arch.select 3}}

CT7-9 örneğinde iki mimari tasarım verir:

| Mimari | Sıra | Toplam kütle |
| --- | --: | --: |
| M1 | {{value ct7.arch.select.rank,M1}} | {{value ct7.arch.select.m_total,M1}} |
| M3 | {{value ct7.arch.select.rank,M3}} | {{value ct7.arch.select.m_total,M3}} |

Gerçek CT7-9 kutusu ise M3'tür. Bu fark önemli bir şey söyler: uygulamanın kuralı yalnız kütleye bakar. Gerçek bir kutunun mimarisi seçilirken üretim, bakım, güvenilirlik, motorun ve uçağın yerleşimi de rol oynar.

## Sonuç nasıl kullanılmalı

- Birinci sıradaki tasarımı bir başlangıç noktası olarak alın. Kütlesi yakın olan ikinci mimariyi de inceleyin.
- Girdileri biraz değiştirince seçim değişiyorsa tasarım o girdiye duyarlıdır. Bunu {{tool design.sensitivity}} aracı gösterir.
- Doğrulama etiketi {{ui arch_label_experimental}} olan bir mimarinin sonucuna daha temkinli bakın: {{ref method_validation}}.
