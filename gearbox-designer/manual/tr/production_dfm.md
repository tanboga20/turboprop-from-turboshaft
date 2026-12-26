# {{tool production.dfm}}

## Ne işe yarar

Bir parça hesapta sağlam olabilir ama tezgâhta yapılamayabilir. Bu sayfa her parçanın ölçülerini tezgâhların yapabildiği ölçülerle karşılaştırır. Bu kontrole kısaca DFM denir.

Örneğin derin ve dar bir delik kolay delinemez. Çok ince bir duvar da işlenirken titrer.

## Ne zaman kullanılır

{{tool production.route}} sayfasından sonra kullan. Parçaların ölçülerini değiştirdiğinde yeniden bak.

Bu sayfa bütün üretim sayfalarının uyarılarını da toplar. Üretim planını bitirmeden önce son olarak buraya dön.

## Girdiler

Bu sayfaya sayı girmezsin. {{ui prodviews_tab_checks}} sekmesi listede seçtiğin satıra göre değişir:

- {{ui prodpage_all}} seçiliyse bütün parçaların uyarılarını kart olarak görürsün.
- Bir parça seçiliyse o parçanın her kontrolü bir satırda durur.

{{shot production_dfm_page}}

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

1. Listede (1) {{ui prodpage_all}} satırını seç.
2. Uyarı varsa kartına (2) tıkla. Uygulama parçayı ve düzeltebileceğin sayfayı açar.
3. Uyarıları giderdikten sonra listeden tek bir parça seç.
4. Tabloyu oku ve kontrollerin sınırına ne kadar yakın olduğuna bak.

## Sonucu okumak

| Sütun | Ne gösterir? |
| --- | --- |
| {{ui production_col_check}} | Neyin kontrol edildiğini gösterir. |
| {{ui production_col_state}} | Kontrolün uygun olup olmadığını gösterir. |
| {{ui production_col_evidence}} | Parçanın ölçüsünü ve kuralın sınırını yan yana gösterir. |
| {{ui production_col_action}} | Düzeltmek için ne yapabileceğini gösterir. |

Durum üç türlüdür:

- Yeşil satır uygundur.
- Kırmızı satır uygun değildir. Parça bu haliyle yapılamaz ya da zor yapılır.
- Sarı satır değerlendirilememiştir. Uygulama bir bilgiyi bilmiyordur ve bu satırı uygun saymaz.

“Doğrulanmamış sınır” yazısı, o sınırın bir belgeden gelmediğini söyler. Böyle bir sınırı atölyeyle konuşarak doğrula.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. {{ui prodpage_all}} satırı parçalardaki uyarıların sayısını yazar.

Uyarı varsa kartına tıkla. Kartta adı yazan sayfa açılır. Kartın önerdiği değişikliği orada yap. Parçanın bir ölçüsünü {{tool cad.partedit}} sayfasında değiştirebilirsin. Sonra buraya dön ve uyarının kalkıp kalkmadığına bak.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Omuz kontrolü sarı | Rulman daha seçilmemiştir. | {{tool cad.parts}} sayfasında rulmanı seç. |
| Bir parçada hiç kontrol yok | Parça hazır alınıyordur ya da rotası kurulamamıştır. | {{tool production.route}} sayfasında nedenini oku. |
| Uyarı doğru ama ölçüyü değiştiremiyorsun | Ölçü dayanım için gereklidir. | Atölyeye sor. Özel bir takımla yapılabiliyor olabilir. |

- Döküm ve dövme kalıbının kuralları kontrol edilmez, çünkü kalıbı yapan firma onları belirler.
- Kama dişleri, keçe kanalları ve vida dişleri parça modelinde yoktur, bu yüzden kontrol edilmez.
