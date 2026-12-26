# {{tool reports.excel}}

## Ne işe yarar

Bu sayfa bütün sonuçlarını tek bir Excel dosyasında toplar. Tasarımın tabloları ayrı sayfalarda durur. Hesapladığın her hesap sayfası da dosyada kendi sayfasını alır.

Bilgisayarında Excel kurulu olmasa da dosya yazılır.

## Ne zaman kullanılır

Sayılarla kendin çalışmak istediğinde kullan. Örneğin iki tasarımı yan yana koyabilir ya da kendi diyagramını çizebilirsin.

Hesabın nasıl yapıldığını göstermek istiyorsan {{tool reports.report}} daha uygundur, çünkü formülleri çizilmiş olarak verir.

## Girdiler

Bu sayfanın sayısal girdisi yoktur.

| Alan ya da düğme | Ne yapar? |
| --- | --- |
| {{ui ui_out_folder}} | Dosyanın yazılacağı klasörü gösterir. Rapor ve betik sayfaları da aynı klasörü kullanır. |
| {{ui ui_out_choose}} | Bu klasörü seçtirir. |
| {{ui export_wb_write}} | Excel dosyasını yazar. |

{{shot reports_excel_page}}

Düğmenin altındaki liste dosyaya nelerin gireceğini önceden gösterir.

## Adım adım

1. {{tool design.engine}} sayfasında tasarımı hesapla.
2. Dosyada görmek istediğin hesap sayfalarını aç ve her birinde {{ui page_compute}} düğmesine bas. Sonucu olmayan bir hesap dosyaya girmez.
3. Bu sayfaya dön ve listenin tamam olduğunu gör.
4. {{ui ui_out_choose}} düğmesiyle (1) klasörü seç.
5. {{ui export_wb_write}} düğmesine (2) bas. Yazılan dosyanın yeri altta görünür.

## Sonucu okumak

Dosyanın adı `gearbox_workbook.xlsx` olur. İçindeki sayfalar şunlardır:

| Sayfa | İçinde ne var? |
| --- | --- |
| {{ui export_sheet_summary}} | Tasarımın kısa özeti ve kurulu kütlenin tahmini. |
| {{ui export_sheet_inputs}} | Her girdi: adı, değeri, birimi ve kaynağı. |
| {{ui export_sheet_arch}} | Karşılaştırılan düzenler, sıraları, kütleleri ve verimleri. |
| {{ui export_sheet_stages}} | Dişli kademelerinin ölçüleri ve kontrolleri. |
| {{ui export_sheet_shafts}} | Millerin ölçüleri ve kritik devirleri. |
| {{ui export_sheet_bearings}} | Her rulman yerindeki yük, devir ve ömür. |
| {{ui export_sheet_mass}} | Parça parça kütle. |
| {{ui export_sheet_trace}} | Bütün hesap adımları: formül, sonuç ve kaynak. |
| {{ui sensitivity_sheet}} | Girdilerin kütleye ve emniyete etkisi. Yalnız {{tool design.sensitivity}} sayfasında hesap yaptıysan bulunur. |
| {{ui statuspage_doc_title}} | Her parça için biten ve kalan adımlar. {{tool design.status}} sayfasındaki tablodur. |
| {{ui tool_design_failure_title}} | Her parçanın nasıl arızalanabileceği ve uygulamanın buna karşı hesapladığı değerler. |

Bunların ardından her hesap sayfasının kendi sayfası gelir. Girdilerini, sonuçlarını ve kontrollerini orada bulursun.

Hücrelerdeki sayılar gerçek sayılardır. Onlarla doğrudan hesap yapabilirsin. Dosyada yaptığın bir değişiklik uygulamadaki tasarımı değiştirmez.

## Örnek

CT7-9 tasarımını {{ref start_first}} bölümündeki gibi hesapla. Sonra {{tool calc.shaft}} sayfasını aç, {{ui page_from_design}} ve {{ui page_compute}} düğmelerine bas. Excel dosyasını yazınca içinde tasarımın sayfalarından sonra mil hesabının sayfası da olur. {{ui export_sheet_mass}} sayfasındaki toplam {{value ct7.mass}} olmalıdır.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Sonuçlar eski olduğu için dosya yazılmıyor | Bir girdi hesaptan sonra değişti. | {{tool design.engine}} sayfasında yeniden hesapla. |
| Dosya yazılamıyor | Eski dosya Excel’de açık ya da klasör yazmaya kapalı. | Dosyayı Excel’de kapat ya da başka bir klasör seç. |
| Bir hesap dosyada yok | O sayfada henüz {{ui page_compute}} düğmesine basmadın. | Sayfayı aç, hesapla ve dosyayı yeniden yaz. |

- Yeni dosya aynı klasördeki eskisinin yerine geçer. Excel’de yaptığın notları saklamak istiyorsan dosyayı önce başka bir adla kaydet.
- Dosyada Excel formülü yoktur. Bir girdiyi Excel’de değiştirirsen sonuçlar kendiliğinden değişmez. Yeni sonuç için uygulamada hesapla.
