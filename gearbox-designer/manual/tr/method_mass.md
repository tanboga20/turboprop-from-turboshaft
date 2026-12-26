# Kütle

Uygulama iki ayrı kütle verir. İkisini karıştırma:

- **Hesaplanan kütle**, çizilen parçaların kütlesidir. Dişliler, miller, rulmanlar, gövde, cıvatalar ve pimler bu kütlededir. Uygulama tasarımları yalnız bununla sıralar.
- **Montajlı kütle**, bütün donanımıyla kurulmuş bir dişli kutusunun kütlesidir. Uygulama bunu kabaca tahmin eder ve {{ui mass_heading}} başlığı altında gösterir. Bu tahmin sıralamayı etkilemez.

Aksesuar tahrikleri, yağ sistemi, keçeler ve sensörler hesaplanan kütlede yoktur.

## Hesaplanan kütle

Uygulama bu kütleyi iki adımda bulur.

**1. Arama tahmini.** Uygulama binlerce tasarımı karşılaştırır. Hepsini çizmek çok uzun sürer. Bu yüzden her parçayı, çizimdeki ölçüleriyle basit hacimlere böler ve hacimleri toplar:

{{formula study.mass 1}}

{{formula study.mass 2}}

$\rho_{i}$ malzemenin yoğunluğu, $V_{i}$ parçanın hacmidir. Bu hesapta sonuca göre ayarlanmış bir katsayı yoktur. Pah ve yuvarlatma gibi küçük ayrıntılar hesaba girmez.

**2. Tartma.** Uygulama tahmine göre en hafif tasarımların parçalarını planlar ve her birinin tam hacmini hesaplar. En hafif çıkan tasarım seçilir. Her sayfada gördüğün kütle bu ikinci sayıdır. Arama tahmini onun yanında, farkıyla birlikte yazar.

T700 örneğinin seçilen tasarımında kütle parçalara şöyle dağılır:

| Parça | Kütle |
| --- | --: |
| {{ui part_m_pinion}} | {{value study.mass.m_pinion}} |
| {{ui part_m_gear}} | {{value study.mass.m_gear}} |
| {{ui part_m_sun}} | {{value study.mass.m_sun}} |
| {{ui part_m_planets}} | {{value study.mass.m_planets}} |
| {{ui part_m_ring}} | {{value study.mass.m_ring}} |
| {{ui part_m_carrier}} | {{value study.mass.m_carrier}} |
| {{ui part_m_shafts}} | {{value study.mass.m_shafts}} |
| {{ui part_m_bearings}} | {{value study.mass.m_bearings}} |
| {{ui part_m_coupling}} | {{value study.mass.m_coupling}} |
| {{ui part_m_housing}} | {{value study.mass.m_housing}} |
| {{ui part_m_fasteners}} | {{value study.mass.m_fasteners}} |
| Toplam, arama tahmini | {{value study.mass.m_total}} |
| Çizilen parçaların kütlesi | {{value study.select.m_drawn}} |

En ağır iki satır dişliler değildir, gövde ve millerdir. Millerin {{value study.mass.m_shaft,prop}} kadarı pervane mili ve flanşıdır. Kütleyi azaltmak istersen önce bu ikisine bak. Eksen aralığı ve halkanın çapı arttıkça gövde ağırlaşır. Pervanenin yükü arttıkça pervane mili ağırlaşır.

Çizilen parçalar bir ön tasarımın parçalarıdır. Gerçek bir dişli kutusunda onlarda olmayan parçalar da vardır. Bu yüzden iki tasarımın farkına, tek bir kütleden daha çok güven.

## Montajlı kütle tahmini

Ayrıntılı çizilen bir dişli kutusu, hesaplanan kütleden ağır çıkar. T700 örneği bunu gösterir. Bu örneğin dişli kutusu bütün parçalarıyla çizildiğinde 109,72 kg çıktı. Uygulamanın aynı motor için bulduğu tasarım ise 86,87 kg geldi. İki dişli kutusunun dişlileri de bütün ömür tam torkta hesaplandı. Görev profili hesaba katılınca uygulama daha hafif bir tasarım bulur: {{value study.select.m_drawn}}. Tablo, aynı yolla hesaplanan iki dişli kutusunu karşılaştırır:

| Bölüm | Hesaplanan | Ayrıntılı çizim | Fark |
| --- | --: | --: | --: |
| Dişliler, miller, rulmanlar ve gövde | 85,03 kg | 87,97 kg | 2,94 kg |
| Aksesuar tahrikleri | yok | 10,09 kg | 10,09 kg |
| Yağ donanımı, bağlantı parçaları ve paylar | 1,83 kg | 11,66 kg | 9,83 kg |
| Toplam | 86,87 kg | 109,72 kg | 22,85 kg |

Farkın büyük bölümü, uygulamanın çizmediği parçalardan gelir. Kalanı, aynı parçaların ayrıntılı çizilince ağırlaşmasından gelir. İki kütlenin oranı: 1,263. Uygulama T700 motorunda hesaplanan kütleyi bu katsayıyla çarpar. Başka bir motorda katsayıyı kullanmaz, çünkü katsayı tek bir dişli kutusundan gelir. Giriş milinin motora bağlantısı, yağ soğutucusu ve yağ deposu iki kütlede de yoktur.

Tek örnek az olduğu için uygulama bir de **aralık** verir. Aralık yayımlanmış kütle bağıntılarından gelir:

| Bağıntı | Hangi dişli kutuları için? | Aralığa girer mi? |
| --- | --- | --- |
| {{ui mass_rel_wate2}} | uçak dişli kutuları (NASA CR-159481, PDF s. 47, denklem 29) | 1.000–2.500 hp arasında girer |
| {{ui mass_rel_nnep}} | turboprop dişli kutuları (NASA TM-83458, PDF s. 7 ve 40) | 1.000–2.500 hp arasında girer |
| {{ui mass_rel_afdd00}} | helikopterlerin ana rotor aktarması (NASA TP-2015-218751, s. 236) | girmez, yalnız karşılaştırma içindir |

Bu güç aralığı dişli kutusunun ölçüleri için yayımlanmıştır (NASA TM-83458). Kütle için de geçerli olduğu uygulamanın varsayımıdır. Motorunun gücü bunun dışındaysa uygulama kütle aralığı vermez.

Bağıntılar başka dişli kutularından çıkarılmıştır. Aralığın alt ucu bu yüzden hesaplanan kütlenin altına inebilir. Bağıntılar yalnız anma gücünü kullanır. Motorun tork sınırı anma torkundan büyükse dişli kutun bu bağıntıların verdiğinden ağır olur.

## Bu kütleye ne kadar güvenebilirsin?

Bunu ölçmek için tartılmış bir turboprop dişli kutusu gerekir. Uygulamanın elinde böyle bir veri yoktur. Yine de kütüphanedeki motorlar için şu sayılar bulundu:

| Motor | Uygulamanın hesapladığı kütle | Gerçek dişli kutusu | Bu sayı nereden gelir? |
| --- | --: | --: | --- |
| T700 (M1) | {{value study.select.m_drawn}} | 109,7 kg | Aynı görev için ayrıntılı çizilmiş bir tasarım. Tartılmadı. |
| CT7-9 (M3) | {{value ct7.arch.select.m_total,M3}} | en çok 170,5 kg | CT7-9B ile CT7-2A motorlarının kuru kütle farkı (EASA TCDS IM.E.010, sayı 10, s. 10). |
| T56-A-1 (M1) | {{value t56.arch.select.m_total,M1}} | 254,9 kg | Aynı aileden T56-A-14 (NASA CR-168115, PDF s. 105). |
| PT6A (M2) | {{value pt6a.arch.select.m_total,M2}} | yok | Bu model için yayımlanmış bir kütle bulunamadı. |

İki sütun aynı şeyi ölçmez. Gerçek dişli kutularında uygulamanın çizmediği parçalar vardır:

| Motor | Uygulamanın çizmediği parçalar |
| --- | --- |
| T700 | Aksesuar tahrikleri (10,09 kg) ve yağ donanımı (4,70 kg). |
| CT7-9 | Hidrolik pompa, jeneratör ve pervane regülatörü için tahrikler (EASA TCDS IM.E.010, sayı 10, s. 15). Yukarıdaki sayıda tahrik mili ve ön taşıyıcı yapı da vardır. |
| T56-A-1 | Pervane freni, pervanenin motoru çevirmesini önleyen iki düzenek, altı aksesuar tahriki ve üç yağ pompası (SAE 550075, PDF s. 2–3). |
| PT6A | Aksesuar tahrikinin konik dişlisi, pervaneye yağ taşıyan kovan ve torku ölçen piston (SAE 710433, PDF s. 2–3). |

Bu parçaların kütlesi yalnız T700 örneğinde bilinir. Bu yüzden uygulama öteki motorlarda onlar için bir sayı vermez.
