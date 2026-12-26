# {{tool cad.partedit}}

## Ne işe yarar

Bu sayfada tasarımdaki bir mili, planet pimini ya da dişliyi kendin değiştirirsin. Her değişikliği hemen çizimde görürsün.

Parça bir liste olarak anlatılır. Listede kademeler ve onların üzerindeki işlemler vardır. Kademe, milin tek çaplı bir bölümüdür. İşlem, kademeye eklenen bir kanal, delik ya da kırılmış kenardır.

Tasarımın kendisi değişmez. Uygulama yalnız senin değişiklik listeni saklar.

## Ne zaman kullanılır

Uygulamanın çizdiği parça işine tam uymadığında kullan. Örneğin bir mile kama kanalı eklersin ya da bir dişlinin orta bölümünü hafifletirsin.

Bunu parçaları CATIA’da kurmadan önce yap. Değişen parça listelere, teknik resme ve üretim sayfalarına kendiliğinden geçer.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadedit_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadedit_part}} | Değiştireceğin parçayı seçer. |
| {{ui cadedit_col_item}} | Kademenin ya da işlemin adıdır. |
| {{ui cadedit_col_place}} | Öğenin parça üzerindeki yeridir. |
| {{ui cadedit_col_size}} | Öğenin ölçüsüdür. |
| {{ui cadedit_col_mass}} | Öğenin parçanın kütlesine katkısıdır. |
| {{ui cadedit_col_state}} | Öğenin kurallara uyup uymadığını söyler. |
| {{ui cadedit_add}} | Yanındaki listeden seçtiğin türde bir öğe ekler. |
| {{ui cadedit_remove}} | Seçili öğeyi ve üzerindeki işlemleri siler. |
| {{ui cadedit_up}}, {{ui cadedit_down}} | Seçili kademenin sırasını değiştirir. |
| {{ui cadedit_undo}}, {{ui cadedit_redo}} | Son değişikliği geri alır ya da yeniden yapar. |
| {{ui cadedit_reset}} | Bu parçadaki bütün değişiklikleri kaldırır. |
| {{ui cadedit_keep_length}} | Bir kademenin boyu değişince farkı yanındaki kademeye verir. |
| {{ui cadedit_tab_warnings}} | Seçili parçanın uyarılarını gösteren sekmedir. |
| {{ui cadedit_tab_differences}} | Parçanın tasarımdakinden neresinin farklı olduğunu gösteren sekmedir. |
| {{ui cadedit_col_field}} | Fark tablosunda değişen ölçünün adıdır. |
| {{ui cadedit_col_design}}, {{ui cadedit_col_edited}} | O ölçünün tasarımdaki ve senin verdiğin değerini yan yana gösterir. |
| {{ui cadedit_tab_guide}} | Bu sayfanın kısa kullanımını ve kaynaklarını gösteren sekmedir. |

{{shot cad_partedit_page}}

Dayanımı yeniden kontrol etmen gerekirse bir düğme daha görünür:

| Düğme | Ne zaman görünür? |
| --- | --- |
| {{ui cadedit_strength_calc_shaft}} | Bir mil tasarımda kontrol edilen çaptan zayıf kaldığında. |
| {{ui cadedit_strength_calc_planetary}} | Aynı şey bir planet piminde olduğunda. |
| {{ui cadedit_strength_calc_gearpair}} | Aynı şey bir dişlide olduğunda. |

## Adım adım

1. {{ui cadedit_part}} listesinden (1) bir parça seç.
2. Tabloda (2) bir satıra tıkla. Öğe çizimde maviye döner ve ölçüleri listenin altında açılır.
3. Bir ölçüyü değiştir ve Enter’a bas. Çizim, kütle ve uyarılar hemen yenilenir.
4. Yeni bir işlem için önce kademeyi seç. Sonra türünü seç ve {{ui cadedit_add}} düğmesine (3) bas.
5. Uyarıları oku. Bir uyarıya tıklarsan öğesine gidersin.
6. Dayanım düğmesi görünürse ona bas. Uyarıda yazan çapları o sayfaya gir ve hesapla.

Beğenmediğin bir değişiklik için {{ui cadedit_undo}} düğmesine bas.

## Sonucu okumak

{{ui cadedit_col_state}} sütununda üç durum vardır:

| Durum | Anlamı |
| --- | --- |
| {{ui cadedit_item_ok}} | Öğe bütün kurallara uyuyor. |
| {{ui cadedit_item_warning}} | Öğe bir kurala uymuyor, ama parça yapılabilir. Nedenini oku ve kararını ver. |
| {{ui cadedit_item_error}} | Parça bu haliyle yapılamaz. Bu öğeyi düzeltmezsen uygulama tasarımın kendi parçasını kullanır. |

Eklenen işlemlerin çoğu standart ölçüleriyle gelir:

| İşlem | Ne işe yarar? |
| --- | --- |
| {{ui cadedit_type_groove}} | Parçaları milin üzerinde tutan yaylı halkanın oturduğu kanaldır. |
| {{ui cadedit_type_keyway}} | Mil ile göbeği birlikte döndüren küçük çelik parçanın yuvasıdır. |
| {{ui cadedit_type_relief}} | Vida açan takımın omuza çarpmadan durduğu kanaldır. |
| {{ui cadedit_type_centre_hole}} | Mili tornada tutan küçük konik deliktir. |
| {{ui cadedit_type_fillet}} | İki çap arasındaki yuvarlatılmış köşedir. Büyüdükçe mil yorulmaya daha iyi dayanır. |
| {{ui cadedit_type_web}} | Dişlinin göbeği ile jantını birleştiren ince disktir. |

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Listeden pervane milini seç ve bir kademesine tıkla. Tür listesinden {{ui cadedit_type_cross_hole}} seç ve {{ui cadedit_add}} düğmesine bas.

Delik çizimde görünür ve milin kütlesi biraz azalır. {{ui cadedit_tab_differences}} sekmesinde yeni öğenin satırını bulursun. Şimdi deliğin çapını kademenin çapından büyük yap. Öğe kırmızıya döner, çünkü böyle bir delik mili ikiye böler. {{ui cadedit_reset}} düğmesiyle başa dön.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Bir oturma yeri kaydı uyarısı | Bir kademenin boyu değişmiş, rulman ya da dişli yerinden kaymıştır. | {{ui cadedit_keep_length}} kutusunu işaretle ve boyu yeniden gir. |
| Düzenlenen parça kullanılmadı uyarısı | Listede kırmızı bir öğe vardır. | Kırmızı öğeyi düzelt ya da sil. |
| Tasarım değişti uyarısı | Sen düzenledikten sonra tasarım yeniden hesaplanmıştır. | Listeye yeniden bak ya da tasarıma dön. |

- Sayfa dayanımı kendisi hesaplamaz. Zayıflayan bir kesiti hesap sayfasında sen kontrol et.
- Kamalı milin dişleri ve vida dişleri çizilmez. Yerleri ve ölçüleri yine de saklanır.
- En ince et kalınlığı ve en büyük çapraz delik uygulamanın varsayımıdır. Üretmeden önce atölyeye sor.
