# Kurmak ve açmak

Uygulamayı iki yolla çalıştırabilirsin. Hazır program MATLAB istemez. Kaynak kodu ise MATLAB R2023b içinde çalışır. Hesaplar ikisinde de aynıdır.

Windows 10 ya da Windows 11 (64 bit) gerekir. Bu kılavuz uygulamanın {{value app.version}} sürümünü anlatır.

## Hangi dosya sana uygun?

| Bilgisayarında ne var? | İndireceğin dosya | MATLAB lisansı |
| --- | --- | --- |
| MATLAB yok | `GearboxDesigner-…-Kurulum.exe` | Gerekmez |
| MATLAB yok, ama MATLAB Runtime R2023b kurulu | `GearboxDesigner-…-exe.zip` | Gerekmez |
| MATLAB R2023b | `GearboxDesigner-….mltbx` | Gerekir |

Dosya adındaki üç noktanın yerinde sürüm numarası yazar.

## Hazır program

Hazır program, MathWorks şirketinin ücretsiz **MATLAB Runtime** paketiyle çalışır. Bu paket, MATLAB ile yazılmış programları MATLAB olmadan çalıştırır. Lisans gerekmez. Sürümü R2023b olmalıdır, başka bir sürüm işe yaramaz.

### Kurulum dosyasıyla

1. İndirdiğin dosyanın bozulmadığını kontrol et. Yolu aşağıda, “Windows uyarırsa” başlığında.
2. `GearboxDesigner-…-Kurulum.exe` dosyasına çift tıkla. İnternet bağlantın açık olsun. Kurulum, Runtime paketini MathWorks sunucusundan indirir.
3. Penceredeki adımları izle. Uygulamanın lisansını ve Runtime lisansını okuyup onayla.
4. Kurulum bitince uygulamayı kısayoluyla aç. Kısayol yoksa `GearboxDesigner.exe` dosyası kurulum için seçtiğin klasörün içindedir.

### ZIP dosyasıyla

1. ZIP dosyasının içindekileri bir klasöre çıkar. Programı ZIP dosyasının içinden çalıştırma.
2. Runtime kurulu değilse onu [MathWorks sayfasından](https://www.mathworks.com/products/compiler/matlab-runtime.html) indirip kur. Listeden R2023b satırını seç.
3. `GearboxDesigner.exe` dosyasına çift tıkla.

### İlk açılış

İlk açılış, sonrakilerden uzun sürer. Uygulamanın yanında siyah bir komut penceresi de açılır. Onu kapatma, çünkü uygulama da onunla kapanır.

Kılavuzun iki dildeki PDF dosyaları programla aynı klasördedir.

## MATLAB ile

1. MATLAB R2023b’yi aç.
2. İndirdiğin `.mltbx` dosyasına çift tıkla ve kurulumu onayla.
3. MATLAB penceresinin **Apps** sekmesinde GearboxDesigner simgesine tıkla.

Kaynak kodunu klasör olarak indirdiysen kurulum gerekmez. MATLAB’de o klasörü aç, sonra komut satırına şunu yaz:

`GearboxDesigner`

## Ek ürünler ne kazandırır?

Uygulamanın temel hesapları hiçbir ek ürün istemez. Aşağıdaki programlar birkaç sayfaya yeni bir iş ekler.

| Ek ürün | Ne ekler? | Yoksa ne olur? |
| --- | --- | --- |
| Partial Differential Equation Toolbox | {{tool advanced.toothfea}} ve {{tool advanced.carrierfea}} sayfalarında sonlu eleman analizi (FEA). FEA, parçayı küçük elemanlara bölüp gerilmeyi noktadan noktaya bulur. Planet taşıyıcının plakaları da onunla boyutlandırılır ({{tool cad.mounts}} ve ayrıntılı kontrol). {{tool advanced.housingfea}} sayfası bu ürünü istemez. | Sayfalar açılır ve basit yöntemin sonucunu verir. FEA kontrolleri {{ui page_state_not_evaluated}} durumunda kalır. Bir mesaj eksik ürünün adını söyler. |
| Simulink, Simscape ve Simscape Driveline | {{tool advanced.torsion}} sayfasında ikinci bir yöntem. | Sayfa kendi yöntemiyle hesaplar. |
| CATIA V5 | {{ui group_cad}} sayfalarında gerçek parçalar ve montaj. | Uygulama parçaları kuran betikleri yazar. Onları CATIA olan başka bir bilgisayarda çalıştırabilirsin. |
| Microsoft Edge | Raporların PDF dosyası. | Rapor HTML olarak yazılır. Onu bir tarayıcıda açıp PDF olarak yazdırabilirsin. |

Hazır programda ilk iki satırdaki ürünler için lisans gerekmez. Gereken parçalar programın ve Runtime paketinin içindedir.

## Windows uyarırsa

Windows ilk açılışta mavi bir pencere gösterebilir ve bilgisayarını koruduğunu söyler. Neden: Programın dosyaları dijital imza taşımaz, bu yüzden Windows onları kimin yazdığını bilemez.

Uyarıyı geçmeden önce dosyanın doğru dosya olduğunu kontrol et:

1. Windows arama kutusuna `cmd` yaz ve Komut İstemi’ni aç.
2. `certutil -hashfile` yaz, bir boşluk bırak ve dosyayı pencereye sürükle. Sonra bir boşluk bırakıp `SHA256` yaz ve Enter tuşuna bas.
3. Çıkan uzun sayıyı, indirme sayfasındaki `SHA256SUMS.txt` dosyasında aynı adın yanındaki sayıyla karşılaştır.

- Sayılar aynıysa dosya sağlamdır. Mavi pencerede önce **Ek bilgi** yazısına, sonra **Yine de çalıştır** düğmesine bas.
- Sayılar farklıysa dosya bozulmuş ya da değiştirilmiştir. Onu çalıştırma. Sil ve yeniden indir.

## Program açılmazsa

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| `Could not find version 23.2 of the MATLAB Runtime` | Runtime kurulu değildir ya da Windows onun klasörünü bulamaz. | Runtime R2023b kurulu değilse kur. Kuruluysa programı aynı klasördeki `GearboxDesigner-Baslat.cmd` dosyasıyla aç. O dosya Runtime klasörünü kendisi bulur. |
| Siyah pencere açılır ama uygulama görünmez | İlk açılış uzun sürer. | Birkaç dakika bekle. |
| Program yine açılmaz | Nedeni pencereden anlaşılmaz. | Komut İstemi’nde programın klasörüne geç ve `GearboxDesigner.exe --selftest sonuc.json` yaz. Program pencere açmadan bir örnek hesaplar. `sonuc.json` dosyası `"ok":true` ile başlıyorsa program çalışıyordur. Yoksa dosyada hangi adımın durduğu yazar. |

## Kaldırmak

- **Kurulum dosyasıyla kurduysan:** Windows ayarlarında **Uygulamalar**, sonra **Yüklü uygulamalar** sayfasını aç. GearboxDesigner satırından kaldır.
- **ZIP dosyasını açtıysan:** Klasörü sil.
- **MATLAB içine kurduysan:** MATLAB penceresinde **Add-Ons**, sonra **Manage Add-Ons** listesini aç. GearboxDesigner satırından kaldır.

MATLAB Runtime listede ayrı bir satırdır. Başka bir programın ona ihtiyacı yoksa onu da kaldır.

Ayarların ve geçmişteki hesapların `%LOCALAPPDATA%\GearboxDesigner` klasöründe kalır. Uygulamayı yeniden kurarsan onları orada bulur. Onları istemiyorsan klasörü sil. Kendi kaydettiğin proje dosyaları ve raporlar silinmez.
