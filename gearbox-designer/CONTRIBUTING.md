# Contributing

[English](#english) · [Türkçe](#türkçe)

## English

You can help without writing code. A clear report of a fault, or a published value of a real gearbox, is worth as much as a change in the code.

### Report a fault

1. Open the **About** window of the app and press **Create an error report**. The app writes a ZIP file. Your user name on the computer is hidden in it.
2. Open [a new issue](https://github.com/tanboga20/turboprop-gearbox-designer/issues/new/choose) and choose **Report a fault**.
3. Write what you did, what you expected and what you saw. Attach the ZIP file.

Look into the ZIP file before you attach it. An issue is public, and your design data may be in it.

### Correct a number or a source

Name the value, the page of the app and the document with its page or table. The app takes a number only with a source that anyone can look up, or with the label "assumption". Do not attach pages of a standard or a book. Their document number and clause are enough.

### Change the code

1. For anything larger than a correction, open an issue first. This way nobody works for nothing.
2. Make a fork and a branch. Start from `main`.
3. Open MATLAB R2023b in the folder and type `GearboxDesigner`. The app needs no toolbox.
4. Run the test class of the part you changed, for example `runtests('tests/BearingCalcTest.m')`.
5. Open a pull request. GitHub runs every test by itself.

What a change needs:

- A test that fails without the change.
- Every new text in Turkish and in English. The texts are in `data/strings`. If you write only one of the two languages, say so in the pull request.
- Every new number with its source, or with the label "assumption".
- A line in [CHANGELOG.md](CHANGELOG.md) when a user will notice the change.

A result of an example engine may change. Say in the pull request which one, by how much and why.

[Working with the code](docs/en/development.md) describes the folders, the tests and the scripts.

### Licence

Your contribution comes under the [BSD 3-Clause licence](LICENSE) of the project.

## Türkçe

Kod yazmadan da yardım edebilirsin. Açık yazılmış bir hata kaydı ya da gerçek bir dişli kutusunun yayımlanmış bir değeri, kod kadar değerlidir.

### Hata bildir

1. Uygulamanın **Hakkında** penceresini aç ve **Hata raporu oluştur** düğmesine bas. Uygulama bir ZIP dosyası yazar. Bilgisayardaki kullanıcı adın bu dosyada gizlenir.
2. [Yeni bir kayıt](https://github.com/tanboga20/turboprop-gearbox-designer/issues/new/choose) aç ve **Hata bildir** seçeneğini seç.
3. Ne yaptığını, ne beklediğini ve ne gördüğünü yaz. ZIP dosyasını ekle.

ZIP dosyasını eklemeden önce içine bak. Kayıtlar herkese açıktır ve dosyada tasarım verilerin olabilir.

### Bir sayıyı ya da kaynağı düzelt

Değeri, uygulamadaki sayfayı ve belgeyi sayfa ya da tablo numarasıyla yaz. Uygulama bir sayıyı ancak herkesin bakabileceği bir kaynakla ya da "varsayım" etiketiyle alır. Bir standardın ya da kitabın sayfalarını ekleme. Belge numarası ve madde yeter.

### Kodu değiştir

1. Bir düzeltmeden büyük her iş için önce bir kayıt aç. Böylece kimse boşuna çalışmaz.
2. Depoyu çatalla (fork) ve bir dal aç. `main` dalından başla.
3. MATLAB R2023b'yi klasörde aç ve `GearboxDesigner` yaz. Uygulama ek ürün istemez.
4. Değiştirdiğin bölümün test sınıfını çalıştır. Örnek: `runtests('tests/BearingCalcTest.m')`.
5. Bir pull request aç. GitHub bütün testleri kendisi çalıştırır.

Bir değişiklikte şunlar olmalı:

- Değişiklik olmadan başarısız olan bir test.
- Her yeni metnin Türkçesi ve İngilizcesi. Metinler `data/strings` klasöründedir. Yalnız bir dilde yazdıysan bunu pull request'te söyle.
- Her yeni sayının kaynağı ya da "varsayım" etiketi.
- Kullanıcının fark edeceği bir değişiklik için [CHANGELOG.md](CHANGELOG.md) dosyasında bir satır.

Bir örnek motorun sonucu değişebilir. Hangisinin, ne kadar ve neden değiştiğini pull request'te yaz.

Klasörler, testler ve betikler [Kodla çalışmak](docs/tr/development.md) sayfasındadır.

### Lisans

Katkın projenin [BSD 3-Clause lisansıyla](LICENSE) yayımlanır.
