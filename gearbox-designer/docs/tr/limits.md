[Belgeler](../README.md) · [English](../en/limits.md) · **Türkçe**

# Uygulamanın sınırları

- **Bir ön tasarımdır, üretim onayı değildir.** Uygulama sertifikalı değildir. Uçacak bir parça için ayrıntılı hesap, deney ve yetkili kurumun onayı gerekir.
- **Her koşulu hesaplayamaz.** Tam denetimdeki koşulların <!-- sayi:conditions_open -->17<!-- /sayi --> tanesi için bir hesabı yoktur. Pal kopması, kuş çarpması, yangın ve yıldırım bunlardandır. Sayfa her birinin nedenini yazar.
- **Bazı kontroller kesin yanıt vermez.** Yöntem karar vermeye yetmiyorsa uygulama sonucun kesin olmadığını yazar. Bir veri eksikse "Değerlendirilemedi" yazar. İkisi de geçilmiş sayılmaz.
- **Gövdenin ne kadar titreyeceğini hesaplamaz.** Gövdenin doğal frekansı dişlilerin ya da pervanenin bir frekansına yakınsa titreşim sorusu açık kalır.
- **T56'nın mil yerleşimini aynen kurmaz.** Gerçek kutunun uzun bir burnu yoktur. Uygulama pervane milinin iki yatağını böyle bir buruna koyar. Hesaplanan kütlenin büyük çıkmasının bir nedeni budur.
- **Yalnız beş düzeni arar.** Konik dişli, diferansiyel düzen ve taşıyıcısı sabit planet kademesi yoktur.
- **Arama sade bir dişli yöntemi kullanır.** Yük katsayıları varsayımdır ve profil kaydırma yoktur. Ayrıntılı hesap **Dişli çifti** ve **Planet kademesi** sayfalarındadır.
- **Mil, rulman ve bağlantılar için FEA yapmaz.** Bunlar formüllerle hesaplanır.
- **Rulman gömleğini dönmeye karşı kilitlemez.** Gömleği gövdede yalnız sıkı geçmesi tutar. Kaynaklar bir de kilit ister, örneğin bir pim (AMCP 706-201, s. 7-3 ve MIL-T-5955C, 3.4.4). Bu kilidi sen eklemelisin. Pim, sıkı geçmenin yerini tutmaz. AMCP 706-201 gömleğin en sıcak halde de sıkı kalmasını ister.
- **Sıcakta gevşeyen dış bileziği ve rulmanın içindeki boşluğu diş kontrolünde saymaz.** Gövde ısınınca rulmanın dış bileziği gömleğinde gevşer. Büyük ve sıcak yuvalarda bu boşluk 0,1 mm'yi geçer. Bir pim bileziğin dönmesini önler, ama boşluk kalır. Bilezik kuvvetin yönünde yuvasına yaslanır. İki yuva farklı kayınca mil eğilir ve yük dişin bir ucunda toplanır. Bunu kütüphanedeki altı motorun tasarımında ayrıca hesapladık. Yuvalar en gevşek olduğunda yük dağılım katsayısı K_Hβ altısında da artar, en kötüsünde 2,6 katına çıkar (PT6). O durumda altı tasarımın hiçbirinde dişler istenen emniyeti tutmaz. T56'da eksik %2'dir, diğerlerinde %19 ile %47 arasındadır. Dış bilezik P6 sınıfı bir yuvaya sıkı geçerse bu artış %4'ün altında kalır. Ama bu tek başına yetmez. Rulmanın içinde kalan boşluk da mili aynı yolla eğer. Bilezikler sıkı olsa bile, ortalama bir iç boşlukla dişlerin emniyeti %9 ile %44 arasında eksik kalır. Çözüm ikisini birlikte azaltmaktır (Dudley's Handbook, 4. baskı, s. 592).
- **Eksik motor verisi tahminle dolar.** Yayımlanmamış değerlerin yanında "varsayım" ya da "tahmin" yazar. Daha iyi bir değer biliyorsan onu gir.

## Hangi iş neyi gerektirir?

| İş | Hazır program (.exe) | MATLAB ile |
| --- | --- | --- |
| Tasarım, bütün hesap sayfaları, resim önizlemesi, üretim, raporlar | Ek ürün gerekmez | Ek ürün gerekmez |
| Diş dibi, planet taşıyıcı ve gövde için FEA | Ek ürün gerekmez | Partial Differential Equation Toolbox |
| Burulma titreşiminde ikinci yöntem | Ek ürün gerekmez | Simulink, Simscape ve Simscape Driveline |
| Raporun PDF dosyası | Microsoft Edge | Microsoft Edge |
| Parçaların, montajın ve paftaların CATIA dosyaları | CATIA V5 | CATIA V5 |

DXF dosyası için CATIA gerekmez. Uygulama CATIA V5 R19 ile denendi. ANSYS için yazılan malzeme dosyası ve betik ANSYS 2023 R1 ile, yalnız M601E'nin dişli kutusunda denendi. Bütün parçalar doğru malzemeyi aldı.
