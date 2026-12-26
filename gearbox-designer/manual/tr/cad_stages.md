# {{tool cad.stages}}

## Ne işe yarar

Bu sayfa dişli kutusunun hangi sırayla toplandığını adım adım gösterir. Her adımda takılan parça, birleştirme biçimi ve yapılacak kontrol yazar.

Sıra, hangi parçanın neyin üzerine oturduğundan çıkar. Bazı parçalar mildeki dişlerin üzerinden geçemez. O zaman mil gövdenin dışında ayrı toplanır ve üzerindeki parçalarla birlikte yerine konur. Gövdedeki bir omuzdan geçemeyen parça ise en son, öbür yandan takılır. Toplanamayan bir tasarım, dayanımı ne kadar iyi olursa olsun üretilemez.

## Ne zaman kullanılır

Rulmanları seçtikten sonra, parçaları üretime vermeden önce kullan. Bu aşamada bir parçayı değiştirmek henüz ucuzdur.

Sayfanın gösterdiği sıkma torku ve ısıtma sıcaklığı hesap sayfalarından gelir. Bağlantıları daha önce hesapladıysan bu değerler dolu görünür.

## Girdiler

{{ui cadstage_tab_steps}} sekmesinde şunlar vardır:

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadstage_col_no}}, {{ui cadstage_col_step}} | Adımları sırasıyla listeler. Bir satıra tıklarsan o adım gösterilir. |
| {{ui cadstage_previous}}, {{ui cadstage_next}} | Bir önceki ya da bir sonraki adıma geçer. |
| {{ui cadstage_play_button}} | Bütün adımları art arda oynatır. Oynarken düğmede {{ui cadstage_pause}} yazar. |
| {{ui cadstage_speed}} | Bir adımın ekranda ne kadar kalacağını seçer: {{ui cadstage_slow}}, {{ui cadstage_normal}} ya da {{ui cadstage_fast}}. |
| {{ui cadstage_facts}} | Adımın birleştirme bilgilerini verir. {{ui cadstage_col_what}} ve {{ui cadstage_col_value}} sütunları vardır. |
| {{ui cadstage_checks}} | O adımda neyin kontrol edileceğini söyler. |
| {{ui cadstage_open_tool}} | Eksik bir değerin hesaplandığı sayfayı açar. |

{{shot cad_stages_page}}

{{ui cadstage_tab_output}} sekmesinde şunlar vardır:

| Düğme | Ne yapar? |
| --- | --- |
| {{ui cadstage_sheet}} | Her adımın bir sayfası olan montaj föyünü yazar. |
| {{ui cadstage_capture}} | CATIA’daki montajdan her adımın resmini çeker. |
| {{ui cadpages_folder}} | Resimlerin yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui cadpages_open_folder}} | Son işin klasörünü açar. |
| {{ui cadpages_check}} | CATIA’nın açık olup olmadığına ve yanıt verip vermediğine bakar. |
| {{ui cadpages_stop}} | O anda çalışan betik bitince işi durdurur. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

## Adım adım

1. {{ui cadstage_play_button}} düğmesine (1) bas ve sırayı bir kez baştan sona izle.
2. Listeden (2) bir adım seç. Yeni takılan parça renkli, daha önce takılanlar soluk görünür.
3. Sağdaki birleştirme bilgilerini ve kontrolleri oku.
4. Bir değerde {{ui cadstage_not_calculated}} yazıyorsa düğmeyle hesap sayfasına git. O bağlantıyı hesapla ve buraya dön.
5. {{ui cadstage_tab_output}} sekmesine geç ve föyü PDF olarak kaydet.

### Föye CATIA resimlerini koymak

1. CATIA V5’i kendin aç ve açık pencerelerini kapat.
2. {{ui cadpages_check}} düğmesiyle yanıt verdiğini gör.
3. {{ui cadstage_capture}} düğmesine bas ve iş bitene kadar CATIA’ya dokunma.
4. Föyü kaydet. Resimler hazırsa föy onları kullanır, yoksa uygulamanın kendi resimlerini koyar.

Montaj daha kurulmadıysa önce o kurulur. O zaman iş birkaç dakika uzar.

## Sonucu okumak

Ön gövde kendi parçalarıyla ayrı toplanır ve en sonda takılır. Pervane mili ön gövdede yataklandığı için başka türlü yerine giremez.

Adım bilgilerinde şunlar geçer:

| Bilgi | Anlamı |
| --- | --- |
| {{ui cadstage_fit_shaft}}, {{ui cadstage_fit_housing}} | Rulmanın mile ve gövdeye ne kadar sıkı oturduğu. |
| {{ui cadstage_press_heat}} | Sıkı geçen bir parçayı takmak için onu ne kadar ısıtacağın. |
| {{ui cadstage_torque}} | Cıvataya anahtarla vereceğin döndürme etkisi. |
| {{ui cadstage_check_play}} | Bir parçanın eksen boyunca kalan boşluğu. |
| {{ui cadstage_check_phase}} | Planetlerin eşit aralıkla dişlere oturup oturmadığı. |

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Planetlerin takıldığı adımı seç. Kontrollerde {{ui cadstage_check_phase}} satırını bul.

Satırda planet düzeninin diş sayılarıyla yapılan kısa bir bölme vardır. Sonuç tam sayıysa planetler eşit aralıkla yerine oturur. Tam sayı değilse son planet dişlerin arasına girmez.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Adımlar görünmüyor | Başka bir parçanın oturduğu parçanın kutusu boştur. | {{tool cad.parts}} sayfasında bütün parçaları işaretle. |
| {{ui cadstage_not_calculated}} yazıyor | O bağlantı kendi sayfasında henüz hesaplanmamıştır. | Yanındaki düğmeyle sayfayı aç ve hesapla. |
| Resimler çekilemedi | CATIA açık değildir ya da bir pencere yanıt bekliyordur. | CATIA’yı aç, pencereyi kapat ve yeniden dene. |

- Sayfadaki resimde dişler çizilmez. Dişliler diş ucu çapında bir silindir olarak görünür.
- Uygulama bir anahtarın her cıvataya ulaşıp ulaşamadığına bakmaz. Bunu CATIA’daki montajda sen kontrol et.
- Sıra bir ön tasarım önerisidir. Onu uygulamadan önce montajı yapacak kişiyle konuş.
