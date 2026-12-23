# Kütle

Uygulama iki ayrı kütle verir. İkisini karıştırma:

- **Hesaplanan kütle** parçaların ana ölçülerinden bulunur. Uygulama tasarımları yalnız bununla sıralar.
- **Montajlı kütle**, bütün parçalarıyla kurulmuş bir dişli kutusunun kütlesidir. Uygulama bunu kabaca tahmin eder ve {{ui mass_heading}} başlığı altında gösterir. Bu tahmin sıralamayı etkilemez.

## Hesaplanan kütle

Uygulama her parçayı basit bir şekil sayar:

- Dişli, dolu bir silindirin belirli bir payıdır. Çünkü gövdesi inceltilir ve delinir.
- Halka, içi boş bir silindirdir.
- Taşıyıcı iki plaka ve pimlerden oluşur.
- Miller borudur.
- Rulmanların kütlesi delik çaplarından bulunur.
- Dişli kutusunun gövdesi, bütün dişlileri saran ince bir kabuktur.

Sızdırmazlık elemanları, borular ve cıvatalar için toplama bir pay eklenir:

{{formula study.mass 1}}

Gövdenin kütlesi şu formülle bulunur:

{{formula study.mass 2}}

| Sembol | Neyi anlatır? |
| --- | --- |
| $a_{1}$ | Birinci kademenin eksen aralığı |
| $D_{z}$ | Gövdenin çapı |
| $L_{g}$ | Gövdenin boyu |
| $t_{w}$ | Duvar kalınlığı |
| $f_{h}$ | Kaburgalar ve flanşlar için eklenen pay |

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
| {{ui part_m_housing}} | {{value study.mass.m_housing}} |
| {{ui part_m_accessory}} | {{value study.mass.m_accessory}} |
| {{ui part_m_misc}} | {{value study.mass.m_misc}} |
| Toplam | {{value study.mass.m_total}} |

En ağır iki satır dişliler değildir, gövde ve millerdir. Millerin {{value study.mass.m_shaft,prop}} kadarı pervane mili ve flanşıdır. Kütleyi azaltmak istersen önce bu ikisine bak. Eksen aralığı ve halkanın çapı arttıkça gövde ağırlaşır. Pervanenin yükü arttıkça pervane mili ağırlaşır.

Bu model kabadır ve gerçek dişli kutularının kütlesine göre ayarlanmamıştır. Aynı yolla hesaplanan iki tasarımı karşılaştırmaya yarar. Tek başına bir kütle tahmini olarak kullanma.

## Montajlı kütle tahmini

Ayrıntılı çizilen bir dişli kutusu, hesaplanan kütleden ağır çıkar. T700 örneği bunu gösterir. Bu örneğin dişli kutusu bütün parçalarıyla çizildiğinde 109,72 kg çıktı. Uygulamanın aynı motor için bulduğu tasarım ise 78,71 kg geldi. İki dişli kutusunun dişlileri de bütün ömür tam torkta hesaplandı. Görev profili hesaba katılınca uygulama daha hafif bir tasarım bulur: {{value study.select.m_total}}. Tablo, aynı yolla hesaplanan iki dişli kutusunu karşılaştırır:

| Bölüm | Hesaplanan | Ayrıntılı çizim | Fark |
| --- | --: | --: | --: |
| Dişliler, miller, rulmanlar ve gövde | 65,56 kg | 87,97 kg | 22,41 kg |
| Aksesuar tahrikleri | 6,00 kg | 10,09 kg | 4,09 kg |
| Yağ donanımı, bağlantı parçaları ve paylar | 7,16 kg | 11,66 kg | 4,50 kg |
| Toplam | 78,71 kg | 109,72 kg | 31,01 kg |

Farkın çoğu yeni parçalardan gelmez. Aynı parçalar ayrıntılı çizilince ağırlaşır. İki kütlenin oranı 1,394'tür. Uygulama T700 motorunda hesaplanan kütleyi bu katsayıyla çarpar. Başka bir motorda katsayıyı kullanmaz, çünkü katsayı tek bir dişli kutusundan gelir. Giriş milinin motora bağlantısı, yağ soğutucusu ve yağ deposu iki kütlede de yoktur.

Tek örnek az olduğu için uygulama bir de **aralık** verir. Aralık yayımlanmış kütle bağıntılarından gelir:

| Bağıntı | Hangi dişli kutuları için? | Aralığa girer mi? |
| --- | --- | --- |
| {{ui mass_rel_wate2}} | uçak dişli kutuları (NASA CR-159481, PDF s. 47, denklem 29) | 1.000–2.500 hp arasında girer |
| {{ui mass_rel_nnep}} | turboprop dişli kutuları (NASA TM-83458, PDF s. 7 ve 40) | 1.000–2.500 hp arasında girer |
| {{ui mass_rel_afdd00}} | helikopterlerin ana rotor aktarması (NASA TP-2015-218751, s. 236) | girmez, yalnız karşılaştırma içindir |

Bu güç aralığı dişli kutusunun ölçüleri için yayımlanmıştır (NASA TM-83458). Kütle için de geçerli olduğu uygulamanın varsayımıdır. Motorunun gücü bunun dışındaysa uygulama kütle aralığı vermez.

Bağıntılar başka dişli kutularından çıkarılmıştır. Aralığın alt ucu bu yüzden hesaplanan kütlenin altına inebilir. Bağıntılar yalnız anma gücünü kullanır. Motorun tork sınırı anma torkundan büyükse dişli kutun bu bağıntıların verdiğinden ağır olur.

## Bu kütleye ne kadar güvenebilirsin?

Karşılaştırmak için tartılmış bir turboprop dişli kutusu gerekir. Uygulamanın elinde böyle bir veri yoktur. En yakın veri bir üst sınırdır. CT7-9B turbopropun dişli kutusu, bağlantıları ve ön taşıyıcı yapısıyla birlikte en çok 170,5 kg gelir. Bu sayı, CT7-9B ile CT7-2A motorlarının kuru kütlelerinin farkıdır (EASA TCDS IM.E.010, sayı 10, s. 10).

| Motor | Uygulamanın hesapladığı kütle | Yayımlanan kütle |
| --- | --: | --- |
| CT7-9 (M3) | {{value ct7.arch.select.m_total,M3}} | en çok 170,5 kg |
| T56-A-1 (M1) | {{value t56.arch.select.m_total,M1}} | 254,9 kg (aynı aileden T56-A-14: NASA CR-168115, PDF s. 105) |

Uygulamanın kütlesi gerçekten yüksek çıkabilir. Bu yüzden kütlenin kendisine değil, tasarımlar arasındaki farka güven.
