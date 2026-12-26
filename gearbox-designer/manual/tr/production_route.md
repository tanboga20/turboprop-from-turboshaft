# {{tool production.route}}

## Ne işe yarar

Bir parça, ham malzemeden bitmiş haline birçok adımda gelir. Bu adımların sırasına rota denir. Bu sayfa her parçanın rotasını kurar ve her adımın nedenini yazar.

Rotayı değiştirebilirsin. Uygulama yeni sıranın yapılabilir olup olmadığını hemen kontrol eder.

## Ne zaman kullanılır

Parçaların ölçüleri belli olunca kullan. Diğer üretim sayfaları bu rotaya dayanır. Bu yüzden üretim sayfalarına buradan başla.

## Girdiler

{{ui prodviews_tab_steps}} sekmesinde şunlar vardır:

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui prodviews_route_up}}, {{ui prodviews_route_down}} | Seçili adımı bir sıra öne ya da arkaya alır. |
| {{ui prodviews_route_remove}} | Seçili adımı rotadan çıkarır. |
| {{ui prodviews_route_restore}} | Rotayı uygulamanın kurduğu haline döndürür. |
| {{ui prodviews_route_add_list}} | Eklenecek işlemi bu listeden seçersin. |
| {{ui prodviews_route_add}} | Listedeki işlemi seçili adımın arkasına koyar. |
| {{ui prodviews_route_helix}} | Dişin ne kadar eğik taşlanacağıdır. Yalnız planet dişlide görünür. |
| {{ui prodviews_route_helix_take}} | Bu değeri {{tool advanced.carrierfea}} sayfasındaki son hesaptan alır. |

Planet taşıyıcı yük altında biraz burulur ve planetleri eğer. Helis düzeltmesi, dişi bu eğikliği karşılayacak kadar eğik taşlamaktır. Değeri bilmiyorsan alanı boş bırak.

{{ui prodviews_tab_blank}} sekmesi işlemenin başladığı parçayı gösterir. Resimde ham parça ve bitmiş parça üst üste durur.

{{shot production_route_page}}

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

1. Listeden (1) bir parça seç.
2. Yanındaki adımları (2) sırayla oku. Bir adıma tıklarsan seçilir.
3. Her adımda “{{ui prodviews_route_gate}}” satırına bak. Sonraki adıma geçmeden önce neyin doğru olması gerektiğini yazar.
4. En alttaki {{ui prodviews_route_left}} bölümünü oku. Beklediğin bir işlem yoksa nedenini orada bulursun.
5. Bir adımı taşımak istersen onu seç ve düğmelere (3) bas.
6. {{ui prodviews_tab_blank}} sekmesine geç ve ne kadar talaş çıkacağına bak.

## Sonucu okumak

Adımlar altı evreye ayrılır:

| Evre | Ne olur? |
| --- | --- |
| {{ui prodviews_stage_raw}} | Parça dövülür, dökülür ya da çubuktan kesilir. |
| {{ui prodviews_stage_soft}} | Kaba biçim ve dişler açılır, çünkü yumuşak malzeme kolay kesilir. |
| {{ui prodviews_stage_heat}} | Malzeme fırında işlemeye hazırlanır ya da yüzeyi sertleştirilir. Bu evre rotada birden çok kez geçebilir. |
| {{ui prodviews_stage_hard}} | Fırında oluşan küçük şekil bozuklukları taşlanarak giderilir. |
| {{ui prodviews_stage_check}} | Ölçüler ve çatlaklar kontrol edilir. |
| {{ui prodviews_stage_finish}} | Parça temizlenir, korunur ve işaretlenir. |

Her parçada altı evrenin hepsi bulunmayabilir. Örneğin sertleştirilmeyen bir parçanın ısıl işlem evresi yoktur.

Rulman gömleğini tutan halkanın da kendi rotası vardır. Rulmanın oturacağı delik ise gömlek gövdeye takıldıktan sonra son ölçüsüne getirilir.

Kırmızı bir yazı, o sıranın yapılamadığını söyler. Nedeni aynı yerde yazar. Uygulama yanlış sırayı engellemez, kararı sana bırakır.

Ham parça bölümündeki talaş oranı parçanın ne kadarının kesilip atıldığını gösterir. Bu oran yüksekse bitmiş biçime daha yakın bir ham parça düşün.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Bir dişli seç. Dişlerin önce açıldığını, sonra yüzeyin sertleştirildiğini ve en son taşlandığını görürsün.

Şimdi diş taşlama adımını seç. {{ui prodviews_route_up}} düğmesine art arda basarak onu ısıl işlemin önüne taşı. Uygulama bu sıranın neden yapılamadığını kırmızı yazar, çünkü fırında bozulan dişler artık düzeltilemez. {{ui prodviews_route_restore}} düğmesi doğru sırayı geri getirir.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Rota kırmızı bir uyarı veriyor | Bir adım yanlış yerde ya da eksiktir. | Uyarıdaki adımı taşı ya da {{ui prodviews_route_restore}} düğmesine bas. |
| Rulman için rota yok | Bu parça hazır alınır. | Bir şey yapman gerekmez, gelen parça yalnız kontrol edilir. |
| Helis düzeltmesi alınamıyor | Taşıyıcı hesabı daha yapılmamıştır. | Önce {{tool advanced.carrierfea}} sayfasında hesap yap. |

- Süreler kaba tahmindir. Atölyenin kendi sürelerini {{tool production.cost}} sayfasında girersin.
- Dövme ham parçanın gerçek biçimini dövmeci belirler.
- Kesme değerlerini ve tezgâh programını atölye hazırlar.
