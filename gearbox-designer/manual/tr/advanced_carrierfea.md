# {{tool advanced.carrierfea}}

## Ne işe yarar

Planet taşıyıcı, planetleri çevresinde taşıyan ve çıkış miline tork veren parçadır. Tork altında biraz burulur. Planetlerin pimleri o zaman eğilir ve dişler karşılarındaki dişe eğik basar.

Eğik basan bir diş yükü tek ucunda taşır ve oradan yorulur. Bu sayfa eğikliği hesaplar. Dişlerin boyutlandırılırken ayrılan payı aşıp aşmadığını söyler.

## Ne zaman kullanılır

- Tasarımında planet kademesi varsa düzeni seçtikten sonra kullan.
- Taşıyıcıyı hafifletmek istediğinde, bunun dişlere ne yaptığını görmek için kullan.
- Dişlere verilecek helis düzeltmesini resme yazmadan önce kullan.

Planet kademesi olmayan bir düzende bu sayfaya gerek yoktur.

## Girdiler

{{inputs advanced.carrierfea}}

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesi her planet kademesinin taşıyıcısını ayrı ayrı listeler. Direk ölçüleri boş gelir. Uygulama o zaman planetlerin arasına sığan en büyük direği kullanır.

### Direk nedir?

Taşıyıcı iki plakadan oluşur. Direkler, planetlerin arasında bu iki plakayı birbirine bağlayan kalın kollardır. Direk olmazsa plakaları yalnız pimler tutar. Direksiz bir taşıyıcı bu yüzden çok daha fazla burulur.

## Adım adım

1. {{ui page_from_design}} düğmesiyle bir planet kademesi seç.
2. {{ui page_compute}} düğmesine bas. Hesap yarım dakika kadar sürebilir.
3. Özet cümlesini oku. Dişin bir ucundaki yükün ortalamanın kaç katı olduğu orada yazar.
4. Kontrol uygun değilse tablodaki helis düzeltmesini {{ui carrierfea_in_corr_um}} alanına gir ve yeniden hesapla.
5. Düzeltme çok büyük çıkıyorsa onu geri al. Plakaları ya da pimi kalınlaştırıp yeniden dene.
6. Son değerleri taşıyıcının ve planetlerin resmine taşı.

{{shot advanced_carrierfea_page}}

## Sonucu okumak

Aşağıdaki tablo örnek dişli kutusunun taşıyıcısını gösterir:

{{results advanced.carrierfea stage rows}}

Kontrolleri şu sırayla oku:

1. {{ui carrierfea_check_post_fit}}: Uygun değilse direksiz bir taşıyıcının sonucuna bakıyorsun.
2. {{ui carrierfea_check_mesh_convergence}}: Uygun değilse sayılar daha kesin değildir.
3. {{ui carrierfea_check_tilt_share}}: Asıl karar budur.

Taşıyıcının payı sınırın hemen altındaysa tasarımı bitmiş sayma. Gövde ve miller de dişleri eğer, üretim de küçük sapmalar bırakır. Hepsi aynı payı kullanır. Gövdenin payı {{tool advanced.housingfea}} sayfasındadır.

### Düzeltme mi, daha kalın bir parça mı?

| Yol | Yararı | Bedeli |
| --- | --- | --- |
| Helis düzeltmesi | Kütle artmaz. | Yalnız bir yük için tam doğrudur. |
| Daha kalın plakalar | Her yükte işe yarar. | Taşıyıcı ağırlaşır ve kutu uzar. |
| Daha kalın pim | Eğiklik belirgin biçimde azalır. | Planetin içindeki rulmana yer azalır. |

Kutu çoğunlukla aynı torkta çalışıyorsa düzeltme iyi bir seçimdir. Tork uçuş boyunca çok değişiyorsa daha kalın bir parça daha güvenlidir.

### Formüller

{{panel advanced.carrierfea formulas}}

## Örnek

Örnek dişli kutusunun planet kademesini alalım. Taşıyıcının torku {{value stage.in.T_Nm}}, planet sayısı {{value stage.in.Np}}.

{{given stage}}

{{results advanced.carrierfea stage headline}}

{{results advanced.carrierfea stage checks}}

Direklerin ne işe yaradığını görmek için {{ui carrierfea_in_post_w_mm}} alanına sıfır yazalım. Uygulama aynı taşıyıcıyı bu kez direksiz hesaplar:

{{results advanced.carrierfea noposts headline}}

İki eğikliği karşılaştır. Direkler çok az yer kaplar ama plakaların birbirine göre dönmesini engeller. Planet sayısını artırırken direğe kalan yeri bu yüzden kontrol etmelisin.

## Sınırlar ve sık sorunlar

{{panel advanced.carrierfea scope}}

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Göbeğin pimlere değdiği yazıyor | Taşıyıcının döndürdüğü mil, pimlerin iç kenarından daha geniştir. | {{ui carrierfea_in_dB_mm}} alanına uyarıda yazan sınırın altında bir değer gir. Bunu raporunda yaz. |
| Yalnız kiriş modelinin sonucu var | MATLAB'in gereken eklentisi bu bilgisayarda yoktur. | Bu değer gerçek eğiklikten küçüktür. {{tool design.fea}} sayfasındaki hazır sonuçlara da bak. |
| Direğe yer olmadığı yazıyor | Planetler birbirine çok yakındır. | Planet sayısını azalt ya da direk ile dişler arasındaki boşluğu küçült. |
| Hesap çok uzun sürüyor | Eleman boyu çok küçük girilmiştir. | {{ui carrierfea_in_Hmax_mm}} alanını boş bırak. |
