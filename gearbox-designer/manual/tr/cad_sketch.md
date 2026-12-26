# {{tool cad.sketch}}

## Ne işe yarar

Bu sayfa bir çizim tahtasıdır. Burada sıfırdan iki boyutlu bir çizim yapabilir ya da tasarımın bir teknik resmini açıp değiştirebilirsin. Çizim fareyle, düğmelerle ya da yazılan komutlarla yapılır.

Bitmiş çizimi PDF, resim ya da DXF olarak kaydeder, yazdırır ya da CATIA’ya aktarırsın. DXF, çizim programlarının ortak dosya biçimidir.

## Ne zaman kullanılır

Üç iş için kullan:

- Bir pafta üzerinde kendi değişikliğini yapmak için.
- Raporuna ya da sunumuna bir çizim hazırlamak için.
- Uygulamanın kurmadığı bir parçanın kesitini çizip CATIA’ya eskiz olarak aktarmak için.

Bu sayfa boş açılır ve bir tasarım gerektirmez.

## Girdiler

Düğmeler üstte gruplar halinde durur. Her düğmenin üstünde beklersen ne yaptığını yazar.

### {{ui sketchpage_group_file}}

| Düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_tool_new}} | Boş bir çizim açar. |
| {{ui sketchpage_tool_open}} | Kayıtlı bir çizimi açar. |
| {{ui sketchpage_tool_save}}, {{ui sketchpage_tool_saveas}} | Çizimi kendi dosyasına ya da başka bir adla yazar. |
| {{ui sketchpage_tool_opendxf}} | Başka bir programın DXF dosyasını açar. Dosyanın kendisi değişmez. |
| {{ui sketchpage_tool_sheet}} | Tasarımın bir parçasının teknik resmini açar. |
| {{ui sketchpage_tool_to_sheet}} | Çizdiklerini tasarımın bir paftasına ekler. |

### {{ui sketchpage_group_draw}}

| Düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_tool_line}}, {{ui sketchpage_tool_polyline}} | Tek tek ya da birbirine bağlı düz çizgiler çizer. |
| {{ui sketchpage_tool_rectangle}}, {{ui sketchpage_tool_polygon}} | Dikdörtgen ya da kenarları eşit bir çokgen çizer. |
| {{ui sketchpage_tool_circle}}, {{ui sketchpage_tool_arc}} | Daire ya da yay çizer. Yay, dairenin bir parçasıdır. |
| {{ui sketchpage_tool_curve}} | Tıkladığın noktalardan geçen yumuşak bir eğri çizer. |
| {{ui sketchpage_tool_point}} | Yakalayabileceğin bir nokta koyar. |
| {{ui sketchpage_tool_hatch}} | Kapalı bir alanı kesit çizgileriyle doldurur. |

### {{ui sketchpage_group_edit}}

| Düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_tool_trim}}, {{ui sketchpage_tool_extend}} | Bir çizgiyi başka bir çizgide keser ya da ona kadar uzatır. |
| {{ui sketchpage_tool_offset}} | Verdiğin uzaklıkta bir paralel çizer. |
| {{ui sketchpage_tool_fillet}}, {{ui sketchpage_tool_chamfer}} | Köşeyi yuvarlatır ya da düz keser. |
| {{ui sketchpage_tool_split}}, {{ui sketchpage_tool_join}}, {{ui sketchpage_tool_explode}} | Bir nesneyi böler, uç uca değenleri birleştirir ya da birleşik olanı ayırır. |
| {{ui sketchpage_tool_move}}, {{ui sketchpage_tool_copy}} | Seçili nesneleri taşır ya da çoğaltır. |
| {{ui sketchpage_tool_rotate}}, {{ui sketchpage_tool_mirror}}, {{ui sketchpage_tool_scale}} | Seçili nesneleri döndürür, simetriğini çizer ya da boyunu değiştirir. |
| {{ui sketchpage_tool_array_rect}}, {{ui sketchpage_tool_array_polar}} | Seçili nesneleri satırlar halinde ya da bir merkezin çevresinde çoğaltır. |
| {{ui sketchpage_tool_erase}} | Seçili nesneleri siler. |
| {{ui sketchpage_tool_undo}}, {{ui sketchpage_tool_redo}} | Son değişikliği geri alır ya da yeniden yapar. |

### {{ui sketchpage_group_note}}

| Düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_tool_dim}} | Tıkladığın nesneye uygun ölçüyü kendisi seçer. |
| {{ui sketchpage_tool_dim_linear}}, {{ui sketchpage_tool_dim_aligned}} | İki nokta arasındaki yatay, dikey ya da en kısa uzaklığı yazar. |
| {{ui sketchpage_tool_dim_radius}}, {{ui sketchpage_tool_dim_diameter}}, {{ui sketchpage_tool_dim_angle}} | Yarıçapı, çapı ya da iki çizginin arasındaki açıyı yazar. |
| {{ui sketchpage_tool_text}}, {{ui sketchpage_tool_leader}} | Bir yazı ya da oklu bir açıklama koyar. |
| {{ui sketchpage_tool_gdt}}, {{ui sketchpage_tool_datum}} | Geometrik toleransı ve ölçmenin başladığı yüzeyin harfini koyar. |
| {{ui sketchpage_tool_surface}} | Yüzey pürüzlülüğünün işaretini koyar. |

### {{ui sketchpage_group_tie}}

Kısıt, bir çizginin uyması gereken kuraldır. Bir ölçüyü değiştirince bağlı çizgiler kısıtlarına uyarak yer değiştirir.

| Düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_tool_constrain_horizontal}}, {{ui sketchpage_tool_constrain_vertical}} | Çizgiyi yatay ya da dikey tutar. |
| {{ui sketchpage_tool_constrain_parallel}}, {{ui sketchpage_tool_constrain_perpendicular}} | İki çizgiyi paralel ya da birbirine dik tutar. |
| {{ui sketchpage_tool_constrain_tangent}}, {{ui sketchpage_tool_constrain_concentric}} | Yayı teğet tutar ya da iki daireyi aynı merkeze bağlar. |
| {{ui sketchpage_tool_constrain_equal}} | İki boyu ya da iki yarıçapı eşit tutar. |
| {{ui sketchpage_tool_constrain_coincident}}, {{ui sketchpage_tool_constrain_on}} | İki ucu aynı noktada ya da bir ucu bir çizginin üstünde tutar. |
| {{ui sketchpage_tool_constrain_fixed}} | Nesneyi olduğu yerde tutar. |
| {{ui sketchpage_tool_constrain}} | Çizimde zaten sağlanan kısıtları bulup ekler. |
| {{ui sketchpage_tool_unconstrain}} | Seçili nesnelerin bütün kısıtlarını kaldırır. |

### {{ui sketchpage_group_pick}}

| Düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_tool_select}}, {{ui sketchpage_tool_everything}} | Tek tek ya da görünen bütün nesneleri seçer. |
| {{ui sketchpage_tool_info}} | İki nokta arasındaki uzaklığı ve açıyı söyler. |
| {{ui sketchpage_tool_block}}, {{ui sketchpage_tool_insert}} | Seçimi tek parçada toplar ve bu parçayı yeniden yerleştirir. |

### {{ui sketchpage_group_output}}

| Düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_tool_pdf}}, {{ui sketchpage_tool_png}} | Kâğıdı PDF ya da PNG resmi olarak yazar. |
| {{ui sketchpage_tool_print}} | Çizimi seçtiğin yazıcıda gerçek ölçeğiyle basar. |
| {{ui sketchpage_tool_dxf}} | Çizimi gerçek boyunda bir DXF dosyasına yazar. |
| {{ui sketchpage_tool_catpart}} | Çizgileri açık olan CATIA’da bir parçanın eskizi yapar. |
| {{ui sketchpage_tool_catdrawing}} | Kâğıdı açık olan CATIA’da teknik resim yapar. |

### Tahtanın çevresi

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui sketchpage_ui_layers}} | Çizimi üst üste duran saydam yapraklar gibi ayırır. Her katmanı gizleyebilir ya da kilitleyebilirsin. |
| {{ui sketchpage_ui_properties}} | Seçili nesnenin ölçülerini gösterir. Bir değeri yazarak değiştirebilirsin. |
| {{ui sketchpage_ui_paper_head}} | Kâğıdın boyunu, ölçeğini ve antedin yazılarını belirler. |
| {{ui sketchpage_ui_snap}}, {{ui sketchpage_ui_kinds}} | İmleç bir uca ya da merkeze yaklaşınca tam o noktayı seçer. |
| {{ui sketchpage_ui_ortho}}, {{ui sketchpage_ui_grid}} | Çizgileri yatay ve dikey tutar ya da ızgarayı gösterir. |
| {{ui sketchpage_ui_paper}} | Kâğıdı ve çerçevesini çizimin üstünde gösterir. |
| {{ui sketchpage_ui_auto}} | Çizerken birbirine değen uçları kendiliğinden bağlar. |
| {{ui sketchpage_ui_pan}}, {{ui sketchpage_ui_fit}} | Çizimi kaydırır ya da bütününü gösterir. |
| {{ui sketchpage_ui_help}} | Komutları, tuşları ve nokta yazma yollarını anlatır. |

{{shot cad_sketch_page}}

## Adım adım

### Bir çizim yap

1. {{ui sketchpage_tool_line}} gibi bir düğmeye bas.
2. Düğmelerin altındaki satırı oku. Komutun senden ne beklediğini yazar.
3. Noktaya tıkla ya da onu alttaki satıra yaz.
4. Bitirmek için Enter’a, vazgeçmek için Esc’ye bas.
5. {{ui sketchpage_tool_dim}} düğmesiyle ölçüleri koy. Bir ölçüye çift tıklarsan nesnenin boyunu değiştirebilirsin.
6. {{ui sketchpage_tool_save}} düğmesine bas. Projeyi kaydedince çizim onunla da saklanır.

Noktalar şöyle yazılır:

| Yazdığın | Anlamı |
| --- | --- |
| {{ui sketchpage_ui_help_key1}} | {{ui sketchpage_ui_help_what1}} |
| {{ui sketchpage_ui_help_key2}} | {{ui sketchpage_ui_help_what2}} |
| {{ui sketchpage_ui_help_key3}} | {{ui sketchpage_ui_help_what3}} |
| {{ui sketchpage_ui_help_key4}} | {{ui sketchpage_ui_help_what4}} |

En çok işe yarayan kısayollar Ctrl+S, Ctrl+Z, Ctrl+Y, Ctrl+A ve Delete tuşlarıdır. Ctrl+Z en çok 100 adım geri alır.

### Bir paftayı düzenle

1. {{tool cad.drawings}} sayfasında paftayı seç ve {{ui drawpage_edit_sheet}} düğmesine bas.
2. Bir toleransa tıkla ve değerini {{ui sketchpage_ui_properties}} bölümünde değiştir.
3. Eklemek istediğin çizgi ve yazıları çiz.
4. {{ui sketchpage_tool_to_sheet}} düğmesine bas.

Parçanın görünüşleri ve antet kilitlidir. Onların şekli tasarımdan gelir, bu yüzden tasarımda değiştirilir.

> Dikkat: {{ui sketchpage_tool_sheet}} ile açtığın resim bir kopyadır. Onda yaptığın değişiklik tasarıma geçmez.

### CATIA’ya aktar

1. CATIA V5’i kendin aç ve açık soru pencerelerini kapat.
2. Bir katı model yapacaksan {{ui sketchpage_tool_catpart}} düğmesine bas. Teknik resim için {{ui sketchpage_tool_catdrawing}} düğmesini kullan.
3. Dosyanın yerini seç ve iş bitene kadar CATIA’ya dokunma.

Eskize yalnız çizgi, daire ve yaylar geçer. Yazılar, ölçüler ve taramalar geçmez.

## Sonucu okumak

{{ui sketchpage_ui_paper_head}} bölümü çizimin kâğıda sığıp sığmadığını yazar. Sığmıyorsa {{ui sketchpage_ui_paper_fitscale}} düğmesi sığan en büyük ölçeği seçer. {{ui sketchpage_ui_paper_centre}} düğmesi kâğıdı çizimin ortasına getirir.

Her çıktıdan sonra sayfanın altında ne yazıldığını okursun. CATIA’ya aktarınca uygulama oradaki çizgileri sayar ve boylarını ölçer. Bir fark bulursa onu yazar.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. {{ui sketchpage_tool_sheet}} düğmesine bas ve listeden bir mil seç. Milin resmi tahtaya gelir.

Resmin yanına bir daire çiz ve {{ui sketchpage_tool_dim}} düğmesiyle çapını yaz. Çap değerine çift tıkla ve başka bir sayı yaz. {{ui sketchpage_ui_drive}} düğmesine basınca daire yeni çapa göre büyür ya da küçülür. Sonra {{ui sketchpage_tool_pdf}} düğmesiyle kâğıdı kaydet.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Tıkladığın çizgi seçilmiyor | Çizginin katmanı kilitlidir. | {{ui sketchpage_ui_layers}} bölümünde kilidi aç. |
| DXF dosyası açılmıyor | Dosya ikili biçimde yazılmış olabilir. | Onu yazan programda ASCII DXF olarak yeniden kaydet. |
| DXF’te bazı nesneler eksik | Bu sayfa her nesne türünü çizemez. | Altta yazan türlere bak ve onları burada yeniden çiz. |
| Yazdırılan resmin ölçeği yanlış | PDF kâğıda sığdırılarak basılmıştır. | Yazdırırken “Gerçek boyut” seç. |
| Çizim CATIA’ya gitmiyor | CATIA kapalıdır ya da bir soru penceresi açıktır. | CATIA’yı aç, pencereyi kapat ve yeniden dene. |

- Çizim iki boyutludur ve birimi mm’dir.
- Uygulama çizdiğin parçanın dayanımını hesaplamaz.
