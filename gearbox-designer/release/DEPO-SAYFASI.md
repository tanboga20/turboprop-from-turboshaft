# GitHub sayfası ve yayın sırası

Bu dosya senin içindir, yayımlanan dosyalara girmez. Uygulama yeni bir depoya konur. Bu deponun geçmişi temizdir, senin tek bir commit'inle başlar. Yeni depo önce gizlidir ve onu yalnız sen açabilirsin. Herkese açık olup olmayacağına sen karar verirsin. Şu an adımların hiçbiri yapılmadı.

## Bugün: yeni depo gizli açılır

1. **Dosya ağacını hazırla.** Boş bir klasör ver:

   `bash release/publish_tree.sh <boş klasör> <yasak sözcük listesi>`

   Betik son commit'teki dosyaları kopyalar ve her dosyayı açıp denetler. Yasak sözcükleri, kişisel klasörleri, e-posta adreslerini, eski deponun adresini ve MATLAB lisans numaranı arar. Bir şey bulursa listeler ve durur. Bulmazsa tek bir commit yapar, hiçbir şey göndermez. Bu yaklaşık iki dakika sürer.
2. **Klasöre bak.** `README.md` dosyasını aç, resimleri ve bağlantıları dene. `git log` tek bir commit göstermeli, yazarı sen olmalısın.
3. **Yeni depoyu aç.** GitHub'da **New repository** düğmesine bas. Ad `turboprop-gearbox-designer`, görünürlük **Private**. README, .gitignore ve lisans ekleme, depo boş kalmalı. Yoksa ilk gönderme reddedilir.
4. **Gönder.** `git -C <klasör> push -u origin main`

   **Actions** sayfasında `tests` atlanmış görünür. Bu doğrudur: iş, gizli bir depoda çalışmaz.
5. **Sayfanın yazılarını gir.** Deponun sayfasında **About** yanındaki dişliye bas. Aşağıdaki açıklamayı ve konuları yapıştır.
6. **Sürümü yayımla.** **Releases** → **Draft a new release** yolunu izle. Etiket `v1.0.0`, dosyaları `make_release` hazırlar. Depo gizliyken sürümü de yalnız sen görürsün. Metni şu komut yazar:

   `bash release/release_notes.sh <dosyaların klasörü> > notlar.md`

   Betik `release/SURUM-NOTU.md` metnini alır, sonuna her dosyanın boyutunu ve SHA-256 değerini ekler.
7. **Eski depoyu en son gizle.** Önce oradaki bütün test çalışmaları bitmiş ve sonuçları indirilmiş olmalı. Sonra eski depoda **Settings** → **General** → **Danger Zone** → **Change visibility** yolunu izle ve **Private** seç.

## Cumartesi: son teslim ve kararın

1. **Testler için geçici bir depo aç.** Gizli bir depoda GitHub MATLAB'i ücretsiz çalıştırmaz. Bu yüzden küçük, herkese açık bir depo gerekir. Ona yalnız dosyaların o günkü hâli konur, geçmiş konmaz. Testler bitince bu depo silinir.
2. **İkinci teslimi yap.** Yeni dosyalar yeni depoya gönderilir ve sürümü yayımlanır.
3. **Eski deponun tam yedeğini al ve dene.** Yedek ayrı bir klasöre açılır, dal ve commit sayıları eski depoyla karşılaştırılır.
4. **Eski depoyu sil.** Bu adım yalnız senin açık sözünle yapılır. Yol: **Settings** → **General** → **Danger Zone** → **Delete this repository**.
5. **Yeni depo herkese açılsın mı?** Kararı sen verirsin, acelesi yoktur. Hayır dersen burada bitti.

Evet dersen sırayla:

1. **Settings** → **General** → **Danger Zone** → **Change visibility** → **Public**.
2. **Private vulnerability reporting** özelliğini aç. Yeri **Settings** → **Advanced Security**. `SECURITY.md` bu özelliği anlatır ve GitHub onu yalnız herkese açık depolarda verir.
3. **Settings** → **General** → **Social preview** → **Edit** → **Upload an image**. Dosya `docs/images/social.png`. Bağlantı paylaşılınca bu resim görünür.
4. **Actions** → **tests** → **Run workflow** ile ilk çalışmayı başlat. On altı bilgisayar testleri aynı anda çalıştırır.
5. Hepsi yeşil olunca test rozetini koy. `README.md` dosyasında sürüm rozetinin altına şu satır girer:

   ```html
     <a href="https://github.com/tanboga20/turboprop-gearbox-designer/actions/workflows/tests.yml"><img src="https://github.com/tanboga20/turboprop-gearbox-designer/actions/workflows/tests.yml/badge.svg" alt="State of the tests" height="20"></a>
   ```

   `README.tr.md` dosyasında aynı satırın `alt` metni `Testlerin durumu` olur.

## Eski depo gizlenince ve silinince ne değişir?

- Gizleyince eski deponun yıldızları silinir, eski adrese giden bağlantılar başkalarına açılmaz.
- Başkalarının aldığı kopyalar (fork) herkese açık kalır. Varsa sayısı eski deponun sayfasında yazar. Gizlemeden önce buna bak.
- Eski depoda silinmiş dosyalar için yazdığın GitHub destek isteği, depo durdukça gereklidir. Gizlemek, GitHub'ın sakladığı eski commit'leri silmez.
- Silinen bir depoyu GitHub bazı durumlarda 90 gün içinde geri getirebilir. Yine de yedeği denemeden silme.

## Açıklama

GitHub bu alanda tek satır gösterir. İki dil birlikte:

> Free MATLAB app for the preliminary design of turboprop reduction gearboxes, in Turkish and English · Turboprop dişli kutusu ön tasarımı için ücretsiz MATLAB uygulaması

Yalnız Türkçe:

> Turboprop motorların dişli kutusu için ücretsiz ön tasarım uygulaması. MATLAB ile yazıldı, Türkçe ve İngilizce çalışır.

Yalnız İngilizce:

> Free app for the preliminary design of turboprop reduction gearboxes. Written in MATLAB, works in Turkish and English.

**Website** alanına yayın sayfasını yaz: `https://github.com/tanboga20/turboprop-gearbox-designer/releases`

## Konular

`matlab` `matlab-app` `gearbox` `gearbox-design` `gears` `planetary-gear` `turboprop` `aerospace` `aircraft-engine` `mechanical-engineering` `mechanical-design` `iso-6336` `bearings` `preliminary-design`

## Yeni deponun adresi

- Uygulamanın adresi kodda tek yerdedir: `+gbd/homepage.m`. **Hakkında** penceresi onu gösterir.
- `README.md`, `README.tr.md`, `CONTRIBUTING.md`, `CITATION.cff`, `release/OKU.txt`, `release/README.txt` ve `release/SURUM-NOTU.md` aynı adresi taşır. `AboutTest` bunu denetler.
- README'nin başındaki rozetler `docs/images/badge_*.svg` dosyalarıdır. Sürüm rozetindeki sayıyı `update_readme.m` yazar.
- Bir hata, fikir ya da soru için formlar `.github/ISSUE_TEMPLATE` klasöründedir. **New issue** düğmesi onları açar.
