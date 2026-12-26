# {{tool production.sheet}}

## Ne işe yarar

Üretim föyü, bir parçanın atölyeye giden belgesidir. İçinde parçanın resmi, malzemesi, yapım adımları ve muayenesi vardır.

Bu sayfa her parçanın föyünü hazırlar ve PDF olarak yazar.

## Ne zaman kullanılır

Üretim planının sonunda kullan. Önce rotayı, malzemeyi, uygunluğu ve muayeneyi gözden geçir. Föy o sayfalardaki son durumu yazar.

## Girdiler

{{ui prodoutput_tab_preview}} sekmesinde seçili parçanın föyü basılacağı gibi görünür. {{ui prodoutput_tab_write}} sekmesinde şunlar vardır:

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui cadpages_folder}} | Dosyaların yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui prodoutput_sheet_write}} | İşaretli her parça için bir PDF yazar. |
| {{ui prodoutput_sheet_book}} | Bütün planı tek bir Excel dosyasına yazar. |
| {{ui cadpages_stop}} | O anda yazılan föy bitince durur. Yazılmış dosyalar kalır. |
| {{ui prodoutput_sheet_all}}, {{ui prodoutput_sheet_none}} | Bütün parçaları işaretler ya da işaretleri kaldırır. |
| {{ui prodoutput_sheet_col_take}} | Föyü yazılacak parçaları bu sütunda işaretlersin. |
| {{ui cadrun_col_part}} | Parçanın adını yazar. |
| {{ui prodoutput_sheet_col_result}} | Yazma işinin sonucunu gösterir. |

{{shot production_sheet_page}}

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

1. Listeden (1) bir parça seç ve föyünü (2) oku.
2. Föyün başındaki {{ui prodsheet_watch}} bölümüne bak. Bir uyarı varsa önce onu ilgili sayfada gider.
3. {{ui prodoutput_tab_write}} sekmesine geç ve parçaları işaretle.
4. Klasörü seç ve {{ui prodoutput_sheet_write}} düğmesine bas.
5. Sonuç sütununda her föyün yazıldığını gör.

Uygulama her dosyayı yazdıktan sonra yeniden okur. Eksik bir dosya varsa tabloda yazar.

## Sonucu okumak

Sayfanın üstündeki cümle föyün hazır olup olmadığını söyler. Uyarı varsa föyü atölyeye verme.

Föydeki boş kutular atölye içindir. İşi yapan kişi adımı imzalar ve ölçtüğü değeri yazar. Böylece her ölçünün kim tarafından alındığı belli olur.

> Dikkat: Föy bir ön tasarım çıktısıdır. Bir parça üretilmeden önce sorumlu bir mühendis onu onaylamalıdır.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Pervane milini seç ve önizlemeyi aşağı doğru oku. Önce resmi, sonra malzemeyi, adımları ve muayeneyi görürsün.

Sonra {{ui prodoutput_tab_write}} sekmesinde {{ui prodoutput_sheet_none}} düğmesine bas ve yalnız bu mili işaretle. {{ui prodoutput_sheet_write}} düğmesi tek bir PDF yazar.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| PDF yerine web sayfası yazıldı | Bilgisayardaki Microsoft Edge dosyayı dönüştürememiştir. | Web sayfasını bir tarayıcıda aç ve oradan PDF olarak yazdır. |
| Bir föy yazılamadı | Aynı adlı dosya başka bir programda açıktır. | Dosyayı kapat ve yeniden yaz. |
| Hiçbir dosya yazılmıyor | Tasarımın girdileri değişmiştir. | Tasarımı yeniden hesapla. |

- Föydeki resim ana ölçüleri gösterir. Ölçülü ve toleranslı resmi {{tool cad.drawings}} sayfasından al.
- Uygulama hiçbir parçayı üretim için onaylamaz.
