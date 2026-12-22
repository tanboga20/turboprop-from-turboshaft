# Bilinen sınırlar

Bir hesabın neyi görmediğini bilmek, sonucu kadar önemlidir. Bu bölüm tasarım hesabının bütün sınırlarını tek yerde toplar. Hesap araçlarının sınırları kendi bölümlerindeki kapsam tablolarındadır.

## Kapsam tablosu

Aynı tablo {{tool design.result}} sayfasında da bulunur:

{{coverage design}}

## Dişlilerde

- **Yük katsayıları sabittir.** $K_{v}$, $K_{H\beta}$ ve $K_{H\alpha}$ dişlinin devrinden ve milin esnemesinden hesaplanmaz, kabul edilir. Bu değerler özenle taşlanmış, diş ucu ve diş doğrultusu düzeltilmiş dişliler için geçerlidir. Daha kaba bir dişlide gerilme hesaplanandan büyük olur.
- **Profil kaydırma yoktur.** Gerçek kutularda dişler çoğu zaman kaydırılarak güçlendirilir. {{tool calc.gearpair}} aracı bunu hesaplar.
- **Yenme, mikro çukurlaşma ve yanak kırılması hesaplanmaz.** Yenme, yağ filminin yırtılıp yanakların birbirine kaynamasıdır ve yüksek çevre hızında belirleyici olabilir.
- **Helisel kademenin diş dibi emniyeti yaklaşık yüzde 10 düşük çıkar.** Helis katsayısı $Y_{\beta}$ ISO 6336-3:2019'un biçimiyle, geri kalanı DIN 3990-3'ün C yöntemiyle hesaplanır; ikisi tam örtüşmez. Hata güvenli yandadır.
- **Kısa süreli torkta aşırı yük iki kez sayılır.** Statik kontrol, artırılmış torkun üstüne $K_{A}$ ve $Z_{LvR}$ katsayılarını da uygular. Hata güvenli yandadır.
- **Statik diş dibi kontrolü biraz iyimserdir.** Kullanılan statik ömür katsayısı en çok 1.000 çevrim için geçerlidir; hızlı bir kademede 20 saniyelik bir olay bundan çok çevrim yapar.
- **Çemberin jantı hesaplanmaz.** Çember, dişlerinin altı dolu bir parça sayılır ($Y_{B}$ = 1). İnce jantlı bir çember daha çok esner ve gerilmesi artar.

## Millerde

- **Çaplar rijitliğe göre seçilmez.** Yalnız dayanım aranır. Sehim, uyarı olarak yazılır.
- **Eksenel kuvvetin gerilmesine çentik katsayısı uygulanmaz.** Bu, itki taşıyan çentikli bir kesitte sonucu biraz güvensiz yana kaydırır. T700 çalışmasının pervane milinde ortalama gerilmedeki etkisi yaklaşık yüzde 0,4'tür.
- **Kesitler tek tek denetlenmez.** Omuzlar, kama yuvaları ve sıkı geçmeler için aynı çentik katsayısı kullanılır.
- **Burulma titreşimi hesaplanmaz.** Yalnız eğilme kritik hızı vardır ve o da rijit yatak kabulüyledir.

## Rulmanlarda

- **Rulman seçilmez.** Ana rulmanlar için yalnız gereken yük sayıları verilir. O delik çapında böyle bir rulman bulunmayabilir; uygulama bunu kataloğuyla karşılaştırıp uyarır.
- **En küçük yük denetlenmez.** Çok hafif yüklenen, hızlı bir makaralı rulmanda makaralar dönmek yerine kayar ve yüzeyi bozar. Bunun denetimi için her rulmanın üreticisinden bir katsayı gerekir ve uygulamanın kataloğunda bu değer yoktur.
- **Ömür tek rulmanındır.** Bir kademedeki planet rulmanlarının hepsinin birden dayanma süresi, birininkinden kısadır.
- **Kaymalı yatakta kalkış ve duruş hesaplanmaz.**

## Kütlede

- **Model gerçek kutularla ayarlanmamıştır:** {{ref method_mass}}.

## Aramada

- **Yalnız beş mimari vardır.** Yıldız kademesi (taşıyıcısı sabit), konik dişli ya da diferansiyel düzen aranmaz.
- **M3'te en küçük eksen kaçıklığı** verildiğinde yalnız ikinci kademe büyütülür. Ancak daha büyük bir birinci kademeyle ulaşılabilecek bir kaçıklık aranmaz; uygulama bu durumda tasarım vermeyebilir.
- **Tek bir amaç vardır:** en düşük kütle. Maliyet, gürültü ve bakım seçime girmez.

<!-- Yeri: motora göre alınan yük, görev ve yerleşim değerleri (başlık: Motora göre alınan değerler). -->

## Ön tasarımdan sonra

Uygulamanın verdiği tasarımı bir kutuya dönüştürmek için en az şunlar gerekir:

1. Dişlilerin profil kaydırması ve diş düzeltmeleriyle ayrıntılı hesabı.
2. Gövdenin, taşıyıcının ve millerin rijitliği; sonlu eleman hesapları.
3. Yağlama, soğutma ve yağsız kalma durumu.
4. Burulma titreşimi ve pervaneyle birlikte dinamik davranış.
5. Rulmanların üreticisiyle seçilmesi.
6. Parça ve kutu deneyleri, sertifikasyon.
