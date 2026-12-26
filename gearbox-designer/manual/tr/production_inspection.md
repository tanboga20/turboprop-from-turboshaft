# {{tool production.inspection}}

## Ne işe yarar

Muayene, yapılan parçanın istenen ölçülerde olup olmadığını kontrol etmektir. Bu sayfa her parçada neyin, nasıl ve ne kadar sık ölçüleceğini yazar.

Her satırda izin verilen değer ve ölçmenin nedeni vardır. Sıra, üretim rotasının sırasıdır.

## Ne zaman kullanılır

Rota ve malzeme belli olunca kullan. Dişlerin doğruluk sınıfını da bu sayfada seçersin.

## Girdiler

| Alan | Ne yapar? |
| --- | --- |
| {{ui prodviews_insp_class}} | Dişlerin ne kadar hassas yapılacağını seçer. Küçük sayı daha hassastır. |
| {{ui prodviews_insp_group}} | Tabloda yalnız bir konunun satırlarını gösterir. {{ui prodviews_insp_all}} seçiliyken hepsi görünür. |

{{ui prodviews_insp_class_drawing}} seçiliyken uygulama teknik resimdeki sınıfı kullanır. Hassas bir sınıf sessiz ve dengeli çalışır ama daha pahalıdır.

{{ui prodviews_tab_plan}} sekmesindeki tablonun sütunları şunlardır:

| Sütun | Ne gösterir? |
| --- | --- |
| {{ui prodviews_insp_col_what}} | Neyin ölçüldüğünü ya da kontrol edildiğini gösterir. |
| {{ui prodviews_insp_col_allowed}} | Ölçülen değerin hangi aralıkta olması gerektiğini gösterir. |
| {{ui prodviews_insp_col_how}} | Ölçme yöntemini ve kaç parçanın ölçüleceğini gösterir. |
| {{ui production_col_state}} | Satırın sınırının bilinip bilinmediğini gösterir. |
| {{ui prodviews_insp_col_why}} | Bu ölçmenin neden gerektiğini gösterir. |

{{shot production_inspection_page}}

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

1. Listeden bir parça seç. Dişler için bir dişliyle başla.
2. Doğruluk sınıfını (1) seç. Emin değilsen listedeki ilk seçeneği bırak.
3. Tabloyu (3) yukarıdan aşağıya oku.
4. Yalnız bir konuya bakmak istersen {{ui prodviews_insp_group}} listesini (2) kullan.
5. {{ui prodpage_excel}} düğmesiyle planı kaydet.

## Sonucu okumak

Sınırı belli olan satırda {{ui production_state_planned}} yazar. {{ui production_state_not_evaluated}} yazan satırda uygulama bir sınırı bilmiyordur. Neyin eksik olduğu neden sütununda yazar.

Tabloda şu tür satırlar bulunur:

- Diş ölçümleri, dişlerin aralığını ve biçimini kontrol eder.
- Sertlik ve sertleşme derinliği, ısıl işlemin doğru yapıldığını gösterir.
- Çatlak kontrolünde sayı yoktur. Yüzeyde hiçbir iz görünmemelidir.
- Gelen her rulmanın deliği, dış çapı ve salgısı P5 sınıfının sınırlarıyla kontrol edilir. Bu sınıf rulmanın hassasiyetini gösterir.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Bir dişli seç ve bir diş sapmasının izin verilen değerini not et.

Sonra {{ui prodviews_insp_class}} listesinde sayısı iki büyük olan sınıfı seç. Aynı sapmanın sınırı yaklaşık iki katına çıkar. Dişler ucuzlar ama yükü daha kötü paylaşır. Bu yüzden uygulama tasarımın hesabından daha kaba bir sınıfta seni uyarır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Diş kalınlığı değerlendirilemedi | Tasarım diş kalınlığına tolerans vermez. | Boşluğu {{tool calc.gearpair}} sayfasında gözden geçir ve sınırı kalite bölümüyle belirle. |
| Doğruluk sınıfı uyarı veriyor | Seçtiğin sınıf hesaptakinden kabadır. | Daha küçük sayılı bir sınıf seç. |
| Paftada değiştirdiğin tolerans burada yok | Bu plan kuralların değerini kullanır. | Değişikliği {{tool cad.drawings}} sayfasından okuyup plana elle ekle. |

- Ölçü aletinin kendi hatası hesaba katılmaz. Uygun aleti kalite bölümü seçer.
- Plan bir ön tasarım içindir ve bir kalite mühendisinin onayı gerekir.
