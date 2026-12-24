[Belgeler](../README.md) · [English](../en/development.md) · **Türkçe**

# Kodla çalışmak

Windows'ta MATLAB R2023b gerekir. Onu deponun klasöründe aç ve `GearboxDesigner` yaz. Uygulamanın çekirdeği ek ürün istemez.

## Klasörler

| Klasör | İçinde ne var? |
| --- | --- |
| `+gbd/+arch`, `sizing` | Beş dişli düzeni ve en hafif tasarımın araması |
| `+gbd/+calc`, `+gbd/+std` | Hesap sayfaları ve standartların yöntemleri |
| `+gbd/+fea`, `+gbd/+therm` | Sonlu elemanlar ve ısı |
| `+gbd/+cad`, `+gbd/+sketch`, `cad_templates` | Parçalar, montaj ve teknik resimler, CATIA betikleri |
| `+gbd/+prod`, `+gbd/+maint` | Üretim ve bakım |
| `+gbd/+report` | HTML, PDF, Excel ve MATLAB betiği |
| `+gbd/+tools`, `+gbd/+ui` | Pencerenin sayfaları ve metinleri |
| `data` | Motorlar, pervaneler, malzemeler, sınırlar ve bütün metinler (`data/strings`) |
| `manual` | Kullanım kılavuzunun kaynağı. Biçimini [kendi README dosyası](../../manual/README.md) anlatır. |
| `tests` | Uygulamanın her bölümü için bir test sınıfı |
| `release` | İndirmenin metinleri ve simgesi |

## Testler

`runtests('tests')` komutu <!-- sayi:tests -->4.624<!-- /sayi --> testi çalıştırır. Bütün testler uzun sürer, bu yüzden önce değiştirdiğin bölümün testini çalıştır. Örnek: `runtests('tests/BearingCalcTest.m')`.

Depo herkese açıkken GitHub her pull request için ve `main` dalındaki her değişiklikten sonra bütün testleri çalıştırır. Gizli bir depoda MATLAB ücretsiz değildir, bu yüzden orada testler çalışmaz.

## Betikler

| Dosya | Ne yapar? |
| --- | --- |
| `make_manual.m` | Kullanım kılavuzunu iki dilde kurar. |
| `make_screenshots.m` | Ön sayfanın ve bu belgelerin resimlerini uygulamadan alır. |
| `update_readme.m` | Ön sayfanın ve bu belgelerin sayılarını uygulamanın kendi verisinden yazar. |
| `make_validation.m` | Uygulamayı yayımlanmış dişli kutularıyla yeniden karşılaştırır ve sonucu kaydeder. |
| `make_fea_results.m` | Uygulamayla gelen FEA sonuçlarını yeniden hesaplar. |
| `make_results.m` | Uygulamayla gelen hazır tasarımları yeniden hesaplar. |
| `make_film_table.m` | Kaymalı yatağın yağ filmi tablosunu yeniden hesaplar. |
| `make_simscape_models.m` | Burulma titreşiminin Simscape modellerini kurar. |
| `build_exe.m` | MATLAB istemeyen Windows programını derler. |
| `make_release.m` | İndirilecek dosyaları hazırlar. |
