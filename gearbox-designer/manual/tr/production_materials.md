# {{tool production.materials}}

## Ne işe yarar

Bu sayfa havacılıkta kullanılan malzemelerin kataloğudur. Burada her parçanın malzemesini görür ve başka bir malzeme seçersin.

Aynı çeliğin birçok adı olabilir. Uygulama Amerikan, Avrupa ve Alman numaralarını birbirine bağlar.

## Ne zaman kullanılır

Üretim rotasını görmeden önce ya da gördükten sonra kullanabilirsin. Malzeme değişince ısıl işlem, rota, muayene ve süre yeniden çıkarılır.

Atölye başka bir çelik önerirse onu burada ara.

## Girdiler

{{ui prodoutput_tab_grades}} sekmesinde şunlar vardır:

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui prodoutput_mat_search}} | Bir ad ya da numara yazınca listeyi süzer. |
| {{ui prodoutput_mat_col_grade}} | Malzemenin adıdır. |
| {{ui prodoutput_mat_col_use}} | Malzemenin listede seçtiğin parçaya uyup uymadığını yazar. |
| {{ui prodoutput_mat_col_heat}} | Malzemenin hangi ısıl işlemi gördüğüdür. |
| {{ui prodoutput_mat_col_Rm}} | Malzemenin kopmadan taşıdığı en büyük gerilmedir. |
| {{ui prodoutput_mat_col_case}}, {{ui prodoutput_mat_col_core}} | Yüzeyin ve iç kısmın sertliğidir. |
| {{ui prodoutput_mat_col_Tmax}} | Malzemenin çalışabildiği en yüksek sıcaklıktır. |
| {{ui prodoutput_mat_use}} | Tabloda seçtiğin malzemeyi parçaya verir. |
| {{ui prodoutput_mat_default}} | Uygulamanın baştaki seçimini geri getirir. |

{{ui prodoutput_tab_heat}} sekmesi parçanın sertleşme derinliğini ve fırın süresini gösterir. Oradaki {{ui prodoutput_mat_heat}} düğmesi seni {{tool production.heat}} hesabına götürür.

{{shot production_materials_page}}

### Üretim sayfalarının ortak düğmeleri

Bu alanlar üretim sayfalarının çoğunda aynıdır. Bir sayfada seçtiğin parça ve yaptığın değişiklik diğerlerine de geçer.

| Alan, düğme ya da sekme | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui prodpage_parts}} | Parçaların listesidir. Tıkladığın parçanın bilgileri yanında açılır. |
| {{ui prodpage_form_open}} | Tasarımda olmayan bir parça için form açar. |
| {{ui prodpage_form_kind}}, {{ui prodpage_form_name}}, {{ui prodpage_form_qty}} | Eklediğin parçanın türü, adı ve sayısıdır. |
| {{ui prodpage_size_z}}, {{ui prodpage_size_mn}} (mm), {{ui prodpage_size_b}} (mm), {{ui prodpage_size_bore}} (mm) | Bir dişlinin zorunlu ölçüleridir. Başka bir tür seçersen bu alanlar değişir. |
| {{ui prodpage_size_alpha_n}} (°), {{ui prodpage_form_optional}} · {{ui prodpage_size_beta}} (°), {{ui prodpage_form_optional}} · {{ui prodpage_size_x}}, {{ui prodpage_form_optional}} · {{ui prodpage_size_da}} (mm), {{ui prodpage_form_optional}} | Boş bırakırsan uygulama düz bir dişliyi standart kavrama açısıyla alır. Diş ucu çapını kendisi hesaplar. |
| {{ui prodpage_form_add}}, {{ui ui_cancel}} | Parçayı listeye ekler ya da formu kapatır. |
| {{ui prodpage_form_remove}} | Elle eklediğin parçayı siler. Tasarımın parçaları silinmez. |
| {{ui prodpage_reset}} | Yalnız bu sayfadaki değişikliklerini siler. |
| {{ui prodpage_copy}} | Tabloyu panoya kopyalar. Excel’e yapıştırabilirsin. |
| {{ui prodpage_excel}} | Bütün parçaların planını tek bir Excel dosyasına yazar. |
| {{ui prodpage_pdf}} | Seçili parçanın üretim föyünü PDF yapar. |
| {{ui prodpage_tab_sources}} | Plandaki sayıların nereden geldiğini gösterir. |
| {{ui prodpage_tab_coverage}} | Uygulamanın hesaplamadığı konuları yazar. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösterir. |

## Adım adım

1. Listeden bir parça seç. Tabloda onun malzemesi seçili gelir.
2. Aradığın malzemenin adını ya da numarasını arama alanına (1) yaz.
3. Tabloda (2) bir satıra tıkla ve altta yazan bilgileri oku.
4. Malzeme parçaya uyuyorsa {{ui prodoutput_mat_use}} düğmesine (3) bas.
5. {{ui prodoutput_tab_heat}} sekmesinde yeni sertleşme derinliğine bak.
6. {{tool production.route}} sayfasında hangi adımların değiştiğini gör.

## Sonucu okumak

{{ui prodoutput_mat_col_use}} sütunu üç şey söyleyebilir: {{ui prodoutput_mat_in_use}}, {{ui prodoutput_mat_fits}} ya da {{ui prodoutput_mat_fits_not}}. Uygun olmayan bir satıra tıklarsan nedeni altta yazar.

Boş bir hücre, malzemenin üreticisinin o değeri yayımlamadığını gösterir. Uygulama boş hücreyi tahminle doldurmaz.

Baştaki malzeme bir hesabın sonucu değildir. Uygulama aynı tür parçaya her motorda aynı malzemeyi verir. Motorun gerçek malzemesini biliyorsan onu seç.

> Dikkat: Buradaki seçim yalnız üretim planını değiştirir. Dişlerin dayanımı tasarımın kendi çeliğiyle hesaplanmıştır. Farklı bir çelikle dayanım istiyorsan {{tool calc.gearpair}} sayfasını kullan.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Bir dişli seç ve arama alanına 17CrNiMo6 yaz. Uygulama bu çeliği diğer adlarıyla bulur ve dişliye uyup uymadığını yazar.

{{ui prodoutput_mat_use}} düğmesine bas ve alttaki mesajı oku. Sonra {{ui prodoutput_mat_default}} düğmesiyle eski seçime dön.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Aradığın çelik yok | Katalogda bu çelik için kaynağı açık bir değer yoktur. | Listede kalan yakın malzemelere bak, ama onların aynı olmadığını unutma. |
| Bir malzeme uygun değil | Isıl işlemi ya da dayanımı parçaya uymuyordur. | Alttaki nedeni oku ve başka bir satır seç. |
| Rulmana malzeme veremiyorsun | Rulman hazır alınır. | Bir şey yapman gerekmez, malzemesini üreticisi seçer. |

- Fiyat ve temin süresi katalogda yoktur. Fiyatı {{tool production.cost}} sayfasında girersin.
- Parçanın kütlesi malzemeyle değişmez, çünkü tasarımın yoğunluğuyla hesaplanır.
