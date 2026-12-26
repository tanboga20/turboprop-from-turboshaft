[Türkçe](#türkçe) · [English](#english)

## Türkçe

GearboxDesigner, turboprop motorların dişli kutusu için ön tasarım yapan ücretsiz bir programdır. Motorun ve pervanenin verilerini girersin. Program dişli kutusunu boyutlandırır, hesabı adım adım gösterir, çizimleri ve raporları hazırlar. Bu, ilk tam sürümdür. Yenilikler [CHANGELOG.md](https://github.com/tanboga20/turboprop-gearbox-designer/blob/main/CHANGELOG.md) dosyasındadır.

### Hangi dosyayı indirmelisin?

Windows 10 ya da Windows 11 (64 bit) gerekir.

| Dosya | Kimin için? |
| --- | --- |
| `GearboxDesigner-…-Kurulum.exe` | Bilgisayarında MATLAB olmayanlar için. Emin değilsen bunu seç. |
| `GearboxDesigner-…-exe.zip` | Bilgisayarında MATLAB R2023b ya da MATLAB Runtime R2023b olanlar için. |
| `GearboxDesigner-….mltbx` | Uygulamayı MATLAB R2023b içinde kullanacaklar için. |
| `Kullanim_Kilavuzu-….pdf` | Türkçe kullanım kılavuzu. |
| `User_Manual-….pdf` | İngilizce kullanım kılavuzu. |
| `SHA256SUMS.txt` | İndirdiğin dosyanın değişmediğini kontrol etmek isteyenler için. |

### Nasıl kurulur?

1. `GearboxDesigner-…-Kurulum.exe` dosyasını indir ve çift tıkla. İnternet bağlantın açık olsun.
2. Windows yönetici izni isterse onayla. Kurulum pencereleri İngilizcedir, **Next** ile ilerle.
3. Kurulum bitince GearboxDesigner'ı aç. Yanında siyah bir komut penceresi açılır, onu kapatma.
4. İlk tasarımın için kılavuzun **İlk tasarımın** bölümünü izle.

Kurulum, MathWorks'ün ücretsiz **MATLAB Runtime R2023b** paketini de kurar. Bu paket MATLAB ile yazılmış programları çalıştırır. Yaklaşık 1,3 GB indirilir ve diskte 3,1 GB yer gerekir. Paketi kendin de kurabilirsin: [MathWorks sayfasından](https://www.mathworks.com/products/compiler/matlab-runtime.html) R2023b sürümünü seç. O dosya yaklaşık 4,6 GB'tır.

### Windows uyarırsa

Program imzalı değildir, bu yüzden Windows onu kimin yazdığını bilemez. İlk açılışta mavi bir pencere çıkabilir. Dosyayı bu sayfadan indirdiysen **Ek bilgi** yazısına, sonra **Yine de çalıştır** düğmesine bas.

Windows 11'de **Akıllı Uygulama Denetimi** açıksa bu düğme çıkmayabilir. Program böyle bir bilgisayarda henüz denenmedi.

### Bilmen gerekenler

- Sonuç bir ön tasarımdır. Uçacak bir parça için ayrıntılı hesap, deney ve yetkili kurumun onayı gerekir.
- Hesaplanan kütle hiçbir gerçek dişli kutusuyla doğrulanmadı.
- Bazı kontroller "Değerlendirilemedi" olarak kalır. Bunlar geçilmiş sayılmaz.

### Bir hata bulursan

Programda **Hakkında** penceresini aç ve **Hata raporu oluştur** düğmesine bas. [Yeni bir hata kaydı aç](https://github.com/tanboga20/turboprop-gearbox-designer/issues), ne yaptığını yaz ve yazılan ZIP dosyasını ekle. Bilgisayardaki kullanıcı adın bu dosyada gizlenir.

## English

GearboxDesigner is a free program for the preliminary design of turboprop gearboxes. You enter the data of the engine and the propeller. The program sizes the gearbox, shows the calculation step by step and prepares the drawings and the reports. This is the first complete version. What is new is in [CHANGELOG.md](https://github.com/tanboga20/turboprop-gearbox-designer/blob/main/CHANGELOG.md).

### Which file do you need?

You need Windows 10 or Windows 11 (64 bit).

| File | Who is it for? |
| --- | --- |
| `GearboxDesigner-…-Kurulum.exe` | For computers without MATLAB. If you are not sure, choose this one. |
| `GearboxDesigner-…-exe.zip` | For computers with MATLAB R2023b or the MATLAB Runtime R2023b. |
| `GearboxDesigner-….mltbx` | For those who use the app inside MATLAB R2023b. |
| `Kullanim_Kilavuzu-….pdf` | The user manual in Turkish. |
| `User_Manual-….pdf` | The user manual in English. |
| `SHA256SUMS.txt` | For those who want to check that a file was not changed. |

### How do you install it?

1. Download `GearboxDesigner-…-Kurulum.exe` and double-click it. Keep your internet connection on.
2. If Windows asks for administrator rights, agree. Go through the pages of the installer with **Next**.
3. When it has ended, open GearboxDesigner. A black command window opens beside it. Do not close it.
4. For your first design, follow the chapter **Your first design** of the manual.

The installer also installs the free **MATLAB Runtime R2023b** of MathWorks. This package runs programs written with MATLAB. About 1.3 GB is downloaded, and 3.1 GB of disk space is needed. You can also install it yourself: choose R2023b on the [MathWorks page](https://www.mathworks.com/products/compiler/matlab-runtime.html). That file is about 4.6 GB.

### If Windows warns you

The program is not signed, so Windows cannot know who wrote it. A blue window can appear at the first start. If you downloaded the file from this page, click **More info**, then **Run anyway**.

If **Smart App Control** is on in Windows 11, this button may not appear. The program has not been tried on such a computer yet.

### What you should know

- The result is a preliminary design. A part that will fly needs a detailed calculation, tests and the approval of the authority.
- The calculated mass has not been validated with any real gearbox.
- Some checks stay "Not evaluated". They do not count as passed.

### If you find a fault

Open the **About** window of the program and press **Create an error report**. [Open a new issue](https://github.com/tanboga20/turboprop-gearbox-designer/issues), write what you did and attach the ZIP file it wrote. Your user name on the computer is hidden in it.
