# Fabrika – ayrı üretim hatları

Bu klasör oyun1'in parçası değildir. Her fikir veya oyun için VPS'te ayrı bir Linux kullanıcısı ("hat") açan araçları içerir. oyun1 ajanı bu klasöre dokunmaz.

## Yeni hat açma
```bash
sudo bash yeni-hat.sh <hat-adı> <şablon>
```
Şablonlar `sablonlar/` altında. Şu an var olan: `fikir` (oyun fikri üretme ve puanlama hattı).

Her hat:
- Kendi kullanıcısı ve klasörü (`/home/<hat-adı>/hat`) ile gelir; diğer hatların dosyalarını göremez.
- Şifresi ve SSH girişi yoktur; dev kullanıcısından `sudo -iu <hat-adı>` ile girilir.
- Kendi Claude Code kurulumuna sahiptir. Kullanım limiti aynı Claude hesabını paylaşır.

## Plan
1. oyun1 yayınlanana kadar devam eder (hat 1).
2. `fikir` hattı boşta fikir üretir ve puanlar (az limit harcar).
3. oyun1 yayınlanınca ortak iskelet `oyun` şablonu olarak buraya çıkarılır; en yüksek puanlı fikir 2. oyun hattı olarak açılır.

## Fabrika v2 (otomatik çalışma)
Kurulum (bir kez): `sudo bash fabrika/v2/kur.sh` (reponun taze bir kopyasından).

- **Çalıştırıcı** (`v2/hat-calistir.sh`, 30 dakikada bir): `v2/hatlar.conf`'taki her hattın reposunu çeker. Repoda `.fabrika/CALISTIR` dosyası varsa ve o klasörde çalışan bir Claude yoksa, arka planda bir Claude başlatır (`claude -p`, auto izin modu, en fazla 4 saat). Aynı anda en fazla 1 hat çalışır (ortak kullanım limiti için).
- **Ajanın kuralları:** Kuyruğu sırayla yapar. "DUR" başlığına gelince `docs/ILERLEME.md`'ye özet yazar, `.fabrika/CALISTIR`'ı siler, commit + push yapar. Kullanıcı gerekiyorsa "## KULLANICIYA SORU" yazıp durur.
- **Planlayıcı:** Yeni görevleri kuyruğa yazar ve `.fabrika/CALISTIR`'ı ekleyip push eder. Kimsenin pencereye mesaj yapıştırması gerekmez.
- **Durum** (`v2/durum-gonder.sh`, saatte bir): Durum ekranı, her hattın raporları, son commit'ler ve son çalışma kaydı GitHub'daki `durum` dalına yazılır (tek commit, her saat yenilenir).
- **Rojo**: `rojo-oyun1.service` açılışta kendiliğinden başlar.
- **Kural:** Çalıştırıcının yönettiği bir hat klasöründe ayrıca etkileşimli bir Claude açma.
