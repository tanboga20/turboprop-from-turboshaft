# {{tool cad.drawings}}

## Ne işe yarar

Bu sayfa yapılacak her parçanın teknik resmini hazırlar. Bir resim sayfasına pafta denir. Paftada parçanın görünüşleri, ölçüleri, toleransları ve yüzey pürüzlülükleri vardır.

Tolerans, bir ölçünün ne kadar sapabileceğidir. Pürüzlülük, yüzeyin ne kadar düzgün olması gerektiğini söyler. Uygulama ikisini de kurallarla önerir, sen değiştirebilirsin.

Paftaları önce burada görürsün. Sonra onları CATIA’da çizdirir ya da PDF olarak alırsın.

## Ne zaman kullanılır

Rulmanları seçip parçaların uyarılarını giderdikten sonra kullan. Toleranslar rulmanlara ve geçmelere bağlıdır. Rulman değişince pafta da değişir.

Parçaların CATIA’da kurulmuş olması şart değildir. Eksik bir parça, resmi çizilmeden önce kendiliğinden kurulur.

## Girdiler

{{ui drawpage_tab_sheets}} sekmesinde şunlar vardır:

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui drawpage_language}} | Paftanın yazıları {{ui drawpage_turkish}} ya da {{ui drawpage_english}} olur. |
| {{ui drawpage_revision}} | Antetteki revizyon harfidir. Verdiğin bir paftayı değiştirirsen sonraki harfi yaz. |
| {{ui drawpage_col_part_no}}, {{ui drawpage_col_name}} | Paftanın numarası ve gösterdiği parçadır. |
| {{ui drawpage_col_paper}}, {{ui drawpage_col_scale}} | Kâğıdın boyu ve resmin ölçeğidir. |
| {{ui drawpage_col_catia}} | Paftanın CATIA’da çizilip çizilmediğini gösterir. |
| {{ui drawpage_pdf}} | Seçili paftayı gerçek boyutunda PDF yapar. CATIA gerekmez. |
| {{ui drawpage_edit_sheet}} | Paftayı {{tool cad.sketch}} sayfasında açar. |

{{shot cad_drawings_page}}

{{ui drawpage_tab_tolerances}} sekmesinde şunlar vardır:

| Düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui drawpage_col_kind}}, {{ui drawpage_col_surface}} | Toleransın türü ve ait olduğu yüzeydir. |
| {{ui drawpage_col_value}} | İzin verilen sapma, geçme sınıfı ya da pürüzlülük değeridir. Hücresine yazıp değiştirebilirsin. |
| {{ui drawpage_col_datums}} | Toleransın hangi yüzeylere göre ölçüldüğünü gösteren harflerdir. Çizimde harfin yanındaki PD, kamalı milin taksimat dairesinin ekseni demektir. |
| {{ui drawpage_col_origin}} | Değeri kuralın mı senin mi verdiğini söyler. |
| {{ui drawpage_col_remove}} | İşaretlersen tolerans paftadan çıkar. |
| {{ui drawpage_col_source}}, {{ui drawpage_col_reason}} | Kuralın adını, kaynağını ve nedenini verir. |
| {{ui drawpage_reset_row}} | Seçili satırdaki değişikliğini siler. |
| {{ui drawpage_reset_all}} | Bütün paftalardaki değişikliklerini siler. |

{{ui drawpage_tab_catia}} sekmesinde şunlar vardır:

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui drawpage_scope_one}}, {{ui drawpage_scope_all}} | Kaç paftanın çizileceğini seçer. |
| {{ui cadpages_folder}} | Dosyaların yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui cadpages_open_folder}} | Son işin klasörünü açar. |
| {{ui cadpages_check}} | CATIA’nın açık olup olmadığına ve yanıt verip vermediğine bakar. |
| {{ui drawpage_write}} | Resim betiklerini iş klasörüne ekler. CATIA’nın açık olması gerekmez. |
| {{ui cadpages_run}} | Paftaları açık olan CATIA’da çizer. |
| {{ui cadpages_stop}} | O anda çizilen pafta bitince işi durdurur. |
| {{ui drawpage_compare}} | Uygulamanın dışında çizilmiş paftaları okur ve karşılaştırır. |

Diğer üç sekme bilgi verir:

| Sekme | Ne gösterir? |
| --- | --- |
| {{ui cadpages_tab_warnings}} | Paftalarda dikkat etmen gerekenleri gösterir. |
| {{ui cadpages_tab_coverage}} | Paftada nelerin olduğunu ve nelerin eksik kaldığını gösterir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösterir. |

## Adım adım

### Paftayı gözden geçir

1. Tablodan (1) bir pafta seç. Resmi yanında görünür.
2. {{ui drawpage_tab_tolerances}} sekmesine geç. Bir satıra tıklarsan kuralı ve nedeni altta yazar.
3. Bir değeri değiştirmek istersen hücresine yaz. Referans harflerinin arasına çizgi koy, örneğin `A | B`.
4. Çizgi ya da yazı eklemek istersen {{ui drawpage_edit_sheet}} düğmesine (3) bas.
5. CATIA istemiyorsan {{ui drawpage_pdf}} düğmesiyle (2) paftayı PDF yap.

### Paftayı düzenle

{{ui drawpage_edit_sheet}} paftayı {{tool cad.sketch}} sayfasında açar. Orada toleransları değiştirebilir, çizgi, daire ve yazı ekleyebilirsin. Parçanın görünüşleri ve antet kilitlidir, çünkü onlar tasarımdan gelir.

İşin bitince oradaki {{ui sketchpage_tool_to_sheet}} düğmesine bas. Eklediklerin bu sayfaya ve CATIA’daki resme de geçer.

### CATIA’da çizdir

1. CATIA V5’i kendin aç ve açık pencerelerini kapat.
2. {{ui drawpage_tab_catia}} sekmesine geç ve {{ui cadpages_check}} düğmesine (1) bas.
3. Önce {{ui drawpage_scope_one}} (2) seç. Sonuç iyiyse kalanları sonra çizdir.
4. {{ui cadpages_run}} düğmesine (3) bas ve iş bitene kadar CATIA’ya dokunma.
5. Tabloda paftanın karşılaştırmasına bak.

{{shot cad_drawings_catia}}

Bir pafta yaklaşık bir dakika sürer. Parçası kurulu değilse önce o kurulur.

## Sonucu okumak

Çizim bitince uygulama CATIA’daki resmi okur. Ölçüleri, yazıları ve görünüşleri tek tek paftayla karşılaştırır. Değer sütunu CATIA’daki resmi, sınır sütunu paftayı gösterir.

{{ui drawpage_col_catia}} sütununda {{ui drawpage_state_changed}} yazıyorsa pafta çizildikten sonra değişmiştir. Onu yeniden çizdir. Önceki resim silinmez, Resimler klasörünün içinde saklanır.

CATIA’daki resimde iki şeyi bil:

- Görünüşler 3B modele bağlıdır. Ölçüler ve yazılar bağlı değildir. Tasarım değişince paftayı yeniden çizdir.
- Tolerans çerçeveleri çizgi ve yazıdan oluşur. Üstlerine çift tıklayınca CATIA’nın tolerans penceresi açılmaz. Bunun nedeni CATIA V5 R19’un kendi çerçevelerini betiklere açmamasıdır.

Bu yüzden bir toleransı CATIA’da değil, bu sayfada değiştir. CATIA’da yaptığın düzeltmeler uygulamaya geri gelmez.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Listeden pervane milini seç ve {{ui drawpage_tab_tolerances}} sekmesine geç. Rulman oturan bir yüzeyin geçme sınıfını bul ve satırına tıkla. Altta bu sınıfın kuralı ve nedeni yazar.

Aynı milde bir pürüzlülük değerini değiştir. {{ui drawpage_col_origin}} sütunu {{ui drawpage_origin_rule}} yerine {{ui drawpage_origin_user}} gösterir. {{ui drawpage_reset_row}} düğmesi kuralın değerini geri getirir.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Montaj paftası yok | {{tool cad.parts}} sayfasında bazı parçalar işaretli değildir. | Bütün parçaları orada işaretle. |
| Bazı paftalar çizilemiyor | İş klasörü bu parçaları kurmuyordur. | {{tool cad.parts}} sayfasında betikleri yeniden yaz. |
| Revizyon kabul edilmiyor | Alan en çok üç harf ya da rakam alır. | Kısa bir harf yaz, örneğin B. |
| Bir yüzeyin toleransı yok | Bu yüzey için kural yoktur ve uygulama değer uydurmaz. | Toleransı sen belirle ve paftaya ekle. |

- Geçmeler sınıf olarak yazılır, örneğin k6. Mikrometre cinsinden sapmaları {{tool calc.fits}} sayfası verir.
- CATIA’nın yazdığı DXF dosyaları çok büyük olabilir. Hafif bir DXF için {{tool cad.export}} sayfasını kullan.
- Paftalar bir ön tasarım içindir. Üretimden önce bir mühendis her birini kontrol etmeli ve onaylamalıdır.
