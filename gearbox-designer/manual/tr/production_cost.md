# {{tool production.cost}}

## Ne işe yarar

Bu sayfa bir dişli kutusunun parçalarını yapmanın ne kadar süreceğini hesaplar. Tezgâh ücretlerini ve malzeme fiyatlarını bilirsen maliyeti de verir.

Süre üretim rotasından çıkar. Her adımın süresi tezgâhın saat ücretiyle çarpılır.

Çizilen yağ sisteminin parçaları da toplama girer. Bir parçanın malzemesini {{tool production.materials}} sayfasında değiştirirsen süresi ve maliyeti de değişir.

## Ne zaman kullanılır

Rota ve malzemeler belli olunca kullan. Bir atölyeden fiyat istemeden önce de bu sayfayı aç. Atölyenin dolduracağı tabloyu burada kaydedersin.

## Girdiler

{{ui prodoutput_tab_cost}} sekmesinde yalnız bir alan vardır:

| Alan | Ne yapar? |
| --- | --- |
| {{ui prodoutput_cost_batch}} | Kaç kutunun parçalarının aynı anda yapılacağıdır. Tezgâhı hazırlama ve fırını ısıtma süresi bu parçalara bölünür. |

{{ui prodoutput_tab_prices}} sekmesinde şunlar vardır:

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui prodoutput_cost_mode}} | Fiyatların genel modelden mi atölyeden mi geleceğini seçer. |
| {{ui prodoutput_cost_currency}} | Fiyatların para birimidir. Uygulama kur çevirmez. |
| {{ui prodoutput_cost_open}} | Atölyenin doldurduğu tabloyu okur. |
| {{ui prodoutput_cost_save}} | Gereken bütün kalemleri bir tabloya yazar. |
| {{ui prodoutput_cost_copy}} | Genel ücretleri atölye tablosuna başlangıç olarak koyar. |
| {{ui production_col_item}}, {{ui maintdoc_col_unit}} | Tablodaki bu iki sütun, ödenecek işi ya da malzemeyi ve ölçüsünü yazar. |
| {{ui production_col_price}}, {{ui maintdoc_data_source}} | Fiyatı ve nereden geldiğini bu iki sütuna yazarsın. Sarı hücrenin fiyatı eksiktir. |
| {{ui page_col_state}} | Satırın dolu mu eksik mi olduğunu gösterir. |

{{ui prodoutput_tab_times}} sekmesinde şunlar vardır:

| Alan | Ne yapar? |
| --- | --- |
| {{ui prodoutput_cost_furnace_width_mm}}, {{ui prodoutput_cost_furnace_length_mm}}, {{ui prodoutput_cost_furnace_height_mm}} | Atölyenin fırınının iç ölçüleridir. |
| {{ui prodoutput_cost_furnace_mass_kg}} | Fırının bir seferde taşıdığı en büyük yüktür. |
| {{ui production_col_op}}, {{ui prodoutput_cost_col_per}} | Süre tablosunun bu iki sütunu, işlemi ve sürenin neye ait olduğunu yazar. |
| Süre sütunları | Atölyenin kendi sürelerini üstüne yazarsın. Yazdıkların mavi görünür. |

Aynı fırına sığan parçalar süreyi paylaşır. Fırının ölçülerini bilmiyorsan alanları boş bırak. Uygulama o zaman varsaydığı bir fırını kullanır.

{{shot production_cost_page}}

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

1. Listede (1) {{ui prodpage_all}} satırını seç ve toplam süreye bak.
2. Birlikte yapılacak kutu sayısını (2) yaz. Parça başına sürenin azaldığını görürsün.
3. {{ui prodoutput_tab_missing}} sekmesine geç ve kartlara sırayla tıkla. Uygulama fiyatın yazılacağı yeri açar.
4. Fiyatı ve nereden geldiğini yaz.
5. Son fiyatı girince toplam maliyet üstte görünür.

Fiyatları bir atölye verecekse şu yolu izle:

1. {{ui prodoutput_cost_save}} düğmesine bas ve dosyayı atölyeye gönder.
2. Dolu dosyayı {{ui prodoutput_cost_open}} düğmesiyle geri oku.

## Sonucu okumak

{{ui prodpage_all}} satırında tablo her parçanın süresini ve eksik fiyat sayısını yazar. Bir parça seçersen süresi adım adım açılır:

| Sütun | Ne gösterir? |
| --- | --- |
| {{ui prodoutput_cost_col_main}} | Tezgâhın parçayı işlediği süreyi gösterir. |
| {{ui prodoutput_cost_col_aux}} | Parçanın bağlandığı, söküldüğü ve ölçüldüğü süreyi gösterir. |
| {{ui production_col_setup_min}} | Tezgâhın işe hazırlandığı süreyi gösterir. |

Uygulama tek bir fiyat bile eksikken toplam maliyet yazmaz. Eksik bir toplam gerçek maliyet sanılabilir.

Süreler kaba tahmindir. Onları iki yolu ya da iki malzemeyi karşılaştırmak için kullan. Atölyeden alacağın teklifin yerini tutmaz.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. {{ui prodpage_all}} satırı bir kutunun toplam süresini yazar. Hangi parçanın en uzun sürdüğüne bak.

Şimdi {{ui prodoutput_cost_batch}} alanına 10 yaz. Bir kutunun süresi kısalır, çünkü hazırlık ve fırın süresi artık on kutuya bölünür.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Toplam maliyet görünmüyor | En az bir fiyat eksiktir. | {{ui prodoutput_tab_missing_n}} sekmesindeki kartlara tıkla ve fiyatları yaz. |
| Dosya fiyat tablosu olarak okunmuyor | Dosya bu sayfanın yazdığı biçimde değildir. | {{ui prodoutput_cost_save}} düğmesiyle boş bir tablo al ve onu doldur. |
| Fiyat gerçeğe uymuyor | Genel ücretler üniversitelerin listelerinden ya da uygulamanın varsayımlarından gelir. | Atölyenin kendi fiyatlarını gir. |

- Özel kesiciler, bağlama aparatları, montaj, taşıma, vergi ve kâr toplama girmez.
- Hatalı parçaların maliyeti de hesaba katılmaz.
