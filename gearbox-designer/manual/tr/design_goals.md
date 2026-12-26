# {{tool design.goals}}

## Ne işe yarar

Uygulama başka bir şey istemezsen en hafif tasarımı bulur. Bu sayfada ona başka bir hedef verirsin: daha verimli, daha uzun ömürlü, daha küçük, daha ucuz ya da daha sessiz bir dişli kutusu.

Sonuç tek bir tasarım değildir. Uygulama birkaç tasarımı yan yana koyar ve her birinin en hafif olana göre ne kazandırıp ne kaybettirdiğini yazar. Seçimi sen yaparsın.

## Ne zaman kullanılır

- En hafif tasarımı gördün ve başka bir şeyin daha önemli olduğuna karar verdiysen kullan.
- Birkaç kilogram fazla kütlenin ne getireceğini merak ediyorsan kullan.
- Bir koşulun varsa kullan. Gövdenin çapı, verim ya da ilk bakıma kadar geçen süre böyle koşullardır.

Uçakta fazladan her kilogram yakıt demektir. Bu yüzden önce en hafif tasarımı gör, sonra ondan ne için vazgeçeceğine karar ver.

## Girdiler

**{{param objective}}.** Resimli kartlardan birini seçersin:

| Hedef | Ne zaman seçersin? |
| --- | --- |
| {{ui choice_objective_min_mass}} | Kütle her şeyden önemliyse. Olağan seçim budur. |
| {{ui choice_objective_efficiency}} | Uçak uzun uçuyorsa. Dişlerde kaybolan güç yakıta ve ısıya dönüşür. |
| {{ui choice_objective_overhaul}} | Kutunun seyrek açılması isteniyorsa. |
| {{ui choice_objective_size}} | Kutunun gireceği yer darsa. |
| {{ui choice_objective_cost}} | Üretimin maliyeti belirleyiciyse. |
| {{ui choice_objective_margin}} | Yükün artabileceğini düşünüyorsan. |
| {{ui choice_objective_quiet}} | Kabin gürültüsü önemliyse. |
| {{ui choice_objective_mix}} | Tek bir hedef sana yetmiyorsa. Her hedefe bir ağırlık verirsin. |

Hedefi hesaptan önce {{tool design.engine}} sayfasında da seçebilirsin. Şu girdiler yalnız oradadır:

- **{{param goal_proof}}.** Yalnız en hafif tasarımı ararken görünür. Uygulama, daha hafif bir tasarım kalıp kalmadığına ne kadar uzun bakacağını buradan bilir. Kanıtı bu sayfadaki {{ui proof_button}} düğmesiyle de tamamlatabilirsin.
- **{{param goal_minutes}}.** Başka bir hedef seçince görünür. Arama bu kadar hesaptan sonra durur. Süre sıradan bir bilgisayara göredir. Yavaş ya da meşgul bir bilgisayarda arama daha uzun sürer, ama aynı tasarımı bulur. Durdurursan o ana kadar bulunan en iyi tasarım kalır. Uygulama daha iyi bir tasarım kalmış olabileceğini yazarsa süreyi uzat ve yeniden hesapla. Bu hesapta hedefin için hiç tasarım bulunmazsa uygulama en çok bunun yarısı kadar daha arar. O zaman koşullarını sağlayan en hafif tasarımı gösterir ve bunu yazar.
- **{{param goal_mass_pct}}.** Tasarımın en hafif olandan ne kadar ağır olabileceğidir. Az bir pay bile bazen çok şey kazandırır, bu yüzden küçük bir değerle başla.
- **{{param goal_eta_min_pct}}** ve **{{param goal_life_min_h}}.** İstenen en küçük değerlerdir. Bir şartname vermediyse boş bırak.
- **{{param goal_D_max_mm}}** ve **{{param goal_L_max_mm}}.** Kaportanın içindeki boş yerden gelir. Uçak üreticisinin çizimine bak.

Gereksiz bir koşul yazma. Her koşul iyi tasarımların bir kısmını eler.

## Adım adım

1. Önce en hafif tasarımı hesapla ve kütlesini not et.
2. Bu sayfayı aç, {{ui goalpage_other_goal}} başlığına in ve hedefini seç.
3. {{ui goalpage_search}} düğmesine bas. Arama çoğu motorda 3–6 dakika sürer. Yarıda durdurursan o ana kadar bulunan en iyi tasarımlar kalır.
4. Kartları soldan sağa oku. {{ui goalpage_role_lightest}} yazan kart karşılaştırmanın temelidir.
5. {{ui goalpage_head_steps}} başlığındaki tabloya bak. Kütle arttıkça kazancın nerede azaldığını bul.
6. Beğendiğin kartta {{ui goalpage_choose}} düğmesine bas. Bütün sayfalar, resimler ve raporlar o tasarıma geçer.
7. {{tool design.audit}} sayfasını aç ve seçtiğin tasarımı denetle.

{{shot design_goals_page}}

## Sonucu okumak

Kartların başlığı tasarımın neden listede olduğunu söyler. {{ui goalpage_role_best}} yazan kart, koşullarına uyan tasarımların en iyisidir. Başka kartlar daha az kütleyle ya da başka bir düzenle nereye varılabileceğini gösterir.

Uygulama bir tasarımı hedefinin cevabı olarak göstermeden önce onu çalışma sıcaklıklarıyla hesaplar. Isındığında dayanmayan tasarım elenir. Nedenini {{ui goalpage_head_dropped}} başlığında bulursun. En hafif tasarım dayanmasa bile karşılaştırma için listede kalır. Bunu kartında okursun.

Miller ve rulmanlar en son, tasarımın kendi sıcaklıklarına göre seçilir. Rulmanı kısa ömürlü kalan mil bir boy büyür. Tasarımın kütlesi bu yüzden aramadakinden %10 kadar farklı olabilir. Sonuç sayfası iki kütleyi de yazar.

Her kartta iki başlık vardır: {{ui goalpage_gain}} ve {{ui goalpage_lose}} İkisini birlikte oku. Yalnız kazancı büyük olan tasarım iyi bir seçim olmayabilir.

**{{ui goalpage_head_steps}}.** Tablonun her satırı biraz daha ağır bir tasarıma izin verir. Çizimdeki çizgi yatıklaştığında fazladan kütle artık bir şey kazandırmaz. En iyi seçim çoğu zaman o dönüş noktasının yakınındadır.

**{{ui goalpage_head_dropped}}.** Hızlı tahminde daha iyi görünen tasarımları ve onları eleyen nedeni yazar. Hepsini aynı sınır eliyorsa o sınır tasarımını belirliyordur.

**{{ui goalpage_head_space}}.** Neyin denendiğini ve neyin denenmediğini yazar. Denenmeyen bir ölçüyü değiştirerek daha iyi bir tasarım bulunabilir.

Birkaç hedefi sırayla aradıysan {{ui goalpage_head_tried}} tablosu hepsinin en iyisini yan yana gösterir.

## Örnek

Örnek dişli kutusunun en hafif tasarımı {{value study.mass}} gelir. Aynı girdilerle {{ui choice_objective_efficiency}} hedefini arayalım. Bulunan tasarımın kütlesi {{value efficient.mass}} olur.

Resimdeki kartlarda bu fazladan kütlenin karşılığını oku. Verimdeki küçük bir artış önemsiz görünebilir. Ama dişlerde kaybolan gücün tamamı ısı olur ve bu ısıyı yağ taşır. Kaybın azalması daha küçük bir yağ soğutucusu demektir. Kararı bu iki kütleyi birlikte düşünerek ver.

## Sınırlar ve sık sorunlar

| Ne görüyorsun? | Neden? | Ne yapmalısın? |
| --- | --- | --- |
| {{ui goalpage_none}} | Koşulların birlikte sağlanamaz. | {{ui goalpage_none_conditions}} düğmesine bas ve en az gerekli olan koşulu kaldır. |
| Bütün kartlar aynı görünüyor | Bu hedefte en hafif tasarım zaten iyidir. | En hafif tasarımda kal. |
| Aramanın süresi doldu yazıyor | Denenecek tasarım çoktur. | Düzeni tek birine sabitle ya da koşulları daralt, sonra yeniden ara. |
| Tasarımlar eski girdilere ait yazıyor | Aramadan sonra bir girdi değişti. | {{ui goalpage_search_again}} düğmesine bas. |

- Bir aramadan sonra eski tasarımın kaybolmaz. Onu {{tool design.history}} sayfasında bulursun.
- Maliyet ve gürültü için bulunan değerler tasarımları birbiriyle karşılaştırmaya yarar. Bir fiyat teklifi ya da bir ölçüm yerine geçmez.
- {{ui goalpage_now}} yazan kart şu anda açık olan tasarımdır.
