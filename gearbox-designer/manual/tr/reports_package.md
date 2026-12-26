# {{tool reports.package}}

## Ne işe yarar

Bu sayfa tasarımın bütün çıktılarını tek bir klasöre yazar. Bu klasöre üretim paketi denir. İçinde parçalar, resimler, tablolar, raporlar ve atölyenin kullanacağı belgeler vardır.

Uygulama yazdığı dosyaları yeniden açıp kontrol eder. Böylece bozuk ya da eksik bir dosyayı vermeden önce görürsün.

## Ne zaman kullanılır

Tasarım bittiğinde, onu hocana vermeden önce kullan. Atölyeye gitmeden önce çizimleri bir mühendis kontrol etmeli, çünkü bu bir ön tasarımdır. Paket diğer sayfaların o anki hâlini alır. Bu yüzden onlardaki işini önce bitir.

Yalnız tek bir belge gerekiyorsa onu kendi sayfasından yaz. Paket hazırlamak birkaç dakika sürebilir.

## Girdiler

| Alan, düğme ya da sütun | Ne yapar? |
| --- | --- |
| {{ui cadpages_go_design}} | Güncel bir tasarım yoksa görünür ve seni tasarımı hesaplayacağın sayfaya götürür. |
| {{ui package_tab_contents}} | Pakete girecek çıktıları listeleyen sekmedir. |
| {{ui package_col_take}} | İşaretli satır pakete girer. |
| {{ui package_col_content}} | Çıktının adıdır. |
| {{ui package_col_folder}} | Çıktının paketin hangi klasörüne yazılacağını gösterir. |
| {{ui package_col_files}} | Kaç dosya yazılacağını ya da çıktının neden yazılamayacağını söyler. |
| {{ui cadpages_folder}} | Paketin oluşacağı yeri gösterir. |
| {{ui ui_out_choose}} | Bu yeri seçtirir. |
| {{ui package_create}} | Paketi yazar ve kontrol eder. |
| {{ui cadpages_stop}} | Yazılmakta olan dosya bitince işi durdurur. Yarım paket kalmaz. |
| {{ui cadpages_open_folder}} | Biten paketin klasörünü açar. |
| {{ui package_tab_result}} | Yazılan dosyaları ve kontrolün sonucunu gösteren sekmedir. |
| {{ui cadpages_tab_guide}} | Bu sayfanın kısa kullanımını gösteren sekmedir. |

{{shot reports_package_page}}

## Adım adım

1. Tasarımın güncel olduğunu gör. Bir girdi değiştiyse önce yeniden hesapla.
2. Pakette istediğin hesap sayfalarını aç ve hesapla. Sonucu olmayan bir hesap pakete girmez.
3. CATIA parçalarını istiyorsan onları {{tool cad.parts}} sayfasında kur. Kurmazsan yerlerine CATIA betikleri girer. Uygulama paket için CATIA’yı kendisi açmaz.
4. Bu sayfada tabloyu (2) oku. {{ui package_col_files}} sütununda bir eksik yazıyorsa nedeni de oradadır.
5. İstemediğin satırların işaretini kaldır.
6. Klasörü seç ve {{ui package_create}} düğmesine (1) bas.
7. {{ui package_tab_result}} sekmesine geç ve sorunlu bir dosya olup olmadığına bak.

## Sonucu okumak

Paketin adında projenin adı ve o günün tarihi bulunur. İçinde altı klasör vardır:

| Klasör | İçinde ne var? |
| --- | --- |
| CAD | CATIA parçaları ve montajı ya da onları kuran betikler. |
| Resimler | Teknik resimler. |
| Aktarım | Başka programlar için STEP, IGES, STL ve DXF dosyaları. |
| Excel | Tasarımın tabloları, parça listesi ve çubuk kesim planı. |
| Raporlar | Tasarım raporu, bakım el kitabı, hesap sayfalarının PDF’leri, MATLAB betiği ve proje dosyası. |
| Üretim | Her parçanın üretim föyü, üretim planı ve girdiğin fiyatlar. |

Klasörlerin yanında `icindekiler.csv` durur. Bu liste her dosyayı ve pakette olmayan her çıktıyı nedeniyle yazar. Alıcı neyin eksik olduğunu oradan görür.

{{ui package_tab_result}} sekmesindeki durumların anlamı şudur:

| Durum | Anlamı |
| --- | --- |
| {{ui package_state_read}} | Uygulama dosyayı yeniden açtı ve içini okuyabildi. |
| {{ui package_state_size}} | Dosya yerinde ve boyu listeyle aynı. İçine bakılmadı. |
| {{ui package_state_bad}} | Dosya eksik ya da okunamıyor. Paketi verme, nedenini gider ve yeniden oluştur. |
| {{ui package_state_gone}} | Bu çıktı yazılmadı. Nedeni satırında yazar. |

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla. Bu sayfayı aç ve tabloya bak. Parçaları CATIA’da kurmadıysan {{ui package_group_cad}} satırında dosya sayısı yerine nedeni yazar. {{ui package_group_scripts}} satırı onların yerini alır. Paketi oluştur ve Raporlar klasöründeki tasarım raporunu aç. Rapordaki kütle {{value ct7.mass}} olmalıdır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Paket oluşturulmuyor | Tasarım yoktur ya da girdiler hesaptan sonra değişmiştir. | {{tool design.engine}} sayfasında yeniden hesapla. |
| CATIA parçaları alınmadı | Son CATIA işi başka parçalar için yapılmıştır. | Parçaları {{tool cad.parts}} sayfasında yeniden kur. |
| Bir hesap pakette yok | O sayfada henüz hesap yapılmamıştır. | Sayfayı aç, hesapla ve paketi yeniden oluştur. |

- Uygulama var olan bir paketin üzerine yazmaz. Aynı gün ikinci bir paket oluşturursan adının sonuna bir numara gelir.
- Bakım el kitabı pakete {{tool production.maintenance}} sayfasındaki seçimlerinle girer. Güvenilirliği orada seç.
- Paketin eksiksiz olması tasarımın uygun olduğu anlamına gelmez. Uygun olmayan kontroller raporda yazar. Onları paketi vermeden önce oku.
