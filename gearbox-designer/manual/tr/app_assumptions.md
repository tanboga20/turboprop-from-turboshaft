# Varsayımlar

Ön tasarımda her değer bilinmez. Uygulama bilinmeyen değerlerin yerine bir varsayım kullanır. Bu bölüm tasarım hesabındaki sabit değerleri kaynaklarıyla listeler. Hesap sayfalarının varsayımları kendi sayfalarında, {{ui page_panel_scope}} bölümündedir.

Kaynak sütununda bir belgenin adı yoksa şu iki sözden biri yazar:

- **Önceki çalışma.** Değer, bu uygulamadan önce yapılmış bir dişli kutusu tasarımından alınmıştır. Nedeni orada yazılıdır ama her zaman bir standarda dayanmaz. {{tool design.trace}} sayfası bu değerlerin yanına {{ui prefix_earlier}} yazar.
- **Uygulamanın varsayımı.** Değeri uygulama seçmiştir ve bir belgeden gelmez.

Bu değerler tek bir motora özgü değildir. Uygulama onları bütün motorlarda kullanır.

## Oran ve diş sayıları

| Sembol | Neyi anlatır? | Değer | Kaynak |
| --- | --- | --: | --- |
| $i_{tol}$ | Oranın hedeften ne kadar farklı olabileceği | {{value study.derived.ratio.i_tol}} | Önceki çalışma |
| $c_{min}$ | Komşu planetlerin diş uçları arasında kalması gereken en küçük boşluk. Modülün katıdır. | {{value study.teeth.rules.c_min}} | Önceki çalışma |
| $g_{post,min}$ | Planet taşıyıcının kolonuna kalması gereken en küçük yer | {{value study.stage2.g_post,min}} | Önceki çalışma |
| $\alpha_{n}$ | Kavrama açısı | {{value study.stage1.α_n}} | Önceki çalışma. ISO 53:1998 temel kremayerinin açısıdır. |
| $\beta_{1}$ | Helisel kademenin helis açısı | {{value study.stage1.β_1}} | Önceki çalışma |
| $\psi_{1}$ | Birinci kademede diş genişliğinin pinyon çapına oranı | {{value study.stage1.ψ_1}} | Önceki çalışma |
| $\psi_{2}$ | Planet kademesinde diş genişliğinin küçük dişlinin çapına oranı | {{value study.stage2.ψ_2}} | Önceki çalışma |

## Dişliler

| Sembol | Neyi anlatır? | Değer | Kaynak |
| --- | --- | --: | --- |
| $K_{A}$ | Motorun ve pervanenin yükü ne kadar dalgalandırdığı | {{value study.stage1.K_A}} | ISO 6336-1:2019, Tablo 4 |
| $K_{v}$ | Dişliler dönerken titreşimin eklediği yük | {{value study.stage1.K_v}} | Önceki çalışma |
| $K_{H\beta}$ | Yükün diş genişliği boyunca eşit dağılmaması | {{value study.stage1.K_Hβ}} | Önceki çalışma |
| $K_{H\alpha}$ | Yükün aynı anda kavrayan dişlere eşit bölünmemesi | {{value study.stage1.K_Hα}} | Önceki çalışma |
| $K_{\gamma}$ | Yükün planetlere eşit bölünmemesi. Değer, T700 örneğinde seçilen planet sayısı içindir. | {{value study.stage2.K_γ}} | AGMA 6123-C16, Tablo 7, seviye 3. Üç planette 1,05, bir varsayım (NASA TM-105651) |
| $Z_{LvR}$ | Yağın, çevre hızının ve yüzey pürüzlülüğünün ortak etkisi | {{value study.stage1.Z_LvR}} | Önceki çalışma |
| $Z_{NT}$ | Bütün ömür tam torkta geçerse diş yüzeyinde ömür katsayısı. Görev profili varsa her dişlinin kendi katsayısı bulunur. | {{value study.stage1.Z_NT,full}} | ISO 6336-2:2019, Tablo 5 |
| $Y_{NT}$ | Bütün ömür tam torkta geçerse diş dibinde ömür katsayısı. Görev profili varsa her dişlinin kendi katsayısı bulunur. | {{value study.stage1.Y_NT,full}} | ISO 6336-3:2019, Tablo 3 |
| $Z_{NT,st}$ | Kısa süreli torkta diş yüzeyinin ömür katsayısı | {{value study.stage1.Z_NT,st}} | Önceki çalışma |
| $Y_{NT,st}$ | Kısa süreli torkta diş dibinin ömür katsayısı | {{value study.stage1.Y_NT,st}} | Önceki çalışma |
| $Y_{M,planet}$ | Planet dişinin iki yöne de eğilmesi | {{value study.stage2.Y_M,planet}} | Önceki çalışma |
| $\sigma_{Hlim,ring}$ | Nitrürlenmiş halkanın temas yorulma sınırı | {{value study.stage2.σ_Hlim,ring}} | Önceki çalışma |
| $\sigma_{Flim,ring}$ | Nitrürlenmiş halkanın diş dibi yorulma sınırı | {{value study.stage2.σ_Flim,ring}} | Önceki çalışma |

Güneşin, planetlerin ve paralel kademedeki dişlilerin dayanımı sabit değildir. {{param gear_steel}} girdisinden gelir (ISO 6336-5:2016, sementasyon çeliği).

## Miller

| Sembol | Neyi anlatır? | Değer | Kaynak |
| --- | --- | --: | --- |
| $S_{ut}$ | Mil çeliğinin çekme dayanımı (AISI 4340) | {{value study.layout.shafts.S_ut}} | Önceki çalışma |
| $S_{y}$ | Mil çeliğinin akma dayanımı | {{value study.layout.shafts.S_y}} | Önceki çalışma |
| $d_{i}/d_{o}$ | Milin iç çapının dış çapına oranı | {{value study.layout.shafts.d_i/d_o}} | Önceki çalışma |
| $K_{f}$ | Eğilmede çentik katsayısı | {{value study.layout.shafts.K_f}} | Önceki çalışma |
| $K_{fs}$ | Burulmada çentik katsayısı | {{value study.layout.shafts.K_fs}} | Önceki çalışma |
| $n_{f,min}$ | İzin verilen en küçük yorulma emniyet katsayısı | {{value study.layout.shafts.n_f,min}} | Önceki çalışma |
| $k_{ult}$ | Kırılma kontrolünde limit yükün kaç katının alındığı | {{value study.layout.shafts.k_ult}} | Önceki çalışma |
| $k_{crit}$ | Kritik devrin çalışma devrinden ne kadar yüksek olması gerektiği | {{value study.layout.critical.k_crit}} | Önceki çalışma |

## Rulmanlar

| Sembol | Neyi anlatır? | Değer | Kaynak |
| --- | --- | --: | --- |
| $s_{0,min}$ | Rulmanda izin verilen en küçük statik emniyet katsayısı | {{value study.layout.bearings.s_0,min}} | Önceki çalışma |
| $k_{os}$ | Kısa süreli aşırı devir | {{value study.layout.bearings.k_os}} | Önceki çalışma |
| $DN_{max}$ | Delik çapı ile devrin çarpımının sınırı | {{value study.layout.bearings.DN_max}} | Önceki çalışma |
| $D_{w}/D_{or}$ | Planet rulmanında makara çapının dış bilezik çapına oranı | {{value study.layout.bearings.D_w/D_or}} | Önceki çalışma |
| $L_{w}/b_{2}$ | Makara boyunun diş genişliğine oranı | {{value study.layout.bearings.L_w/b_2}} | Önceki çalışma |
| $\psi$ | Kaymalı planet yatağının göreli boşluğu | {{value pt6a.layout.bearings.ψ}} | Uygulamanın varsayımı. Yayımlanan aralık 0,001–0,003 (US 12,173,661 B2). |
| $p_{en}$ | Kaymalı yatağa gelen yağın basıncı | {{value pt6a.layout.bearings.p_en}} | Uygulamanın varsayımı. Genellikle 0,05–0,2 MPa (ISO 7902-1:2026). |
| $d_{L}$ | Yağ deliğinin çapı | {{value pt6a.layout.bearings.d_L}} | Uygulamanın varsayımı |
| $T_{ex,lim}$ | Kaymalı yataktan çıkan yağın en yüksek sıcaklığı | 100 °C (PT6A örneğinde {{value pt6a.layout.bearings.T_ex,lim}}) | Genel makineler için verilen sınırdır (ISO 7902-3:2026, Tablo 4). PT6A örneğindeki değer uygulamanın varsayımıdır. |

## Kütle ve seçim

| Sembol | Neyi anlatır? | Değer | Kaynak |
| --- | --- | --: | --- |
| $s_{misc}$ | Sızdırmazlık elemanları, borular, cıvatalar ve sensörler için kütleye eklenen pay | {{value study.mass.s_misc}} | Önceki çalışma |
| $\Delta{m}$ | Eşit hafif sayılan tasarımlar arasındaki en büyük kütle farkı | {{value study.select.Δm}} | Önceki çalışma |

## Pervane yükleri ve yerleşim

Pervanenin yükleri, görev ve parçaların yeri sabit değildir. Motora ve pervaneye göre değişir. {{tool design.engine}} sayfası her birinin değerini ve kaynağını gösterir.

## Bir varsayım sonucu ne kadar değiştirir?

Bunu iki yoldan görebilirsin. Değer bir girdiyse {{tool design.sensitivity}} sayfasını kullan. Değer sabitse ilgili hesap sayfasını aç ve değerleri tasarımdan al. Varsayımı orada değiştirip yeniden hesapla.

> Dikkat: Çukurlaşma emniyet katsayısı sınırına yakınsa sonuç $K_{H\beta}$ ve $Z_{LvR}$ değerlerine çok duyarlıdır. {{tool design.trace}} sayfasındaki $K_{H\beta,lim}$ değerine bak. Yükün diş genişliği boyunca en çok ne kadar kötü dağılabileceğini gösterir.
