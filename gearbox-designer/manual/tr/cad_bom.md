# {{tool cad.bom}}

## Ne işe yarar

Bu sayfa dişli kutusunu yapmak için gereken bütün parçaları listeler. Her satırda parçanın numarası, adedi, malzemesi ve kütlesi vardır. Satır ayrıca parçanın yapılacağını mı satın alınacağını mı söyler.

Böyle bir listeye İngilizcede BOM (bill of materials) denir. Satın alma, atölye ve montaj aynı listeden çalışır.

## Ne zaman kullanılır

Rulmanları seçtikten sonra kullan. Seçilmemiş bir rulmanın kütlesi kaba bir kuraldan gelir. CATIA’daki kütleleri de istiyorsan önce parçaları {{tool cad.parts}} sayfasında kur.

Kesilecek çubukları da görmek istersen {{tool production.cutplan}} sayfasını aç.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadpages_bom_csv}} | Yalnız parça listesini yazar. Her tablo programı bu dosyayı açar. |
| {{ui cadpages_bom_xlsx}} | Listeyi, toplamları, imalat kurallarını ve ürün ağacını yazar. |
| {{ui cadbom_sheet_list}} | Her parçayı bir satırda gösteren sekmedir. |
| {{ui cadbom_sheet_tree}} | Parçaları gruplarının altında gösteren sekmedir. |
| {{ui cadbom_totals}} | Parça sayısını ve toplam kütleleri gösteren sekmedir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

Listenin sütunları şunlardır:

| Sütun | Ne gösterir? |
| --- | --- |
| {{ui cadpages_bom_col_part_no}} | Parçanın numarasını gösterir. Biçimini {{tool cad.numbering}} sayfası belirler. |
| {{ui cadpages_bom_col_name}} | Parçanın adını gösterir. |
| {{ui cadpages_bom_col_qty}} | Dişli kutusunda bu parçadan kaç tane olduğunu gösterir. |
| {{ui cadpages_bom_col_material}} | Parçanın malzemesini gösterir. |
| {{ui cadpages_bom_col_make_buy}} | Parçanın yapılacağını mı satın alınacağını mı gösterir. |
| {{ui cadpages_bom_col_mass_each_kg}} | Tek bir parçanın hesaplanan kütlesini gösterir. |
| {{ui cadpages_bom_col_mass_total_kg}} | Bütün adetlerin kütlesini gösterir. |
| {{ui cadpages_bom_col_mass_readback_kg}} | Parçanın CATIA’da ölçülen kütlesini gösterir. |
| {{ui cadpages_bom_col_mfg_type}} | Parçanın hangi ham parçadan yapılacağını gösterir: dövme, çubuk ya da döküm. |
| {{ui cadpages_bom_col_position}} | Parçanın ürün ağacındaki yerini gösterir. Bu sütun ağaç sekmesindedir. |

{{shot cad_bom_page}}

## Adım adım

1. Listeyi (3) baştan sona oku ve adetlerin beklediğin gibi olduğunu gör.
2. Bir satıra tıkla. Parçanın nasıl yapıldığı ve nedeni tablonun altında yazar.
3. {{ui cadbom_totals}} sekmesine geç ve hesaplanan kütleyi tasarımın kaba tahminiyle karşılaştır.
4. Listeyi {{ui cadpages_bom_csv}} (1) ya da {{ui cadpages_bom_xlsx}} (2) düğmesiyle kaydet.

## Sonucu okumak

{{ui cadbom_totals}} sekmesinde beş satır vardır:

| Satır | Anlamı |
| --- | --- |
| {{ui cadpages_bom_total_pieces}} | Listedeki bütün adetlerin toplamı. |
| {{ui cadpages_bom_total_cad}} | Parçaların hacminden ve malzemelerinin yoğunluğundan bulunan kütle. |
| {{ui cadpages_bom_total_readback}} | CATIA’nın ölçtüğü hacimlerden bulunan kütle. |
| {{ui cadpages_bom_total_model}} | Tasarım aranırken kullanılan hızlı kütle tahmini. |
| {{ui cadpages_bom_total_difference}} | Hesaplanan kütle ile kaba tahmin arasındaki fark. |

Kaba tahmin düzenleri birbirleriyle karşılaştırmak için yapılır. Parçaların kütlesi için hesaplanan değere bak.

Bir kütle bilinmiyorsa toplam boş kalır ve nedeni yanında yazar. Eksik bir toplamı tam sanmaman için böyledir.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. {{ui cadbom_totals}} sekmesinde {{ui cadpages_bom_total_cad}} satırına bak. Oradaki değer {{value ct7.mass}} olmalıdır, çünkü bu, tasarımın kendi kütlesidir.

{{ui cadpages_bom_total_model}} satırı bundan biraz farklıdır. O, uygulamanın arama sırasında kullandığı kaba hesaptır. {{ui cadpages_bom_total_readback}} satırı ise sen parçaları CATIA’da kurana kadar boştur.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Listede bir parça eksik | {{tool cad.parts}} sayfasında kutusunun işareti kaldırılmıştır. | Kutuyu orada yeniden işaretle. |
| CATIA sütununda çizgi var | Parça henüz CATIA’da kurulup ölçülmemiştir. | Parçaları {{tool cad.parts}} sayfasında kur. |
| Toplam kütle boş | En az bir parçanın kütlesi bilinmiyordur. | Satırın yanındaki nedeni oku ve o parçayı tamamla. |

- Aynı adlı bir dosya varsa üzerine yazılmaz. Yeni dosyanın adına bir numara eklenir.
- Listedeki malzeme tasarımın malzemesidir. {{tool production.materials}} sayfasındaki seçimin yalnız üretim planını değiştirir.
