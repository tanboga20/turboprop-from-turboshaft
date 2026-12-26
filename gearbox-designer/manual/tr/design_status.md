# {{tool design.status}}

## Ne işe yarar

Bu sayfa “bu tasarımda sırada ne var?” sorusunu yanıtlar. Tablonun her satırı bir parçadır. Her sütunu bir adımdır: boyut, dayanım, sonlu elemanlar analizi (FEA), malzeme, resim ve CATIA.

Tabloyu sen doldurmazsın. Uygulama hangi hesabın, analizin ve dosyanın hazır olduğunu kendi kayıtlarından okur.

## Ne zaman kullanılır

- Bir tasarımı hesapladıktan sonra hangi adımların kaldığını görmek için kullan.
- Bir girdiyi, malzemeyi ya da parçayı değiştirdikten sonra neyi yeniden doğrulayacağını görmek için kullan.
- Uzun bir aradan sonra projeye dönünce nerede kaldığını görmek için kullan.

> Not: Bu sayfa bir hesap yapmaz. Koşulların değerlerini ve sınırlarını {{tool design.audit}} sayfasında görürsün.

## Girdiler

Bu sayfada bir değer girmezsin. Sayfa ekrandaki tasarımı ve o tasarımın kayıtlarını kullanır.

## Adım adım

1. Tasarımı hesapla ve bu sayfayı aç.
2. En üstteki satırı oku. Kaç adımın tamam olduğunu yazar.
3. Tabloda {{ui statuspage_state_again}} ve {{ui statuspage_state_finding}} yazan hücrelere bak.
4. Bir hücrenin üstünde dur ve nedenini oku.
5. {{ui statuspage_next}} başlığının altındaki kutuları yukarıdan aşağıya uygula. Her kutu basacağın düğmenin adını ve sayfasını yazar.
6. İşin bitince bu sayfaya dön. Tablo kendiliğinden yenilenir.

{{shot design_status_page}}

## Sonucu okumak

| Yazı | Anlamı | Ne yapmalısın? |
| --- | --- | --- |
| {{ui statuspage_state_done}} | Adım bu tasarım için bitti ve koşulları sağlandı. | Bir şey yapman gerekmez. |
| {{ui statuspage_state_finding}} | Adım bitti, ama bir koşul sağlanmadı. | Hücreye tıkla ve koşulu oku. |
| {{ui statuspage_state_uncertain}} | Adım bitti, ama bir koşul değerlendirilemedi. | Eksik olan veriyi bul. |
| {{ui statuspage_state_todo}} | Adım daha yapılmadı. | Kutudaki düğmeye bas. |
| {{ui statuspage_state_again}} | Adım bitmişti, sonra tasarımda bir şey değişti. | Neyin değiştiğini oku ve adımı yeniden yap. |

Bir çizgi, o parça için böyle bir adım olmadığını gösterir. Örneğin yağ sisteminin sonlu elemanlar analizi yoktur.

**Neyin değiştiği.** Uygulama bunu yalnız pencere açıkken bilir. Bir projeyi yeniden açınca bitmemiş adımlarda {{ui statuspage_state_todo}} yazar.

**Aksesuar dişli kutusu.** Bu satır isteğe bağlıdır. O kutuyu hesaplamadıysan satırda çizgi görürsün.

### Bir adım uygun değilse

1. Hücreye tıkla. İlgili sayfa açılır.
2. O sayfadaki nedeni ve çareyi oku.
3. Tasarımı değiştirdiysen bu sayfaya dön. Yeniden doğrulayacağın adımlar burada görünür.

## Örnek

Örnek dişli kutusunun kütlesi {{value study.mass}} çıkar. Hızlı kontrol hesaptan sonra kendiliğinden çalışır. Bu yüzden boyut ve dayanım sütunları hemen dolar. CATIA sütununda ise {{ui statuspage_state_todo}} yazar, çünkü parçalar daha kurulmamıştır.

Şimdi motorun çıkış devrini değiştirdiğini düşün. Biten adımlarda {{ui statuspage_state_again}} yazar. Bir hücrenin üstünde durursan değişen girdinin adını okursun.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Dayanım sütununda {{ui statuspage_state_todo}} yazıyor | Kontrol çalışmamış ya da yarıda durdurulmuştur. | {{tool design.audit}} sayfasında {{ui auditpage_run_fast}} düğmesine bas. |
| Bitirdiğin bir adımda {{ui statuspage_state_again}} yazıyor | Bu bir hata değildir. Sonuç eski tasarıma aittir. | Neyin değiştiğini oku ve adımı yeniden yap. |
| Betikler hazır, ama CATIA sütununda {{ui statuspage_state_todo}} yazıyor | CATIA betikleri daha çalıştırmamıştır. | Hücreye tıkla ve açılan sayfada CATIA’yı başlat. |

- Bütün hücreler yeşil olunca tasarım bitmiş sayılmaz. Tablo ön tasarımın adımlarını gösterir. Belge için yetkili kurumun istediği deneyler gerekir.
- Bu sayfanın kendi hesabı yoktur. Koşullar {{tool design.audit}} sayfasından, analizler {{tool design.fea}} sayfasından gelir. CATIA ve resim adımları uygulamanın yazdığı betiklerin sonuç dosyalarını okur.
