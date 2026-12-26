# {{tool reports.excel}}

## Ne işe yarar

Bu sayfa tasarımın ve hesap sayfalarının sonuçlarını tek bir Excel dosyasında toplar.

## Ne zaman kullanılır

Sonuçları bir tabloda incelemek ya da başkasına vermek istediğinde, hesaptan sonra kullan.

## Girdiler

| Alan ya da düğme | Ne yapar |
| --- | --- |
| {{ui ui_out_folder}} | Çıktıların yazılacağı klasörü gösterir. |
| {{ui ui_out_choose}} | Klasörü seçmeni sağlar. |
| {{ui export_wb_write}} | Çalışma kitabını klasöre yazar. |

## Adım adım

1. {{ui ui_out_choose}} düğmesine bas ve bir klasör seç.
2. {{ui export_wb_write}} düğmesine bas. Yazılan dosyanın yolu altta görünür.

## Sonucu okumak

Dosyada tasarımın sayfaları ve sonucu olan her hesabın bir sayfası bulunur.

## Örnek

{{tool calc.bolt}} sayfasında hesapla, sonra kitabı yaz. Kitapta o hesabın adını taşıyan bir sayfa olur.

## Sınırlar ve sık sorunlar

Dosya Excel'de açıksa yazılamaz. Önce onu kapat.
