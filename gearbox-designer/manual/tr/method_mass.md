# Kütle

Tasarımlar kütlelerine göre karşılaştırılır. Uygulama iki ayrı kütle verir ve ikisi karıştırılmamalıdır:

- **Toplam kütle**, parçaların ana ölçülerinden hesaplanır. Seçim ve sıralama yalnız bunu kullanır.
- {{ui mass_heading}}, gerçek bir kutunun yaklaşık kaç kilogram geleceğini söyler. Sıralamaya girmez.

## Toplam kütle

Her parça basit bir geometriyle temsil edilir. Dişliler dolu bir silindirin belirli bir payıdır, çünkü gövdeleri inceltilir ve delinir. Çember bir halka, taşıyıcı iki plaka ve pimlerdir, miller borudur. Rulmanların kütlesi delik çaplarından, gövdeninki iki ekseni saran ince cidarlı bir kabuktan bulunur. Son olarak sızdırmazlık elemanları, borular ve cıvatalar için toplama bir pay eklenir:

{{formula study.mass 1}}

Gövdenin bağıntısı şöyledir. $a_{1}$ eksen aralığı, $D_{z}$ gövdeyi çevreleyen çap, $L_{g}$ boyu, $t_{w}$ et kalınlığı, $f_{h}$ kaburga ve flanşların payıdır:

{{formula study.mass 2}}

T700 çalışmasının seçilen tasarımında dağılım şöyledir:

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

En ağır iki kalem dişliler değil, gövde ile millerdir. Miller kaleminin de {{value study.mass.m_shaft,prop}} kadarı pervane mili ve flanşıdır. Kütleyi düşürmek için önce bunlara bakılır: gövde eksen aralığıyla ve çemberin çapıyla, pervane mili pervanenin yüküyle büyür.

Bu model kabadır ve gerçek dişli kutularıyla ayarlanmamıştır. Aynı kurallarla hesaplanan iki tasarımı karşılaştırmaya yarar. Tek başına bir kütle tahmini olarak kullanılmamalıdır.

## Kurulu kütle kestirimi

Ayrıntılı tasarımda kutu ağırlaşır: aksesuar tahrikleri, yağ donanımı, bağlantı elemanları ve paylar kaba modelin aldığından fazla gelir. Uygulama bunu tek bir çarpanla hesaba katar. Çarpan, önceki T700 çalışmasındaki ayrıntılı tasarımın kütlesinin, uygulamanın aynı görev için bulduğu tasarımın kütlesine oranıdır. Giriş tahriki, yağ soğutucusu ve yağ deposu bu kütlede yoktur.

Çarpan tek bir tasarımdan geldiği için kestirimin yanında bir **bant** verilir. Bant, kestirimi yayımlanmış kütle bağıntılarıyla karşılaştırır:

| Bağıntı | Ne için çıkarıldı | Bantta mı |
| --- | --- | --- |
| {{ui mass_rel_wate2}} | uçak dişli kutuları (NASA CR-159481, PDF s. 47, denklem 29) | 1.000–2.500 hp arasında |
| {{ui mass_rel_nnep}} | turboprop dişli kutuları (NASA TM-83458, PDF s. 7 ve 40) | 1.000–2.500 hp arasında |
| {{ui mass_rel_afdd00}} | helikopterlerin ana rotor aktarması (NASA TP-2015-218751, s. 236) | hayır, yalnız karşılaştırma için |

Güç aralığı NASA TM-83458'in kutu ölçüleri için verdiği aralıktır; kütleye de uygulanması uygulamanın varsayımıdır. Gücünüz bu aralığın dışındaysa bant verilmez.

Bağıntılar başka kutulardan çıkarıldığı için bandın alt ucu toplam kütlenin altına düşebilir. Motorun tork sınırı anma torkundan büyükse kutunuz bu bağıntıların verdiğinden ağır olur, çünkü bağıntılar yalnız anma gücünü bilir.

## Ne kadar güvenilir

Uygulamanın elinde, kütlesi tartılmış ve bu hesapla karşılaştırılabilecek bir turboprop dişli kutusu yoktur. Yayımlanmış en yakın veri bir üst sınırdır: CT7-9B turbopropun dişli kutusu, aksesuar bağlantıları, tahrik mili ve ön taşıyıcı yapısıyla birlikte en çok 170,5 kg gelir (CT7-9B ile CT7-2A motorlarının kuru kütle farkı: EASA TCDS IM.E.010, sayı 10, s. 10). Uygulamanın aynı motor için bulduğu M3 tasarımının toplam kütlesi ise {{value ct7.arch.select.m_total,M3}}, yani gerçek kutudan ağırdır.

Sonuç olarak uygulamanın kütlesi yüksek çıkabilir. Mutlak değeri değil, seçenekler arasındaki farkı kullanın.
