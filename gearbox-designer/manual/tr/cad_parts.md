# {{tool cad.parts}}

## Ne işe yarar

Bu sayfa tasarımındaki bütün parçaları listeler. Sonra onları CATIA V5’te senin için kurar.

Uygulama kurulan her parçayı CATIA’ya ölçtürür. Ölçülen değer tasarımın istediğiyle karşılaştırılır. Böylece modeldeki bir hatayı atölyeye gitmeden önce görürsün.

## Ne zaman kullanılır

Güncel bir tasarımın olduğunda kullan. Teknik resimler, montaj ve üretim sayfaları da parçaları buradan alır.

CATIA yoksa sayfa yine işine yarar. Rulmanları seçer, uyarıları okur ve CATIA için betikleri yazarsın. Betik, CATIA’ya bir parçayı adım adım çizdiren küçük bir programdır.

## Girdiler

{{ui cadpages_tab_parts}} sekmesinde şunlar vardır:

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadpages_select_bearings}} | Her yer için yükü ve devri taşıyan en hafif rulmanı bulur. |
| {{ui tool_calc_bearing_title}} | Bu düğme, bir rulmanı kendin seçebileceğin sayfayı açar. |
| {{ui cadpages_oil_switch}} | İşaretliyse yağ memeleri, borular ve yağ delikleri de çizilir. Seçimin bütün CAD ve üretim sayfalarında geçerlidir. |
| {{ui cadpages_col_take}} | İşaretli parça kurulur, listeye ve paftalara girer. |
| {{ui cadpages_col_part_no}} | Parçanın numarasıdır. |
| {{ui cadpages_col_name}} | Parçanın adıdır. |
| {{ui cadpages_col_qty}} | Dişli kutusunda bu parçadan kaç tane olduğunu gösterir. |
| {{ui cadpages_col_material}} | Parçanın malzemesini ve çeliğinin türünü yazar, örneğin “AISI 4340, ıslah çeliği”. |
| {{ui cadpages_col_mass}} | Parçanın ölçülerinden hesaplanan kütledir. |
| {{ui cadpages_col_source}} | Ölçülerin nereden geldiğini söyler. |
| {{ui cadpages_col_catia}} | Parçanın CATIA’da kurulup kurulmadığını gösterir. |

{{shot cad_parts_page}}

{{ui cadpages_tab_build}} sekmesinde şunlar vardır:

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui cadpages_folder}} | Dosyaların yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui cadpages_open_folder}} | Son işin klasörünü açar. |
| {{ui cadpages_check}} | CATIA’nın açık olup olmadığına ve yanıt verip vermediğine bakar. |
| {{ui cadpages_write}} | Betikleri ve kullanma notunu yazar. CATIA’nın açık olması gerekmez. |
| {{ui cadpages_run}} | Betikleri açık olan CATIA’da sırayla çalıştırır. |
| {{ui cadpages_stop}} | O anda kurulan parça bitince işi durdurur. |
| {{ui cadpages_compare}} | Başka bir bilgisayarda kurulmuş bir işi okur ve tasarımla karşılaştırır. |
| {{ui cadpages_all_parts}} | Karşılaştırma tablosunda hangi parçayı göreceğini bu listeden seçersin. |

Diğer üç sekme bilgi verir:

| Sekme | Ne gösterir? |
| --- | --- |
| {{ui cadpages_tab_warnings}} | Birbirine değen, çok ince kalan ya da yerine sığmayan parçaları gösterir. |
| {{ui cadpages_tab_coverage}} | Modelde neyin çizildiğini ve neyin eksik olduğunu gösterir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösterir. |

## Adım adım

### Parçaları hazırla

1. {{ui cadpages_select_bearings}} düğmesine (1) bas. {{ui cad_representative}} yazan bir rulman henüz seçilmemiştir.
2. Tabloda (2) bir satıra tıkla ve parçanın resmine bak.
3. {{ui cadpages_tab_warnings}} sekmesindeki uyarıları oku. Uyarıları parçaları kurmadan önce gidermek kolaydır.
4. İstemediğin bir parçanın {{ui cadpages_col_take}} kutusunu boşalt.

### CATIA’da kur

1. CATIA V5’i kendin aç. Uygulama onu başlatmaz, açık olana bağlanır.
2. CATIA’da yanıt bekleyen bir pencere varsa onu kapat.
3. {{ui cadpages_tab_build}} sekmesine geç ve {{ui cadpages_check}} düğmesine (1) bas.
4. CATIA bağlıysa {{ui cadpages_run}} düğmesine (2) bas.
5. İş bitene kadar CATIA’ya dokunma. Fareyle yaptığın bir seçim çalışan betiği şaşırtabilir.
6. İş bitince tabloda her parçanın karşılaştırmasına bak.

{{shot cad_parts_build}}

Bütün iş birkaç dakika sürer. Süre parça sayısına ve bilgisayarına bağlıdır. Bu sırada diğer programlarda çalışabilirsin.

### CATIA başka bir bilgisayardaysa

1. {{ui cadpages_write}} düğmesine (3) bas.
2. Oluşan iş klasörünü bütünüyle CATIA olan bilgisayara götür.
3. Oradaki `NASIL_CALISTIRILIR.txt` notunu izle. `run_all.bat` dosyası bütün betikleri sırayla çalıştırır.
4. Klasörü geri getir ve {{ui cadpages_compare}} düğmesiyle içindeki `job.json` dosyasını seç.

## Sonucu okumak

Karşılaştırma tablosunda her kontrolün bir değeri ve bir sınırı vardır. Değer, CATIA’da ölçülendir. Sınır, tasarımın istediğidir.

Her iş çıktı klasörünün içinde yeni bir klasör açar. Var olan dosyaların üzerine yazılmaz. İş klasöründe şunlar bulunur:

| Klasör | İçinde ne var? |
| --- | --- |
| CAD | CATIA parçaları ve montajı. |
| Resimler | CATIA’da çizilen teknik resimler. |
| Aktarım | Başka programlar için yazılan dosyalar. |
| GeriOkuma | CATIA’nın ölçtüğü değerler. |
| Betikler | CATIA’da çalışan betikler. |

Durdurduğun bir işte kurulmuş parçalar kalır. {{ui cadpages_run}} düğmesine yeniden basarsan iş kaldığı yerden sürer.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Rulmanların {{ui cadpages_col_source}} sütununa bak, sonra {{ui cadpages_select_bearings}} düğmesine bas. Seçilen rulmanların kaynağı ve kütlesi değişir. Mil ve yuva ölçüleri de yeni rulmanlara uyar.

CATIA’n açıksa parçaları kur. İş bitince tabloda her parçanın hacmi ve boyutları için bir satır görürsün.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| CATIA açık değil yazıyor | CATIA çalışmıyordur. | CATIA’yı aç ve bağlantıyı yeniden kontrol et. |
| CATIA açık ama yanıt vermiyor | Bir komut sürüyordur, bir pencere açık kalmıştır ya da CATIA yönetici olarak açılmıştır. | Komutu bitir ve pencereyi kapat. Sonra CATIA’yı normal kullanıcıyla aç. |
| İş yarıda durdu | CATIA’da bir pencere yanıt bekliyordur. | CATIA’ya geç, pencereyi kapat ve düğmeye yeniden bas. |
| Sonuç şimdiki parçalarla aynı değil | Tasarım, bir parça ya da numaralar o işten sonra değişmiştir. | Betikleri yeniden yaz ve parçaları yeniden kur. |
| Bir rulman temsili kaldı | Katalogda bu yük ve devir için yeterli bir rulman yoktur. | {{tool calc.bearing}} sayfasında nedenini gör. |

- Dişler gerçek evolvent biçimiyle çizilir. Diş dibi yuvarlatması ve diş ucu pahı çizilmez.
- Liste önce yalnız redüktörün parçalarını gösterir. Aksesuar dişli kutusunun parçaları da gelsin istiyorsan onu önce {{tool design.agb}} sayfasında hesapla.
- Rulmanlar bilyasız ve makarasız çizilir. Cıvata gibi küçük parçalar listededir. {{tool cad.assembly}} sayfası bunları CATIA’nın kataloğundan alıp ayrı bir montaja koyar.
- Eksenel yük bir rulman gömleğini iterse onu gövdeye vidalanan bir halka tutar. Milde omzu olmayan bir rulman bir ara halkaya dayanır. İkisi de listededir.
- Gömleği dönmeye karşı kilitleyen bir pim çizilmez. Gömleği yalnız sıkı geçmesi tutar. Üretimden önce bu kilidi sen eklemelisin (MIL-T-5955C, 3.4.4).
- Yağ aktarma gömleği dönen taşıyıcıya yağ verir. Hafif kalması için gerektiğinde alüminyumdan yapılır. İçine geçen çelik bilezik, segmanların sürtünmesine dayanır.
- Bu bir ön tasarım modelidir. Parçaları üretmeden önce bir mühendis modeli kontrol etmelidir.
