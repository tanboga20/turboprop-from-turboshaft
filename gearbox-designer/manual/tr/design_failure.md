# {{tool design.failure}}

## Ne işe yarar

Bu sayfa ekrandaki tasarımın her parçası için dört soruyu yanıtlar. Parça nasıl arızalanır? Sonra ne olur? Nasıl fark edilir? Tasarım bunu nasıl önler?

Son sorunun yanıtı uygulamanın bu tasarım için yaptığı hesaptır. Sayfa yeni bir sayı hesaplamaz.

## Ne zaman kullanılır

- Hangi parçanın pervaneyi durdurabileceğini ya da koparabileceğini görmek için kullan.
- Bir kontrolün neden önemli olduğunu anlamak için kullan.
- İki düzeni karşılaştırırken gücün hangi parçalardan geçtiğini görmek için kullan.

> Not: Bu uygulama ön tasarım içindir. Bu sayfa bir sertifikasyon belgesi değildir.

## Girdiler

Bu sayfada bir değer girmezsin. Sayfa ekrandaki tasarımı ve {{tool design.audit}} sayfasının sonuçlarını kullanır.

## Adım adım

1. Tasarımı hesapla ve bu sayfayı aç.
2. En üstteki yanıtı oku. Tek bir arızanın tehlikeli olabileceği parçaları yazar.
3. {{ui failure_head_single}} tablosunda bir satıra bas. O parçanın arızaları aşağıda açılır.
4. {{ui failure_head_tree}} başlığının altındaki resme bak. Gücün geçtiği parçalar sırayla numaralıdır.
5. {{ui failure_head_table}} başlığının altında bir parça seç ve satırlarını oku.
6. Son sütunda bir hesabın adına bas. O hesabın sayfası açılır.

Tasarım raporu, Excel dosyası ve üretim paketi de bu analizi içerir.

{{shot design_failure_page}}

## Sonucu okumak

| Yazı | Anlamı |
| --- | --- |
| {{ui failure_cell_alone}} | Bu parçada tek bir arıza bu sonuca yol açabilir. |
| {{ui failure_cell_second}} | Bu sonuç için başka bir şeyin de bozulması gerekir. |
| {{ui failure_state_none}} | Uygulama bunu hesaplamaz. Nedeni yanında yazar. |
| {{ui failure_state_waiting}} | Tam kontrol henüz çalışmamıştır. |

**Sınıflar.** Motor kuralları her sonucu hafif, önemli ya da tehlikeli diye ayırır. Sınıf motor içindir. Uçak için sonuç daha ağır olabilir.

**Kritik parça.** Arızası tek başına tehlikeli bir sonuca yol açabilen parçadır. Böyle bir parçanın malzemesi, üretimi ve muayenesi planla sabitlenir. Ömrü de sınırlanır.

**Resimdeki işaretler.** Kırmızı çizgili parça tek başına yeter. Mavi çizgili parça yükü benzerleriyle paylaşır. Yeşil çizgili parçayı başka bir parça korur. Aynı bilgi her kutuda yazıyla da durur.

## Örnek

Bir planet kademesinde yükü birkaç planet paylaşır. Birinin rulmanı dağılırsa diğerleri yükü taşıyabilir. Ama kopan parçalar dişlerin arasına girerse kademe kilitlenir. Bu yüzden planet rulmanı iki yerde görünür: gücün yolunda ve kilitlenme sütununda.

Pervane mili böyle değildir. Onun bir benzeri yoktur, bu yüzden kırılırsa pervane kopar.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| Son sütunda {{ui failure_state_waiting}} yazıyor | Kontrol çalışmamıştır. | {{tool design.audit}} sayfasında {{ui auditpage_run_fast}} düğmesine bas. |
| Gövdenin yanında sayı yok | Gövdeyi yalnız ayrıntılı kontrol hesaplar. | {{tool design.audit}} sayfasında {{ui auditpage_run_final}} düğmesine bas. |
| Bir hesap kırmızı | Bu tasarım o koşulu sağlamaz. | Hesabın adına bas ve çaresini oku. |

- Uygulama bir arıza olasılığı hesaplamaz. Sayılı emniyet analizi sertifikasyonun işidir.
- Çatlağın dişte ya da jantta ne kadar hızlı ilerlediği hesaplanmaz.
- Aksesuar dişli kutusunun, motorun ve pervanenin kendi arızaları bu sayfada yoktur.
