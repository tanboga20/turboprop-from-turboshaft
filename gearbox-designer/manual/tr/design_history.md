# {{tool design.history}}

## Ne işe yarar

Bu sayfa yaptığın hesapları saklar. Bir şey denedikten sonra eski tasarıma dönmek istersen onu burada bulursun.

Uygulama her hesaptan sonra tabloya bir satır ekler. Tasarım bulunamayan hesaplar da yazılır, çünkü hangi girdinin işe yaramadığını bilmek de değerlidir. Tablo dolunca en eski satır silinir.

## Ne zaman kullanılır

- Bir değişiklik tasarımı kötüleştirdiyse kullan. Önceki girdileri geri yükler, kaldığın yerden devam edersin.
- İki denemeyi yan yana görmek istediğinde kullan.
- Dün yaptığın bir hesabı yeniden açmak için kullan.

Geçmiş bu bilgisayarda durur ve başka bir bilgisayara taşınmaz. Çalışmanı saklamak ya da birine vermek için {{tool reports.project}} sayfasında proje dosyası yaz.

## Girdiler

Bu sayfada değer girmezsin. Tablodan satır seçer, altındaki düğmelerden birine basarsın.

| Sütun | Ne yazar? |
| --- | --- |
| {{ui ui_hist_col_no}} | Hesabın sırası. En yeni hesap en üsttedir. |
| {{ui ui_hist_col_time}} | Hesabın bittiği tarih ve saat. |
| {{ui ui_hist_col_inputs}} | Motorun gücü, motorun ve pervanenin devri, aradaki oran. Satırı bunlardan tanırsın. |
| {{ui ui_hist_col_arch}} | Bulunan düzen. Yanında onu uygulamanın mı senin mi seçtiği yazar. |
| {{ui ui_hist_col_teeth}} | Tasarımın diş sayıları. |
| {{ui ui_hist_col_n}} | Planet sayısı. |
| {{ui ui_hist_col_mass}} | Tasarımın kütlesi. |
| {{ui ui_hist_col_state}} | {{ui ui_hist_ok}} ya da {{ui ui_hist_failed}}. |

| Düğme | Ne yapar? |
| --- | --- |
| {{ui ui_hist_load}} | O hesabın girdilerini {{tool design.engine}} sayfasına yazar. Hesap yapmaz. |
| {{ui ui_hist_show}} | O hesabın sonucunu bütün sayfalarda açar. |
| {{ui comparepage_hist_button}} | Seçtiğin iki hesabı {{tool design.compare}} sayfasında karşılaştırır. |
| {{ui ui_hist_delete}} | Seçili satırı siler. |
| {{ui ui_hist_clear}} | Bütün satırları siler. |

## Adım adım

1. Geri dönmek istediğin hesabı kütlesinden ve saatinden bul. Satıra tıkla, alttaki düğmeler açılır.
2. Yalnız sonuca bakacaksan {{ui ui_hist_show}} düğmesine bas. Hesap bu oturumda yapıldıysa sonuç hemen açılır. Daha eskiyse uygulama onu yeniden hesaplar.
3. O hesaptan devam edeceksen {{ui ui_hist_load}} düğmesine bas. {{tool design.engine}} sayfasındaki değerler değişir. Bir girdiyi değiştir ve yeniden hesapla.
4. İki hesabı karşılaştırmak için birine tıkla, Ctrl tuşunu basılı tut ve diğerine tıkla. {{ui comparepage_hist_button}} düğmesi açılır.
5. İşe yaramayan denemeleri {{ui ui_hist_delete}} düğmesiyle sil. Tablo kısa kalırsa aradığını daha çabuk bulursun.

{{shot design_history_page}}

## Sonucu okumak

Satırların sırası, tasarımın nasıl geliştiğini gösterir. Kütle bir satırdan diğerine çok değiştiyse iki satırı seçip karşılaştır. Nedenini tahmin etmen gerekmez.

{{ui ui_hist_failed}} yazan bir satırda kütle ve diş sayısı yoktur. {{ui ui_hist_show}} düğmesi o hesabın neden tasarım bulamadığını gösterir.

> Not: Eski bir hesap yeniden yapılınca farklı bir sonuç verebilir. Uygulama arada güncellendiyse yöntemi değişmiş olabilir. {{tool design.compare}} sayfası böyle bir farkı yazar.

## Örnek

Örnek dişli kutusunda ana sonuç {{value study.mass}} kütledir. Üçüncü adımda rulman ömrünü artırıp yeniden hesapladığını düşün. Tabloda iki satır olur. İkisini seçip karşılaştırırsan kütle farkının nereden geldiğini okursun. Yeni sınır gereksizse ilk satırı seç ve girdilerini geri yükle.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Düğmelere basılmıyor | Hiçbir satır seçili değildir ya da bir hesap sürüyordur. | Bir satıra tıkla, süren hesabın bitmesini bekle. |
| {{ui comparepage_hist_button}} düğmesine basılmıyor | İki satır seçili değildir. | Ctrl tuşuyla ikinci satırı da seç. |
| Aradığın hesap yok | Tablo dolunca en eski satırlar silinir. | Önemli bir hesabı proje dosyası olarak sakla. |

- Geçmiş yalnız tasarım hesabını saklar. {{tool calc.shaft}} gibi hesap sayfalarının sonuçları burada görünmez.
- Silinen bir satır geri gelmez.
