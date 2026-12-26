# {{tool cad.export}}

## Ne işe yarar

Bu sayfa parçaları ve montajı başka programların açtığı dosyalara dönüştürür. Uygulama yazdığı her dosyayı yeniden okur ve tasarımla karşılaştırır. Böylece bozuk bir dosyayı kimseye göndermezsin.

Dört biçim vardır:

| Biçim | Ne zaman seçersin? |
| --- | --- |
| {{ui cadrun_format_stp}} | Başka bir CAD programında ya da ANSYS’te devam edeceksen. Parçalar katı gövde olarak gider. |
| {{ui cadrun_format_igs}} | Alıcının eski programı STEP açamıyorsa. Parçanın yalnız yüzeyleri gider. |
| {{ui cadrun_format_stl}} | Parçayı 3B yazıcıda basacaksan. Yüzey küçük üçgenlere bölünür. |
| {{ui cadrun_format_dxf}} | Çizim programı ya da kesim tezgâhı için iki boyutlu görünüş gerekiyorsa. |

Emin değilsen STEP seç. Hemen her CAD programı onu açar.

## Ne zaman kullanılır

Parçalar {{tool cad.parts}} sayfasında uyarısız kurulduktan sonra kullan. Yalnız DXF istiyorsan CATIA gerekmez.

Bütün belgeleri birlikte vereceksen {{tool reports.package}} sayfasına geç. O sayfa hazır olan bu dosyaları da pakete koyar.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui cadrun_tab_write}} | Biçimleri seçtiğin sekmedir. |
| {{ui cadrun_format_stp}}, {{ui cadrun_format_igs}}, {{ui cadrun_format_stl}}, {{ui cadrun_format_dxf}} | İşaretli biçimlerde dosya yazılır. |
| {{ui cadrun_reopen}} | Her parçanın STEP dosyasını CATIA’da yeniden ölçtürür. Montajın STEP dosyası için bu her zaman yapılır. |
| {{ui cadpages_folder}} | Dosyaların yazılacağı yerdir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui cadpages_open_folder}} | Son işin klasörünü açar. |
| {{ui cadpages_check}} | CATIA’nın açık olup olmadığına ve yanıt verip vermediğine bakar. |
| {{ui cadrun_export_run}} | Dosyaları yazar ve kontrol eder. |
| {{ui cadpages_stop}} | O anda yazılan dosya bitince işi durdurur. |
| {{ui cadrun_tab_files}} | Yazılan dosyaları ve sonuçlarını gösteren sekmedir. |
| {{ui cadrun_col_export}} | Dosyanın adıdır. |
| {{ui cadrun_col_part}} | Dosyanın hangi parçaya ait olduğunu gösterir. |
| {{ui cadrun_col_format}} | Dosyanın biçimidir. |
| {{ui cadrun_col_size}} | Dosyanın büyüklüğüdür. |
| {{ui cadrun_col_state}} | Dosyanın kontrolden geçip geçmediğini söyler. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

{{shot cad_export_page}}

## Adım adım

1. İstediğin biçimleri (1) işaretle.
2. Yalnız DXF istemiyorsan CATIA V5’i aç ve {{ui cadpages_check}} düğmesiyle (2) yanıt verdiğini gör.
3. {{ui cadrun_export_run}} düğmesine (3) bas. Parçalar henüz kurulmadıysa uygulama önce onları kurar.
4. İş bitene kadar CATIA’ya dokunma.
5. {{ui cadrun_tab_files}} sekmesine geç. Bir dosyanın kontrollerini görmek için satırına tıkla.

CATIA açtığı her STEP dosyası için “Transfer completed” yazan küçük bir pencere bırakabilir. Bu pencereleri iş bitince “OK” ile kapat. Dosyalarına bir zararı olmaz.

## Sonucu okumak

Yeşil bir dosya eksiksizdir ve tasarımla aynıdır. Uygulama her biçimde başka bir şeye bakar:

| Biçim | Ne karşılaştırılır? |
| --- | --- |
| {{ui cadrun_format_stp}} | Parçaların hacmi karşılaştırılır. |
| {{ui cadrun_format_igs}} | Yüzeylerin alanı karşılaştırılır. |
| {{ui cadrun_format_stl}} | Hacim ve dış boyutlar karşılaştırılır. |

STEP dosyaları AP214 türünde yazılır. CATIA’daki ayarın bunun için kısa süre değişir ve iş bitince geri gelir.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla ve bu sayfayı aç. Yalnız {{ui cadrun_format_dxf}} kutusunu işaretle ve {{ui cadrun_export_run}} düğmesine bas. CATIA kapalı olsa da dosyalar yazılır.

{{ui cadrun_tab_files}} sekmesinde her parça için bir satır görürsün. Dişlilerin ayrıca bir diş profili dosyası vardır. Bir dosyayı çizim programında aç ve dış çapını {{tool cad.drawings}} sayfasındaki paftayla karşılaştır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Hiçbir dosya yazılmıyor | Hiçbir biçim işaretli değildir. | En az bir kutuyu işaretle. |
| İş yarıda durdu | CATIA’da bir pencere yanıt bekliyordur. | Pencereyi kapat ve düğmeye yeniden bas. Hazır dosyalar atlanır. |
| Bir dosya kontrolden geçmedi | Dosya eksik yazılmıştır ya da ölçüsü tasarımdan farklıdır. | Satırına tıkla, nedenini oku ve yeniden yaz. |

- IGES dosyasında katı gövde yoktur. ANSYS’te hacim ağı kuracaksan STEP kullan.
- STL dosyası üçgenlerden oluşur. Onu ölçü almak ya da parça işlemek için kullanma.
- Dosyalar parçaların o anki hâlidir. Tasarım değişirse onları yeniden yaz.
