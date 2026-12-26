# Pencere, menü ve yardım

Bu bölüm pencerenin parçalarını ve uygulamanın sana nasıl yardım ettiğini anlatır.

## Pencerenin bölümleri

{{shot start_window_overview}}

- **Üstte** başlık çubuğu durur. Menü düğmesi (1), arama (2), {{ui project_about_button}} (3) ve dil listesi buradadır.
- **Solda** menü vardır. Uygulamanın {{value app.tools}} sayfasını gruplar hâlinde gösterir.
- **Ortada** açık sayfa durur. Sayfanın adının altında ne işe yaradığı yazar.
- **Altta** durum çubuğu (5) uygulamanın ne yaptığını yazar. Sağındaki düğme CATIA bağlantısını kontrol eder.

## Menü

Menüdeki sıra, bir tasarımın olağan sırasıdır:

| Grup | Orada ne yaparsın? |
| --- | --- |
| {{ui group_design}} | Motoru ve görevi girersin, uygulama dişli kutusunu tasarlar. Sonucu burada incelersin. |
| {{ui group_calc}} | Tek bir parçayı ayrı hesaplarsın: bir dişli çifti, bir mil, bir cıvata. |
| {{ui group_advanced}} | Seçtiğin tasarımı daha ayrıntılı yöntemlerle incelersin. |
| {{ui group_cad}} | Parçaları ve montajı CATIA için hazırlarsın. |
| {{ui group_production}} | Üretim, maliyet ve bakım bilgilerini alırsın. |
| {{ui group_reports}} | Raporu, Excel dosyasını ve projeyi kaydedersin. |
| {{ui group_help}} | Sözcüklerin ve sembollerin anlamını ararsın. |

Bir grubun adına bastığında grup açılır ya da kapanır. Menü düğmesi (1) ya da Ctrl+B tuşları menüyü daraltır. Böylece sayfaya daha çok yer kalır.

## Sayfa aramak

{{shot start_window_search}}

1. Aramayı düğmesiyle ya da Ctrl+K tuşlarıyla aç.
2. Aradığın işi yaz. Uygulama sayfaların adına, özetine ve anahtar sözcüklerine bakar.
3. Bir satıra tıkla. Ok tuşları ve Enter tuşu da aynı işi yapar.

Aramayı Esc tuşu kapatır.

## Dil

Uygulama Türkçe açılır. Dil listesinden İngilizceyi seçtiğinde bütün sayfalar o anda değişir. Girdilerin ve sonuçların kalır. Raporlar o anda seçili olan dilde yazılır.

## Durum çubuğu ve eski sonuç işareti

| Ne yazar? | Anlamı |
| --- | --- |
| {{ui shell_status_ready}} | Uygulama boştadır. |
| {{ui shell_status_computing}} | Hesap sürüyor. |
| {{ui shell_status_last}} | Son hesap bitti. Yanında bittiği saat yazar. |
| {{ui shell_status_failed}} | Son hesap bitmedi. Nedeni sayfadaki mesajda yazar. |
| {{ui shell_status_printing}} | Uygulama rapordan bir PDF dosyası yapıyor. |

Bir girdiyi değiştirdiğinde eldeki sonuç artık o girdilere ait değildir. Uygulama bunu gizlemez: Sonucu soluk gösterir ve yanına {{ui ui_stale_mark}} yazar. Tasarımın sonucunu gösteren sayfalarda bu yazı menüde de çıkar. Yeniden hesapladığında kaybolur.

## Bir hesap sayfası

{{shot start_window_calc}}

Hesap sayfalarının hepsi aynı düzendedir. Birini öğrendiğinde diğerlerini de kullanabilirsin.

- Girdiler soldadır. Her girdinin yanında birimi yazar. Seçenekli bir girdinin altında seçtiğin seçeneğin resmi durur.
- {{ui page_from_design}} (2) değerleri son tasarımdan getirir. Aynı sayıyı iki kez yazman gerekmez.
- {{ui page_compute}} (1) hesabı yapar.
- Ana sonuç (3) sayfanın sağ üstünde durur. Rengi yeşilse kontroller uygundur. Kırmızıysa en az bir kontrol uygun değildir. Turuncuysa sonuç değerlendirilememiştir.
- {{ui page_reset}} bütün girdileri varsayılan değerine döndürür.

Sonucun altında dört başlık vardır. İlki açık, diğerleri kapalı durur. Bir başlığa bastığında altı açılır ya da kapanır:

- {{ui page_panel_howto}} sayfanın adımlarını yazar.
- {{ui page_panel_sources}} her değerin kaynağını yazar.
- {{ui page_panel_formulas}} kullanılan bağıntıları gösterir.
- {{ui page_panel_scope}} hesabın neyi saydığını ve neyi saymadığını yazar.

## Bilmediğin bir sözcük görürsen

- **Altı noktalı sözcük:** Üzerine tıkla. Bir kutu sözcüğün anlamını yazar. O değeri hesaplayan bir sayfa varsa kutudaki düğme onu açar.
- **Girdinin yanındaki “?”:** Üzerine tıkla. Girdinin açıklaması altında açılır. Yeniden tıkladığında kapanır.
- {{ui terms_button}} düğmesi (4): Sayfadaki bütün kısaltmaları, sembolleri ve terimleri listeler. F1 tuşu da aynı listeyi açar.
- {{tool help.glossary}} sayfası: Bütün sözlüğü gösterir. Bir sözcüğü orada arayabilirsin.

## Uyarılar

Bir girdi hesabı engelliyorsa ya da bir sınır aşıldıysa sayfada bir mesaj çıkar. Mesaj önce sorunu, sonra nedenini, sonra ne yapabileceğini söyler. Mesaja tıkladığında uygulama ilgili alanı işaretler.

{{tool design.engine}} sayfasında çelişen değerler kırmızı yazıyla görünür. Bir çelişki, birlikte olamayacak iki değerdir. Yazıdaki girdi adına tıkladığında o alana gidersin. Çelişki kalkmadan {{ui ui_compute}} düğmesi açılmaz, çünkü sonuç yanlış olurdu.

Mesajların listesi {{ref app_messages}} bölümündedir.

## Sonucu dosyaya almak

Sayfanın sağ üstünde üç düğme vardır. {{ui page_export_pdf}} sayfanın raporunu yazar. {{ui page_export_excel}} ve {{ui page_export_csv}} tabloları yazar. Dosya yazıldıktan sonra onu ya da klasörünü oradan açabilirsin.

Bütün tasarımın raporu {{ui group_reports}} grubundadır.

## Beklenmeyen bir hata olursa

1. {{ui project_about_button}} düğmesine bas.
2. {{ui project_about_report}} düğmesiyle bir ZIP dosyası yaz.

Dosyada son hatanın kaydı ve sürüm bilgileri vardır. Kullanıcı adın dosyada gizlenir. Dosya kendiliğinden hiçbir yere gönderilmez, çünkü uygulama onu yalnızca bilgisayarına yazar.
