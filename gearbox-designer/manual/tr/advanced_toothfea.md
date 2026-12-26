# {{tool advanced.toothfea}}

## Ne işe yarar

Bir diş, dibinden kırılır. Uygulama dişleri boyutlandırırken bu bölgedeki gerilmeyi bir standardın formülüyle bulur. Bu sayfa aynı gerilmeyi sonlu eleman analiziyle bir daha hesaplar ve iki sonucu karşılaştırır.

Böylece formülün senin dişinde ne kadar doğru olduğunu görürsün. Formül bilinen diş biçimlerine göre kurulmuştur. Özel biçimli bir dişte yanılabilir.

## Ne zaman kullanılır

- Dişlilerin diş dibi emniyeti sınıra yakın çıktığında kullan.
- Profil kaydırma, büyük kavrama açısı ya da özel bir kesici seçtiğinde kullan.
- Raporunda dişlerin ikinci bir yöntemle sınandığını göstermek istediğinde kullan.

Dişin emniyet katsayısını bu sayfa vermez. Onu {{tool calc.gearpair}} sayfasında ya da {{tool design.trace}} sayfasında bulursun.

## Girdiler

{{inputs advanced.toothfea}}

### Tasarımdan gelen değerler

{{ui page_from_design}} düğmesi tasarımın dış dişlilerini tek tek listeler. Halka dişli bu listede yoktur, çünkü sayfa yalnız dış dişleri hesaplar. Listeden birini seçince diş sayıları, ölçüler ve tork gelir.

### En önemli girdi

{{ui toothfea_in_rhofP}} sonucu en çok değiştiren değerdir. Keskin bir köşede gerilme yığılır. Bu değeri kesiciyi yapan firmanın resminden al. Kesici belli değilse standart değeri bırak ve raporunda bunu yaz.

## Adım adım

1. {{ui page_from_design}} düğmesiyle bir dişli seç. Pinyondan başla, çünkü onun dişleri daha incedir.
2. Kesicinin ölçüleri belliyse onları gir.
3. {{ui page_compute}} düğmesine bas. Ağ üç kez inceltilir, bu yüzden hesap birkaç saniye sürer.
4. En üstteki farkı oku. Sonra {{ui toothfea_fig_convergence}} çizimine bak.
5. {{ui toothfea_fig_map}} çiziminde en büyük gerilmenin yerini bul.
6. Öteki dişliler için aynısını yap.

{{shot advanced_toothfea_page}}

## Sonucu okumak

{{results advanced.toothfea}}

Önce ikinci kontrole bak: {{ui toothfea_chk_mesh_convergence}}. Bu kontrol geçmeden farkın bir anlamı yoktur. Ağ yeterince ince değilse sayı elemanların boyunu anlatır, dişi değil.

Sonra farkın işaretine bak:

| Fark | Anlamı | Ne yapmalısın? |
| --- | --- | --- |
| Eksi ve küçük | Formül biraz daha büyük gerilme veriyor. | Bir şey değiştirme. Formül güvenli taraftadır. |
| Eksi ve büyük | Formül fazla temkinli. | Tasarım güvenlidir. Hafifletmek için buna güvenme, önce deney verisi ara. |
| Artı ve küçük | Analiz biraz daha büyük gerilme veriyor. | Emniyet sınıra yakınsa dişi biraz büyüt. |
| Artı ve büyük | Formül bu dişte yanılıyor. | Uyarıda yazan katsayıyla emniyeti yeniden hesapla. |

{{ui toothfea_r_convergence}} satırı da küçük kalmalıdır. İki yöntem aynı kuvveti kullanır. Bu yüzden karşılaştırma yükün doğru olduğunu göstermez.

### Formüller

{{panel advanced.toothfea formulas}}

## Örnek

İlk kademenin pinyonunu tasarımdan alalım. Dişin torku {{value pinion.in.T1_Nm}}, modülü {{value pinion.in.mn_mm}}.

{{given pinion}}

{{results advanced.toothfea pinion}}

Şimdi kesicinin ucunu keskinleştirelim. {{ui toothfea_in_rhofP}} alanına {{value sharp.in.rhofP}} yazıyoruz, öteki değerler aynı kalıyor.

{{results advanced.toothfea sharp headline}}

Formülün gerilmesi {{value pinion.row.sF0_iso}} iken {{value sharp.row.sF0_iso}} oldu. Yalnız kesicinin ucu değişti, dişin yükü değişmedi. Diş dibi yuvarlatmasını resme bu yüzden mutlaka yazmalısın. Atölye başka bir kesici kullanırsa diş hesaplandığı kadar dayanmaz.

## Sınırlar ve sık sorunlar

{{panel advanced.toothfea scope}}

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Analizin sonucu yok, yalnız formül var | MATLAB'in gereken eklentisi bu bilgisayarda yoktur. | {{tool design.fea}} sayfasında hazır sonuçlara bak ya da eklentiyi kur. |
| Diş modellenemedi | Diş ucu çok sivri ya da kuvvetin yeri dibe çok yakındır. | Uyarıda adı geçen değeri değiştir. |
| Jantın ince olduğu yazıyor | Dişlinin gövdesi dişleri yeterince tutmaz. | Deliği küçült ya da uyarıdaki katsayıyı hesaba kat. |
