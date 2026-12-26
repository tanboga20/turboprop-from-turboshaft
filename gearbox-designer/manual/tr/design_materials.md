# {{tool design.materials}}

## Ne işe yarar

Dişli kutusunun her parçasının neyden yapıldığını burada görürsün. Sayfa malzemenin adıyla kalmaz. Neden o malzemenin alındığını, yerine ne konabileceğini ve bunun kaç kilogram değiştireceğini de yazar.

En ağır parça en üsttedir. Kütleyi azaltmak istiyorsan ilk satırlardan başla.

## Ne zaman kullanılır

- Bir hesaptan sonra parçaların neden bu kadar ağır olduğunu merak ediyorsan kullan.
- Elinde başka bir malzeme varsa ve onun tutup tutmayacağını görmek istiyorsan kullan.
- Raporunda bir malzemeyi savunman gerekiyorsa kullan. Kaynaklar satırın altındadır.

## Girdiler

Bu sayfada değer girmezsin. Malzemeleri {{tool design.engine}} sayfasındaki resimli kartlardan seçersin:

| Girdi | Ne için? |
| --- | --- |
| {{param mat_gear}} | Pinyon, çark, güneş ve planetler. |
| {{param mat_ring}} | Planet kademesinin halkası. |
| {{param mat_pin}} | Planetlerin üstünde döndüğü pimler. |
| {{param mat_shaft}} | Bütün miller. |
| {{param mat_carrier}} | Planetleri taşıyan plakalar ve direkler. |
| {{param mat_housing}} | Gövde. |
| {{param mat_race}} | Rulmanların bilezikleri ve bilyeleri. |

Her girdi önce şöyle durur: {{ui materials_auto}}. Kendin seçersen uygulama seçimini değiştirmez, yalnız sağlanmayan bir şart varsa söyler.

**{{param mat_flown}}.** Evet dersen uygulama önce uçtuğu bir belgede yazan malzemelere bakar. Hayır dersen denenmiş ama uçtuğu belgelenmemiş malzemeleri de alır. Kutu hafifleyebilir, ama malzemeyi senin kanıtlaman gerekir.

## Adım adım

1. Tasarımı hesapla ve bu sayfayı aç.
2. En üstteki kutuda malzemeleri kimin seçtiğini oku.
3. Tabloda yukarıdan aşağı in. Son sütun, parçayı en çok hafifletecek öteki malzemeyi gösterir.
4. Bir satıra tıkla. Ayrıntıları satırın altında açılır.
5. Bir malzemeyi değiştirmek istersen ayrıntıların altındaki bağlantıya bas. Doğru girdi açılır.
6. Yeniden hesapla. Malzeme değişince parçaların boyutu da değişir.

{{shot design_materials_page}}

## Sonucu okumak

Açılan satırda şu başlıklar vardır:

| Başlık | Ne yazar? |
| --- | --- |
| {{ui matpage_head_decides}} | Bu parçada malzemeyi belirleyen şey, örneğin sıcaklık ya da yorulma. |
| {{ui matpage_head_why}} | Uygulamanın bu malzemeyi alma nedeni ve malzemenin zayıf yanı. |
| {{ui matpage_head_treatment}} | Parçaya uygulanan işlemler ve ne işe yaradıkları. |
| {{ui matpage_head_checks}} | Malzemenin sağlaması gereken şartlar ve sonuçları. |
| {{ui matpage_head_else}} | Öteki malzemeler, kütle farkları ve alınmama nedenleri. |
| {{ui matpage_head_sources}} | Değerlerin geldiği belgeler. |

**Kütle farkı.** Ana parçalarda fark, parça o malzemeyle yeniden boyutlandırılarak bulunur. Zayıf bir malzeme kalın bir parça ister, bu yüzden hafif bir malzeme her zaman hafif bir parça vermez.

**Bilinmeyen değer.** Bir değer hiçbir kaynakta yoksa şart sağlanmış sayılmaz. Uygulama o malzemeyi kendiliğinden almaz. Sen yine de seçebilirsin.

**Planet taşıyıcı.** Bu parça ayrıca yorulma için kontrol edilir. Raporda bu kontrolün gerilmeleri ve emniyetleri ayrı bir tablodadır. Titanyum bir taşıyıcı çoğu zaman yalnız bilye püskürtülmüş ve kaplanmış pim yuvalarıyla dayanır.

## Örnek

Örnek dişli kutusunda taşıyıcı satırına tıkla ve {{ui matpage_head_else}} başlığını oku. Orada titanyumun kütleyi ne kadar azaltacağı yazar. Aynı satırda titanyumun çelikten daha az rijit olduğunu da görürsün. Kütle tek ölçü değildir.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Tablo boş | Henüz bir tasarım yoktur. | Önce {{tool design.engine}} sayfasında hesapla. |
| Malzemeler bir önceki hesaba ait yazıyor | Hesaptan sonra bir girdi değişti. | Yeniden hesapla. |
| Bir parçanın kütlesi bilinmiyor | Tasarım o parçayı çizmez. | Üreticinin kataloğundan bir kütle bul. |
| Seçtiğin malzeme bir şartı sağlamıyor | Değer yetersizdir ya da hiçbir kaynakta yoktur. | Şartı oku. Malzemeyi değiştir ya da değeri kendin kanıtla. |

- Fiyat ve paslanma sıraları uygulamanın varsayımıdır. Bir fiyat teklifinin yerine geçmez.
- Küçük parçalarda kütle farkı yalnız yoğunluktan gelir. Parçanın biçimi aynı kalır.
- Bir malzemenin başka bir kutuda uçmuş olması senin parçanı kanıtlamaz. Onu denemek ve belgelemek yine gerekir.
