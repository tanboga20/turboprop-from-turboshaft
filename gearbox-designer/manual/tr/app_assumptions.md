# Varsayımlar

Ön tasarımda her değer bilinmez. Bilinmeyenlerin yerine uygulama bir değer kabul eder. Bu ek, tasarım hesabının sabit kabullerini kaynaklarıyla listeler. Hesap araçlarının varsayımları kendi sayfalarında, {{ui page_panel_scope}} bölümündedir.

Kaynak sütunundaki iki söz bir belge adı değildir:

- **Önceki çalışma**: T700 çalışmasının (turboprop-from-turboshaft) kabulüdür. Orada gerekçesi yazılıdır, ama bir standarttan alınmış olması gerekmez.
- **Uygulamanın varsayımı**: değeri uygulama seçmiştir.

## Oran ve diş sayıları

| Sembol | Neyi belirler | Değer | Kaynak |
| --- | --- | --: | --- |
| $i_{tol}$ | Oranın hedeften izin verilen bağıl farkı | {{value study.derived.ratio.i_tol}} | önceki çalışma |
| $c_{min}$ | Komşu planetlerin diş uçları arasındaki en küçük boşluk (modülün katı) | {{value study.teeth.rules.c_min}} | önceki çalışma |
| $g_{post,min}$ | Taşıyıcı direğine kalan en küçük boşluk | {{value study.stage2.g_post,min}} | önceki çalışma |
| $\alpha_{n}$ | Kavrama açısı | {{value study.stage1.α_n}} | önceki çalışma; ISO 53:1998'in temel kremayeri |
| $\beta_{1}$ | Helisel kademenin helis açısı | {{value study.stage1.β_1}} | önceki çalışma |
| $\psi_{1}$ | Birinci kademede diş genişliğinin pinyon çapına oranı | {{value study.stage1.ψ_1}} | önceki çalışma |
| $\psi_{2}$ | Planet kademesinde diş genişliğinin küçük dişlinin çapına oranı | {{value study.stage2.ψ_2}} | önceki çalışma |

## Dişlilerin yük ve dayanım katsayıları

| Sembol | Neyi belirler | Değer | Kaynak |
| --- | --- | --: | --- |
| $K_{A}$ | Motor ve pervaneden gelen yük dalgalanması | {{value study.stage1.K_A}} | ISO 6336-1:2019, Tablo 4 |
| $K_{v}$ | Dönerken doğan titreşim | {{value study.stage1.K_v}} | önceki çalışma |
| $K_{H\beta}$ | Yükün diş genişliği boyunca dağılımı | {{value study.stage1.K_Hβ}} | önceki çalışma |
| $K_{H\alpha}$ | Yükün kavrayan dişlere dağılımı | {{value study.stage1.K_Hα}} | önceki çalışma |
| $K_{\gamma}$ | Yükün planetlere dağılımı (T700 çalışmasının seçilen planet sayısında) | {{value study.stage2.K_γ}} | AGMA 6123-C16, Tablo 7, seviye 3 |
| $Z_{LvR}$ | Yağ, hız ve yüzey pürüzlülüğü | {{value study.stage1.Z_LvR}} | önceki çalışma |
| $Z_{NT}$ | Temasta ömür katsayısı | {{value study.stage1.Z_NT}} | önceki çalışma |
| $Y_{NT}$ | Diş dibinde ömür katsayısı | {{value study.stage1.Y_NT}} | önceki çalışma |
| $Z_{NT,st}$ | Kısa süreli torkta temas | {{value study.stage1.Z_NT,st}} | önceki çalışma |
| $Y_{NT,st}$ | Kısa süreli torkta diş dibi | {{value study.stage1.Y_NT,st}} | önceki çalışma |
| $Y_{M,planet}$ | Planet dişinin iki yönde eğilmesi | {{value study.stage2.Y_M,planet}} | önceki çalışma |
| $\sigma_{Hlim,ring}$ | Nitrürlenmiş çemberin temas sınırı | {{value study.stage2.σ_Hlim,ring}} | önceki çalışma |
| $\sigma_{Flim,ring}$ | Nitrürlenmiş çemberin eğilme sınırı | {{value study.stage2.σ_Flim,ring}} | önceki çalışma |

Güneşin, planetlerin ve paralel kademe dişlilerinin dayanımı sabit değildir, {{param gear_steel}} girdisinden gelir (ISO 6336-5:2016, sementasyon çeliği).

## Miller

| Sembol | Neyi belirler | Değer | Kaynak |
| --- | --- | --: | --- |
| $S_{ut}$ | Mil çeliğinin çekme dayanımı (AISI 4340) | {{value study.layout.shafts.S_ut}} | önceki çalışma |
| $S_{y}$ | Mil çeliğinin akma dayanımı | {{value study.layout.shafts.S_y}} | önceki çalışma |
| $d_{i}/d_{o}$ | İç çapın dış çapa oranı | {{value study.layout.shafts.d_i/d_o}} | önceki çalışma |
| $K_{f}$ | Eğilmede çentik katsayısı | {{value study.layout.shafts.K_f}} | önceki çalışma |
| $K_{fs}$ | Burulmada çentik katsayısı | {{value study.layout.shafts.K_fs}} | önceki çalışma |
| $n_{f,min}$ | En düşük yorulma emniyet katsayısı | {{value study.layout.shafts.n_f,min}} | önceki çalışma |
| $k_{ult}$ | Kopma denetiminde sınır yükün katı | {{value study.layout.shafts.k_ult}} | önceki çalışma |
| $k_{crit}$ | Kritik hızın çalışma devrinin üstündeki payı | {{value study.layout.critical.k_crit}} | önceki çalışma |

## Rulmanlar

| Sembol | Neyi belirler | Değer | Kaynak |
| --- | --- | --: | --- |
| $s_{0,min}$ | En düşük statik emniyet | {{value study.layout.bearings.s_0,min}} | önceki çalışma |
| $k_{os}$ | Kısa süreli aşırı devir | {{value study.layout.bearings.k_os}} | önceki çalışma |
| $DN_{max}$ | Delik çapı ile devrin çarpımının sınırı | {{value study.layout.bearings.DN_max}} | önceki çalışma |
| $D_{w}/D_{or}$ | Planet rulmanında makara çapının dış bilezik çapına oranı | {{value study.layout.bearings.D_w/D_or}} | önceki çalışma |
| $L_{w}/b_{2}$ | Makara boyunun diş genişliğine oranı | {{value study.layout.bearings.L_w/b_2}} | önceki çalışma |
| $\psi$ | Kaymalı planet yatağının bağıl boşluğu | {{value pt6a.layout.bearings.ψ}} | uygulamanın varsayımı; US 12,173,661 B2: 0,001–0,003 |
| $p_{en}$ | Kaymalı yatağa yağ besleme basıncı | {{value pt6a.layout.bearings.p_en}} | uygulamanın varsayımı; ISO 7902-1:2026: genellikle 0,05–0,2 MPa |
| $d_{L}$ | Yağ deliğinin çapı | {{value pt6a.layout.bearings.d_L}} | uygulamanın varsayımı |
| $T_{ex,lim}$ | En yüksek yağ çıkış sıcaklığı | {{value pt6a.layout.bearings.T_ex,lim}} | ISO 7902-3:2026, Tablo 4 |

## Kütle ve seçim

| Sembol | Neyi belirler | Değer | Kaynak |
| --- | --- | --: | --- |
| $s_{misc}$ | Sızdırmazlık, boru, cıvata ve sensörlerin toplama payı | {{value study.mass.s_misc}} | önceki çalışma |
| $\Delta{m}$ | Eşit hafif sayılan tasarımların kütle bandı | {{value study.select.Δm}} | önceki çalışma |

<!-- Yeri: motora göre alınan yük, görev ve yerleşim değerleri (başlık: Yükler ve yerleşim). -->

## Değerin değişmesi neyi değiştirir

Bir varsayımın sonuca etkisini görmenin iki yolu vardır. Girdi olan değerler için {{tool design.sensitivity}} aracını kullanın. Sabit olanlar için ilgili hesap aracını açın, değerleri tasarımdan alın ve varsayımı orada değiştirin.

> Dikkat: Temas emniyetinin payı küçükse sonuç $K_{H\beta}$ ve $Z_{LvR}$ değerlerine çok duyarlıdır. Hesap izindeki $K_{H\beta,lim}$, yükün diş genişliği boyunca ne kadar kötü dağılabileceğini söyler.
