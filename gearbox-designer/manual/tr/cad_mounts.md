# {{tool cad.mounts}}

## Ne işe yarar

Bu sayfa gövdenin duvarlarını boyutlandırır. Her bölge, koşulların izin verdiği en ince duvarı alır.

Pervane planetlerle dönüyorsa bir iş daha yapar. Planetleri dik tutan parçaları seçer ve bulduğu en hafif yolu alır. Bu parçalar kaplin, planet pimi ve taşıyıcıdır.

Yük altında gövde biraz eğilir ve planetler de onunla eğilir. Eğilen bir planetin dişine yük eşit yayılmaz, dişin bir ucu daha çok yüklenir. Bu yüzden gövdenin kalınlığı dişlerin ömrünü de belirler.

## Ne zaman kullanılır

Tasarımı hesapladıktan sonra, parçaları kurmadan ve resimleri çıkarmadan önce kullan. Tasarımın ilk duvarları yalnız bir başlangıçtır.

Rulmanları {{tool cad.parts}} sayfasında daha önce seçersen iyi olur. Gövdenin burnu ve rulman yuvaları seçtiğin rulmana göre çizilir, dayanımı da bu ölçülerle hesaplanır.

Bulunan ölçüler tasarımın parçası olur. 3B modele, çizimlere, parça listesine ve kütleye girer. Gösterilen kütle bu yüzden değişir.

## Girdiler

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui ladder_coupling}} | Taşıyıcı ile pervane mili arasındaki bağlantıyı seçer. Kartları {{ui ladder_spline}} ve {{ui ladder_diaphragm}}. |
| {{ui ladder_mount}} | Planet piminin taşıyıcıda nasıl tutulduğunu seçer. Kartları {{ui ladder_straddle}} ve {{ui ladder_flexpin}}. |
| {{ui ladder_auto}} | İki seçimi de uygulamaya bırakır. Uygulama bütün yolları karşılaştırır ve bulduğu en hafifini alır. Bir dişi ya da rulmanı yağsız bırakan yolu, ancak başka yol dayanmıyorsa alır. |
| {{ui ladder_compute}} | Hesabı başlatır. Gövde çok kez çözülür. Bu iş, motora ve bilgisayara göre 5–30 dakika sürer. |
| {{ui ladder_further}} | Bulunan gövdeden yola çıkar ve biraz daha ince duvarlar dener. Bulunan ölçüler bütün koşulları tutunca açılır. Bu arama 5–10 dakika daha sürer. |
| {{ui ladder_clear}} | Bulunan ölçüleri siler. Tasarım ilk ölçülerine döner. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

Planetli olmayan bir düzende ya da pervaneyi planetlerin döndürmediği bir düzende kaplin ve pim seçilmez. Uygulama o zaman yalnız gövdeyi boyutlandırır.

## Adım adım

1. {{ui ladder_coupling}} ve {{ui ladder_mount}} için {{ui ladder_auto}} kartını seçili bırak.
2. {{ui ladder_compute}} düğmesine bas ve iş bitene kadar bekle. Sayfa hangi adımda olduğunu yazar.
3. {{ui ladder_tab_zones}} sekmesinde duvarların yeni kalınlıklarını oku.
4. {{ui ladder_tab_limits}} sekmesinde bütün satırların tuttuğunu gör.
5. İstersen {{ui ladder_further}} düğmesine bas. Bu arama kütleyi yüzde 1–2 azaltabilir, hiçbir zaman artırmaz.
6. {{tool design.result}} sayfasını aç ve yeni kütleye bak.

## Sonucu okumak

{{ui ladder_tab_zones}} sekmesindeki tablo:

| Sütun | Anlamı |
| --- | --- |
| {{ui ladder_col_number}}, {{ui ladder_col_zone}} | Gövdenin bölgesi. Resimde aynı numarayı ve rengi taşır. |
| {{ui ladder_col_before}}, {{ui ladder_col_after}} | Bölgenin duvar kalınlığı. |
| {{ui ladder_col_kg_before}}, {{ui ladder_col_kg_after}} | Bölgenin kütlesi. |
| {{ui ladder_col_why}} | Duvarın neden daha ince olamadığı. |

{{ui ladder_tab_limits}} sekmesi gövdenin tutması gereken koşulları sıralar. {{ui ladder_col_limit}} ve {{ui ladder_col_asked}} sütunları neyin beklendiğini, {{ui ladder_col_was}} ve {{ui ladder_col_now}} sütunları gövdenin değerini gösterir. {{ui ladder_col_verdict}} sütunu koşulun tutup tutmadığını yazar.

{{ui ladder_tab_steps}} sekmesi denenen yolları karşılaştırır:

| Sütun | Anlamı |
| --- | --- |
| {{ui ladder_col_step}}, {{ui ladder_col_coupling}}, {{ui ladder_col_mount}} | Denenen yol. |
| {{ui ladder_col_SH}} | Planet dişlerinde yüzeyin çukurlaşmaya karşı emniyeti. |
| {{ui ladder_col_SF}} | Planet dişlerinde diş dibinin kırılmaya karşı emniyeti. |
| {{ui ladder_col_crown}} | Dişin ortasının uçlarına göre ne kadar yüksek taşlandığı. |
| {{ui ladder_col_mass}} | Bu yolun birinci yola göre kaç kilogram ağır ya da hafif olduğu. |
| {{ui ladder_col_result}} | Dişlerin ve parçaların dayanıp dayanmadığı. |

{{ui ladder_tab_checks}} sekmesi seçilen kaplinin ve pimin her kontrolünü gösterir.

## Örnek

PT6A motorunu seç, {{ref start_first}} bölümündeki adımlarla hesapla ve bu sayfayı aç. {{ui ladder_compute}} düğmesine bas.

{{ui ladder_col_why}} sütununda {{ui ladder_why_zone_cast}} yazan bölgeler zaten en ince hâllerindedir. {{ui ladder_why_zone_planets}} yazan bir bölge ise planetler dik kalsın diye kalın durur.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Kütle hesaptan sonra arttı | İlk duvarlar yük altında çok eğiliyordu. | Yeni kütleyi kullan. İlk kütle eksikti. |
| {{ui ladder_no_step}} | Dişler ya da bir parça hiçbir yolda dayanmadı. | {{tool design.engine}} sayfasında dişleri daha geniş bir tasarım ara. |
| Seçtiğin kart dayanmıyor | Uygulama yalnız senin kartını hesapladı. | {{ui ladder_auto}} kartını seç ve yeniden hesapla. |
| {{ui ladder_further_none}} | Bulunan gövdenin yakınında, bütün koşulları tutan daha hafif bir gövde yok. | Bir şey yapman gerekmez, ölçülerin geçerlidir. Düğme kapanır, çünkü yeni bir arama aynı sonucu verir. Gövdeyi yeniden boyutlandırırsan düğme yine açılır. |
| Ölçüler silindi | Tasarım değişti. Eski ölçüler yeni tasarıma uymaz. | {{ui ladder_compute}} düğmesine yeniden bas. |
| {{ui statuspage_size_bearings}} | Gövdenin burnu ve yuvaları yeni rulmanlara göre çizildi. Sonuçlar önceki rulmanlarla bulunmuştu. | {{ui ladder_compute}} düğmesine yeniden bas. |

- Taşıyıcının plakaları MATLAB’ın PDE Toolbox eki varsa boyutlanır. Ek yoksa ilk kalınlıklarında kalırlar ve tasarım tamamlanmış sayılmaz.
- Arama en hafif gövdeyi garanti etmez. Girdilerdeki küçük bir değişiklik, bulunan kütleyi yüzde birkaç oynatabilir.
- Gövdenin malzemesini burada değil, {{tool design.materials}} sayfasında seçersin.
- Hesap bir ön tasarımdır. Dökümü yapacak firma en ince duvarı ve kaburgaları onaylamalıdır.
