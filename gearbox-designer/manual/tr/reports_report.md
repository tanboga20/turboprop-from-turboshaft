# {{tool reports.report}}

## Ne işe yarar

Bu sayfa son tasarımın bütün hesabını bir rapora yazar. Okuyan kişi her sayının hangi formülden ve hangi girdiden çıktığını raporda izler.

Rapor iki biçimde yazılır. HTML biçimi tarayıcıda açılır. PDF biçimi yazdırmak ve göndermek içindir. Sayfa istersen raporun şekillerini de resim dosyası olarak kaydeder.

## Ne zaman kullanılır

Tasarımı hocana göstermeden ya da bir ödeve koymadan önce kullan. Kendi hesabını kontrol etmek için de iyidir, çünkü adımlar raporda hesabın sırasıyla durur.

Yalnız tek bir hesap sayfasının sonucunu istiyorsan o sayfadaki {{ui page_export_pdf}} düğmesi yeter.

## Girdiler

Bu sayfanın sayısal girdisi yoktur. Rapor son hesaptan çıkar.

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui ui_out_folder}} | Dosyaların yazılacağı klasörü gösterir. Rapor, betik ve Excel sayfaları aynı klasörü kullanır. |
| {{ui ui_out_choose}} | Bu klasörü seçtirir. |
| {{ui ui_out_report}} | Raporu HTML olarak yazar. |
| {{ui page_pdf}} | Aynı raporu PDF olarak yazar. |
| {{ui ui_out_figures}} | Raporun şekillerini ayrı resim dosyaları olarak yazar. |

{{shot reports_report_page}}

## Adım adım

1. {{tool design.engine}} sayfasında tasarımı hesapla.
2. Raporun dilini seç. Rapor, uygulamanın o anki dilinde yazılır.
3. {{ui ui_out_choose}} düğmesiyle (1) klasörü seç.
4. {{ui ui_out_report}} düğmesine (2) bas ya da PDF için {{ui page_pdf}} düğmesini (3) kullan.
5. Alttaki mesajda yazılan dosyanın yerini gör ve dosyayı aç.

## Sonucu okumak

Seçtiğin klasörde şunlar oluşur:

| Dosya | İçinde ne var? |
| --- | --- |
| `report/index.html` | Rapor. Tarayıcıda açılır. |
| `report/report.pdf` | Aynı rapor, PDF olarak. |
| `figures` klasörü | 3B görünüm, kütlenin dağılımı, emniyet katsayıları ve düzenlerin karşılaştırması. |

Raporu şu sırayla oku. Önce özete bak: düzen, oran, kütle ve en küçük emniyet katsayısı. Sonra girdilere bak: her girdinin yanında kaynağı yazar. Uygulamanın varsaydığı bir girdi varsa sonuç ona dayanır. En son, şüphelendiğin sonucun hesap adımını bul. Her adımda formül, içine konan sayılar ve kaynak yan yana durur.

Türkçe raporda ondalık işareti her yerde virgüldür (2,5 gibi). Binler nokta ile ayrılır (1.703,5 gibi).

## Örnek

{{tool design.engine}} sayfasında {{ui ui_example}} listesinden CT7-9 örneğini seç ve hesapla. Sonra raporu yaz ve özetini aç. Kütle, {{tool design.result}} sayfasındaki kütleyle aynıdır. İkisi farklıysa rapor eski bir hesaptan kalmıştır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Düğmeler basılmıyor | Daha hesap yapılmamıştır ya da girdiler hesaptan sonra değişmiştir. | {{tool design.engine}} sayfasında yeniden hesapla. |
| PDF yazılamıyor | PDF dosyasını Microsoft Edge oluşturur, o da yanıt vermemiştir. | HTML raporu tarayıcıda aç ve yazdırma penceresinden PDF olarak kaydet. |
| Dosya yazılamıyor | Klasör yazmaya kapalıdır ya da eski dosya başka bir programda açıktır. | Dosyayı kapat ya da başka bir klasör seç. |

- Aynı klasöre ikinci kez yazarsan eski raporun yerine yenisi geçer. Eskisini saklamak istiyorsan başka bir klasör seç.
- Rapor ayrı hesap sayfalarının sonuçlarını içermez. Onların hepsini {{tool reports.package}} sayfası bir araya getirir.
