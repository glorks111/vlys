# Dünya Sıralaması Kurulumu (isteğe bağlı)

Oyun her zaman **yerel** sıralamayı tutar (cihazdaki en iyi 100 run). **Dünya** sekmesi için ücretsiz bir
[Supabase](https://supabase.com) projesi yeterli; sunucu kodu yazmak gerekmez. Ayar boşken Dünya sekmesi
"kapalı" yazar, oyunun geri kalanı etkilenmez.

## 1. Proje oluştur
1. supabase.com → yeni proje (ücretsiz plan).
2. **Project Settings → API**: `Project URL` ve `anon public` anahtarını kopyala.

## 2. Tabloyu oluştur
**SQL Editor**'de çalıştır:

```sql
drop table if exists public.scores;
create table public.scores (id bigint generated always as identity primary key, name text not null, hero text not null, danger int not null, wave int not null, kills int not null, bosses int not null, score bigint not null, time bigint not null, ver text, created_at timestamptz not null default now());
create index scores_score_idx on public.scores (score desc);
alter table public.scores enable row level security;
create policy okuma on public.scores for select to anon using (true);
create policy ekleme on public.scores for insert to anon with check (char_length(name) between 1 and 18 and danger between 0 and 5 and wave between 1 and 1000 and score between 0 and 2000000000);
```

### Haftalık sıralama için ek sütun (bir kez)
Haftalık Meydan Okuma skorları aynı tabloda `week` sütunuyla ayrılır ("W2918" gibi; genel sıralamada `week` boştur):

```sql
alter table public.scores add column if not exists week text;
create index if not exists scores_week_idx on public.scores (week, score desc);
```

Sütun yokken oyun bozulmaz: genel sıralama çalışır, haftalık skorlar cihazda kuyrukta bekler (CI uyarı verir).

### Ülke sıralaması için ek sütun (bir kez)
"Ülkem" sekmesi skorları `country` sütunuyla ayırır (iki harfli kod, ör. `TR`; cihaz dilinden otomatik, Sıralama ekranından değiştirilebilir):

```sql
alter table public.scores add column if not exists country text check (country is null or country ~ '^[A-Z]{2}$');
create index if not exists scores_country_idx on public.scores (country, score desc);
```

Sütun yokken oyun bozulmaz: skorlar ülkesiz gönderilir, "Ülkem" sekmesi "henüz açık değil" yazar (CI uyarı verir).

### Sezonlu sıralama (ek kurulum gerekmez)
Her takvim ayı (UTC) bir sezondur; "Sezon" sekmesi o ay gönderilen genel skorları `created_at` ile süzer.
Ay bitince oyun, oyuncunun o sezondaki en iyi skorunun sırasını sayar (`Prefer: count=exact`) ve ana menüde bir kez ödül verir:
1. olana 500 elmas + altın rozet, ilk 3'e 300 + rozet, ilk %10'a 150 + rozet, ilk %25'e 60, katılana 20 elmas (src/meta/season.gd).

## 3. Oyuna bağla
`data/online/leaderboard.cfg`:

```ini
[supabase]
url="https://PROJE_KODU.supabase.co"
key="anon public anahtarı"
```

Commit + push → CI yeni Web/APK sürümünü üretir. `anon` anahtarı herkese açık olacak şekilde tasarlanmıştır
(yalnızca yukarıdaki RLS kurallarının izin verdiğini yapabilir); **service_role** anahtarını asla koyma.

## Notlar
- Skor formülü: `(dalga × 1000 + öldürme + boss × 2500 + 20 sonrası her dalga × 2000) × (1 + 0,25 × (tehlike − 1))`.
- Gönderilemeyen skorlar cihazda kuyrukta bekler (`online_pending`), sıralama ekranı açılınca yeniden denenir.
- Skorlar istemciden gönderildiği için hileye kapalı değildir; ciddi bir rekabet için ileride sunucu tarafı doğrulama
  (ör. Supabase Edge Function ile run özetinin kontrolü) eklenebilir.
- Web sürümü (GitHub Pages) Supabase'e doğrudan erişebilir (CORS açık).
