# Hesabın sınırları

Bir hesabın neyi görmediğini bilmek, sonucu kadar önemlidir. Bu bölüm tasarım hesabının bütün sınırlarını tek yerde toplar. Hesap sayfalarının sınırları kendi bölümlerindedir.

## Neler hesaba girer?

Aynı tablo {{tool design.result}} sayfasında da vardır:

{{coverage design}}

## Dişliler

- **Yük katsayıları sabittir.** Tasarım aranırken $K_{v}$, $K_{H\beta}$ ve $K_{H\alpha}$ hesaplanmaz. Uygulama onlar için varsayılan değerler alır. Bu değerler özenle taşlanmış ve diş düzeltmesi yapılmış dişliler içindir. Daha kaba bir dişlide gerilme hesaplanandan büyük olur.
- **Profil kaydırma yoktur.** Gerçek dişli kutularında dişler çoğu zaman kaydırılarak güçlendirilir. Bunu {{tool calc.gearpair}} sayfasında hesaplayabilirsin.
- **Yenme aramaya girmez.** Yenmede yağ filmi yırtılır ve diş yanakları birbirine kaynar. Yüksek çevre hızında en tehlikeli hasar bu olabilir. Seçilen tasarımı {{tool calc.film}} sayfasında kontrol et.
- **Mikro çukurlaşma ve diş yanağının içten kırılması da aramaya girmez.** Yanak kırılması yüzeyin altında başlar. Aynı sayfa seçilen tasarım için ikisini de hesaplar.
- **Helisel kademede diş dibi emniyet katsayısı yaklaşık yüzde 10 küçük çıkar.** $Y_{\beta}$ katsayısı ISO 6336-3:2019'a göre, geri kalanı DIN 3990-3'ün C yöntemine göre hesaplanır. İki yöntem tam uyuşmaz. Hata güvenli taraftadır.
- **Kısa süreli torkta aşırı yük iki kez sayılır.** Kontrol artırılmış torku kullanır ve üstüne $K_{A}$ ile $Z_{LvR}$ katsayılarını da uygular. Hata güvenli taraftadır.
- **Kısa süreli torkta diş dibi kontrolü biraz iyimserdir.** Kullanılan ömür katsayısı en çok 1.000 yük tekrarı için geçerlidir. Dakikada 20.000 devirle dönen bir dişli bu sayıya yaklaşık 3 saniyede ulaşır.
- **Yük katsayıları görevin her basamağında aynı kalır.** Gerçekte $K_{v}$ ve $K_{H\beta}$ tork azaldıkça büyür. Düşük torklu basamakların hasarı bu yüzden olduğundan küçük çıkar. Hasarın çoğunu en yüksek torklu basamak yapar.
- **Halkanın jantı hesaplanmaz.** Uygulama halkanın dişlerinin altını dolu sayar ($Y_{B}$ = 1). Jantı ince bir halka daha çok esner ve gerilmesi artar.

## Miller

- **Çaplar önce yalnız dayanıma göre seçilir.** Uygulama yalnız seçilen tasarımda çok eğilen mili sonradan kalınlaştırır. Bu yetmezse bir uyarı verir.
- **Eksenel kuvvetin gerilmesine çentik katsayısı uygulanmaz.** Pervanenin itkisini taşıyan çentikli bir kesitte sonuç bu yüzden biraz iyimserdir. T700 örneğinin pervane milinde bunun ortalama gerilmeye etkisi yaklaşık yüzde 0,4'tür.
- **Her kesitte aynı çentik katsayısı kullanılır.** Omuz, kama kanalı ve sıkı geçme ayrı ayrı hesaplanmaz. {{tool calc.shaft}} sayfasında başka bir katsayı deneyebilirsin.
- **Kritik devir yalnız eğilme titreşimi içindir.** Bu hesapta rulmanlar hiç esnemez. Burulma titreşimi aramaya girmez. Türbinin atalet momenti biliniyorsa uygulama ona seçilen tasarımda bakar ve gerekirse mili değiştirir. Ayrıntısını {{tool advanced.torsion}} sayfası gösterir.

## Rulmanlar

- **Arama katalogdan rulman seçmez.** Ana rulmanlar için gereken yük sayılarını verir. O delik çapında böyle bir rulman bulunmayabilir. Uygulama bu değerleri kataloğuyla karşılaştırır ve gerekirse uyarır.
- **En küçük yük kontrol edilmez.** Çok az yüklü, hızlı bir makaralı rulmanda makaralar yuvarlanmak yerine kayar ve yüzeyi bozar. Bu kontrol için her rulmanın üreticisinden bir katsayı gerekir. Uygulamanın kataloğunda bu katsayı yoktur.
- **Ömür tek bir rulmanın ömrüdür.** Bir kademedeki bütün planet rulmanlarının birlikte dayandığı süre daha kısadır.
- **Kaymalı yatakta kalkış ve duruş hesaplanmaz.** Bu anlarda yağ filmi incelir ve yatak aşınabilir.

## Kütle

- **Kütle modeli gerçek dişli kutularına göre ayarlanmamıştır.** Ayrıntısı şu bölümdedir: {{ref method_mass}}.

## Tasarımın aranması

- **Yalnız beş dişli düzeni vardır.** Taşıyıcısı sabit bir yıldız kademesi, konik dişli ya da diferansiyel düzen aranmaz.
- **M3 düzeninde eksen kaçıklığı istersen yalnız ikinci kademe büyütülür.** Bazı kaçıklıklara ancak birinci kademe de büyürse ulaşılır. Uygulama bunları aramaz ve tasarım vermeyebilir.
- **Arama en küçük kütleyi hedefler.** Verim, ömür, maliyet ve gürültü bu seçime girmez. Bunlardan birini hedeflemek için {{tool design.goals}} sayfasını kullan.

## Motora göre alınan değerler

Her motorun bütün değerleri yayımlanmamıştır. Uygulama yayımlanmış bir değer yoksa bir tahmin ya da varsayım kullanır. {{tool design.engine}} sayfası her değerin nereden geldiğini gösterir. Motorun için daha iyi bir değer biliyorsan onu gir ve hesabı yeniden yap.

## Ön tasarımdan sonra ne gerekir?

Uygulamanın verdiği tasarımdan gerçek bir dişli kutusuna geçmek için en az şunlar gerekir:

1. Dişlilerin profil kaydırma ve diş düzeltmeleriyle ayrıntılı hesabı.
2. Gövdenin, taşıyıcının ve millerin birlikte ne kadar esnediğinin hesabı. İlk bir sonuç için {{tool advanced.housingfea}} ve {{tool advanced.carrierfea}} sayfalarını kullan.
3. Yağlama ve soğutma sisteminin ayrıntılı tasarımı. İlk bir sonuç için {{tool calc.lube}} sayfasını kullan.
4. Yağın kesilmesi ve pervane kumandasının arızalanması gibi durumların incelenmesi. İlk bir sonuç için {{tool calc.special}} sayfasını kullan.
5. Motor, dişli kutusu ve pervanenin birlikte titreşiminin hesabı.
6. Rulmanların üreticisiyle birlikte seçilmesi.
7. Parçaların ve dişli kutusunun deneyleri ve sertifikasyonu.
